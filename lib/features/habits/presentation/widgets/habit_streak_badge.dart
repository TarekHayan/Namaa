import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

/// Four-tier streak display (0, 1–6, 7–29, 30–99, 100+).
///
/// The green streak color enters only from day 7 onwards, reserving the
/// milestone frame for real consistency.
class HabitStreakBadge extends StatelessWidget {
  const HabitStreakBadge({
    super.key,
    required this.streak,
    required this.strings,
    this.outerGapColor,
  });

  final int streak;
  final HabitsStrings strings;

  /// Surface behind the badge; used to punch the 2 px gap around tier-3 rings
  /// (100+ days). Defaults to `AppColors.of(context).surface`.
  final Color? outerGapColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tier = streak >= 100
        ? 3
        : streak >= 30
        ? 2
        : streak >= 7
        ? 1
        : 0;
    final hasPill = tier >= 1;
    final foreground = hasPill ? colors.streak : colors.textSecondary;
    final iconColor = hasPill
        ? colors.streak
        : colors.textSecondary.withValues(alpha: 0.7);
    final label = streak <= 0
        ? strings.streakStartsToday
        : strings.streak(streak);

    BoxDecoration? decoration;
    if (hasPill) {
      decoration = BoxDecoration(
        color: tier >= 2 ? colors.streakSoft : null,
        borderRadius: AppRadii.fullAll,
        border: Border.all(
          color: tier >= 3 ? colors.streak : colors.streakBorder,
        ),
        boxShadow: tier >= 3
            ? [
                BoxShadow(
                  color: outerGapColor ?? colors.surface,
                  spreadRadius: AppSizes.habitStreakRingGap,
                ),
                BoxShadow(
                  color: colors.streakBorder,
                  spreadRadius: AppSizes.habitStreakOuterRingSpread,
                ),
              ]
            : null,
      );
    }

    return Container(
      constraints: const BoxConstraints(
        minHeight: AppSizes.habitStreakMinHeight,
      ),
      padding: hasPill
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.s2 + 2,
              vertical: 2,
            )
          : const EdgeInsets.symmetric(vertical: 2),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.link, size: AppSizes.habitStreakIcon, color: iconColor),
          const SizedBox(width: AppSpacing.s1 + 1),
          Flexible(
            child: Text(
              label,
              style: AppTypography.role(
                hasPill ? AppTextRole.captionStrong : AppTextRole.caption,
                foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
