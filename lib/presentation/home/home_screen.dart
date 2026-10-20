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

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  int _selected = 0;
  bool _updateRequired = false;
  late final AnimationController _tabTransitionController;
  final _findKey = GlobalKey<FindScreenState>();
  final _profileKey = GlobalKey<ProfileScreenState>();

  static const _tabs = [
    (label: 'Encontrar', icon: PhosphorIconsRegular.magnifyingGlass),
    (label: 'Cartas', icon: PhosphorIconsRegular.link),
    (label: 'Conexões', icon: PhosphorIconsRegular.heart),
    (label: 'Meu perfil', icon: PhosphorIconsRegular.user),
    (label: 'Conversas', icon: PhosphorIconsRegular.bookOpen),
    (label: 'Interesses', icon: PhosphorIconsRegular.gear),
    (label: 'Mais', icon: PhosphorIconsRegular.bell),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 1,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabTransitionController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _selected) return;
    setState(() => _selected = index);
    if (MediaQuery.disableAnimationsOf(context)) {
      _tabTransitionController.value = 1;
    } else {
      _tabTransitionController.forward(from: 0);
    }
    if (index == 0) _findKey.currentState?.reload();
    if (index == 3) _profileKey.currentState?.reload();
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
      if (_selected == 3) await _profileKey.currentState?.reload();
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
    final tabAnimationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: FadeTransition(
              key: const ValueKey('main-content-transition'),
              opacity: CurvedAnimation(
                parent: _tabTransitionController,
                curve: Curves.easeOutCubic,
              ),
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0.018, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: _tabTransitionController,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: IndexedStack(
                  index: _selected,
                  children: [
                    FindScreen(
                      key: _findKey,
                      repository: widget.repository,
                      onUpdateRequired: _requireUpdate,
                      onLoggedOut: widget.onLoggedOut,
                      onGoConnections: () => _selectTab(2),
                      onGoOutsideScope: () => _selectTab(6),
                    ),
                    _outOfScope('Cartas'),
                    _outOfScope('Conexões'),
                    ProfileScreen(
                      key: _profileKey,
                      repository: widget.repository,
                      onLoggedOut: widget.onLoggedOut,
                      onUpdateRequired: _requireUpdate,
                      onGoFind: () => _selectTab(0),
                    ),
                    _outOfScope('Conversas'),
                    _outOfScope('Interesses'),
                    _outOfScope('Mais'),
                  ],
                ),
              ),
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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cellWidth = constraints.maxWidth / _tabs.length;
                    final barHeight = 76 * textScale;
                    final notchWidth = cellWidth < 56 ? cellWidth : 56.0;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedPositionedDirectional(
                          key: const ValueKey('bottom-tab-notch-motion'),
                          start:
                              cellWidth * _selected +
                              (cellWidth - notchWidth) / 2,
                          top: 0,
                          width: notchWidth,
                          height: barHeight,
                          duration: tabAnimationDuration,
                          curve: Curves.easeOutCubic,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.colorSurfaceRaised,
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(notchWidth / 2),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(_tabs.length, (index) {
                            final selected = _selected == index;
                            return Expanded(
                              child: Semantics(
                                label: _tabs[index].label,
                                button: true,
                                selected: selected,
                                child: InkWell(
                                  onTap: () => _selectTab(index),
                                  child: SizedBox.expand(
                                    child: Center(
                                      child: Container(
                                        width: 30,
                                        height: 30,
                                        decoration: const BoxDecoration(
                                          color: AppColors.colorSurfaceDefault,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: PhosphorIcon(
                                            _tabs[index].icon,
                                            size: AppSize.sizeIconSm,
                                            color:
                                                AppColors.colorContentDefault,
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
                        AnimatedPositionedDirectional(
                          key: const ValueKey('bottom-tab-selection-motion'),
                          start: cellWidth * _selected + (cellWidth - 40) / 2,
                          top: (barHeight - 40) / 2,
                          width: 40,
                          height: 40,
                          duration: tabAnimationDuration,
                          curve: Curves.easeOutCubic,
                          child: IgnorePointer(
                            child: Container(
                              key: const ValueKey('bottom-tab-selection'),
                              decoration: BoxDecoration(
                                color: AppColors.colorSurfaceRaised,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.colorBrandDefault,
                                  width: AppBorder.borderEmphasis,
                                ),
                              ),
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: tabAnimationDuration,
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  child: PhosphorIcon(
                                    _tabs[_selected].icon,
                                    key: ValueKey(_selected),
                                    size: AppSize.sizeIconMd,
                                    color: AppColors.colorBrandDefault,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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
