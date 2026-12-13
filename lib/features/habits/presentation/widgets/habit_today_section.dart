import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

const Key kHabitTodaySectionKey = Key('habit_today_section');

/// «اليوم» in the edit sheet: today's record, changed at once (not by «حفظ»).
///
/// A counter shows «3 / 8», a bar and −1, +1, +5 and «تصفير». A habit with a
/// target of one shows «تم اليوم» with «التراجع عن إنجاز اليوم», or the
/// «إنجاز اليوم» button while it is not done. The section is for a habit that
/// is due today or already has a record: it draws nothing otherwise.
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
      child: Container(
        key: kHabitTodaySectionKey,
        padding: const EdgeInsets.all(AppSpacing.s4),
        decoration: BoxDecoration(
          color: colors.accentSoft,
          borderRadius: AppRadii.lgAll,
        ),
        child: _counter ? _counterBody(colors) : _checkBody(colors),
      ),
    );
  }

  Widget _counterBody(AppColors colors) {
    final canAdd = due && !done && !busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                strings.today,
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Semantics(
              label: strings.countOf(count, target),
              excludeSemantics: true,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '$count / $target',
                  key: ValueKey<String>('habit-sheet-count-$id'),
                  style: AppTypography.role(
                    AppTextRole.heading,
                    colors.accentText,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        AppLinearProgress(progress: count / target, height: AppSpacing.s2),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            Expanded(
              flex: 10,
              child: AppButton(
                key: ValueKey<String>('habit-decrement-$id'),
                label: '−1',
                semanticLabel: strings.minusOne,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
                fill: colors.surface,
                size: AppButtonSize.small,
                expanded: true,
                onPressed: count > 0 && !busy ? () => onAdjust(-1) : null,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              flex: 14,
              child: AppButton(
                key: ValueKey<String>('habit-sheet-increment-$id'),
                label: '+1',
                semanticLabel: strings.plusOne,
                look: AppButtonLook.refined,
                size: AppButtonSize.small,
                expanded: true,
                onPressed: canAdd ? () => onAdjust(1) : null,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              flex: 10,
              child: AppButton(
                key: ValueKey<String>('habit-plus-five-$id'),
                label: '+5',
                semanticLabel: strings.plusFive,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
                fill: colors.surface,
                size: AppButtonSize.small,
                expanded: true,
                onPressed: canAdd ? () => onAdjust(5) : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s2,
          children: [
            Text(
              strings.savedAtOnce,
              style: AppTypography.role(
                AppTextRole.caption,
                colors.textSecondary,
              ),
            ),
            TextButton.icon(
              key: ValueKey<String>('habit-reset-$id'),
              onPressed: count > 0 && !busy ? onReset : null,
              icon: Icon(
                AppIcons.undo,
                size: AppSizes.iconSm,
                color: colors.textSecondary,
              ),
              label: Text(strings.reset),
              style: TextButton.styleFrom(
                foregroundColor: colors.textPrimary,
                minimumSize: const Size(0, AppSizes.touchTarget),
                textStyle: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _checkBody(AppColors colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        strings.today,
        style: AppTypography.role(AppTextRole.labelStrong, colors.textPrimary),
      ),
      const SizedBox(height: AppSpacing.s3),
      if (done) ...[
        Row(
          children: [
            Container(
              width: AppSizes.markCircle,
              height: AppSizes.markCircle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary,
              ),
              child: Icon(
                AppIcons.check,
                size: AppSizes.markIcon,
                color: colors.onAccentStrong,
              ),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Text(
                strings.doneToday,
                style: AppTypography.role(
                  AppTextRole.bodyStrong,
                  colors.accentText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            key: ValueKey<String>('habit-sheet-undo-$id'),
            label: strings.undoCheckIn,
            icon: AppIcons.undo,
            look: AppButtonLook.refined,
            variant: AppButtonVariant.outline,
            color: colors.primary,
            fill: colors.surface,
            size: AppButtonSize.small,
            onPressed: busy ? null : onReset,
          ),
        ),
      ] else
        AppButton(
          key: ValueKey<String>('habit-sheet-complete-$id'),
          label: strings.checkIn,
          icon: AppIcons.check,
          look: AppButtonLook.refined,
          size: AppButtonSize.small,
          expanded: true,
          onPressed: busy ? null : onCheckIn,
        ),
    ],
  );
}
