import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

/// Top summary header for the Habits tab (Direction A): big today count (or
/// check face when all due habits are done), calm line, «عادة جديدة» pill,
/// and the joined 6 px progress bar underneath.
class HabitTodayCard extends StatelessWidget {
  const HabitTodayCard({
    super.key,
    required this.done,
    required this.total,
    required this.strings,
    required this.onCreate,
    required this.addButtonKey,
    required this.summaryKey,
    required this.progressKey,
    this.syncingVisible = false,
    this.syncingKey,
  });

  final int done;
  final int total;
  final HabitsStrings strings;
  final VoidCallback onCreate;
  final Key addButtonKey;
  final Key summaryKey;
  final Key progressKey;
  final bool syncingVisible;
  final Key? syncingKey;

  bool get _allDone => total > 0 && done >= total;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scaledText = MediaQuery.textScalerOf(context).scale(16) >= 24;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            scaledText || constraints.maxWidth < AppLayout.habitCompactWidth;
        final lead = _lead(colors, compact);
        final status = _status(colors);
        final createButton = _createPill(colors, compact);
        final bar = Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s2),
          child: KeyedSubtree(
            key: progressKey,
            child: AppLinearProgress(
              progress: total == 0 ? 0 : done / total,
              height: AppSizes.habitTodayBarHeight,
              trackColor: colors.track,
              fillColor: _allDone ? colors.streak : colors.primary,
            ),
          ),
        );

        return Padding(
          padding: const EdgeInsets.only(
            left: 2,
            right: 2,
            top: AppSpacing.s1,
            bottom: AppSpacing.s3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (compact) ...[
                Align(alignment: AlignmentDirectional.centerStart, child: lead),
                const SizedBox(height: AppSpacing.s2),
                status,
                const SizedBox(height: AppSpacing.s2),
                createButton,
              ] else
                Row(
                  children: [
                    lead,
                    const SizedBox(width: AppSpacing.s3 + 2),
                    Expanded(child: status),
                    const SizedBox(width: AppSpacing.s3 + 2),
                    createButton,
                  ],
                ),
              bar,
              if (syncingVisible) ...[
                const SizedBox(height: AppSpacing.s2),
                AppSyncingNote(key: syncingKey, text: strings.syncing),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _lead(AppColors colors, bool compact) {
    if (_allDone) {
      return SizedBox.square(
        dimension: AppSizes.habitTodayDoneIcon,
        child: Center(
          child: Icon(
            AppIcons.check,
            size: AppSizes.habitTodayDoneIcon * 0.72,
            color: colors.primary,
          ),
        ),
      );
    }
    final countSize = compact
        ? AppSizes.habitTodayCountCompactSize
        : AppSizes.habitTodayCountSize;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: AppSizes.habitTodayDoneIcon),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '$done',
            style: AppTypography.fixed(
              countSize,
              FontWeight.w700,
              colors.textPrimary,
              height: 1.0,
            ).copyWith(letterSpacing: -1),
          ),
          const SizedBox(width: AppSpacing.s1 + 2),
          Text(
            strings.ofTotal(total),
            style: AppTypography.role(AppTextRole.label, colors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _status(AppColors colors) {
    final headline = total == 0
        ? strings.noneDue
        : (_allDone ? strings.allDone : strings.summary(done, total));
    final color = _allDone ? colors.textPrimary : colors.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          headline,
          key: summaryKey,
          style: AppTypography.fixed(
            AppSizes.habitTodayTextSize,
            FontWeight.w600,
            color,
            height: 1.45,
          ),
        ),
        if (_allDone) ...[
          const SizedBox(height: 2),
          Text(
            strings.countOf(done, total),
            style: AppTypography.role(AppTextRole.caption, colors.textMuted),
          ),
        ],
      ],
    );
  }

  Widget _createPill(AppColors colors, bool compact) {
    final minHeight = compact
        ? AppSizes.touchTarget
        : AppSizes.habitTodayButtonHeight;
    return Semantics(
      button: true,
      label: strings.create,
      child: Material(
        color: colors.clear,
        child: InkWell(
          key: addButtonKey,
          onTap: onCreate,
          borderRadius: AppRadii.fullAll,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: AppSizes.touchTarget,
              minHeight: minHeight,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s3 + 2,
              ),
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: AppRadii.fullAll,
                border: Border.all(color: colors.accentBorderStrong),
              ),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    AppIcons.add,
                    size: AppSizes.iconSm,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: AppSpacing.s1 + 2),
                  Text(
                    strings.create,
                    style: AppTypography.role(
                      AppTextRole.labelStrong,
                      colors.accentText,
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
