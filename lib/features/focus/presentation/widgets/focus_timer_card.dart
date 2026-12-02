import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';

import '../../domain/focus_mode.dart';
import '../../domain/focus_timer.dart';
import '../focus_state.dart';
import '../focus_strings.dart';

const Key kFocusCountdownKey = Key('focus_countdown');
const Key kFocusStartPauseKey = Key('focus_start_pause');
const Key kFocusChimeToggleKey = Key('focus_chime_toggle');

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

/// The Focus page timer card: countdown ring, mode name, paused pill, primary
/// start/pause/resume/retry action, and sound toggle.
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
    required this.onToggleChime,
  });

  final FocusState state;
  final FocusStrings strings;
  final DateTime Function() nowUtc;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final VoidCallback onToggleChime;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final windowWidth = MediaQuery.sizeOf(context).width;
    final narrow = focusUsesFullWidthPrimary(context, windowWidth);
    final timer = state.timer;
    final paused = timer.status == FocusTimerStatus.paused;
    final soundOn = !state.chimeMuted;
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

            final (
              String label,
              IconData icon,
              VoidCallback? action,
            ) = state.saveFailed
                ? (strings.retry, AppIcons.sync, onRetry)
                : dueZero
                ? (strings.pause, AppIcons.pause, null)
                : switch (timer.status) {
                    FocusTimerStatus.idle => (
                      strings.start,
                      AppIcons.play,
                      onStart,
                    ),
                    FocusTimerStatus.running => (
                      strings.pause,
                      AppIcons.pause,
                      onPause,
                    ),
                    FocusTimerStatus.paused => (
                      strings.resume,
                      AppIcons.play,
                      onResume,
                    ),
                  };

            final primaryButton = ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSizes.focusPrimaryButtonMinWidth,
              ),
              child: AppButton(
                key: kFocusStartPauseKey,
                label: label,
                icon: icon,
                onPressed: action,
                expanded: narrow,
                look: AppButtonLook.refined,
                tuning: const AppButtonTuning(
                  minHeight: AppSizes.focusPrimaryButtonHeight,
                  radius: AppRadii.lg,
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.s6,
                    vertical: AppSpacing.s1,
                  ),
                ),
              ),
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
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
                      Padding(
                        padding: EdgeInsets.all(ring.strokeWidth),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            MediaQuery.withNoTextScaling(
                              child: AppCountdownText.still(
                                key: kFocusCountdownKey,
                                remaining: remaining,
                                style: digitStyle,
                                semanticsLabel: (minutes) => strings
                                    .countdownSemantics(timer.mode, minutes),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s1),
                            ExcludeSemantics(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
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
                if (paused) ...[
                  const SizedBox(height: AppSpacing.s3),
                  AppPill(
                    label: strings.pausedMark,
                    tone: AppPillTone.warning,
                    icon: AppIcons.pause,
                    minHeight: AppSizes.focusPausedPillMinHeight,
                  ),
                ],
                const SizedBox(height: AppSpacing.s4),
                primaryButton,
                const SizedBox(height: AppSpacing.s4),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.touchTarget,
                  ),
                  child: AppButton(
                    key: kFocusChimeToggleKey,
                    label: soundOn ? strings.chimeOn : strings.chimeOff,
                    semanticLabel: strings.chimeLabel(muted: state.chimeMuted),
                    selected: soundOn,
                    variant: AppButtonVariant.text,
                    size: AppButtonSize.small,
                    look: AppButtonLook.refined,
                    icon: soundOn ? AppIcons.soundOn : AppIcons.soundOff,
                    color: colors.textPrimary,
                    iconColor: soundOn
                        ? colors.accentText
                        : colors.textSecondary,
                    onPressed: onToggleChime,
                  ),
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
