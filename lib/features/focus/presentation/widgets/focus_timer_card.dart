import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';

import '../../domain/focus_mode.dart';
import '../../domain/focus_timer.dart';
import '../focus_state.dart';
import '../focus_strings.dart';
import '../focus_task_meta.dart';
import 'focus_controls.dart';
import 'focus_countdown_text.dart';
import 'focus_end_moment.dart';
import 'focus_fullscreen_entry_button.dart';
import 'focus_mode_selector.dart';

export 'focus_controls.dart'
    show
        kFocusChimeToggleKey,
        kFocusMinusMinuteKey,
        kFocusPlusMinuteKey,
        kFocusResetKey,
        kFocusSkipKey,
        kFocusStartPauseKey;
export 'focus_fullscreen_entry_button.dart' show kFocusFullscreenEntryKey;
export 'focus_mode_selector.dart'
    show
        kFocusModeFocusKey,
        kFocusModeLongBreakKey,
        kFocusModeSelectorKey,
        kFocusModeShortBreakKey;

const Key kFocusCountdownKey = Key('focus_countdown');
const Key kFocusTaskProgressKey = Key('focus_task_progress');

/// Ring diameter and stroke width for a window and card inner width.
({double diameter, double strokeWidth}) focusRingGeometry(
  double windowWidth,
  double cardInnerWidth,
) {
  final ringMax = windowWidth >= AppLayout.desktopBreakpoint
      ? AppSizes.focusRingDesktopMax
      : windowWidth >= AppLayout.railBreakpoint
      ? AppSizes.focusRingTabletMax
      : AppSizes.focusRingPhoneMax;
  final diameter = math
      .max(
        AppSizes.focusRingMin,
        math.min(ringMax, cardInnerWidth - AppSizes.focusRingInset),
      )
      .toDouble();
  final strokeWidth = diameter >= AppSizes.focusRingPhoneMax
      ? AppSizes.focusRingStroke
      : AppSizes.focusRingStrokeCompact;
  return (diameter: diameter, strokeWidth: strokeWidth);
}

/// Whether the primary action button spans the full card width.
bool focusUsesFullWidthPrimary(BuildContext context, double windowWidth) =>
    windowWidth < AppLayout.focusCompactWidth ||
    (MediaQuery.textScalerOf(context).scale(1) >= 2 &&
        windowWidth < AppLayout.focusScaledCompactWidth);

/// The Focus page timer card: mode selector, countdown ring, mode name,
/// paused pill, nudge/primary/reset/skip controls, and sound toggle.
class FocusTimerCard extends StatelessWidget {
  const FocusTimerCard({
    super.key,
    required this.state,
    required this.strings,
    required this.nowUtc,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onRetry,
    required this.onSelectMode,
    required this.onNudge,
    required this.onReset,
    required this.onSkip,
    required this.onToggleChime,
    required this.onEnterFullscreen,
    this.fullscreenFocusNode,
    this.endMoment = 0,
    this.endPoints,
  });

  final FocusState state;
  final FocusStrings strings;
  final DateTime Function() nowUtc;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final ValueChanged<FocusMode> onSelectMode;
  final ValueChanged<int> onNudge;
  final VoidCallback onReset;
  final VoidCallback onSkip;
  final VoidCallback onToggleChime;

  /// Opens the full-screen timer; the entry button never changes the timer.
  final VoidCallback onEnterFullscreen;

  /// Lets the page return the focus to the entry button on exit.
  final FocusNode? fullscreenFocusNode;

  /// Counts the sessions that ended while the page was open; each new value
  /// plays the end-of-session moment over the ring once. Zero shows none.
  final int endMoment;

  /// The points text of that moment, or null when the session earned none.
  final String? endPoints;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final windowWidth = MediaQuery.sizeOf(context).width;
    final narrow = focusUsesFullWidthPrimary(context, windowWidth);
    final timer = state.timer;
    final paused = timer.status == FocusTimerStatus.paused;
    final modeName = strings.modeName(timer.mode);
    final modeIcon = timer.mode == FocusMode.focus
        ? AppIcons.focusTimer
        : AppIcons.breakTimer;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ring = focusRingGeometry(windowWidth, constraints.maxWidth);
          final baseDigitSize = math
              .min(
                (ring.diameter * AppSizes.focusTimeFontScale).round(),
                AppSizes.focusTimeMaxFontSize.toInt(),
              )
              .toDouble();

