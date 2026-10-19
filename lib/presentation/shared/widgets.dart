import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../core/design/app_tokens.g.dart';

class InlineNotice extends StatelessWidget {
  const InlineNotice({required this.message, this.error = false, super.key});
  final String message;
  final bool error;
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
          error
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
            style: TextStyle(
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
  const AppFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(AppSpace.spaceXs),
    padding: const EdgeInsets.all(AppSpace.spaceXs),
    decoration: BoxDecoration(
      color: AppColors.colorSurfaceDefault,
      borderRadius: BorderRadius.circular(AppRadius.radiusCard),
    ),
    child: child,
  );
}

class AppContentSurface extends StatelessWidget {
  const AppContentSurface({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(
      bottom: Radius.circular(AppRadius.radiusCard),
    ),
    child: ColoredBox(color: AppColors.colorSurfaceRaised, child: child),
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
    super.key,
  });
  final String title;
  final String description;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.spaceLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PhosphorIcon(
                PhosphorIconsRegular.sparkle,
                size: AppSize.sizeIconLg,
                color: AppColors.colorBrandDefault,
              ),
              const SizedBox(height: AppSpace.spaceMd),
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
              if (action != null) ...[
                const SizedBox(height: AppSpace.spaceLg),
                FilledButton(onPressed: onAction, child: Text(action!)),
              ],
            ],
          ),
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
      child: Text(label, style: AppType.styles['text-title-sm']),
    ),
  );
}

class PillTabs extends StatelessWidget {
  const PillTabs({
    required this.labels,
    required this.icons,
    required this.index,
    required this.onChanged,
    super.key,
  });
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  labels.length,
                  (i) => Semantics(
                    label: labels[i],
                    button: true,
                    selected: index == i,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onChanged(i),
                      child: SizedBox(
                        width: 56,
                        height: 60,
                        child: Center(
                          child: AnimatedContainer(
                            duration: animationDuration,
                            width: index == i ? 48 : 40,
                            height: index == i ? 48 : 40,
                            decoration: BoxDecoration(
                              color: AppColors.colorSurfaceRaised,
                              shape: BoxShape.circle,
                              border: index == i
                                  ? Border.all(
                                      color: AppColors.colorBrandDefault,
                                      width: AppBorder.borderEmphasis,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: PhosphorIcon(
                                icons[i],
                                size: AppSize.sizeIconSm,
                                color: index == i
                                    ? AppColors.colorBrandDefault
                                    : AppColors.colorContentDefault,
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
        Container(
          width: double.infinity,
          color: AppColors.colorSurfaceRaised,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.spaceSm,
            vertical: AppSpace.space2Xs,
          ),
          child: Text(
            labels[index],
            style: AppType.styles['text-caption-strong']?.copyWith(
              color: AppColors.colorBrandDefault,
            ),
          ),
        ),
      ],
    );
  }
}

class TabContentTransition extends StatelessWidget {
  const TabContentTransition({
    required this.index,
    required this.child,
    super.key,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      reverseDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.025, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey<int>(index), child: child),
    );
  }
}
