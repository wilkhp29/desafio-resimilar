import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/photo_repository.dart';
import '../../data/repositories/resimilar_repository.dart';
import '../../domain/account/account_state.dart';
import '../shared/widgets.dart';

class FindScreen extends StatefulWidget {
  const FindScreen({
    required this.repository,
    required this.onUpdateRequired,
    required this.onLoggedOut,
    required this.onGoConnections,
    required this.onGoOutsideScope,
    super.key,
  });
  final ResimilarRepository repository;
  final VoidCallback onUpdateRequired;
  final VoidCallback onLoggedOut;
  final VoidCallback onGoConnections;
  final VoidCallback onGoOutsideScope;
  @override
  State<FindScreen> createState() => FindScreenState();
}

class FindScreenState extends State<FindScreen> {
  AccountState? _accountState;
  Map<String, dynamic>? _suggestion;
  Map<String, dynamic>? _catalog;
  Map<String, dynamic> _config = const {};
  bool _loading = true;
  bool _online = true;
  String? _error;
  int _tab = 0;
  int _rating = 5;
  bool? _answer;
  final Set<String> _reasons = {};
  final _comment = TextEditingController();
  final _reportComment = TextEditingController();
  String? _reportReason;
  bool _blockAlso = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _comment.dispose();
    _reportComment.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _accountState = AccountState.fromJson(await widget.repository.state());
      _config = await widget.repository.config();
      _online = true;
      if (_accountState!.state == 'suggestion') {
        try {
          _suggestion = await widget.repository.suggestion();
        } on ApiFailure catch (failure) {
          if (!failure.isOffline) rethrow;
          _online = false;
          _suggestion = await widget.repository.local.readSuggestion();
        }
        _tab = 0;
      } else {
        _suggestion = null;
        await widget.repository.local.clearSuggestion();
      }
      if (_accountState!.state == 'pending_step' ||
          _accountState!.state == 'suggestion') {
        try {
          _catalog = await widget.repository.catalog();
        } on ApiFailure catch (failure) {
          if (!failure.isOffline) rethrow;
        }
      }
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.isUnauthorized) {
        await widget.repository.logout();
        widget.onLoggedOut();
      } else if (failure.isOffline) {
        _online = false;
        _suggestion = await widget.repository.local.readSuggestion();
        _accountState = _suggestion == null
            ? null
            : const AccountState('suggestion', {});
      } else {
        _error = _message(failure);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _message(ApiFailure failure) => switch (failure.code) {
    'rate_limited' => 'Muitas tentativas. Aguarde um pouco e tente novamente.',
    'timeout' ||
    'network' => 'Não foi possível alcançar o servidor. Verifique a conexão.',
    _ => 'Não foi possível carregar Encontrar. Tente novamente.',
  };

  Future<void> _handleActionFailure(ApiFailure failure) async {
    if (failure.updateRequired) {
      widget.onUpdateRequired();
    } else if (failure.isUnauthorized) {
      await widget.repository.logout();
      widget.onLoggedOut();
    } else if (failure.isOffline && mounted) {
      setState(() {
        _online = false;
        _error = _message(failure);
      });
    } else if (mounted) {
      setState(() => _error = _message(failure));
    }
  }

  Future<void> _decision(String decision) async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Esta decisão é definitiva'),
        content: const Text(
          'Você não poderá voltar ao perfil nem alterar sua escolha. Só é possível ter uma conexão por vez. Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (accepted != true || _saving) return;
    setState(() => _saving = true);
    try {
      final pairId = _suggestion!['pair_id'];
      final result =
          await widget.repository.api.post(
                '/suggestion/$pairId/decision',
                bearer: widget.repository.token,
                body: {'decision': decision},
              )
              as Map<String, dynamic>;
      await widget.repository.local.clearSuggestion();
      _accountState = AccountState('pending_step', {
        'pending': {
          'pair_id': pairId,
          'decision': decision,
          'step': result['next_step'] ?? 'step2',
          'person': _suggestion!['person'],
        },
      });
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.code == 'decision_already_recorded') {
        await reload();
      } else {
        await _handleActionFailure(failure);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitStep2() async {
    final pending = _accountState!.data['pending'] as Map<String, dynamic>;
    if (_answer == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repository.api.post(
        '/suggestion/${pending['pair_id']}/step2',
        bearer: widget.repository.token,
        body: {'rating': _rating, 'answer': _answer},
      );
      setState(
        () => _accountState = AccountState('pending_step', {
          ..._accountState!.data,
          'pending': {...pending, 'step': 'reasons'},
        }),
      );
    } on ApiFailure catch (failure) {
      await _handleActionFailure(failure);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitReasons() async {
    final pending = _accountState!.data['pending'] as Map<String, dynamic>;
    final minimum = (_config['reasons']?['min_selected'] as num?)?.toInt() ?? 1;
    if (_reasons.length < minimum || _saving) {
      setState(() => _error = 'Escolha ao menos $minimum motivo(s).');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result =
          await widget.repository.api.post(
                '/suggestion/${pending['pair_id']}/reasons',
                bearer: widget.repository.token,
                body: {
                  'reasons': _reasons.toList(),
                  'comment': _comment.text.trim().isEmpty
                      ? null
                      : _comment.text.trim(),
                },
              )
              as Map<String, dynamic>;
      _suggestion = null;
      _reasons.clear();
      await widget.repository.local.clearSuggestion();
      if (mounted) {
        setState(() {
          _accountState = AccountState.fromJson(result);
          _online = true;
          _error = null;
        });
      }
    } on ApiFailure catch (failure) {
      await _handleActionFailure(failure);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _block() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bloquear esta pessoa?'),
        content: const Text(
          'O bloqueio também encerra a avaliação deste perfil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bloquear'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final result =
          await widget.repository.api.post(
                '/suggestion/${_suggestion!['pair_id']}/block',
                bearer: widget.repository.token,
                body: const {},
              )
              as Map<String, dynamic>;
      _suggestion = null;
      await widget.repository.local.clearSuggestion();
      if (mounted) {
        setState(() {
          _accountState = AccountState.fromJson(result);
          _online = true;
          _error = null;
        });
      }
    } on ApiFailure catch (failure) {
      await _handleActionFailure(failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Column(
        children: [
          if (!_online) const NetworkBanner(),
          const Expanded(
            child: AppFrame(child: AppContentSurface(child: BusyView())),
          ),
        ],
      );
    }
    if (_accountState == null) {
      return Column(
        children: [
          if (!_online) const NetworkBanner(),
          Expanded(
            child: AppFrame(
              child: AppContentSurface(
                child: StateContent(
                  title: _online ? 'Encontrar' : 'Sem internet',
                  description:
                      _error ??
                      'Não há uma sugestão guardada para mostrar enquanto o servidor está indisponível.',
                  action: 'Tentar novamente',
                  onAction: reload,
                ),
              ),
            ),
          ),
        ],
      );
    }
    final destination = findDestination(
      _accountState!,
      online: _online,
      hasCachedSuggestion: _suggestion != null,
    );
    final content =
        destination == FindDestination.suggestion && _suggestion != null
        ? _suggestionView()
        : AppFrame(
            child: AppContentSurface(
              child:
                  destination == FindDestination.step2 ||
                      destination == FindDestination.reasons
                  ? _pendingView(destination)
                  : _stateView(destination),
            ),
          );
    return Column(
      children: [
        if (!_online) const NetworkBanner(),
        Expanded(child: content),
      ],
    );
  }

  Widget _suggestionView() {
    final labels = const [
      'Geral',
      'Indicadores',
      'Características',
      'Denunciar',
    ];
    return AppFrame(
      margin: const EdgeInsets.fromLTRB(
        AppSpace.spaceMd,
        54,
        AppSpace.spaceMd,
        0,
      ),
      child: Column(
        children: [
          PillTabs(
            labels: const [
              'Geral',
              'Indicadores',
              'Características',
              'Denunciar',
            ],
            accessibilityLabels: const [
              'Geral',
              'Indicadores',
              'Características',
              'Denunciar e bloquear',
            ],
            icons: const [
              PhosphorIconsRegular.identificationCard,
              PhosphorIconsRegular.chartBar,
              PhosphorIconsRegular.slidersHorizontal,
              PhosphorIconsRegular.prohibit,
            ],
            index: _tab,
            onChanged: (index) => setState(() => _tab = index),
          ),
          Expanded(
            child: AppContentSurface(
              child: Column(
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.spaceSm),
                      child: InlineNotice(message: _error!, error: true),
                    ),
                  SizedBox(
                    height: 20,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpace.spaceXs),
                        child: ExcludeSemantics(
                          child: Text(
                            labels[_tab],
                            key: const ValueKey('find-current-tab-label'),
                            style: AppType.styles['text-caption-strong']
                                ?.copyWith(color: AppColors.colorBrandDefault),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabContentTransition(
                      index: _tab,
                      children: [
                        _generalTab(),
                        _indicatorsTab(),
                        _characteristicsTab(),
                        _reportTab(),
                      ],
                    ),
                  ),
                  if (_online && _tab == 0)
                    SafeArea(
                      top: false,
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpace.spaceMd,
                          AppSpace.spaceSm,
                          AppSpace.spaceMd,
                          20,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      AppColors.colorContentDefault,
                                  side: const BorderSide(
                                    color: AppColors.colorContentDefault,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.spaceXs,
                                  ),
                                  textStyle: AppType.styles['text-body-strong'],
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => _decision('pass'),
                                child: _DecisionButtonLabel(
                                  'Não é para mim',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpace.spaceSm),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.spaceXs,
                                  ),
                                  textStyle: AppType.styles['text-body-strong'],
                                ),
                                onPressed: _saving
                                    ? null
                                    : () => _decision('meet'),
                                child: _DecisionButtonLabel(
                                  'Quero Te Conhecer',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _generalTab() {
    final person = _suggestion!['person'] as Map<String, dynamic>;
    final photos = (_suggestion!['photos'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final distance = (_suggestion!['distance'] as Map<String, dynamic>? ?? {});
    final bio = person['bio']?.toString() ?? '';
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.spaceMd,
        AppSpace.spaceMd,
        AppSpace.spaceMd,
        AppSpace.spaceMd,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${person['name'] ?? ''}, ${person['age'] ?? ''}',
                  style: AppType.styles['text-title-md'],
                ),
              ),
              if (_suggestion!['has_evaluated_you'] == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.spaceSm,
                    vertical: AppSpace.space2Xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.colorSurfaceField,
                    borderRadius: BorderRadius.circular(AppRadius.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PhosphorIcon(
                        PhosphorIconsRegular.checkCircle,
                        size: AppSize.sizeIconSm,
                      ),
                      const SizedBox(width: AppSpace.space2Xs),
                      Text(
                        'Já avaliou você',
                        style: AppType.styles['text-caption-strong'],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (photos.isNotEmpty)
          PhotoCarousel(
            photos: photos,
            repository: widget.repository,
            showCounter: false,
            description: bio,
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                PhotoPlaceholder(
                  aspectRatio: constraints.maxWidth > 520 ? 1.05 : 0.80,
                  bottomPadding: AppSpace.spaceXs,
                ),
                if (bio.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      bio,
                      style: AppType.styles['text-caption']?.copyWith(
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpace.spaceMd),
              ],
            ),
          ),
        Container(
          margin: const EdgeInsets.only(bottom: AppSpace.spaceMd),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.spaceMd,
            vertical: AppSpace.spaceSm,
          ),
          decoration: BoxDecoration(
            color: AppColors.colorSurfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.radiusCard),
            border: Border.all(color: AppColors.colorBorderSubtle),
          ),
          child: Row(
            children: [
              Text('Profissão', style: AppType.styles['text-body-strong']),
              const SizedBox(width: AppSpace.spaceMd),
              Expanded(
                child: Text(
                  person['profession']?.toString() ?? '—',
                  style: AppType.styles['text-body'],
                ),
              ),
            ],
          ),
        ),
        const SectionTitle('Indicadores'),
        const SizedBox(height: AppSpace.space2Xs / 2),
        Row(
          children: [
            Expanded(
              child: _indicator(
                'Compatibilidade',
                _suggestion!['indicators']?['compatibility'],
                0,
              ),
            ),
            const SizedBox(width: AppSpace.spaceSm),
            Expanded(
              child: _indicator(
                'Similaridade',
                _suggestion!['indicators']?['similarity'],
                1,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.spaceMd),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Distância'),
              Text(
                '${distance['band_km']?['min'] ?? '—'}–${distance['band_km']?['max'] ?? '—'} km de você',
              ),
              Text(
                'Raio do seu perfil: ${distance['your_radius_km'] ?? '—'} km',
                style: AppType.styles['text-body-sm'],
              ),
              if (distance['outside_radius_due_to_flexibility'] == true)
                const Text('Essa pessoa pode mudar de cidade.'),
              if (distance['radius_expanded'] == true)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Ampliamos o raio para encontrar mais pessoas.'),
                    TextButton(
                      onPressed: widget.onGoOutsideScope,
                      child: const Text('Saiba mais'),
                    ),
                  ],
                ),
              if (distance['person_can_relocate'] == true)
                const Text('Essa pessoa pode mudar de cidade.'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _indicator(String label, dynamic value, int index) => Container(
    key: ValueKey('find-indicator-card-$index'),
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.spaceMd,
      vertical: AppSpace.spaceMd + AppSpace.space2Xs / 2,
    ),
    decoration: BoxDecoration(
      color: AppColors.colorSurfaceField,
      borderRadius: BorderRadius.circular(AppRadius.radiusCard),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppType.styles['text-body-sm']),
        Text(
          value == null ? '—' : '$value%',
          style: AppType.styles['text-indicator'],
        ),
      ],
    ),
  );

  Widget _indicatorsTab() {
    final categories = (_suggestion!['by_category'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final overall = _suggestion!['indicators'] as Map<String, dynamic>? ?? {};
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Text(
          'Indicadores por categoria',
          style: AppType.styles['text-title-lg'],
        ),
        const SizedBox(height: AppSpace.spaceXs),
        Text(
          'Os mesmos dois indicadores do perfil, abertos por categoria.',
          style: AppType.styles['text-body'],
        ),
        const SizedBox(height: AppSpace.spaceMd),
        SurfaceCard(
          padding: AppSpace.spaceSm,
          child: Column(
            children: [
              _indicatorTableRow(
                'Categoria',
                'Simil.',
                'Compat.',
                heading: true,
              ),
              const Divider(height: AppSpace.spaceMd),
              _indicatorTableRow(
                'Todas as categorias',
                _percentage(overall['similarity']),
                _percentage(overall['compatibility']),
                emphasize: true,
              ),
              for (final category in categories) ...[
                const Divider(height: AppSpace.spaceMd),
                _indicatorTableRow(
                  category['label']?.toString() ?? '',
                  _percentage(category['similarity']),
                  _percentage(category['compatibility']),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.spaceMd),
        Container(
          padding: const EdgeInsets.all(AppSpace.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.colorSurfaceDefault,
            borderRadius: BorderRadius.circular(AppRadius.radiusCard),
          ),
          child: const Text(
            'Compatibilidade mede o quanto esta pessoa está dentro do que você quer. Similaridade mede o quanto ela se parece com você.',
          ),
        ),
      ],
    );
  }

  String _percentage(dynamic value) => value == null ? '—' : '$value%';

  Widget _indicatorTableRow(
    String category,
    String similarity,
    String compatibility, {
    bool heading = false,
    bool emphasize = false,
  }) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        flex: 4,
        child: Text(
          category,
          style: heading
              ? AppType.styles['text-body-strong']
              : emphasize
              ? AppType.styles['text-body-strong']
              : AppType.styles['text-body'],
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          similarity,
          textAlign: TextAlign.center,
          style: AppType.styles[heading ? 'text-body-strong' : 'text-body'],
        ),
      ),
      Expanded(
        flex: 2,
        child: Text(
          compatibility,
          textAlign: TextAlign.end,
          style: AppType.styles[heading ? 'text-body-strong' : 'text-body'],
        ),
      ),
    ],
  );

  Widget _characteristicsTab() {
    final items = (_suggestion!['items'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final person = _suggestion!['person'] as Map<String, dynamic>? ?? {};
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Text(
          'Características e preferências',
          style: AppType.styles['text-title-md'],
        ),
        const SizedBox(height: AppSpace.spaceXs),
        Text(
          'O que ${person['name'] ?? 'esta pessoa'} é, ao lado do que você aceita. Só o que não combina aparece marcado.',
          style: AppType.styles['text-body'],
        ),
        const SizedBox(height: AppSpace.spaceMd),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
            child: Container(
              padding: const EdgeInsets.all(AppSpace.spaceMd),
              decoration: BoxDecoration(
                color: AppColors.colorSurfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.radiusCard),
                border: Border.all(
                  color: item['diverges'] == true
                      ? AppColors.colorAttentionDefault
                      : AppColors.colorBorderSubtle,
                  width: item['diverges'] == true
                      ? AppBorder.borderEmphasis
                      : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          item['label']?.toString() ?? '',
                          style: AppType.styles['text-title-sm'],
                        ),
                      ),
                      if (item['dealbreaker'] == true)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.spaceSm,
                            vertical: AppSpace.space2Xs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.colorSurfaceInverse,
                            borderRadius: BorderRadius.circular(
                              AppRadius.radiusPill,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const PhosphorIcon(
                                PhosphorIconsRegular.lock,
                                size: AppSize.sizeIconSm,
                                color: AppColors.colorContentInverse,
                              ),
                              const SizedBox(width: AppSpace.space2Xs),
                              Text(
                                'Inegociável',
                                style: AppType.styles['text-caption']?.copyWith(
                                  color: AppColors.colorContentInverse,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.spaceSm),
                  _comparisonRow(
                    person['name']?.toString() ?? 'Essa pessoa',
                    item['their_value']?['display']?.toString() ?? '—',
                  ),
                  const SizedBox(height: AppSpace.spaceSm),
                  _comparisonRow(
                    'Você aceita',
                    item['you_accept']?['display']?.toString() ?? '—',
                  ),
                  if (item['diverges'] == true) ...[
                    const SizedBox(height: AppSpace.spaceSm),
                    const InlineNotice(
                      message: 'Fora do que você aceita',
                      warning: true,
                      strong: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (items.isEmpty)
          const StateContent(
            title: 'Características',
            description: 'Não há características para mostrar agora.',
          ),
      ],
    );
  }

  Widget _comparisonRow(String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 104,
        child: Text(label, style: AppType.styles['text-label']),
      ),
      Expanded(child: Text(value, style: AppType.styles['text-body'])),
    ],
  );

  Widget _reportTab() {
    final catalog = _catalog ?? {};
    final reasons = (catalog['report_reasons'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Denunciar ou bloquear',
              style: AppType.styles['text-title-lg'],
            ),
            const SizedBox(height: AppSpace.spaceXs),
            Text(
              'Sua denúncia vai para nossa moderação. Ninguém fica sabendo quem denunciou.',
              style: AppType.styles['text-body']?.copyWith(
                color: AppColors.colorContentMuted,
              ),
            ),
            const SizedBox(height: AppSpace.spaceMd),
            Text('Motivo', style: AppType.styles['text-label']),
            RadioGroup<String>(
              groupValue: _reportReason,
              onChanged: (value) => setState(() => _reportReason = value),
              child: Column(
                children: reasons
                    .map(
                      (reason) => RadioListTile<String>(
                        value: reason['code'].toString(),
                        contentPadding: EdgeInsets.zero,
                        title: Text(reason['label'].toString()),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpace.spaceMd),
            Text('Conte o que aconteceu', style: AppType.styles['text-label']),
            const SizedBox(height: AppSpace.spaceXs),
            TextField(
              controller: _reportComment,
              maxLength:
                  (_config['report']?['text_max_length'] as num?)?.toInt() ??
                  500,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Escreva aqui sua denúncia…',
              ),
            ),
            const SizedBox(height: AppSpace.spaceSm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.colorSurfaceDefault,
                borderRadius: BorderRadius.circular(AppRadius.radiusControl),
              ),
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.spaceSm,
                ),
                title: const Text('Bloquear também esta pessoa'),
                value: _blockAlso,
                controlAffinity: ListTileControlAffinity.leading,
                checkboxShape: const CircleBorder(),
                activeColor: AppColors.colorContentDefault,
                checkColor: AppColors.colorContentInverse,
                onChanged: (value) =>
                    setState(() => _blockAlso = value ?? false),
              ),
            ),
            const SizedBox(height: AppSpace.spaceMd),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.colorErrorDefault,
                  side: const BorderSide(
                    color: AppColors.colorErrorDefault,
                    width: AppBorder.borderHairline,
                  ),
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: _reportReason == null || _saving
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        setState(() {
                          _saving = true;
                          _error = null;
                        });
                        try {
                          await widget.repository.api.post(
                            '/suggestion/${_suggestion!['pair_id']}/report',
                            bearer: widget.repository.token,
                            body: {
                              'reason': _reportReason,
                              'text': _reportComment.text.trim().isEmpty
                                  ? null
                                  : _reportComment.text.trim(),
                            },
                          );
                          if (_blockAlso) {
                            final result =
                                await widget.repository.api.post(
                                      '/suggestion/${_suggestion!['pair_id']}/block',
                                      bearer: widget.repository.token,
                                      body: const {},
                                    )
                                    as Map<String, dynamic>;
                            _suggestion = null;
                            await widget.repository.local.clearSuggestion();
                            if (mounted) {
                              setState(() {
                                _accountState = AccountState.fromJson(result);
                                _online = true;
                                _error = null;
                              });
                            }
                          } else if (mounted) {
                            setState(() => _online = true);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Denúncia enviada.'),
                              ),
                            );
                          }
                        } on ApiFailure catch (failure) {
                          if (failure.updateRequired) {
                            widget.onUpdateRequired();
                          } else if (failure.isUnauthorized) {
                            await widget.repository.logout();
                            widget.onLoggedOut();
                          } else if (mounted) {
                            setState(() {
                              _online = !failure.isOffline;
                              _error = _message(failure);
                            });
                          }
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
                      },
                child: const Text('Denunciar'),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpace.spaceSm),
          child: Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.spaceSm),
                child: Text('ou'),
              ),
              Expanded(child: Divider()),
            ],
          ),
        ),
        OutlinedButton.icon(
          onPressed: _saving ? null : _block,
          icon: const PhosphorIcon(PhosphorIconsRegular.prohibit),
          label: const Text('Apenas bloquear (sem denunciar)'),
        ),
        const SizedBox(height: AppSpace.spaceXs),
        const InlineNotice(
          message:
              'Bloquear encerra a avaliação deste perfil. A denúncia não decide nada.',
        ),
        if (reasons.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.spaceMd),
            child: InlineNotice(
              message:
                  'A lista de motivos não está disponível. Atualize o catálogo quando houver conexão.',
              error: true,
            ),
          ),
      ],
    );
  }

  Widget _pendingView(FindDestination destination) {
    final pending =
        _accountState!.data['pending'] as Map<String, dynamic>? ?? {};
    if (destination == FindDestination.step2) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.spaceMd),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const PhosphorIcon(
                      PhosphorIconsRegular.checkCircle,
                      size: AppSize.sizeIconLg,
                    ),
                    const SizedBox(width: AppSpace.spaceSm),
                    Expanded(
                      child: Text(
                        'Sua decisão foi registrada.',
                        style: AppType.styles['text-title-sm'],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.spaceMd),
                Text(
                  'Faltam duas perguntas rápidas. Elas são só nossas: a outra pessoa nunca vê nenhuma das duas respostas.',
                  style: AppType.styles['text-body']?.copyWith(
                    color: AppColors.colorContentMuted,
                  ),
                ),
                const SizedBox(height: AppSpace.spaceLg),
                Text(
                  'De 1 a 10, quanto este perfil despertou a sua curiosidade?',
                  style: AppType.styles['text-title-sm'],
                ),
                const SizedBox(height: AppSpace.spaceSm),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final spacing = AppSpace.spaceXs;
                    final tileWidth = (constraints.maxWidth - spacing * 4) / 5;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: List.generate(10, (i) {
                        final value = i + 1;
                        final selected = _rating == value;
                        return SizedBox(
                          width: tileWidth,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: EdgeInsets.zero,
                              foregroundColor: selected
                                  ? AppColors.colorContentInverse
                                  : AppColors.colorContentDefault,
                              backgroundColor: selected
                                  ? AppColors.colorContentDefault
                                  : AppColors.colorSurfaceRaised,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.colorContentDefault
                                    : AppColors.colorBorderField,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.radiusControl,
                                ),
                              ),
                            ),
                            onPressed: () => setState(() => _rating = value),
                            child: Text('$value'),
                          ),
                        );
                      }),
                    );
                  },
                ),
                const Padding(
                  padding: EdgeInsets.only(top: AppSpace.spaceXs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text('1 · nada'), Text('10 · muito')],
                  ),
                ),
                const SizedBox(height: AppSpace.spaceLg),
                Text(
                  'As fotos e a bio deram uma boa ideia de quem a pessoa é?',
                  style: AppType.styles['text-title-sm'],
                ),
                const SizedBox(height: AppSpace.spaceSm),
                RadioGroup<bool>(
                  groupValue: _answer,
                  onChanged: (value) => setState(() => _answer = value),
                  child: Row(
                    children: [
                      for (final option in [false, true])
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: option ? 0 : AppSpace.spaceXs,
                            ),
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                foregroundColor: AppColors.colorContentDefault,
                                side: BorderSide(
                                  color: _answer == option
                                      ? AppColors.colorContentDefault
                                      : AppColors.colorBorderField,
                                  width: _answer == option
                                      ? AppBorder.borderEmphasis
                                      : AppBorder.borderHairline,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.radiusControl,
                                  ),
                                ),
                              ),
                              onPressed: () => setState(() => _answer = option),
                              child: Text(option ? 'Sim' : 'Não'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_error != null) InlineNotice(message: _error!, error: true),
                const SizedBox(height: AppSpace.spaceMd),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  onPressed: _answer == null || _saving ? null : _submitStep2,
                  child: const Text('Continuar'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final decision = pending['decision']?.toString() ?? 'pass';
    final reasonMap =
        (_catalog?['decision_reasons'] as Map<String, dynamic>? ?? {});
    final available = (reasonMap[decision] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              decision == 'meet'
                  ? 'O que mais te atraiu nesta pessoa?'
                  : 'Por que esta pessoa não era para você?',
              style: AppType.styles['text-title-lg'],
            ),
            const SizedBox(height: AppSpace.spaceSm),
            Text(
              'Pode marcar mais de um.',
              style: AppType.styles['text-body']?.copyWith(
                color: AppColors.colorContentMuted,
              ),
            ),
            const SizedBox(height: AppSpace.spaceMd),
            Wrap(
              spacing: AppSpace.spaceXs,
              runSpacing: AppSpace.spaceXs,
              children: available.map((reason) {
                final code = reason['code'].toString();
                final selected = _reasons.contains(code);
                return ChoiceChip(
                  label: Text(reason['label'].toString()),
                  selected: selected,
                  showCheckmark: true,
                  checkmarkColor: AppColors.colorContentInverse,
                  selectedColor: AppColors.colorContentDefault,
                  backgroundColor: AppColors.colorSurfaceRaised,
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: selected
                        ? AppColors.colorContentDefault
                        : AppColors.colorBorderField,
                  ),
                  labelStyle: AppType.styles['text-body-sm']?.copyWith(
                    color: selected
                        ? AppColors.colorContentInverse
                        : AppColors.colorContentDefault,
                  ),
                  onSelected: (checked) => setState(
                    () => checked ? _reasons.add(code) : _reasons.remove(code),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpace.spaceLg),
            Text(
              'Quer contar melhor? (opcional)',
              style: AppType.styles['text-body-strong'],
            ),
            const SizedBox(height: AppSpace.spaceXs),
            TextField(
              controller: _comment,
              maxLength:
                  (_config['reasons']?['comment_max_length'] as num?)
                      ?.toInt() ??
                  300,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Escreva com calma…'),
            ),
            if (_error != null) InlineNotice(message: _error!, error: true),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _saving ? null : _submitReasons,
              child: const Text('Enviar'),
            ),
            const SizedBox(height: AppSpace.spaceXs),
            Center(
              child: Text(
                'Nada disso é mostrado à outra pessoa.',
                style: AppType.styles['text-caption']?.copyWith(
                  color: AppColors.colorContentMuted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stateView(FindDestination destination) {
    final data = _accountState!.data;
    final nextRound = _formatServerDate(data['next_round_at']);
    final nearbyRows = _nearbyRows(data['people_nearby']);
    final nextRoundDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: AppSpace.space2Xs),
                child: PhosphorIcon(
                  PhosphorIconsRegular.clock,
                  size: AppSize.sizeIconLg,
                ),
              ),
              const SizedBox(width: AppSpace.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'A próxima rodada é $nextRound.',
                      style: AppType.styles['text-body-strong'],
                    ),
                    const SizedBox(height: AppSpace.space2Xs),
                    Text(
                      'Avisaremos você quando ela chegar.',
                      style: AppType.styles['text-body-sm']?.copyWith(
                        color: AppColors.colorContentMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (nearbyRows != null) ...[
          const SizedBox(height: AppSpace.spaceMd),
          Text(
            'Quantas pessoas existem perto de você',
            style: AppType.styles['text-body-strong'],
          ),
          const SizedBox(height: AppSpace.spaceXs),
          SurfaceCard(
            padding: AppSpace.spaceSm,
            child: Column(
              children: [
                _nearbyRow('Raio', 'Pessoas', heading: true),
                const Divider(height: AppSpace.spaceMd),
                ...nearbyRows,
              ],
            ),
          ),
        ],
      ],
    );

    return switch (destination) {
      FindDestination.waitNext => StateContent(
        title: data['no_pair_this_round'] == true
            ? 'Desta vez, não veio ninguém'
            : 'Agora é só esperar a próxima rodada',
        description: data['no_pair_this_round'] == true
            ? 'A comunidade por perto ainda está crescendo. Sua próxima rodada chega em $nextRound.'
            : 'Você já decidiu sobre a sugestão desta rodada. A próxima chega sozinha — até lá, não tem nada que você precise fazer.',
        illustration: Image.asset(
          'assets/images/illustrations/wait_next_round.png',
          width: 176,
          height: 176,
          fit: BoxFit.contain,
          semanticLabel: 'Gato dormindo sobre uma caixa de correio',
        ),
        details: nextRoundDetails,
      ),
      FindDestination.waitRecovery => StateContent(
        title: 'Encontrar está em período de recuperação',
        description:
            'Encontrar reabre em ${_formatServerDate(data['recovery_until'])}. Avisaremos quando estiver disponível.',
      ),
      FindDestination.waitlist => StateContent(
        title: 'A abertura está chegando',
        description:
            'Você está na posição ${data['waitlist_position'] ?? '—'} da fila. Avisaremos quando chegar sua vez.',
      ),
      FindDestination.locked => StateContent(
        title: 'Encontrar está fechado',
        description:
            'Encontrar fica fechado enquanto você tiver uma conexão ativa.',
        action: 'Ver conexões',
        onAction: widget.onGoConnections,
      ),
      FindDestination.offline => StateContent(
        title: 'Sem internet',
        description:
            'Não foi possível alcançar o servidor e não há uma sugestão guardada.',
        action: 'Tentar novamente',
        onAction: reload,
      ),
      _ => StateContent(
        title: 'Não foi possível mostrar Encontrar',
        description: _error ?? 'A situação da sua conta não está disponível.',
        action: 'Tentar novamente',
        onAction: reload,
      ),
    };
  }

  String _formatServerDate(dynamic value) {
    if (value == null) return 'data indisponível';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    // ISO 8601 timestamps carry an offset; parse them and display in the
    // device's local timezone so the calendar date and period stay aligned.
    final localDate = parsed.toLocal();
    final period = switch (localDate.hour) {
      >= 5 && < 12 => 'pela manhã',
      >= 12 && < 18 => 'à tarde',
      >= 18 && < 22 => 'à noite',
      _ => 'de madrugada',
    };
    final fullDate = DateFormat(
      "EEEE, d 'de' MMMM 'de' y",
      'pt_BR',
    ).format(localDate);
    return '$fullDate, $period';
  }

  List<Widget>? _nearbyRows(dynamic values) {
    if (values is! List) return null;
    final numberFormat = NumberFormat.decimalPattern('pt_BR');
    return values.indexed.map((entry) {
      final (index, value) = entry;
      final row = value as Map<String, dynamic>;
      return Column(
        children: [
          if (index > 0) const Divider(height: AppSpace.spaceMd),
          _nearbyRow(
            '${numberFormat.format(row['radius_km'])} km',
            numberFormat.format(row['people']),
          ),
        ],
      );
    }).toList();
  }

  Widget _nearbyRow(String radius, String people, {bool heading = false}) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            radius,
            style: heading
                ? AppType.styles['text-body-strong']?.copyWith(
                    color: AppColors.colorContentMuted,
                  )
                : AppType.styles['text-body'],
          ),
          Text(
            people,
            style: heading
                ? AppType.styles['text-body-strong']?.copyWith(
                    color: AppColors.colorContentMuted,
                  )
                : AppType.styles['text-body'],
          ),
        ],
      );
}

