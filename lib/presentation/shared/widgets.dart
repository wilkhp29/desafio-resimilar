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
    borderRadius: BorderRadius.circular(AppRadius.radiusCard),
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
    super.key,
  });
  final List<String> labels;
  final List<IconData> icons;
  final List<String>? accessibilityLabels;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = constraints.maxWidth < labels.length * 56.0
                ? labels.length * 56.0
                : constraints.maxWidth;
            final tabWidth = contentWidth / labels.length;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: contentWidth,
                child: SizedBox(
                  height: 84,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        top: 0,
                        height: 48,
                        child: Row(
                          children: List.generate(
                            labels.length,
                            (i) => Expanded(
                              child: Semantics(
                                label: accessibilityLabels?[i] ?? labels[i],
                                button: true,
                                selected: index == i,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => onChanged(i),
                                  child: SizedBox(
                                    height: 48,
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
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        top: 48,
                        height: 36,
                        child: DecoratedBox(
                          key: const ValueKey('top-tab-label-rail'),
                          decoration: const BoxDecoration(
                            color: AppColors.colorSurfaceRaised,
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.colorBorderField,
                                width: AppBorder.borderHairline,
                              ),
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedPositionedDirectional(
                                start: tabWidth * index,
                                top: 0,
                                width: tabWidth,
                                height: 36,
                                duration: animationDuration,
                                curve: Curves.easeOutCubic,
                                child: OverflowBox(
                                  minWidth: 0,
                                  maxWidth: contentWidth,
                                  alignment: Alignment.center,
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
                                      style: AppType
                                          .styles['text-caption-strong']
                                          ?.copyWith(
                                            color: AppColors.colorBrandDefault,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      AnimatedPositionedDirectional(
                        key: const ValueKey('top-tab-selection-motion'),
                        start: tabWidth * index + (tabWidth - 40) / 2,
                        top: 14,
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
                                width: AppBorder.borderEmphasis,
                              ),
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: animationDuration,
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                child: PhosphorIcon(
                                  icons[index],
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
        ),
      ],
    );
  }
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
