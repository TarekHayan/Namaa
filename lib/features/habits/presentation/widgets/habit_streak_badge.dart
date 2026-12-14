import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';

/// Four-tier streak display (0, 1–6, 7–29, 30–99, 100+).
///
/// The green streak color enters only from day 7 onwards, reserving the
/// milestone frame for real consistency. Rolls on user streak updates and
/// pulses once in place at 7, 30, and 100.
class HabitStreakBadge extends StatefulWidget {
  const HabitStreakBadge({
    super.key,
    required this.streak,
    required this.strings,
    this.outerGapColor,
    this.motion,
  });

  final int streak;
  final HabitsStrings strings;

  /// Surface behind the badge; used to punch the 2 px gap around tier-3 rings
  /// (100+ days). Defaults to `AppColors.of(context).surface`.
  final Color? outerGapColor;

  /// Last user tap motion trigger; initial build and non-tap updates jump quietly.
  final HabitMotionEvent? motion;

  @override
  State<HabitStreakBadge> createState() => _HabitStreakBadgeState();
}

class _HabitStreakBadgeState extends State<HabitStreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _milestone;
  Duration _milestoneDelay = Duration.zero;
  bool _playingMilestone = false;
  int _rollNonce = 0;
  int _rollDir = 1;
  Duration _rollDelay = Duration.zero;
  Duration _rollDuration = AppMotion.habitStreakRoll;

  @override
  void initState() {
    super.initState();
    _milestone = AnimationController(vsync: this);
    _milestone.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _playingMilestone = false);
      }
    });
  }

  @override
  void didUpdateWidget(HabitStreakBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final motion = widget.motion;
    if (oldWidget.streak != widget.streak && motion != null) {
      final forward = widget.streak > oldWidget.streak && motion.forward;
      _rollNonce = motion.nonce;
      _rollDir = forward ? 1 : -1;
      _rollDelay = forward
          ? motion.chainBaseDelay + AppMotion.habitStreakDelay
          : Duration.zero;
      _rollDuration = forward
          ? AppMotion.habitStreakRoll
          : AppMotion.habitUndoStreak;

      if (!AppMotion.reduced(context) &&
          forward &&
          motion.reachedMilestone &&
          HabitSoundService.milestones.contains(widget.streak)) {
        _milestoneDelay = _rollDelay;
        _playingMilestone = true;
        _milestone
          ..duration = _milestoneDelay + AppMotion.habitMilestone
          ..forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _milestone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final streak = widget.streak;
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
        ? widget.strings.streakStartsToday
        : widget.strings.streak(streak);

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
                  color: widget.outerGapColor ?? colors.surface,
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

    final badge = Container(
      constraints: const BoxConstraints(
        minHeight: AppSizes.habitStreakMinHeight,
      ),
      padding: hasPill
          ? const EdgeInsets.symmetric(
              horizontal: AppSpacing.s2 + 2,
              vertical: AppSizes.habitTextGap,
            )
          : const EdgeInsets.symmetric(vertical: AppSizes.habitTextGap),
      decoration: decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.link, size: AppSizes.habitStreakIcon, color: iconColor),
          const SizedBox(width: AppSpacing.s1 + 1),
          Flexible(
            child: HabitRollText(
              text: label,
              eventNonce: _rollNonce,
              direction: _rollDir,
              delay: _rollDelay,
              duration: _rollDuration,
              distance: AppMotion.habitStreakRollDistance,
              builder: (context, text) => Text(
                text,
                style: AppTypography.role(
                  hasPill ? AppTextRole.captionStrong : AppTextRole.caption,
                  foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (!_playingMilestone) return badge;

    return AnimatedBuilder(
      animation: _milestone,
      child: badge,
      builder: (context, child) {
        final totalUs =
            (_milestone.duration ?? AppMotion.habitMilestone).inMicroseconds;
        final elapsedUs = (_milestone.value * totalUs).round();
        final activeUs = elapsedUs - _milestoneDelay.inMicroseconds;
        if (activeUs <= 0) return child!;
        final p = (activeUs / AppMotion.habitMilestone.inMicroseconds).clamp(
          0.0,
          1.0,
        );
        // Scale 1 -> 1.14 (by 35%) -> 1 on standard curve.
        final scaleT = p < 0.35
            ? AppMotion.standard.transform(p / 0.35)
            : 1 - AppMotion.standard.transform((p - 0.35) / 0.65);
        final scale = 1 + (AppMotion.habitMilestoneScale - 1) * scaleT;

        // Ring 0.9 -> 1.5, alpha 0 -> 0.6 (by 8%) -> 0.
        final ringEase = AppMotion.standard.transform(p);
        final ringScale =
            AppMotion.habitMilestoneRingFrom +
            (AppMotion.habitMilestoneRingTo -
                    AppMotion.habitMilestoneRingFrom) *
                ringEase;
        final ringAlpha = p < 0.08
            ? AppMotion.habitMilestoneRingAlpha * (p / 0.08)
            : AppMotion.habitMilestoneRingAlpha * (1 - (p - 0.08) / 0.92);

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: Transform.scale(
                  scale: ringScale,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.fullAll,
                      border: Border.all(
                        color: colors.streak.withValues(
                          alpha: ringAlpha.clamp(0.0, 1.0),
                        ),
                        width: AppSizes.outline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Transform.scale(scale: scale, child: child),
          ],
        );
      },
    );
  }
}
