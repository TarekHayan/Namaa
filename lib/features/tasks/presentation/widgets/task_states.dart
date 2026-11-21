import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_world_atmosphere.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

const Key kTasksSyncingKey = Key('tasks_syncing');

/// «أنجزت كل مهام اليوم»: the warm card above today's completed tasks. It
/// shows the Achieve «done» scene; with [celebrate] (the last open task was
/// just completed) the scene plays its small celebration once. Reduced motion
/// shows the settled scene and announces the title instead.
class TaskAllDoneCard extends StatelessWidget {
  const TaskAllDoneCard({
    super.key,
    required this.title,
    required this.body,
    this.celebrate = false,
  });

  final String title;
  final String body;
  final bool celebrate;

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
            const Positioned.fill(
              child: AppWorldAtmosphere(fade: double.maxFinite),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s4),
              child: Semantics(
                container: true,
                liveRegion: true,
                label: '$title. $body',
                excludeSemantics: true,
                child: Column(
                  children: [
                    SizedBox(
                      width: AppSizes.emptySceneWidth,
                      height: AppSizes.emptySceneHeight,
                      child: AppWorldScene(
                        moment: AppSceneMoment.done,
                        motion: celebrate
                            ? AppSceneMotion.celebration
                            : AppSceneMotion.none,
                        announcement: title,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.role(
                        AppTextRole.heading,
                        colors.textPrimary,
                      ),
                    ),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: AppTypography.role(
                        AppTextRole.label,
                        colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton tiles in the shape of the matrix overview (a 2x2 grid) while it
/// loads.
class TaskMatrixSkeleton extends StatelessWidget {
  const TaskMatrixSkeleton({super.key, required this.label});

  /// What assistive technology hears while the matrix loads.
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget block(double? width, double height, {BorderRadius? radius}) =>
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: colors.surfaceTertiary,
            borderRadius: radius ?? AppRadii.smAll,
          ),
        );
    Widget tile() => Expanded(
      child: AppCard(
        elevated: true,
        constraints: const BoxConstraints(minHeight: AppSizes.matrixTile),
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: AppSizes.dotLg,
                  height: AppSizes.dotLg,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.surfaceTertiary,
                  ),
                ),
                block(AppSizes.markCircle, AppSizes.markCircle),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            FractionallySizedBox(
              widthFactor: 0.6,
              child: block(null, AppSizes.skeletonLine),
            ),
            const SizedBox(height: AppSpacing.s2),
            FractionallySizedBox(
              widthFactor: 0.8,
              child: block(null, AppSizes.skeletonLine),
            ),
            const SizedBox(height: AppSpacing.s2),
            FractionallySizedBox(
              widthFactor: 0.9,
              child: block(null, AppSizes.skeletonLine),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tile(),
                const SizedBox(width: AppSpacing.s3),
                tile(),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tile(),
                const SizedBox(width: AppSpacing.s3),
                tile(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
