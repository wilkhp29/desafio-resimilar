import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';
import '../../core/network/api_client.dart';
import '../../data/repositories/resimilar_repository.dart';
import '../find/find_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/update_screen.dart';
import '../shared/widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.repository,
    required this.onLoggedOut,
    super.key,
  });
  final ResimilarRepository repository;
  final VoidCallback onLoggedOut;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selected = 0;
  bool _updateRequired = false;
  final _findKey = GlobalKey<FindScreenState>();
  final _profileKey = GlobalKey<ProfileScreenState>();

  static const _tabs = [
    (label: 'Encontrar', icon: PhosphorIconsRegular.compass),
    (label: 'Cartas', icon: PhosphorIconsRegular.envelopeSimple),
    (label: 'Conexões', icon: PhosphorIconsRegular.heart),
    (label: 'Conversas', icon: PhosphorIconsRegular.chatCircleDots),
    (label: 'Meu perfil', icon: PhosphorIconsRegular.userCircle),
    (label: 'Interesses', icon: PhosphorIconsRegular.sparkle),
    (label: 'Mais', icon: PhosphorIconsRegular.list),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume();
  }

  Future<void> _onResume() async {
    try {
      final config = await widget.repository.config();
      if (_less(
        ApiClient.appVersion,
        config['min_app_version']?.toString() ?? '1.0.0',
      )) {
        if (mounted) setState(() => _updateRequired = true);
        return;
      }
      if (_updateRequired && mounted) setState(() => _updateRequired = false);
      if (_selected == 0) await _findKey.currentState?.reload();
      if (_selected == 4) await _profileKey.currentState?.reload();
    } on ApiFailure catch (failure) {
      if (failure.updateRequired && mounted) {
        setState(() => _updateRequired = true);
      }
    }
  }

  bool _less(String a, String b) {
    final left = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final right = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final x = i < left.length ? left[i] : 0,
          y = i < right.length ? right[i] : 0;
      if (x != y) return x < y;
    }
    return false;
  }

  void _requireUpdate() => setState(() => _updateRequired = true);

  @override
  Widget build(BuildContext context) {
    if (_updateRequired) return const UpdateScreen();
    final textScale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: IndexedStack(
              index: _selected,
              children: [
                FindScreen(
                  key: _findKey,
                  repository: widget.repository,
                  onUpdateRequired: _requireUpdate,
                  onLoggedOut: widget.onLoggedOut,
                  onGoConnections: () => setState(() => _selected = 2),
                  onGoOutsideScope: () => setState(() => _selected = 6),
                ),
                _outOfScope('Cartas'),
                _outOfScope('Conexões'),
                _outOfScope('Conversas'),
                ProfileScreen(
                  key: _profileKey,
                  repository: widget.repository,
                  onLoggedOut: widget.onLoggedOut,
                  onUpdateRequired: _requireUpdate,
                  onGoFind: () {
                    setState(() => _selected = 0);
                    _findKey.currentState?.reload();
                  },
                ),
                _outOfScope('Interesses'),
                _outOfScope('Mais'),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ColoredBox(
        color: AppColors.colorBrandDefault,
        child: SafeArea(
          top: false,
          child: SizedBox(
            key: const ValueKey('main-bottom-navigation'),
            height: 76 * textScale,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Row(
                  children: List.generate(_tabs.length, (index) {
                    final selected = _selected == index;
                    return Expanded(
                      child: Semantics(
                        label: _tabs[index].label,
                        button: true,
                        selected: selected,
                        child: InkWell(
                          onTap: () {
                            setState(() => _selected = index);
                            if (index == 0) _findKey.currentState?.reload();
                            if (index == 4) _profileKey.currentState?.reload();
                          },
                          child: SizedBox.expand(
                            child: selected
                                ? Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.topCenter,
                                    children: [
                                      Positioned(
                                        top: -AppSpace.spaceXs,
                                        child: Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: AppColors.colorSurfaceRaised,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color:
                                                  AppColors.colorBrandDefault,
                                              width: AppBorder.borderEmphasis,
                                            ),
                                          ),
                                          child: Center(
                                            child: PhosphorIcon(
                                              _tabs[index].icon,
                                              size: AppSize.sizeIconMd,
                                              color:
                                                  AppColors.colorBrandDefault,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        left: 0,
                                        right: 0,
                                        bottom: AppSpace.space2Xs,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _tabs[index].label,
                                            maxLines: 1,
                                            softWrap: false,
                                            textAlign: TextAlign.center,
                                            style: AppType
                                                .styles['text-caption']
                                                ?.copyWith(
                                                  color: AppColors
                                                      .colorContentInverse,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Center(
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                        color: AppColors.colorSurfaceDefault,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: PhosphorIcon(
                                          _tabs[index].icon,
                                          size: AppSize.sizeIconSm,
                                          color: AppColors.colorContentDefault,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _outOfScope(String label) => StateContent(
    title: label,
    description:
        'Esta área não faz parte do desafio. Você pode voltar para Encontrar ou Meu Perfil pela barra inferior.',
  );
}
