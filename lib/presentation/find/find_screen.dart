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
  bool _blockAlso = false;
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
          const Expanded(child: BusyView()),
        ],
      );
    }
    if (_accountState == null) {
      return Column(
        children: [
          if (!_online) const NetworkBanner(),
          Expanded(
            child: StateContent(
              title: _online ? 'Encontrar' : 'Sem conexão',
              description:
                  _error ??
                  'Não há um perfil guardado para mostrar enquanto o servidor está indisponível.',
              action: 'Tentar novamente',
              onAction: reload,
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
      'Denunciar e bloquear',
    ];
    return AppFrame(
      child: Column(
        children: [
          PillTabs(
            labels: labels,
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
                  Expanded(
                    child: TabContentTransition(
                      index: _tab,
                      child: [
                        _generalTab(),
                        _indicatorsTab(),
                        _characteristicsTab(),
                        _reportTab(),
                      ][_tab],
                    ),
                  ),
                  if (_online)
                    SafeArea(
                      top: false,
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpace.spaceSm),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => _decision('pass'),
                                child: const Text('Não é para mim'),
                              ),
                            ),
                            const SizedBox(width: AppSpace.spaceSm),
                            Expanded(
                              child: FilledButton(
                                onPressed: _saving
                                    ? null
                                    : () => _decision('meet'),
                                child: const Text('Quero Te Conhecer'),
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
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${person['name'] ?? ''}, ${person['age'] ?? ''}',
                  style: AppType.styles['text-title-lg'],
                ),
              ),
              if (_suggestion!['has_evaluated_you'] == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.spaceSm,
                    vertical: AppSpace.space2Xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.colorSurfaceDefault,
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
          PhotoCarousel(photos: photos, repository: widget.repository),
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
        Row(
          children: [
            Expanded(
              child: _indicator(
                'Compatibilidade',
                _suggestion!['indicators']?['compatibility'],
              ),
            ),
            const SizedBox(width: AppSpace.spaceSm),
            Expanded(
              child: _indicator(
                'Similaridade',
                _suggestion!['indicators']?['similarity'],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.spaceMd),
        Text(
          person['bio']?.toString() ?? '',
          style: AppType.styles['text-body'],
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

  Widget _indicator(String label, dynamic value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppType.styles['text-body-sm']),
      Text(
        value == null ? '—' : '$value%',
        style: AppType.styles['text-indicator'],
      ),
    ],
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
          style: AppType.styles['text-title-lg'],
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
                  if (item['diverges'] == true)
                    const InlineNotice(message: 'Fora do que você aceita'),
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
        child: Text(label, style: AppType.styles['text-body-strong']),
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
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Denunciar este perfil'),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Motivo'),
                initialValue: _reportReason,
                items: reasons
                    .map(
                      (reason) => DropdownMenuItem(
                        value: reason['code'].toString(),
                        child: Text(reason['label'].toString()),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _reportReason = value),
              ),
              const SizedBox(height: AppSpace.spaceMd),
              TextField(
                controller: _reportComment,
                maxLength:
                    (_config['report']?['text_max_length'] as num?)?.toInt() ??
                    500,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Conte mais (opcional)',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bloquear também esta pessoa'),
                value: _blockAlso,
                onChanged: (value) => setState(() => _blockAlso = value),
              ),
              FilledButton(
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
                child: const Text('Enviar denúncia'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.spaceMd),
        OutlinedButton.icon(
          onPressed: _block,
          icon: const PhosphorIcon(PhosphorIconsRegular.prohibit),
          label: const Text('Bloquear pessoa'),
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
    final name = pending['person']?['name']?.toString() ?? 'esta avaliação';
    if (destination == FindDestination.step2) {
      return ListView(
        padding: const EdgeInsets.all(AppSpace.spaceMd),
        children: [
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sobre sua avaliação de $name',
                  style: AppType.styles['text-title-lg'],
                ),
                const SizedBox(height: AppSpace.spaceLg),
                Text('Que nota você dá para essa experiência?  $_rating'),
                Slider(
                  value: _rating.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: '$_rating',
                  onChanged: (v) => setState(() => _rating = v.round()),
                ),
                const SizedBox(height: AppSpace.spaceMd),
                const Text('Você gostaria de conversar com essa pessoa?'),
                RadioGroup<bool>(
                  groupValue: _answer,
                  onChanged: (value) => setState(() => _answer = value),
                  child: const Column(
                    children: [
                      RadioListTile<bool>(value: true, title: Text('Sim')),
                      RadioListTile<bool>(value: false, title: Text('Não')),
                    ],
                  ),
                ),
                if (_error != null) InlineNotice(message: _error!, error: true),
                FilledButton(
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
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'O que pesou na sua escolha?',
                style: AppType.styles['text-title-lg'],
              ),
              const SizedBox(height: AppSpace.spaceSm),
              Text(
                'Selecione os motivos que melhor representam sua decisão sobre $name.',
              ),
              ...available.map(
                (reason) => CheckboxListTile(
                  value: _reasons.contains(reason['code']),
                  contentPadding: EdgeInsets.zero,
                  title: Text(reason['label'].toString()),
                  onChanged: (checked) => setState(
                    () => checked == true
                        ? _reasons.add(reason['code'].toString())
                        : _reasons.remove(reason['code']),
                  ),
                ),
              ),
              TextField(
                controller: _comment,
                maxLength:
                    (_config['reasons']?['comment_max_length'] as num?)
                        ?.toInt() ??
                    300,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comentário (opcional)',
                ),
              ),
              if (_error != null) InlineNotice(message: _error!, error: true),
              FilledButton(
                onPressed: _saving ? null : _submitReasons,
                child: const Text('Concluir avaliação'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stateView(FindDestination destination) {
    final data = _accountState!.data;
    String date(dynamic value) {
      if (value == null) return 'data indisponível';
      final match = RegExp(
        r'^(\d{4})-(\d{2})-(\d{2})',
      ).firstMatch(value.toString());
      if (match == null) return value.toString();
      final serverCalendarDate = DateTime(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
      return DateFormat.yMMMMd('pt_BR').format(serverCalendarDate);
    }

    return switch (destination) {
      FindDestination.waitNext => StateContent(
        title: data['no_pair_this_round'] == true
            ? 'Desta vez, não chegou uma sugestão'
            : 'A próxima sugestão vem em breve',
        description: data['no_pair_this_round'] == true
            ? 'A comunidade próxima ainda está crescendo: ${_nearby(data['people_nearby'])}. Sua próxima rodada está prevista para ${date(data['next_round_at'])}.'
            : 'Sua próxima rodada está prevista para ${date(data['next_round_at'])}. Vamos avisar quando chegar. ${_nearby(data['people_nearby'])}',
        action: 'Atualizar',
        onAction: reload,
      ),
      FindDestination.waitRecovery => StateContent(
        title: 'Um tempo para respirar',
        description:
            'Encontrar reabre em ${date(data['recovery_until'])}. Avisaremos quando estiver disponível.',
      ),
      FindDestination.waitlist => StateContent(
        title: 'Você está na fila',
        description:
            'Sua posição na fila de abertura é ${data['waitlist_position'] ?? '—'}. Vamos avisar quando chegar sua vez.',
      ),
      FindDestination.locked => StateContent(
        title: 'Encontrar está pausado',
        description:
            'Enquanto você tiver uma conexão ativa, uma nova sugestão fica pausada.',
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

  String _nearby(dynamic values) {
    if (values is! List) return '';
    return values
        .map((e) => '${e['people']} pessoas em ${e['radius_km']} km')
        .join(' · ');
  }
}

class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({
    required this.photos,
    required this.repository,
    super.key,
  });
  final List<Map<String, dynamic>> photos;
  final ResimilarRepository repository;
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
                aspectRatio: constraints.maxWidth > 520 ? 1.05 : 0.82,
                child: PageView.builder(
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
                          ? Image.file(snapshot.data!, fit: BoxFit.cover)
                          : const ColoredBox(
                              color: AppColors.colorSurfaceMedia,
                              child: Center(
                                child: PhosphorIcon(
                                  PhosphorIconsRegular.image,
                                  size: AppSize.sizeTargetMin,
                                  color: AppColors.colorContentInverse,
                                ),
                              ),
                            ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpace.spaceXs,
              left: AppSpace.spaceXs,
              right: AppSpace.spaceXs,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.photos[index]['caption']?.toString() ?? '',
                style: AppType.styles['text-body-sm'],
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
