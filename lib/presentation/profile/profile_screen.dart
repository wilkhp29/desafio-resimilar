import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/photo_repository.dart';
import '../../data/repositories/resimilar_repository.dart';
import '../../domain/profile/answer_validator.dart';
import '../shared/widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.repository,
    required this.onLoggedOut,
    required this.onUpdateRequired,
    required this.onGoFind,
    super.key,
  });
  final ResimilarRepository repository;
  final VoidCallback onLoggedOut;
  final VoidCallback onUpdateRequired;
  final VoidCallback onGoFind;
  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic> _config = const {};
  Map<String, dynamic>? _catalog;
  List<Map<String, dynamic>> _answers = [];
  List<Map<String, dynamic>> _queued = [];
  List<Map<String, dynamic>> _missing = [];
  String? _notice;
  bool _errorNotice = false;
  bool _loading = true;
  bool _online = true;
  bool _syncing = false;
  int _tab = 0;
  String? _focusCode;
  final Set<String> _expandedAcceptedOptions = {};
  bool _editingLocked = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _syncDebounce;
  final _itemKeys = <String, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _connectivitySubscription = widget.repository.connectivityChanges.listen((
      results,
    ) {
      if (results.every((result) => result == ConnectivityResult.none)) {
        if (mounted) setState(() => _online = false);
      } else if (!_loading) {
        unawaited(_checkServerAndSync());
      }
    });
    reload();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncDebounce?.cancel();
    super.dispose();
  }

  Future<void> reload() async {
    setState(() {
      _loading = true;
      _notice = null;
    });
    try {
      _profile = await widget.repository.me();
      _config = await widget.repository.config();
      final accountState = await widget.repository.state();
      _editingLocked = accountState['state'] == 'pending_step';
      _catalog = await widget.repository.catalog();
      _answers = await widget.repository.answers();
      _queued = await widget.repository.local.queuedChanges();
      await _mergeQueue();
      _online = true;
      await _sync();
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.isUnauthorized) {
        await widget.repository.logout();
        widget.onLoggedOut();
      } else if (failure.isOffline) {
        _online = false;
        _catalog ??= await widget.repository.local.readCatalog();
        _answers = await widget.repository.local.readAnswers();
        _queued = await widget.repository.local.queuedChanges();
        await _mergeQueue();
        _notice =
            'Sem conexão com o servidor. Suas alterações ficarão salvas neste aparelho.';
      } else {
        _notice = 'Não foi possível carregar Meu Perfil.';
        _errorNotice = true;
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _mergeQueue() async {
    final byCode = {
      for (final answer in _answers) answer['code'].toString(): answer,
    };
    for (final change in _queued) {
      final code = change['code'].toString();
      byCode[code] = {...?byCode[code], ...change};
    }
    _answers = byCode.values.toList();
  }

  Future<void> _saveChange(String code, Map<String, dynamic> fields) async {
    final item = (_catalog?['items'] as List? ?? const [])
        .cast<Map<String, dynamic>>()
        .where((e) => e['code'] == code)
        .firstOrNull;
    if (item == null) return;
    final current =
        _answers.where((answer) => answer['code'] == code).firstOrNull ??
        {'code': code};
    final candidate = {...current, ...fields};
    final hasWholeAnswer =
        candidate['self'] != null && candidate['accepted'] != null;
    final validationValue = {
      'self': candidate['self'],
      'accepted': candidate['accepted'],
    };
    final message = hasWholeAnswer
        ? const AnswerValidator().validate(item, validationValue)
        : _validatePartial(item, fields);
    if (message != null) {
      setState(() {
        _notice = message;
        _errorNotice = true;
      });
      return;
    }
    await widget.repository.queueAnswer(code, fields);
    await widget.repository.local.saveAnswers([candidate]);
    _queued = await widget.repository.local.queuedChanges();
    setState(() {
      _answers = [
        ..._answers.where((answer) => answer['code'] != code),
        candidate,
      ];
      _notice =
          'Resposta salva neste aparelho. Será enviada ao servidor quando disponível.';
      _errorNotice = false;
    });
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 600), _sync);
  }

  String? _validatePartial(
    Map<String, dynamic> item,
    Map<String, dynamic> fields,
  ) {
    final type = item['type'];
    for (final key in ['self', 'accepted']) {
      final value = fields[key];
      if (value == null) continue;
      if ((type == 'single_choice' || type == 'multiple_choice') &&
          value is List &&
          value.isEmpty) {
        return 'Escolha ao menos uma opção.';
      }
      if ((type == 'single_choice' || type == 'multiple_choice') &&
          value is List &&
          value.toSet().length != value.length) {
        return 'Remova as opções repetidas.';
      }
      if (type == 'numeric') {
        final minAllowed = item['min'] as num;
        final maxAllowed = item['max'] as num;
        final step = item['step'] as num? ?? 1;
        if (key == 'self') {
          final number = num.tryParse(value.toString());
          if (number == null ||
              number < minAllowed ||
              number > maxAllowed ||
              ((number - minAllowed) / step) % 1 != 0) {
            return 'Confira o valor e o intervalo permitidos.';
          }
        } else if (value is Map) {
          final min = num.tryParse(value['min'].toString()),
              max = num.tryParse(value['max'].toString());
          if (min == null ||
              max == null ||
              min > max ||
              min < minAllowed ||
              max > maxAllowed ||
              ((min - minAllowed) / step) % 1 != 0 ||
              ((max - minAllowed) / step) % 1 != 0) {
            return 'Confira os limites e o intervalo permitidos.';
          }
        }
      }
    }
    return null;
  }

  Future<void> _sync() async {
    if (_syncing || _queued.isEmpty) return;
    _syncing = true;
    try {
      final result = await widget.repository.syncAnswers();
      if (result != null) {
        _answers = (result['answers'] as List? ?? const [])
            .cast<Map<String, dynamic>>();
        final rejected = (result['rejected'] as List? ?? const [])
            .cast<Map<String, dynamic>>();
        _queued = await widget.repository.local.queuedChanges();
        await _mergeQueue();
        _online = true;
        if (rejected.isNotEmpty) {
          _notice = rejected
              .map(
                (item) =>
                    item['message']?.toString() ??
                    'Uma alteração não foi aplicada.',
              )
              .toSet()
              .join('\n');
          _errorNotice = true;
        } else {
          _notice = 'Suas alterações foram sincronizadas.';
          _errorNotice = false;
        }
      }
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.isUnauthorized) {
        await widget.repository.logout();
        widget.onLoggedOut();
      } else if (failure.status == 423 &&
          failure.code == 'evaluation_pending') {
        _notice =
            'A avaliação está em andamento. Suas alterações continuam guardadas e serão enviadas quando ela terminar.';
        _errorNotice = true;
      } else if (failure.status == 409 && failure.code == 'catalog_outdated') {
        _notice =
            'O catálogo mudou durante a sincronização. Suas alterações continuam guardadas; tente novamente.';
        _errorNotice = true;
      } else if (!failure.isOffline) {
        _notice = 'Não foi possível sincronizar suas alterações.';
        _errorNotice = true;
      } else {
        _online = false;
      }
    } finally {
      _syncing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _checkServerAndSync() async {
    try {
      await widget.repository.config();
      if (!mounted) return;
      setState(() => _online = true);
      await _sync();
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.isUnauthorized) {
        await widget.repository.logout();
        widget.onLoggedOut();
      } else if (mounted) {
        setState(() => _online = !failure.isOffline);
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text('Sua sessão será encerrada neste aparelho.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.repository.logout();
    } catch (_) {
      await widget.repository.session.clear();
    }
    widget.onLoggedOut();
  }

  Future<void> _publish() async {
    try {
      final check = await widget.repository.publishCheck();
      if (check['ready'] == true) {
        await widget.repository.publish();
        await reload();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Seu perfil foi publicado.')),
          );
        }
      } else {
        setState(
          () => _missing = (check['missing'] as List? ?? const [])
              .cast<Map<String, dynamic>>(),
        );
        if (mounted) _showMissing();
      }
    } on ApiFailure catch (failure) {
      if (failure.updateRequired) {
        widget.onUpdateRequired();
      } else if (failure.isUnauthorized) {
        await widget.repository.logout();
        widget.onLoggedOut();
      } else if (failure.status == 422 &&
          failure.code == 'profile_incomplete') {
        setState(
          () => _missing = (failure.details['missing'] as List? ?? const [])
              .cast<Map<String, dynamic>>(),
        );
        _showMissing();
      } else {
        setState(() {
          _online = !failure.isOffline;
          _notice = 'Não foi possível verificar a publicação.';
          _errorNotice = true;
        });
      }
    }
  }

  void _showMissing() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.spaceMd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Falta responder', style: AppType.styles['text-title-lg']),
              const SizedBox(height: AppSpace.spaceSm),
              if (_missing.isEmpty)
                const Text(
                  'Confira as características que ainda precisam de resposta.',
                ),
              ..._missing.map(
                (entry) => ListTile(
                  title: Text(
                    entry['label']?.toString() ?? entry['code'].toString(),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _tab = 1;
                      _focusCode = entry['code']?.toString();
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      final target = _itemKeys[_focusCode]?.currentContext;
                      if (target != null) {
                        Scrollable.ensureVisible(
                          target,
                          duration: const Duration(milliseconds: 250),
                        );
                      }
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    if (_profile == null && _catalog == null) {
      return Column(
        children: [
          if (!_online) const NetworkBanner(),
          Expanded(
            child: AppFrame(
              child: AppContentSurface(
                child: StateContent(
                  title: 'Meu Perfil',
                  description:
                      _notice ?? 'Não foi possível carregar seus dados.',
                  action: 'Tentar novamente',
                  onAction: reload,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        if (!_online) const NetworkBanner(),
        Expanded(
          child: AppFrame(
            child: Column(
              children: [
                PillTabs(
                  labels: const ['Geral', 'Características'],
                  icons: const [
                    PhosphorIconsRegular.identificationCard,
                    PhosphorIconsRegular.chartBar,
                    PhosphorIconsRegular.slidersHorizontal,
                    PhosphorIconsRegular.article,
                    PhosphorIconsRegular.listChecks,
                    PhosphorIconsRegular.penNib,
                    PhosphorIconsRegular.gift,
                    PhosphorIconsRegular.prohibit,
                  ],
                  visualTabIndices: const [0, 2],
                  index: _tab,
                  onChanged: (value) => setState(() => _tab = value),
                ),
                if (_notice != null)
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.spaceSm),
                    child: InlineNotice(message: _notice!, error: _errorNotice),
                  ),
                Expanded(
                  child: AppContentSurface(
                    child: TabContentTransition(
                      index: _tab,
                      children: [
                        _general(),
                        IgnorePointer(
                          ignoring: _editingLocked,
                          child: Opacity(
                            opacity: _editingLocked
                                ? AppOpacity.opacityInert
                                : 1,
                            child: _characteristics(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_editingLocked)
                  Material(
                    color: AppColors.colorSurfaceInverse,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.spaceSm),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'A edição volta quando sua avaliação terminar.',
                              style: AppType.styles['text-body-sm']?.copyWith(
                                color: AppColors.colorContentInverse,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onGoFind,
                            child: const Text('Continuar avaliação'),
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
    );
  }

  Widget _general() {
    final profile = _profile ?? {};
    final photos = (profile['photos'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(AppSpace.spaceMd),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${profile['name'] ?? ''}, ${profile['age'] ?? ''}',
                  style: AppType.styles['text-title-md'],
                ),
              ),
              if (profile['published'] != true)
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
                        PhosphorIconsRegular.clock,
                        size: AppSize.sizeIconSm,
                      ),
                      const SizedBox(width: AppSpace.space2Xs),
                      Text(
                        'Não publicado',
                        style: AppType.styles['text-caption-strong'],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (photos.isNotEmpty)
          _ProfilePhotos(photos: photos, repository: widget.repository)
        else
          LayoutBuilder(
            builder: (context, constraints) => PhotoPlaceholder(
              aspectRatio: constraints.maxWidth > 520 ? 1 : 0.9,
            ),
          ),
        const SizedBox(height: AppSpace.spaceSm),
        Text('Profissão', style: AppType.styles['text-body-strong']),
        const SizedBox(height: AppSpace.space2Xs),
        _readOnlyField(profile['profession']?.toString() ?? ''),
        const SizedBox(height: AppSpace.spaceMd),
        Text(
          'Mensagem livre da bio',
          style: AppType.styles['text-body-strong'],
        ),
        const SizedBox(height: AppSpace.space2Xs),
        _readOnlyField(profile['bio']?.toString() ?? '', multiline: true),
        const SizedBox(height: AppSpace.spaceMd),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _publish,
            child: const Text('Publicar perfil'),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: _logout,
            child: const Text('Sair da conta'),
          ),
        ),
      ],
    );
  }

  Widget _readOnlyField(String value, {bool multiline = false}) => Container(
    width: double.infinity,
    constraints: multiline ? const BoxConstraints(minHeight: 92) : null,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.spaceMd,
      vertical: AppSpace.spaceSm,
    ),
    decoration: BoxDecoration(
      color: AppColors.colorSurfaceField,
      border: Border.all(color: AppColors.colorBorderField),
      borderRadius: BorderRadius.circular(AppRadius.radiusControl),
    ),
    child: Text(value, style: AppType.styles['text-body']),
  );

  Widget _characteristics() {
    final items =
        (_catalog?['items'] as List? ?? const []).cast<Map<String, dynamic>>()
          ..sort(
            (a, b) => (a['position'] as num).compareTo(b['position'] as num),
          );
    final dealbreakerCount = _answers
        .where((answer) => answer['dealbreaker'] == true)
        .length;
    final warningFrom =
        (_config['dealbreaker_warning_from'] as num?)?.toInt() ?? 3;
    final warningEvery =
        (_config['dealbreaker_warning_every'] as num?)?.toInt() ?? 2;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.spaceMd),
      children: [
        Text(
          'Características e preferências',
          style: AppType.styles['text-title-lg'],
        ),
        const SizedBox(height: AppSpace.space2Xs),
        Text(
          'Conte um pouco sobre você e o que procura.',
          style: AppType.styles['text-body-sm'],
        ),
        if (dealbreakerCount >= warningFrom &&
            (dealbreakerCount - warningFrom) % warningEvery == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.spaceSm),
            child: InlineNotice(
              message: 'Você marcou vários itens como inegociáveis.',
            ),
          ),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
            child: _itemCard(item),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.spaceMd,
            AppSpace.spaceSm,
            AppSpace.spaceMd,
            AppSpace.spaceLg,
          ),
          child: TextButton.icon(
            onPressed: () => widget.onGoFind(),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right),
            label: const Text(
              'Sentiu falta de alguma preferência? Sugira aqui',
            ),
          ),
        ),
        if (_catalog == null)
          const InlineNotice(
            message: 'O catálogo ainda não foi carregado neste aparelho.',
            error: true,
          ),
      ],
    );
  }

  Widget _itemCard(Map<String, dynamic> item) {
    final code = item['code'].toString();
    final answer =
        _answers.where((entry) => entry['code'] == code).firstOrNull ??
        <String, dynamic>{};
    final options = (item['options'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    final self = answer['self'];
    final selfValues = self is List ? self : const <dynamic>[];
    final accepted = answer['accepted'];
    final acceptedValues = accepted is List ? accepted : const <dynamic>[];
    final hasAnswer = self != null && accepted != null;
    return Container(
      key: _itemKeys.putIfAbsent(code, GlobalKey.new),
      child: SurfaceCard(
        padding: AppSpace.spaceSm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item['label']?.toString() ?? '',
                    style: AppType.styles['text-title-sm'],
                  ),
                ),
                InkWell(
                  onTap: () => _saveChange(code, {
                    'dealbreaker': !(answer['dealbreaker'] == true),
                  }),
                  borderRadius: BorderRadius.circular(AppRadius.radiusPill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.spaceSm,
                      vertical: AppSpace.space2Xs,
                    ),
                    decoration: BoxDecoration(
                      color: answer['dealbreaker'] == true
                          ? AppColors.colorContentDefault
                          : AppColors.colorSurfaceDefault,
                      borderRadius: BorderRadius.circular(AppRadius.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PhosphorIcon(
                          PhosphorIconsRegular.lock,
                          size: AppSize.sizeIconSm,
                          color: answer['dealbreaker'] == true
                              ? AppColors.colorContentInverse
                              : AppColors.colorContentDefault,
                        ),
                        const SizedBox(width: AppSpace.space2Xs),
                        Text(
                          'Inegociável',
                          style: AppType.styles['text-caption-strong']
                              ?.copyWith(
                                color: answer['dealbreaker'] == true
                                    ? AppColors.colorContentInverse
                                    : AppColors.colorContentDefault,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (!hasAnswer)
              const Padding(
                padding: EdgeInsets.only(top: AppSpace.spaceXs),
                child: InlineNotice(
                  message: 'Este item precisa de uma resposta.',
                ),
              ),
            const SizedBox(height: AppSpace.spaceMd),
            Text('Eu', style: AppType.styles['text-label']),
            if (item['type'] == 'single_choice')
              RadioGroup<String>(
                groupValue: selfValues.firstOrNull?.toString(),
                onChanged: (value) {
                  if (value != null) {
                    _saveChange(code, {
                      'self': [value],
                    });
                  }
                },
                child: Wrap(
                  spacing: AppSpace.spaceXs,
                  runSpacing: AppSpace.spaceXs,
                  children: options.map((option) {
                    final selected = selfValues.contains(option['code']);
                    return ChoiceChip(
                      label: Text(option['label'].toString()),
                      selected: selected,
                      showCheckmark: true,
                      onSelected: (_) => _saveChange(code, {
                        'self': [option['code']],
                      }),
                      selectedColor: AppColors.colorContentDefault,
                      backgroundColor: AppColors.colorSurfaceRaised,
                      shape: const StadiumBorder(),
                      side: BorderSide(
                        color: selected
                            ? AppColors.colorContentDefault
                            : AppColors.colorBorderField,
                      ),
                      checkmarkColor: AppColors.colorContentInverse,
                      labelStyle: AppType.styles['text-body-sm']?.copyWith(
                        color: selected
                            ? AppColors.colorContentInverse
                            : AppColors.colorContentDefault,
                      ),
                    );
                  }).toList(),
                ),
              )
            else if (item['type'] == 'multiple_choice')
              Wrap(
                spacing: AppSpace.spaceXs,
                runSpacing: AppSpace.spaceXs,
                children: options.map((option) {
                  final selected = selfValues.contains(option['code']);
                  return FilterChip(
                    label: Text(option['label'].toString()),
                    selected: selected,
                    showCheckmark: true,
                    onSelected: (value) {
                      final values = [...selfValues];
                      value == true
                          ? values.add(option['code'])
                          : values.remove(option['code']);
                      _saveChange(code, {'self': values});
                    },
                    selectedColor: AppColors.colorContentDefault,
                    backgroundColor: AppColors.colorSurfaceRaised,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: selected
                          ? AppColors.colorContentDefault
                          : AppColors.colorBorderField,
                    ),
                    checkmarkColor: AppColors.colorContentInverse,
                    labelStyle: AppType.styles['text-body-sm']?.copyWith(
                      color: selected
                          ? AppColors.colorContentInverse
                          : AppColors.colorContentDefault,
                    ),
                  );
                }).toList(),
              )
            else
              _NumericFields(
                item: item,
                answer: answer,
                onChanged: (fields) => _saveChange(code, fields),
              ),
            const SizedBox(height: AppSpace.spaceSm),
            Text('Aceito', style: AppType.styles['text-label']),
            if (item['type'] == 'numeric')
              _NumericFields(
                item: item,
                answer: answer,
                acceptedOnly: true,
                onChanged: (fields) => _saveChange(code, fields),
              )
            else
              Wrap(
                spacing: AppSpace.spaceXs,
                runSpacing: AppSpace.spaceXs,
                children:
                    _acceptedOptions(
                      options,
                      acceptedValues,
                      expanded: _expandedAcceptedOptions.contains(code),
                    ).map((option) {
                      final allSelected = option['code'] == '__all__';
                      final selected =
                          allSelected ||
                          acceptedValues.contains(option['code']);
                      return FilterChip(
                        key: ValueKey('accepted-$code-${option['code']}'),
                        label: Text(option['label'].toString()),
                        selected: selected,
                        onSelected: (value) {
                          if (allSelected) {
                            setState(() => _expandedAcceptedOptions.add(code));
                            return;
                          }
                          final values = [...acceptedValues];
                          value == true
                              ? values.add(option['code'])
                              : values.remove(option['code']);
                          _saveChange(code, {'accepted': values});
                        },
                        selectedColor: AppColors.colorContentDefault,
                        checkmarkColor: AppColors.colorContentInverse,
                        labelStyle: AppType.styles['text-body-sm']?.copyWith(
                          color: selected
                              ? AppColors.colorContentInverse
                              : AppColors.colorContentDefault,
                        ),
                      );
                    }).toList(),
              ),
            if (item['hideable'] == true)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ocultar do meu perfil'),
                value: answer['hidden'] == true,
                onChanged: (value) => _saveChange(code, {'hidden': value}),
              ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _acceptedOptions(
    List<Map<String, dynamic>> options,
    List<dynamic> acceptedValues, {
    required bool expanded,
  }) {
    if (options.isNotEmpty &&
        !expanded &&
        acceptedValues.length == options.length &&
        options.every((option) => acceptedValues.contains(option['code']))) {
      return [
        {'code': '__all__', 'label': 'Sem restrições'},
      ];
    }
    return options;
  }
}

class _NumericFields extends StatefulWidget {
  const _NumericFields({
    required this.item,
    required this.answer,
    required this.onChanged,
    this.acceptedOnly = false,
  });
  final Map<String, dynamic> item;
  final Map<String, dynamic> answer;
  final ValueChanged<Map<String, dynamic>> onChanged;
  final bool acceptedOnly;
  @override
  State<_NumericFields> createState() => _NumericFieldsState();
}

class _NumericFieldsState extends State<_NumericFields> {
  String _format(num value, double step) {
    final stepText = step.toString();
    final decimals = stepText.contains('.')
        ? stepText.split('.').last.length
        : 0;
    return value.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final minimum = (widget.item['min'] as num?)?.toDouble() ?? 0;
    final maximum = (widget.item['max'] as num?)?.toDouble() ?? 100;
    final step = (widget.item['step'] as num?)?.toDouble();
    final divisions = step != null && step > 0
        ? ((maximum - minimum) / step).round()
        : null;
    if (widget.acceptedOnly) {
      final accepted =
          widget.answer['accepted'] as Map<String, dynamic>? ?? const {};
      final start = ((accepted['min'] as num?)?.toDouble() ?? minimum).clamp(
        minimum,
        maximum,
      );
      final end = ((accepted['max'] as num?)?.toDouble() ?? maximum).clamp(
        minimum,
        maximum,
      );
      final range = RangeValues(
        start <= end ? start : end,
        start <= end ? end : start,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_format(range.start, step ?? 1)}–${_format(range.end, step ?? 1)} ${widget.item['unit'] ?? ''}',
            style: AppType.styles['text-body-strong'],
          ),
          RangeSlider(
            min: minimum,
            max: maximum,
            divisions: divisions,
            values: range,
            onChanged: (value) => widget.onChanged({
              'accepted': {'min': value.start, 'max': value.end},
            }),
          ),
        ],
      );
    }
    final value = ((widget.answer['self'] as num?)?.toDouble() ?? minimum)
        .clamp(minimum, maximum);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_format(value, step ?? 1)} ${widget.item['unit'] ?? ''}',
          style: AppType.styles['text-body-strong'],
        ),
        Slider(
          min: minimum,
          max: maximum,
          divisions: divisions,
          value: value,
          onChanged: (next) => widget.onChanged({'self': next}),
        ),
      ],
    );
  }
}

class _ProfilePhotos extends StatefulWidget {
  const _ProfilePhotos({required this.photos, required this.repository});
  final List<Map<String, dynamic>> photos;
  final ResimilarRepository repository;
  @override
  State<_ProfilePhotos> createState() => _ProfilePhotosState();
}

class _ProfilePhotosState extends State<_ProfilePhotos> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final photo = widget.photos[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.spaceMd),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.radiusCard),
              child: AspectRatio(
                aspectRatio: constraints.maxWidth > 520 ? 1 : 0.9,
                child: FutureBuilder(
                  future: PhotoRepository(widget.repository.api).image(
                    photo['id'].toString(),
                    photo['url'].toString(),
                    widget.repository.token ?? '',
                  ),
                  builder: (context, snapshot) => snapshot.data != null
                      ? Image.file(snapshot.data!, fit: BoxFit.cover)
                      : const MediaPlaceholder(),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.spaceSm),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Legenda da foto',
              style: AppType.styles['text-body-strong'],
            ),
          ),
          const SizedBox(height: AppSpace.space2Xs),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpace.spaceMd),
            decoration: BoxDecoration(
              color: AppColors.colorSurfaceField,
              border: Border.all(color: AppColors.colorBorderField),
              borderRadius: BorderRadius.circular(AppRadius.radiusControl),
            ),
            child: Text(
              photo['caption']?.toString() ?? '',
              style: AppType.styles['text-body'],
            ),
          ),
          if (widget.photos.length > 1)
            Row(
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
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
