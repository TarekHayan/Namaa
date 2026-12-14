import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

const Key kHabitTodaySectionKey = Key('habit_today_section');

/// «اليوم» in the edit sheet (Direction A): a 52 px check button when the
/// target is 1, or a 168 px progress ring with −1, +1, +5 and reset buttons at
/// 52 px height when the target is greater than 1.
class HabitTodaySection extends StatelessWidget {
  const HabitTodaySection({
    super.key,
    required this.id,
    required this.strings,
    required this.target,
    required this.count,
    required this.done,
    required this.due,
    required this.busy,
    required this.onAdjust,
    required this.onReset,
    required this.onCheckIn,
  });

  final String id;
  final HabitsStrings strings;
  final int target;
  final int count;
  final bool done;
  final bool due;

  /// A change is being saved: the buttons wait.
  final bool busy;
  final ValueChanged<int> onAdjust;
  final VoidCallback onReset;
  final VoidCallback onCheckIn;

  bool get _counter => target > 1;

  /// Whether the section has anything to show.
  bool get visible => _counter ? (due || count > 0) : (due || done);

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      label: strings.today,
      child: Column(
        key: kHabitTodaySectionKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.today,
            style: AppTypography.role(
              AppTextRole.labelStrong,
              colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          if (_counter) _counterBody(context, colors) else _checkBody(colors),
        ],
      ),
    );
  }

  Widget _counterBody(BuildContext context, AppColors colors) {
    final canAdd = due && !done && !busy;
    final canSubtract = count > 0 && !busy;
    final scaledText = MediaQuery.textScalerOf(context).scale(16) >= 24;

    final ring = Semantics(
      label: strings.countOf(count, target),
      child: AppProgressRing(
        size: AppSizes.habitSheetRing,
        strokeWidth: AppSizes.habitSheetRingStroke,
        strokeCap: StrokeCap.round,
        progress: (count / target).clamp(0.0, 1.0),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '$count',
                      key: ValueKey<String>('habit-sheet-count-$id'),
                      style: AppTypography.fixed(
                        AppSizes.habitSheetCountSize,
                        FontWeight.w700,
                        colors.textPrimary,
                        height: 1.1,
                      ),
                    ),
                  ),
                  Text(
                    strings.ofTotal(target),
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      children: [
        ring,
        const SizedBox(height: AppSpacing.s4),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoRows =
                scaledText ||
                constraints.maxWidth < AppLayout.habitCompactWidth;
            final minusOne = _ToolButton(
              buttonKey: ValueKey<String>('habit-decrement-$id'),
              label: '−1',
              semanticLabel: strings.minusOne,
              ltr: true,
              onPressed: canSubtract ? () => onAdjust(-1) : null,
            );
            final plusOne = _ToolButton(
              buttonKey: ValueKey<String>('habit-sheet-increment-$id'),
              label: '+1',
              semanticLabel: strings.plusOne,
              primary: true,
              ltr: true,
              onPressed: canAdd ? () => onAdjust(1) : null,
            );
            final plusFive = _ToolButton(
              buttonKey: ValueKey<String>('habit-plus-five-$id'),
              label: '+5',
              semanticLabel: strings.plusFive,
              ltr: true,
              onPressed: canAdd ? () => onAdjust(5) : null,
            );
            final resetBtn = _ToolButton(
              buttonKey: ValueKey<String>('habit-reset-$id'),
              label: strings.reset,
              semanticLabel: strings.reset,
              onPressed: canSubtract ? onReset : null,
            );

            if (twoRows) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: minusOne),
                      const SizedBox(width: AppSpacing.s2),
                      Expanded(child: plusOne),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  Row(
                    children: [
                      Expanded(child: plusFive),
                      const SizedBox(width: AppSpacing.s2),
                      Expanded(child: resetBtn),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: minusOne),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: plusOne),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: plusFive),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: resetBtn),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _checkBody(AppColors colors) {
    if (done) {
      return AppButton(
        key: ValueKey<String>('habit-sheet-undo-$id'),
        label: strings.doneToday,
        semanticLabel: strings.undoCheckIn,
        icon: AppIcons.check,
        look: AppButtonLook.refined,
        variant: AppButtonVariant.secondary,
        fill: colors.accentSoft,
        color: colors.accentText,
        expanded: true,
        tuning: const AppButtonTuning(radius: AppRadii.lg),
        onPressed: busy ? null : onReset,
      );
    }
    return AppButton(
      key: ValueKey<String>('habit-sheet-complete-$id'),
      label: strings.checkIn,
      icon: AppIcons.check,
      look: AppButtonLook.refined,
      expanded: true,
      tuning: const AppButtonTuning(radius: AppRadii.lg),
      onPressed: busy || !due ? null : onCheckIn,
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.buttonKey,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.primary = false,
    this.ltr = false,
  });

  final Key buttonKey;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool primary;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null;
    final background = primary ? colors.primary : colors.surfaceSecondary;
    final foreground = primary ? colors.onAccentStrong : colors.textPrimary;

    Widget labelWidget = Text(
      label,
      textAlign: TextAlign.center,
      style: AppTypography.fixed(
        AppSizes.habitTodayTextSize,
        FontWeight.w700,
        foreground,
        height: 1.2,
      ),
    );
    if (ltr) {
      labelWidget = Directionality(
        textDirection: TextDirection.ltr,
        child: labelWidget,
      );
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        child: Material(
          color: colors.clear,
          child: InkWell(
            key: buttonKey,
            onTap: onPressed,
            borderRadius: AppRadii.lgAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonMedium,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s2,
                  vertical: AppSpacing.s1,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(
                    color: primary ? colors.primary : colors.borderStrong,
                  ),
                ),
                alignment: Alignment.center,
                child: labelWidget,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
