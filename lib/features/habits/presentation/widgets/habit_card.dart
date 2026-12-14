import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_ring_mark.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_streak_badge.dart';

/// A habit card in the Habits list (Direction A).
///
/// Due habits have a 56 px progress ring, status line in words, streak badge,
/// and a full-width 52 px action button. Habits not due today render as a
/// flatter, quieter card with a leading dash and no button.
class HabitCard extends StatefulWidget {
  const HabitCard({
    super.key,
    required this.entry,
    required this.strings,
    required this.focusNode,
    required this.onOpen,
    required this.onPrimaryAction,
    this.onUndoOne,
    this.selected = false,
    this.motion,
    this.ringAnchorKey,
    this.titleAnchorKey,
  });

  final HabitToday entry;
  final HabitsStrings strings;
  final FocusNode focusNode;
  final VoidCallback onOpen;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onUndoOne;
  final bool selected;
  final HabitMotionEvent? motion;
  final Key? ringAnchorKey;
  final Key? titleAnchorKey;

  String get id => entry.habit.id;

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) =>
      widget.entry.isDue ? _dueCard(context) : _notDueCard(context);

  Widget _dueCard(BuildContext context) {
    final colors = AppColors.of(context);
    final entry = widget.entry;
    final habit = entry.habit;
    final done = entry.isCompleted;
    final target = habit.dailyTarget;
    final count = entry.day?.count ?? 0;

    final background = widget.selected
        ? colors.habitSelectedSurface
        : done
        ? colors.habitDoneSurface
        : colors.surface;
    final borderColor = widget.selected
        ? colors.primary
        : done
        ? colors.habitDoneBorder
        : colors.border;

    final statusLine = target > 1
        ? widget.strings.countToday(count, target)
        : done
        ? widget.strings.doneToday
        : widget.strings.notCheckedIn;

    return _shell(
      colors: colors,
      habitId: habit.id,
      background: background,
      borderColor: borderColor,
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KeyedSubtree(
                key: widget.ringAnchorKey,
                child: HabitRingMark(
                  count: count,
                  target: target,
                  done: done,
                  size: AppSizes.habitCardRing,
                  strokeWidth: AppSizes.habitCardRingStroke,
                  checkSize: AppSizes.habitCardRingCheck,
                  countFontSize: AppSizes.habitCardCounterCountSize,
                  targetFontSize: AppSizes.habitCardCounterTargetSize,
                  motion: widget.motion,
                ),
              ),
              const SizedBox(width: AppSizes.habitCardHeaderGap),
              Expanded(
                child: _middle(
                  context: context,
                  colors: colors,
                  name: habit.name,
                  nameColor: done ? colors.textSecondary : colors.textPrimary,
                  nameWeight: FontWeight.w700,
                  statusLine: statusLine,
                  streak: entry.currentStreak,
                  outerGapColor: done
                      ? colors.habitDoneSurface
                      : colors.surface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          _actionButton(
            colors: colors,
            habitId: habit.id,
            target: target,
            done: done,
          ),
        ],
      ),
    );
  }

  Widget _notDueCard(BuildContext context) {
    final colors = AppColors.of(context);
    final entry = widget.entry;
    final habit = entry.habit;
    final daysText = HabitLabels.days(
      habit.currentRevision.weekdays.toSet(),
      habitWeekOrder(DateTime.saturday),
      widget.strings,
    );
    final background = widget.selected
        ? colors.habitSelectedSurface
        : colors.clear;
    final borderColor = widget.selected ? colors.primary : colors.border;

    return Opacity(
      opacity: AppSizes.habitNotDueOpacity,
      child: _shell(
        colors: colors,
        habitId: habit.id,
        background: background,
        borderColor: borderColor,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s3,
        ),
        child: Row(
          children: [
            SizedBox.square(
              dimension: AppSizes.habitStepSmall,
              child: Center(
                child: Container(
                  width: AppSizes.habitOffDashWidth,
                  height: AppSizes.habitOffDashHeight,
                  decoration: BoxDecoration(
                    color: colors.borderStrong,
                    borderRadius: AppRadii.fullAll,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSizes.habitCardHeaderGap),
            Expanded(
              child: _middle(
                context: context,
                colors: colors,
                name: habit.name,
                nameColor: colors.textSecondary,
                nameWeight: FontWeight.w600,
                statusLine: widget.strings.notDueLine(daysText),
                streak: entry.currentStreak,
                outerGapColor: colors.background,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shell({
    required AppColors colors,
    required String habitId,
    required Color background,
    required Color borderColor,
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) {
    final reduced = AppMotion.reduced(context);
    return HabitPressScale(
      scale: AppMotion.habitCardPressScale,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onOpen();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : AppMotion.matrixHover,
          curve: AppMotion.standard,
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadii.habitCardAll,
            border: Border.all(color: borderColor),
          ),
          // A border, not [AppColors.focusRing]: a shadow would fill the card
          // through its translucent backgrounds.
          foregroundDecoration: _focused
              ? BoxDecoration(
                  borderRadius: AppRadii.habitCardAll,
                  border: Border.all(
                    color: colors.primary,
                    width: AppSizes.dotRingThin,
                    strokeAlign: BorderSide.strokeAlignOutside,
                  ),
                )
              : null,
          child: Material(
            color: colors.clear,
            child: InkWell(
              key: ValueKey<String>('habit-$habitId'),
              onTap: widget.onOpen,
              borderRadius: AppRadii.habitCardAll,
              canRequestFocus: false,
              hoverColor: colors.habitHoverSurface,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }

  Widget _middle({
    required BuildContext context,
    required AppColors colors,
    required String name,
    required Color nameColor,
    required FontWeight nameWeight,
    required String statusLine,
    required int streak,
    required Color outerGapColor,
  }) {
    final nameDirection = AppTypography.directionFor(
      name,
      Directionality.of(context),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        KeyedSubtree(
          key: widget.titleAnchorKey,
          child: Text(
            name,
            textDirection: nameDirection,
            style: AppTypography.fixed(
              AppSizes.habitCardNameSize,
              nameWeight,
              nameColor,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: AppSizes.habitTextGap),
        Text(
          statusLine,
          style: AppTypography.role(AppTextRole.label, colors.textSecondary),
        ),
        const SizedBox(height: AppSizes.habitCalendarGap),
        HabitStreakBadge(
          streak: streak,
          strings: widget.strings,
          outerGapColor: outerGapColor,
          motion: widget.motion,
        ),
      ],
    );
  }

  Widget _actionButton({
    required AppColors colors,
    required String habitId,
    required int target,
    required bool done,
  }) {
    final isCheck = target <= 1;
    final buttonKey = (isCheck || done)
        ? ValueKey<String>(
            done ? 'habit-undo-$habitId' : 'habit-complete-$habitId',
          )
        : ValueKey<String>('habit-increment-$habitId');
    final VoidCallback? onTap = (done && !isCheck)
        ? widget.onUndoOne
        : widget.onPrimaryAction;

    final label = done
        ? widget.strings.doneButton
        : (isCheck ? widget.strings.checkIn : widget.strings.addOne);
    final semanticLabel = isCheck
        ? (done ? widget.strings.undoCheckIn : widget.strings.checkIn)
        : (done ? widget.strings.undoOne : widget.strings.plusOne);

    final background = done ? colors.accentSoft : colors.primary;
    final foreground = done ? colors.accentText : colors.onAccentStrong;
    final reduced = AppMotion.reduced(context);

    return HabitPressScale(
      scale: AppMotion.habitButtonPressScale,
      enabled: onTap != null,
      child: Semantics(
        button: true,
        enabled: onTap != null,
        label: semanticLabel,
        child: Material(
          color: colors.clear,
          child: InkWell(
            key: buttonKey,
            onTap: onTap,
            borderRadius: AppRadii.lgAll,
            child: AnimatedContainer(
              duration: reduced ? Duration.zero : AppMotion.habitToggleColor,
              curve: AppMotion.standard,
              width: double.infinity,
              constraints: const BoxConstraints(
                minHeight: AppSizes.buttonMedium,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s3,
                vertical: AppSpacing.s2,
              ),
              decoration: BoxDecoration(
                color: background,
                borderRadius: AppRadii.lgAll,
                border: done ? Border.all(color: colors.habitDoneBorder) : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (done) ...[
                    Icon(
                      AppIcons.check,
                      size: AppSizes.iconSm,
                      color: foreground,
                    ),
                    const SizedBox(width: AppSizes.habitCalendarGap),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.role(
                        AppTextRole.bodyStrong,
                        foreground,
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
