import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';

class InlineNotice extends StatelessWidget {
  const InlineNotice({
    required this.message,
    this.error = false,
    this.warning = false,
    this.strong = false,
    super.key,
  });
  final String message;
  final bool error;
  final bool warning;
  final bool strong;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.spaceMd),
    decoration: BoxDecoration(
      color: error
          ? AppColors.colorErrorSubtle
          : AppColors.colorAttentionSubtle,
      borderRadius: BorderRadius.circular(AppRadius.radiusControl),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PhosphorIcon(
          error || warning
              ? PhosphorIconsRegular.warningCircle
              : PhosphorIconsRegular.info,
          size: AppSize.sizeIconMd,
          color: error
              ? AppColors.colorErrorDefault
              : AppColors.colorContentAttention,
        ),
        const SizedBox(width: AppSpace.spaceSm),
        Expanded(
          child: Text(
            message,
            style:
                (strong
                        ? AppType.styles['text-body-strong']
                        : AppType.styles['text-body'])
                    ?.copyWith(
                      color: error
                          ? AppColors.colorContentError
                          : AppColors.colorContentAttention,
                    ),
          ),
        ),
      ],
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.padding = AppSpace.spaceMd,
    super.key,
  });
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class AppFrame extends StatelessWidget {
  const AppFrame({required this.child, this.margin, super.key});

  final Widget child;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin ?? const EdgeInsets.all(AppSpace.spaceMd),
    padding: const EdgeInsets.all(AppSpace.spaceXs),
    decoration: BoxDecoration(
      color: AppColors.colorSurfaceDefault,
      borderRadius: BorderRadius.circular(AppRadius.radiusSheet),
    ),
    child: child,
  );
}

class AppContentSurface extends StatelessWidget {
  const AppContentSurface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.vertical(
      bottom: Radius.circular(AppRadius.radiusCard),
    ),
    child: ColoredBox(color: AppColors.colorSurfaceRaised, child: child),
  );
}

class MediaPlaceholder extends StatelessWidget {
  const MediaPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: AppColors.colorSurfaceMedia,
    child: Center(
      child: PhosphorIcon(
        PhosphorIconsRegular.image,
        size: AppSize.sizeIconLg,
        color: AppColors.colorContentInverse,
      ),
    ),
  );
}

class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({
    required this.aspectRatio,
    this.bottomPadding = AppSpace.spaceMd,
    super.key,
  });
  final double aspectRatio;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottomPadding),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.radiusCard),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: const MediaPlaceholder(),
      ),
    ),
  );
}

class BusyView extends StatelessWidget {
  const BusyView({this.label = 'Carregando…', super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: AppSpace.spaceMd),
        Text(label, style: AppType.styles['text-body-sm']),
      ],
    ),
  );
}

class NetworkBanner extends StatelessWidget {
  const NetworkBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: AppColors.colorSurfaceInverse,
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpace.spaceMd,
      vertical: AppSpace.space2Xs,
    ),
    child: Row(
      children: [
        const PhosphorIcon(
          PhosphorIconsRegular.wifiSlash,
          color: AppColors.colorContentInverse,
          size: AppSize.sizeIconSm,
        ),
        const SizedBox(width: AppSpace.spaceXs),
        Text(
          'Sem conexão com o servidor',
          style: AppType.styles['text-caption']?.copyWith(
            color: AppColors.colorContentInverse,
          ),
        ),
      ],
    ),
  );
}

class StateContent extends StatelessWidget {
  const StateContent({
    required this.title,
    required this.description,
    this.action,
    this.onAction,
    this.illustration,
    this.details,
    super.key,
  });
  final String title;
  final String description;
  final String? action;
  final VoidCallback? onAction;
  final Widget? illustration;
  final Widget? details;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.spaceLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (illustration != null) ...[
              illustration!,
              const SizedBox(height: AppSpace.spaceMd),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppType.styles['text-title-lg'],
            ),
            const SizedBox(height: AppSpace.spaceSm),
            Text(
              description,
              textAlign: TextAlign.center,
              style: AppType.styles['text-body']?.copyWith(
                color: AppColors.colorContentMuted,
              ),
            ),
            if (details != null) ...[
              const SizedBox(height: AppSpace.spaceLg),
              details!,
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpace.spaceLg),
              FilledButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.spaceSm),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Text(label, style: AppType.styles['text-label']),
    ),
  );
}

class PillTabs extends StatelessWidget {
  const PillTabs({
    required this.labels,
    required this.icons,
    required this.index,
    required this.onChanged,
    this.accessibilityLabels,
    this.visualTabIndices,
    super.key,
  }) : assert(
         visualTabIndices == null || visualTabIndices.length == labels.length,
       );
  final List<String> labels;
  final List<IconData> icons;
  final List<String>? accessibilityLabels;
  final List<int>? visualTabIndices;
  final int index;
  final ValueChanged<int> onChanged;

  /// Altura total do componente (fileira de ícones + trilho do rótulo).
  static const _height = 84.0;