          Widget buildWithRemaining(BuildContext context, Duration remaining) {
            final effectiveNow = timer.status == FocusTimerStatus.running
                ? timer.plannedEndUtc!.subtract(remaining)
                : nowUtc();
            final progress = timer.progressAt(effectiveNow);
            final dueZero =
                timer.status == FocusTimerStatus.running &&
                remaining <= Duration.zero;
            final isLong = AppCountdownFormat.format(remaining).length > 5;
            final digitFontSize = isLong
                ? (baseDigitSize * AppSizes.focusTimeLongScale).roundToDouble()
                : baseDigitSize;
            final digitColor = paused
                ? colors.textSecondary
                : colors.textPrimary;
            final digitStyle = TextStyle(
              fontFamily: kProjectFontFamily,
              fontSize: digitFontSize,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: digitColor,
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FocusModeSelector(
                  selectedMode: timer.mode,
                  enabled: state.canSelectMode(effectiveNow),
                  strings: strings,
                  onSelectMode: onSelectMode,
                ),
                const SizedBox(height: AppSpacing.s4),
                // The full-screen button sits at the end corner of the ring's
                // row (left in Arabic, right in English), clear of the mode
                // chips above and of the ring itself.
                SizedBox(
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Center(
                        child: SizedBox.square(
                          dimension: ring.diameter,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ExcludeSemantics(
                                child: AppProgressRing(
                                  size: ring.diameter,
                                  progress: progress,
                                  strokeWidth: ring.strokeWidth,
                                  strokeCap: StrokeCap.round,
                                  fill: paused ? colors.textSecondary : null,
                                ),
                              ),
                              if (endMoment > 0)
                                FocusEndMoment(
                                  key: ValueKey<int>(endMoment),
                                  diameter: ring.diameter,
                                  strokeWidth: ring.strokeWidth,
                                  points: endPoints,
                                ),
                              Padding(
                                padding: EdgeInsets.all(ring.strokeWidth),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    MediaQuery.withNoTextScaling(
                                      child: FocusCountdownText(
                                        key: kFocusCountdownKey,
                                        remaining: remaining,
                                        style: digitStyle,
                                        semanticsLabel: (minutes) =>
                                            strings.countdownSemantics(
                                              timer.mode,
                                              minutes,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.s1),
                                    ExcludeSemantics(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            modeIcon,
                                            size: AppSizes.iconSm,
                                            color: colors.textSecondary,
                                          ),
                                          const SizedBox(width: AppSpacing.s1),
                                          Flexible(
                                            child: Text(
                                              modeName,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: AppTypography.role(
                                                AppTextRole.labelStrong,
                                                colors.textSecondary,
                                              ),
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
                      ),
                      PositionedDirectional(
                        top: 0,
                        end: 0,
                        child: FocusFullscreenEntryButton(
                          key: kFocusFullscreenEntryKey,
                          label: strings.fullscreenEnter,
                          focusNode: fullscreenFocusNode,
                          onTap: onEnterFullscreen,
                        ),
                      ),
                    ],
                  ),
                ),
                if (paused) ...[
                  const SizedBox(height: AppSpacing.s3),
                  AppPill(
                    label: strings.pausedMark,
                    tone: AppPillTone.warning,
                    icon: AppIcons.pause,
                    minHeight: AppSizes.focusPausedPillMinHeight,
                  ),
                ],
                if (timer.taskLink != null &&
                    timer.mode == FocusMode.focus &&
                    (timer.status == FocusTimerStatus.running ||
                        timer.status == FocusTimerStatus.paused)) ...[
                  const SizedBox(height: AppSpacing.s3),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s1,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          AppIcons.tasks,
                          size: AppSizes.iconSm,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: AppSizes.focusTaskLineGap),
                        Flexible(
                          child: Text(
                            timer.taskLink!.titleSnapshot,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: AppTypography.directionFor(
                              timer.taskLink!.titleSnapshot,
                              Directionality.of(context),
                            ),
                            style: AppTypography.role(
                              AppTextRole.label,
                              colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (formatFocusTaskProgress(
                        state.progressFor(timer.taskLink!.taskId),
                        strings,
                      )
                      case final sessions?) ...[
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      sessions,
                      key: kFocusTaskProgressKey,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.role(
                        AppTextRole.caption,
                        colors.textSecondary,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: AppSpacing.s4),
                FocusControls(
                  status: timer.status,
                  saveFailed: state.saveFailed,
                  isDueZero: dueZero,
                  canNudgeDown: state.canNudgeDown(effectiveNow),
                  canNudgeUp: state.canNudgeUp(effectiveNow),
                  canReset: state.canReset(effectiveNow),
                  canSkip: state.canSkip(effectiveNow),
                  chimeMuted: state.chimeMuted,
                  narrow: narrow,
                  strings: strings,
                  onStart: onStart,
                  onPause: onPause,
                  onResume: onResume,
                  onRetry: onRetry,
                  onNudge: onNudge,
                  onReset: onReset,
                  onSkip: onSkip,
                  onToggleChime: onToggleChime,
                ),
              ],
            );
          }

          if (timer.status == FocusTimerStatus.running) {
            return AppCountdownBuilder.running(
              endsAtUtc: timer.plannedEndUtc!,
              nowUtc: nowUtc,
              builder: buildWithRemaining,
            );
          }
          return AppCountdownBuilder.still(
            remaining: timer.remaining!,
            builder: buildWithRemaining,
          );
        },
      ),
    );
  }
}
