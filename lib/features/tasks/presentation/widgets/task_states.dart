import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_world_motif.dart';

/// An empty list: a badge, a title, an optional body and an optional action.
/// With [motif] it is the full first-use state with the world's pattern
/// behind it; without, the quieter state of an empty filter.
class TaskEmptyView extends StatelessWidget {
  const TaskEmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.motif = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final bool motif;

  @override
  Widget build(BuildContext context) {
    final action = actionLabel == null || onAction == null
        ? null
        : AppButton(
            key: actionKey,
            label: actionLabel!,
            onPressed: onAction,
            look: AppButtonLook.refined,
            variant: motif
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
          );
    return AppCard(
      radius: AppRadii.xl,
      child: ClipRRect(
        borderRadius: AppRadii.xlAll,
        child: Stack(
          children: [
            if (motif) const Positioned.fill(child: AppWorldMotif()),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: motif ? AppSpacing.s8 : AppSpacing.s4,
              ),
              child: SizedBox(
                width: double.infinity,
                child: AppEmptyState(
                  icon: icon,
                  title: title,
                  body: body,
                  action: action,
                  badgeSize: motif
                      ? AppEmptyState.defaultBadgeSize
                      : AppSizes.worldTileLg + AppSpacing.s2,
                  iconSize: motif
                      ? AppEmptyState.defaultIconSize
                      : AppSizes.iconLg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «أنجزت كل مهام اليوم»: the warm card above today's completed tasks.
class TaskAllDoneCard extends StatelessWidget {
  const TaskAllDoneCard({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      tone: AppCardTone.accent,
      radius: AppRadii.xl,
      child: ClipRRect(
        borderRadius: AppRadii.xlAll,
        child: Stack(
          children: [
            const Positioned.fill(child: AppWorldMotif()),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.worldTileLg + AppSpacing.s1,
                    height: AppSizes.worldTileLg + AppSpacing.s1,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: AppRadii.lgAll,
                    ),
                    child: Icon(
                      AppIcons.sparkle,
                      size: AppSizes.iconLg,
                      color: colors.onAccentStrong,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.role(
                            AppTextRole.heading,
                            colors.textPrimary,
                          ),
                        ),
                        Text(
                          body,
                          style: AppTypography.role(
                            AppTextRole.label,
                            colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton rows in the shape of the list while it loads.
class TaskListSkeleton extends StatelessWidget {
  const TaskListSkeleton({super.key, required this.label});

  /// What assistive technology hears while the list loads.
  final String label;

  static const List<(double, double)> _lines = [
    (0.70, 0.50),
    (0.55, 0.35),
    (0.80, 0.60),
    (0.62, 0.40),
    (0.75, 0.30),
    (0.50, 0.45),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceTertiary,
          borderRadius: AppRadii.smAll,
        ),
      ),
    );
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: AppCard(
          child: Column(
            children: [
              for (var i = 0; i < _lines.length; i++)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  decoration: BoxDecoration(
                    border: i == _lines.length - 1
                        ? null
                        : Border(bottom: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: AppSizes.markCircle,
                        height: AppSizes.markCircle,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.surfaceTertiary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s4),
                      Expanded(
                        child: Column(
                          children: [
                            bar(_lines[i].$1, AppSizes.skeletonLine),
                            const SizedBox(height: AppSpacing.s2),
                            bar(_lines[i].$2, AppSizes.skeletonLine),
                            const SizedBox(height: AppSpacing.s2),
                            bar(0.45, AppSizes.skeletonTag),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
