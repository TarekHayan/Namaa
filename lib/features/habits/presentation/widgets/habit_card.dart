import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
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
    this.selected = false,
  });

  final HabitToday entry;
  final HabitsStrings strings;
  final FocusNode focusNode;
  final VoidCallback onOpen;
  final VoidCallback onPrimaryAction;
  final bool selected;

  String get id => entry.habit.id;

  @override
  State<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends State<HabitCard> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return entry.isDue ? _dueCard(context) : _notDueCard(context);
  }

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
        : _hovered
        ? colors.habitHoverSurface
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
              _ring(colors, done: done, count: count, target: target),
              const SizedBox(width: AppSpacing.s3 + 2),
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
        : _hovered
        ? colors.habitHoverSurface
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
            const SizedBox(width: AppSpacing.s3 + 2),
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
    return FocusableActionDetector(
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
      onShowHoverHighlight: (hovered) => setState(() => _hovered = hovered),
      child: AnimatedContainer(
        duration: Duration.zero,
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadii.habitCardAll,
          border: Border.all(color: borderColor),
          boxShadow: _focused ? colors.focusRing : null,
        ),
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
    );
  }

  Widget _ring(
    AppColors colors, {
    required bool done,
    required int count,
    required int target,
  }) {
    final progress = done
        ? 1.0
        : target > 1
        ? (count / target).clamp(0.0, 1.0)
        : 0.0;

    final Widget inner;
    if (done) {
      inner = Container(
        margin: const EdgeInsets.all(AppSizes.habitCardRingFillInset),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary,
        ),
        alignment: Alignment.center,
        child: Icon(
          AppIcons.check,
          size: AppSizes.habitCardRingCheck,
          color: colors.onAccentStrong,
        ),
      );
    } else if (target <= 1) {
      inner = Center(
        child: Icon(
          AppIcons.check,
          size: AppSizes.habitCardRingCheck,
          color: colors.textMuted.withValues(alpha: 0.5),
        ),
      );
    } else {
      inner = Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$count',
                    style: AppTypography.fixed(
                      AppSizes.habitCardCounterCountSize,
                      FontWeight.w700,
                      colors.textPrimary,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    '$target',
                    style: AppTypography.fixed(
                      AppSizes.habitCardCounterTargetSize,
                      FontWeight.w500,
                      colors.textMuted,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: AppProgressRing(
        progress: progress,
        strokeWidth: AppSizes.habitCardRingStroke,
        strokeCap: StrokeCap.round,
        size: AppSizes.habitCardRing,
        child: inner,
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
        Text(
          name,
          textDirection: nameDirection,
          style: AppTypography.fixed(
            AppSizes.habitCardNameSize,
            nameWeight,
            nameColor,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          statusLine,
          style: AppTypography.role(AppTextRole.label, colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.s1 + 2),
        HabitStreakBadge(
          streak: streak,
          strings: widget.strings,
          outerGapColor: outerGapColor,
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
    final buttonKey = isCheck
        ? ValueKey<String>(
            done ? 'habit-undo-$habitId' : 'habit-complete-$habitId',
          )
        : ValueKey<String>('habit-increment-$habitId');
    final enabled = isCheck || !done;
    final VoidCallback? onTap = enabled ? widget.onPrimaryAction : null;

    final label = done
        ? widget.strings.doneButton
        : (isCheck ? widget.strings.checkIn : widget.strings.addOne);
    final semanticLabel = isCheck
        ? (done ? widget.strings.undoCheckIn : widget.strings.checkIn)
        : widget.strings.plusOne;

    final background = done ? colors.accentSoft : colors.primary;
    final foreground = done ? colors.accentText : colors.onAccentStrong;

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Material(
        color: colors.clear,
        child: InkWell(
          key: buttonKey,
          onTap: onTap,
          borderRadius: AppRadii.lgAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonMedium),
            child: Container(
              width: double.infinity,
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
                    const SizedBox(width: AppSpacing.s1 + 2),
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