class _DecisionButtonLabel extends StatelessWidget {
  const _DecisionButtonLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    if (textScale > 1) {
      return Text(
        label,
        maxLines: 2,
        softWrap: true,
        textAlign: TextAlign.center,
      );
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1),
    );
  }
}

class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({
    required this.photos,
    required this.repository,
    this.showCounter = true,
    this.description,
    super.key,
  });
  final List<Map<String, dynamic>> photos;
  final ResimilarRepository repository;
  final bool showCounter;
  final String? description;
  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.spaceMd),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.radiusCard),
              child: AspectRatio(
                aspectRatio: constraints.maxWidth > 520 ? 1.05 : 0.80,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      itemCount: widget.photos.length,
                      onPageChanged: (value) => setState(() => index = value),
                      itemBuilder: (context, page) {
                        final photo = widget.photos[page];
                        return FutureBuilder(
                          future: PhotoRepository(widget.repository.api).image(
                            photo['id'].toString(),
                            photo['url'].toString(),
                            widget.repository.token ?? '',
                          ),
                          builder: (context, snapshot) => snapshot.data != null
                              ? Semantics(
                                  label:
                                      'Foto ${page + 1} de ${widget.photos.length}: ${photo['caption'] ?? ''}',
                                  child: Image.file(
                                    snapshot.data!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const MediaPlaceholder(),
                        );
                      },
                    ),
                    if (widget.showCounter && widget.photos.length > 1)
                      Positioned(
                        top: AppSpace.spaceMd,
                        right: AppSpace.spaceMd,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.colorSurfaceInverse,
                            borderRadius: BorderRadius.circular(
                              AppRadius.radiusPill,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.spaceSm,
                              vertical: AppSpace.space2Xs,
                            ),
                            child: Text(
                              '${index + 1}/${widget.photos.length}',
                              style: AppType.styles['text-body-sm']?.copyWith(
                                color: AppColors.colorContentInverse,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if ((widget.description ??
                  widget.photos[index]['caption']?.toString() ??
                  '')
              .isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.spaceXs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.description ??
                      widget.photos[index]['caption']?.toString() ??
                      '',
                  style: AppType.styles['text-caption']?.copyWith(
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          if (widget.photos.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.spaceXs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.photos.length,
                  (dot) => Container(
                    key: ValueKey('find-photo-dot-$dot'),
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpace.space2Xs,
                    ),
                    decoration: BoxDecoration(
                      color: dot == index
                          ? AppColors.colorContentDefault
                          : AppColors.colorBorderSubtle,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
