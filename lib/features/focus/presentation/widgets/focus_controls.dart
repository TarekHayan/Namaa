import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_surface_icon_button.dart';

import '../../domain/focus_timer.dart';
import '../focus_strings.dart';

const Key kFocusStartPauseKey = Key('focus_start_pause');
const Key kFocusMinusMinuteKey = Key('focus_minus_minute');
const Key kFocusPlusMinuteKey = Key('focus_plus_minute');
const Key kFocusResetKey = Key('focus_reset');
const Key kFocusSkipKey = Key('focus_skip');
const Key kFocusChimeToggleKey = Key('focus_chime_toggle');

/// Primary timer controls (`-1`, start/pause/resume/retry, `+1`) and the
/// secondary action row (`reset`, `skip`, and chime toggle).
class FocusControls extends StatelessWidget {
  const FocusControls({
    super.key,
    required this.status,
    required this.saveFailed,
    required this.isDueZero,
    required this.canNudgeDown,
    required this.canNudgeUp,
    required this.canReset,
    required this.canSkip,
    required this.chimeMuted,
    required this.narrow,
    required this.strings,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onRetry,
    required this.onNudge,
    required this.onReset,
    required this.onSkip,
    required this.onToggleChime,
  });

  final FocusTimerStatus status;
  final bool saveFailed;
  final bool isDueZero;
  final bool canNudgeDown;
  final bool canNudgeUp;
  final bool canReset;
  final bool canSkip;
  final bool chimeMuted;
  final bool narrow;
  final FocusStrings strings;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onRetry;
  final ValueChanged<int> onNudge;
  final VoidCallback onReset;
  final VoidCallback onSkip;
  final VoidCallback onToggleChime;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final soundOn = !chimeMuted;

    final (String label, IconData icon, VoidCallback? action) = saveFailed
        ? (strings.retry, AppIcons.sync, onRetry)
        : isDueZero
        ? (strings.pause, AppIcons.pause, null)
        : switch (status) {
            FocusTimerStatus.idle => (strings.start, AppIcons.play, onStart),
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
        semanticLabel: label,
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

    final minusButton = _NudgeButton(
      buttonKey: kFocusMinusMinuteKey,
      digitLabel: '−1',
      caption: strings.minuteShort,
      semanticLabel: strings.minusMinute,
      enabled: canNudgeDown,
      onTap: canNudgeDown ? () => onNudge(-1) : null,
    );

    final plusButton = _NudgeButton(
      buttonKey: kFocusPlusMinuteKey,
      digitLabel: '+1',
      caption: strings.minuteShort,
      semanticLabel: strings.plusMinute,
      enabled: canNudgeUp,
      onTap: canNudgeUp ? () => onNudge(1) : null,
    );

    final resetColor = canReset ? colors.textPrimary : colors.textMuted;
    final skipColor = canSkip ? colors.textPrimary : colors.textMuted;
    final secondaryFontSize = AppTypography.fontSizeOf(AppTextRole.label);
    final secondaryTuning = AppButtonTuning(
      minHeight: AppSizes.touchTarget,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.focusSecondaryButtonPaddingH,
      ),
      fontSize: secondaryFontSize,
      fontWeight: FontWeight.w600,
    );
    final soundTuning = AppButtonTuning(
      minHeight: AppSizes.touchTarget,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      fontSize: secondaryFontSize,
      fontWeight: FontWeight.w600,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (narrow) ...[
          primaryButton,
          const SizedBox(height: AppSpacing.s3),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.s4,
            runSpacing: AppSpacing.s3,
            children: [minusButton, plusButton],
          ),
        ] else
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.s4,
            runSpacing: AppSpacing.s3,
            children: [minusButton, primaryButton, plusButton],
          ),
        const SizedBox(height: AppSpacing.s4),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSizes.touchTarget),
              child: AppButton(
                key: kFocusResetKey,
                label: strings.reset,
                semanticLabel: strings.reset,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                look: AppButtonLook.refined,
                tuning: secondaryTuning,
                icon: AppIcons.reset,
                color: resetColor,
                iconColor: resetColor,
                onPressed: canReset ? onReset : null,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSizes.touchTarget),
              child: AppButton(
                key: kFocusSkipKey,
                label: strings.skip,
                semanticLabel: strings.skip,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                look: AppButtonLook.refined,
                tuning: secondaryTuning,
                icon: AppIcons.skip,
                color: skipColor,
                iconColor: skipColor,
                onPressed: canSkip ? onSkip : null,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSizes.touchTarget),
              child: AppButton(
                key: kFocusChimeToggleKey,
                label: soundOn ? strings.chimeOn : strings.chimeOff,
                semanticLabel: strings.chimeLabel(muted: chimeMuted),
                selected: soundOn,
                variant: AppButtonVariant.text,
                size: AppButtonSize.small,
                look: AppButtonLook.refined,
                tuning: soundTuning,
                icon: soundOn ? AppIcons.soundOn : AppIcons.soundOff,
                color: colors.textPrimary,
                iconColor: soundOn ? colors.accentText : colors.textSecondary,
                onPressed: onToggleChime,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NudgeButton extends StatelessWidget {
  const _NudgeButton({
    required this.buttonKey,
    required this.digitLabel,
    required this.caption,
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
  });

  final Key buttonKey;
  final String digitLabel;
  final String caption;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fg = enabled ? colors.textPrimary : colors.textMuted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppSurfaceIconButton(
          key: buttonKey,
          circle: true,
          size: AppSizes.focusNudgeButtonSize,
          disabledOpacity: 1,
          borderColor: enabled ? colors.borderStrong : colors.border,
          label: semanticLabel,
          onTap: onTap,
          face: Padding(
            padding: const EdgeInsets.all(AppSpacing.s1),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  digitLabel,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTypography.role(AppTextRole.bodyStrong, fg),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s1),
        ExcludeSemantics(
          child: Text(
            caption,
            style: AppTypography.role(AppTextRole.caption, fg),
          ),
        ),
      ],
    );
  }
}