  /// Topo do trilho branco.
  static const _railTop = 48.0;

  /// Centro dos ícones: 21px acima do topo do trilho (medido no design).
  static const _iconCenterY = _railTop - 21.0;

  /// Raio da bolha atrás do ícone selecionado (anel de 40px + 4px de respiro).
  static const _humpRadius = 24.0;

  /// Raio do encaixe côncavo entre a bolha e o trilho.
  static const _filletRadius = 14.0;

  /// Raio dos cantos superiores do trilho.
  static const _railCornerRadius = 13.0;

  /// Distância mínima entre os centros de duas abas.
  static const _minPitch = 40.0;

  @override
  Widget build(BuildContext context) {
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final visibleIndices =
        visualTabIndices ?? List.generate(labels.length, (i) => i);
    final count = icons.length;
    final selectedVisualIndex = visibleIndices[index];
    return LayoutBuilder(
      builder: (context, constraints) {
        final minWidth = 2 * _humpRadius + (count - 1) * _minPitch;
        final contentWidth = constraints.maxWidth < minWidth
            ? minWidth
            : constraints.maxWidth;

        // Os ícones ficam igualmente espaçados entre os dois extremos; o
        // primeiro e o último ficam encostados nas bordas quando selecionados.
        double centerOf(int i) => count <= 1
            ? contentWidth / 2
            : _humpRadius + i * (contentWidth - 2 * _humpRadius) / (count - 1);

        final pitch = count <= 1
            ? contentWidth
            : (contentWidth - 2 * _humpRadius) / (count - 1);

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentWidth,
            height: _height,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: centerOf(selectedVisualIndex)),
              duration: animationDuration,
              curve: Curves.easeOutCubic,
              builder: (context, selectedCenter, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  // Trilho branco + bolha do item selecionado (forma única).
                  Positioned.fill(
                    child: CustomPaint(
                      key: const ValueKey('top-tab-selection-shape'),
                      painter: _PillTabsRailPainter(
                        center: selectedCenter,
                        railTop: _railTop,
                        iconCenterY: _iconCenterY,
                        humpRadius: _humpRadius,
                        filletRadius: _filletRadius,
                        cornerRadius: _railCornerRadius,
                        color: AppColors.colorSurfaceRaised,
                      ),
                    ),
                  ),
                  // Ícones não selecionados.
                  for (var i = 0; i < count; i++)
                    PositionedDirectional(
                      key: ValueKey('top-tab-icon-$i'),
                      start: centerOf(i) - pitch / 2,
                      top: _iconCenterY - 24,
                      width: pitch,
                      height: 48,
                      child: visibleIndices.contains(i)
                          ? Builder(
                              builder: (context) {
                                final logicalIndex = visibleIndices.indexOf(i);
                                return Semantics(
                                  label:
                                      accessibilityLabels?[logicalIndex] ??
                                      labels[logicalIndex],
                                  button: true,
                                  selected: index == logicalIndex,
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: () => onChanged(logicalIndex),
                                    child: Center(
                                      child: ExcludeSemantics(
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: const BoxDecoration(
                                            color: AppColors.colorSurfaceRaised,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: PhosphorIcon(
                                              icons[i],
                                              size: AppSize.sizeIconSm,
                                              color:
                                                  AppColors.colorContentDefault,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )
                          : IgnorePointer(
                              child: ExcludeSemantics(
                                child: Center(
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: const BoxDecoration(
                                      color: AppColors.colorSurfaceRaised,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: PhosphorIcon(
                                        icons[i],
                                        size: AppSize.sizeIconSm,
                                        color: AppColors.colorContentDefault,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  // Rótulo da aba ativa, centralizado no ícone selecionado e
                  // mantido dentro do trilho nas pontas.
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: _railTop,
                    height: 28,
                    child: IgnorePointer(
                      child: CustomSingleChildLayout(
                        delegate: _CenteredLabelDelegate(
                          center: selectedCenter,
                        ),
                        child: AnimatedSwitcher(
                          duration: animationDuration,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: Text(
                            labels[index],
                            key: ValueKey(index),
                            maxLines: 1,
                            softWrap: false,
                            textAlign: TextAlign.center,
                            style: AppType.styles['text-caption-strong']
                                ?.copyWith(color: AppColors.colorBrandDefault),
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    key: const ValueKey('top-tab-label-rail'),
                    start: 0,
                    end: 0,
                    top: _railTop,
                    height: _height - _railTop,
                    child: const IgnorePointer(child: SizedBox.expand()),
                  ),
                  // Anel do item selecionado (1px, como no design).
                  AnimatedPositionedDirectional(
                    key: const ValueKey('top-tab-selection-motion'),
                    start: centerOf(selectedVisualIndex) - 20,
                    top: _iconCenterY - 20,
                    width: 40,
                    height: 40,
                    duration: animationDuration,
                    curve: Curves.easeOutCubic,
                    child: IgnorePointer(
                      child: Container(
                        key: const ValueKey('top-tab-selection'),
                        decoration: BoxDecoration(
                          color: AppColors.colorSurfaceRaised,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.colorBrandDefault,
                            width: 1,
                          ),
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: animationDuration,
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: PhosphorIcon(
                              icons[selectedVisualIndex],
                              key: ValueKey(index),
                              size: AppSize.sizeIconSm,
                              color: AppColors.colorBrandDefault,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Posiciona o rótulo centralizado em [center], sem deixar sair do trilho.
class _CenteredLabelDelegate extends SingleChildLayoutDelegate {
  const _CenteredLabelDelegate({required this.center});

  final double center;

  static const _edgeInset = 4.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = math.max(
      _edgeInset,
      size.width - childSize.width - _edgeInset,
    );
    final x = (center - childSize.width / 2).clamp(_edgeInset, maxX);
    return Offset(x.toDouble(), (size.height - childSize.height) / 2);
  }

  @override
  bool shouldRelayout(_CenteredLabelDelegate oldDelegate) =>
      oldDelegate.center != center;
}

/// Desenha o trilho branco com a bolha que sobe atrás do ícone selecionado.
///
/// Quando a bolha encosta numa das bordas (primeira/última aba) ela fica rente
/// à lateral, sem encaixe nem canto arredondado daquele lado.
class _PillTabsRailPainter extends CustomPainter {
  const _PillTabsRailPainter({
    required this.center,
    required this.railTop,
    required this.iconCenterY,
    required this.humpRadius,
    required this.filletRadius,
    required this.cornerRadius,
    required this.color,
  });

  final double center;
  final double railTop;
  final double iconCenterY;
  final double humpRadius;
  final double filletRadius;
  final double cornerRadius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final left = math.max(center - humpRadius, 0.0);
    final right = math.min(center + humpRadius, width);

    final flushLeft = left <= 0.5;
    final flushRight = width - right <= 0.5;
    final leftFillet = flushLeft ? 0.0 : math.min(filletRadius, left);
    final rightFillet = flushRight
        ? 0.0
        : math.min(filletRadius, width - right);
    final leftCorner = flushLeft
        ? 0.0
        : math.max(0.0, math.min(cornerRadius, left - leftFillet));
    final rightCorner = flushRight
        ? 0.0
        : math.max(0.0, math.min(cornerRadius, width - right - rightFillet));

    final path = Path()..moveTo(0, height);

    // Lado esquerdo: canto do trilho, encaixe côncavo e subida até a bolha.
    if (flushLeft) {
      path.lineTo(left, iconCenterY);
    } else {
      path.lineTo(0, railTop + leftCorner);
      if (leftCorner > 0) {
        path.arcToPoint(
          Offset(leftCorner, railTop),
          radius: Radius.circular(leftCorner),
        );
      }
      path
        ..lineTo(left - leftFillet, railTop)
        ..arcToPoint(
          Offset(left, railTop - leftFillet),
          radius: Radius.circular(leftFillet),
          clockwise: false,
        )
        ..lineTo(left, iconCenterY);
    }

    // Topo arredondado da bolha.
    path.arcToPoint(
      Offset(right, iconCenterY),
      radius: Radius.circular(humpRadius),
    );

    // Lado direito: descida, encaixe côncavo e canto do trilho.
    if (flushRight) {
      path.lineTo(right, height);
    } else {
      path
        ..lineTo(right, railTop - rightFillet)
        ..arcToPoint(
          Offset(right + rightFillet, railTop),
          radius: Radius.circular(rightFillet),
          clockwise: false,
        )
        ..lineTo(width - rightCorner, railTop);
      if (rightCorner > 0) {
        path.arcToPoint(
          Offset(width, railTop + rightCorner),
          radius: Radius.circular(rightCorner),
        );
      }
      path.lineTo(width, height);
    }

    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PillTabsRailPainter oldDelegate) =>
      oldDelegate.center != center ||
      oldDelegate.railTop != railTop ||
      oldDelegate.iconCenterY != iconCenterY ||
      oldDelegate.humpRadius != humpRadius ||
      oldDelegate.filletRadius != filletRadius ||
      oldDelegate.cornerRadius != cornerRadius ||
      oldDelegate.color != color;
}

class TabContentTransition extends StatelessWidget {
  const TabContentTransition({
    required this.index,
    required this.children,
    super.key,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var childIndex = 0; childIndex < children.length; childIndex++)
          Positioned.fill(
            key: ValueKey<int>(childIndex),
            child: AnimatedOpacity(
              opacity: childIndex == index ? 1 : 0,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 240),
              curve: Curves.easeInOutCubic,
              child: TickerMode(
                enabled: childIndex == index,
                child: IgnorePointer(
                  ignoring: childIndex != index,
                  child: ExcludeSemantics(
                    excluding: childIndex != index,
                    child: KeyedSubtree(
                      key: ValueKey<int>(childIndex),
                      child: children[childIndex],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
