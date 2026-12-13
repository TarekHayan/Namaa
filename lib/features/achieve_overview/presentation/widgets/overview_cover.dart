import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

import '../overview_strings.dart';

const Key kOverviewCoverKey = Key('overview_cover');
const Key kOverviewChipKey = Key('overview_chip');
const Key kOverviewFirstTaskKey = Key('overview_first_task');

/// The overview's cover: the Achieve scene with the greeting, the date and
/// how far today's tasks are. The flag climbs one step for each task done.
/// On the first visit it shows the welcome and «أضف مهمتك الأولى» instead of
/// the progress.
class OverviewCover extends StatelessWidget {
  const OverviewCover({
    super.key,
    required this.strings,
    required this.today,
    required this.evening,
    required this.scheduled,
    required this.completed,
    required this.firstVisit,
    required this.onAddFirstTask,
  });

  final OverviewStrings strings;
  final DateTime today;

  /// After noon the greeting and the sky are the evening's.
  final bool evening;
  final int scheduled;
  final int completed;
  final bool firstVisit;
  final VoidCallback onAddFirstTask;

  /// The steps the scene shows: three to nine, whatever today holds.
  static int sceneTotal(int scheduled) => math.max(3, math.min(9, scheduled));

  /// How many of the scene's steps are climbed.
  static int sceneDone(int scheduled, int completed) {
    if (scheduled == 0) return 0;
    final total = sceneTotal(scheduled);
    return completed >= scheduled ? total : completed * total ~/ scheduled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final layout = AppLayout.navigationFor(width);
    final wide = layout != AppNavigationLayout.bottomBar;
    final height = switch (layout) {
      AppNavigationLayout.sideBar => AppLayout.overviewCoverWide,
      AppNavigationLayout.rail => AppLayout.overviewCoverMiddle,
      AppNavigationLayout.bottomBar =>
        firstVisit
            ? AppLayout.overviewCoverFirst
            : AppLayout.overviewCoverPhone,
    };
    final allDone = !firstVisit && scheduled > 0 && completed >= scheduled;
    final title = firstVisit
        ? strings.newTitle
        : evening
        ? strings.greetingEvening
        : strings.greetingMorning;
    final subtitle = firstVisit ? strings.newBody : strings.dateLine(today);
    final chip = allDone
        ? strings.allDone
        : strings.tasksChip(completed, scheduled);
    final total = sceneTotal(scheduled);
    final padding = wide ? AppSpacing.s8 - AppSpacing.s1 : AppSpacing.s5;
    return Semantics(
      container: true,
      label: strings.coverLabel,
      child: ClipRRect(
        key: kOverviewCoverKey,
        borderRadius: AppRadii.xlAll,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.xlAll,
            border: Border.all(color: colors.border),
          ),
          // The cover is at least [height] tall and grows with large text.
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                children: [
                  Positioned.fill(
                    child: AppWorldScene(
                      moment: AppSceneMoment.cover,
                      done: firstVisit ? 0 : sceneDone(scheduled, completed),
                      total: firstVisit ? 7 : total,
                      evening: evening,
                      motion: allDone
                          ? AppSceneMotion.celebration
                          : AppSceneMotion.entrance,
                      announcement: strings.allDone,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.all(padding),
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          // Large text takes more of the cover so it can
                          // still read in a few lines.
                          maxWidth:
                              constraints.maxWidth *
                              math.min(
                                1.0,
                                (wide
                                        ? AppLayout.overviewCoverTextWide
                                        : AppLayout.overviewCoverTextPhone) *
                                    math.max(
                                      1.0,
                                      MediaQuery.textScalerOf(context).scale(1),
                                    ),
                              ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: AppTypography.role(
                                  AppTextRole.title,
                                  colors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s1),
                            Text(
                              subtitle,
                              style: AppTypography.role(
                                AppTextRole.label,
                                colors.textSecondary,
                              ),
                            ),
                            if (firstVisit) ...[
                              const SizedBox(height: AppSpacing.s3),
                              AppButton(
                                key: kOverviewFirstTaskKey,
                                look: AppButtonLook.refined,
                                size: AppButtonSize.small,
                                icon: AppIcons.add,
                                label: strings.firstTask,
                                onPressed: onAddFirstTask,
                              ),
                            ] else if (scheduled > 0) ...[
                              const SizedBox(height: AppSpacing.s3),
                              _Chip(text: chip, done: allDone),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «3 من 7 مهام اليوم» on a round surface, with a check disc once all is done.
class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: kOverviewChipKey,
        constraints: const BoxConstraints(minHeight: AppSizes.chip),
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.s2,
          end: AppSpacing.s3,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.fullAll,
          boxShadow: colors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSizes.chipDot,
              height: AppSizes.chipDot,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                AppIcons.check,
                size: AppSizes.iconSm - AppSpacing.s1 / 2,
                color: colors.onAccentStrong,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Flexible(
              child: Text(
                text,
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
