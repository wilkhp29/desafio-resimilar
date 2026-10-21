import 'dart:math' as math;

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

  /// Espaço entre o fim do conteúdo e o topo da faixa rosa (conforme o design).
  static const _navTopGap = 29.0;

  /// Altura da faixa rosa, sem contar a safe area inferior.
  static const _pinkBaseHeight = 64.0;

  /// Distância do topo da faixa rosa até o centro dos ícones.
  static const _iconCenterFromPinkTop = 26.0;

  /// Quanto o centro do semicírculo do recorte fica abaixo do centro do ícone
  /// (medido no design: 31,5px abaixo do topo da faixa, ícone em 26px).
  static const _notchCircleBelowIcon = 5.5;

  /// Espessura do anel do ícone selecionado (1px no design).
  static const _selectionRingWidth = 1.0;

  /// Margem esquerda da fileira de ícones.
  static const _slotPadding = 8.75;

  /// Largura do espaço de cada ícone não selecionado (círculo de 32px + folga).
  static const _slotWidth = 38.5;

  /// Largura do espaço da aba selecionada (inclui o respiro do recorte).
  static const _selectedSlotWidth = 66.5;

  /// Centro horizontal do ícone [index] quando a aba [selected] está ativa.
  /// Com a aba 0 selecionada isso dá 42, 94.5, 133, 171.5, 210, 248.5 e 287,
  /// as posições do design. O espaço extra acompanha a aba selecionada.
  static double _centerOf(int index, int selected) {
    var x = _slotPadding;
    for (var i = 0; i < index; i++) {
      x += i == selected ? _selectedSlotWidth : _slotWidth;
    }
    return x + (index == selected ? _selectedSlotWidth : _slotWidth) / 2;
  }

  static const _tabs = [
    (label: 'Encontrar', icon: PhosphorIconsRegular.magnifyingGlass),
    (label: 'Cartas', icon: PhosphorIconsRegular.paperclip),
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

    // Tudo é posicionado a partir do topo da faixa rosa, como no design.
    final pinkTop = _navTopGap;
    final iconCenter = pinkTop + _iconCenterFromPinkTop * textScale;
    final barHeight = pinkTop + _pinkBaseHeight * textScale;
    final notchCircleCenterY = iconCenter + _notchCircleBelowIcon;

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
      // A faixa rosa e o recorte em "U" atrás do ícone selecionado são um único
      // desenho; o centro do recorte é animado junto com o anel de seleção.
      bottomNavigationBar: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: _centerOf(_selected, _selected)),
        duration: tabAnimationDuration,
        curve: Curves.easeOutCubic,
        builder: (context, notchCenter, child) => CustomPaint(
          key: const ValueKey('main-bottom-navigation'),
          painter: _HomeNavigationBackgroundPainter(
            pinkTop: pinkTop,
            notchCenter: notchCenter,
            notchCircleCenterY: notchCircleCenterY,
            contentMaxWidth: 640,
          ),
          child: child,
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            key: const ValueKey('main-bottom-navigation-content'),
            height: barHeight,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final selectedCenter = _centerOf(_selected, _selected);
                    return SizedBox(
                      width: constraints.maxWidth,
                      height: barHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Marcador invisível da posição do recorte (o recorte
                          // em si é desenhado pelo painter da faixa rosa).
                          AnimatedPositionedDirectional(
                            key: const ValueKey('bottom-tab-notch-motion'),
                            start: selectedCenter - 29,
                            top: pinkTop,
                            width: 58,
                            height: notchCircleCenterY + 29 - pinkTop,
                            duration: tabAnimationDuration,
                            curve: Curves.easeOutCubic,
                            child: const IgnorePointer(
                              child: SizedBox.shrink(),
                            ),
                          ),
                          for (var index = 0; index < _tabs.length; index++)
                            AnimatedPositionedDirectional(
                              start: _centerOf(index, _selected) - 24,
                              top: iconCenter - 24,
                              width: 48,
                              height: 48,
                              duration: tabAnimationDuration,
                              curve: Curves.easeOutCubic,
                              child: Semantics(
                                label: _tabs[index].label,
                                button: true,
                                selected: _selected == index,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => _selectTab(index),
                                  child: Center(
                                    child: Container(
                                      key: ValueKey(
                                        'bottom-tab-icon-background-$index',
                                      ),
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: index == 3
                                            ? AppColors.colorSurfaceMedia
                                            : AppColors.colorSurfaceDefault,
                                        shape: BoxShape.circle,
                                        // O ícone de perfil tem um contorno
                                        // fino e claro no design.
                                        border: index == 3
                                            ? Border.all(
                                                color: AppColors
                                                    .colorSurfaceDefault,
                                              )
                                            : null,
                                      ),
                                      child: Center(
                                        child: PhosphorIcon(
                                          _tabs[index].icon,
                                          size: AppSize.sizeIconSm,
                                          color: index == 3
                                              ? AppColors.colorContentInverse
                                              : AppColors.colorContentDefault,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          AnimatedPositionedDirectional(
                            key: const ValueKey('bottom-tab-selection-motion'),
                            start: selectedCenter - 20,
                            top: iconCenter - 20,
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
                                    width: _selectionRingWidth,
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
                      ),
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

class _HomeNavigationBackgroundPainter extends CustomPainter {
  const _HomeNavigationBackgroundPainter({
    required this.pinkTop,
    required this.notchCenter,
    required this.notchCircleCenterY,
    required this.contentMaxWidth,
  });

  /// Posição Y (dentro da área pintada) onde a faixa rosa começa.
  final double pinkTop;

  /// Centro X do recorte, relativo à coluna de conteúdo (mesma referência de
  /// `_centerOf`).
  final double notchCenter;

  /// Centro Y do semicírculo que forma o fundo do recorte.
  final double notchCircleCenterY;

  /// Largura máxima da coluna de conteúdo, que fica centralizada na tela.
  final double contentMaxWidth;

  /// Raio do fundo do recorte (recorte com 58px de largura).
  static const _notchRadius = 29.0;

  /// Raio dos cantos arredondados da faixa rosa junto às paredes do recorte.
  static const _shoulderRadius = 20.0;

  /// Raio da curva no canto superior direito da faixa rosa.
  static const _topRightRadius = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final contentLeft =
        (size.width - math.min(size.width, contentMaxWidth)) / 2;
    final centerX = contentLeft + notchCenter;
    final notchLeft = centerX - _notchRadius;
    final notchRight = centerX + _notchRadius;
    // Quando a aba está perto da borda, o ombro rosa é mais estreito que o raio.
    final leftRadius = math.min(_shoulderRadius, math.max(notchLeft, 0.0));
    final rightRadius = math.min(
      _shoulderRadius,
      math.max(size.width - notchRight, 0.0),
    );

    final path = Path()
      ..moveTo(0, pinkTop)
      // Ombro esquerdo e parede esquerda do recorte.
      ..lineTo(notchLeft - leftRadius, pinkTop)
      ..arcToPoint(
        Offset(notchLeft, pinkTop + leftRadius),
        radius: Radius.circular(leftRadius),
      )
      ..lineTo(notchLeft, notchCircleCenterY)
      // Fundo arredondado do recorte (semicírculo).
      ..arcToPoint(
        Offset(notchRight, notchCircleCenterY),
        radius: const Radius.circular(_notchRadius),
        clockwise: false,
      )
      // Parede direita do recorte e ombro direito.
      ..lineTo(notchRight, pinkTop + rightRadius)
      ..arcToPoint(
        Offset(notchRight + rightRadius, pinkTop),
        radius: Radius.circular(rightRadius),
      )
      // Canto superior direito da faixa rosa.
      ..lineTo(size.width - _topRightRadius, pinkTop)
      ..arcToPoint(
        Offset(size.width, pinkTop - _topRightRadius),
        radius: const Radius.circular(_topRightRadius),
        clockwise: false,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.colorBrandDefault);
  }

  @override
  bool shouldRepaint(_HomeNavigationBackgroundPainter oldDelegate) =>
      oldDelegate.pinkTop != pinkTop ||
      oldDelegate.notchCenter != notchCenter ||
      oldDelegate.notchCircleCenterY != notchCircleCenterY ||
      oldDelegate.contentMaxWidth != contentMaxWidth;
}
