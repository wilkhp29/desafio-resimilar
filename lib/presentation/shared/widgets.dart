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
  Widget build(BuildContext context) => Material(
    color: AppColors.colorSurfaceRaised,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(
          labels.length,
          (i) => Semantics(
            label: labels[i],
            button: true,
            selected: index == i,
            child: InkWell(
              onTap: () => onChanged(i),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.spaceMd,
                    vertical: AppSpace.space2Xs,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhosphorIcon(
                            icons[i],
                            size: AppSize.sizeIconSm,
                            color: index == i
                                ? AppColors.colorBrandDefault
                                : AppColors.colorContentMuted,
                          ),
                          const SizedBox(width: AppSpace.space2Xs),
                          Text(
                            labels[i],
                            style: AppType
                                .styles[index == i
                                    ? 'text-caption-strong'
                                    : 'text-caption']
                                ?.copyWith(
                                  color: index == i
                                      ? AppColors.colorBrandDefault
                                      : AppColors.colorContentMuted,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.space2Xs),
                      Container(
                        height: AppBorder.borderEmphasis,
                        width: AppSize.sizeTargetMin / 2,
                        color: index == i
                            ? AppColors.colorBrandDefault
                            : AppColors.colorSurfaceRaised.withValues(alpha: 0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
