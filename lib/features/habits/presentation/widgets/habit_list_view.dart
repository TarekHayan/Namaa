import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_card.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_today_card.dart';

const Key kHabitsEmptyKey = Key('habits_empty');
const Key kHabitsEmptyCreateKey = Key('habits_empty_create');
const Key kHabitsProgressKey = Key('habits_progress');
const Key kHabitsSummaryKey = Key('habits_summary');
const Key kHabitsSyncingKey = Key('habits_syncing');
const Key kHabitsDueGroupKey = Key('habits_due_group');
const Key kHabitsNotDueGroupKey = Key('habits_not_due_group');

/// What a card in the list does; the page implements them so toasts and the
/// sheet are the same everywhere.
final class HabitRowActions {
  const HabitRowActions({
    required this.onOpen,
    required this.onToggleCheck,
    required this.onIncrement,
    required this.onDecrement,
  });

  final ValueChanged<HabitToday> onOpen;
  final ValueChanged<HabitToday> onToggleCheck;
  final ValueChanged<HabitToday> onIncrement;
  final ValueChanged<HabitToday> onDecrement;
}

/// The scrolling body of the Habits tab (Direction A): Today's summary card,
/// then «مطلوبة اليوم» and «غير مطلوبة اليوم» as standalone cards (an empty
/// group is hidden), or the first-use empty card when there are no habits.
class HabitListView extends StatelessWidget {
  const HabitListView({
    super.key,
    required this.today,
    required this.strings,
    required this.actions,
    required this.focusNodeFor,
    required this.syncingVisible,
    required this.onCreate,
    required this.padding,
    required this.addButtonKey,
    this.selectedHabitId,
    this.entranceController,
    this.motionFor,
    this.todayMotion,
    this.ringKeyFor,
    this.titleKeyFor,
  });

  final List<HabitToday> today;
  final HabitsStrings strings;
  final HabitRowActions actions;
  final FocusNode Function(String habitId) focusNodeFor;

  /// «جارٍ المزامنة…» is shown: a sync has lasted a while.
  final bool syncingVisible;
  final VoidCallback onCreate;
  final EdgeInsets padding;
  final Key addButtonKey;
  final String? selectedHabitId;
  final HabitEntranceController? entranceController;
  final HabitMotionEvent? Function(String habitId)? motionFor;
  final HabitMotionEvent? todayMotion;
  final GlobalKey Function(String habitId)? ringKeyFor;
  final GlobalKey Function(String habitId)? titleKeyFor;

  @override
  Widget build(BuildContext context) {
    if (today.isEmpty) {
      return ListView(
        padding: padding,
        children: [
          HabitEntranceItem(
            index: 0,
            child: KeyedSubtree(
              key: kHabitsEmptyKey,
              child: AppEmptyCard(
                motif: true,
                icon: AppIcons.habits,
                title: strings.empty,
                body: strings.emptyHint,
                actionLabel: strings.create,
                actionKey: kHabitsEmptyCreateKey,
                onAction: onCreate,
              ),
            ),
          ),
        ],
      );
    }
    final groups = HabitGroups.of(today);
    var entranceIndex = 0;
    return HabitEntranceScope(
      controller: entranceController,
      child: ListView(
        padding: padding,
        children: [
          HabitTodayCard(
            done: groups.doneCount,
            total: groups.due.length,
            strings: strings,
            onCreate: onCreate,
            addButtonKey: addButtonKey,
            summaryKey: kHabitsSummaryKey,
            progressKey: kHabitsProgressKey,
            syncingVisible: syncingVisible,
            syncingKey: kHabitsSyncingKey,
            motion: todayMotion,
          ),
          if (groups.due.isNotEmpty)
            _Group(
              key: kHabitsDueGroupKey,
              label: strings.groupDue,
              rows: [
                for (final item in groups.due) _row(item, entranceIndex++),
              ],
            ),
          if (groups.notDue.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s2),
            Opacity(
              opacity: AppSizes.habitNotDueGroupOpacity,
              child: _Group(
                key: kHabitsNotDueGroupKey,
                label: strings.groupNotDue,
                rows: [
                  for (final item in groups.notDue) _row(item, entranceIndex++),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  AppRowItem _row(HabitToday item, int index) {
    final habit = item.habit;
    return AppRowItem(
      id: habit.id,
      child: HabitEntranceItem(
        index: index,
        child: HabitCard(
          key: ValueKey<String>('habit-tile-${habit.id}'),
          entry: item,
          strings: strings,
          focusNode: focusNodeFor(habit.id),
          selected: selectedHabitId == habit.id,
          motion: motionFor?.call(habit.id),
          ringAnchorKey: ringKeyFor?.call(habit.id),
          titleAnchorKey: titleKeyFor?.call(habit.id),
          onOpen: () => actions.onOpen(item),
          onPrimaryAction: () {
            if (habit.dailyTarget <= 1) {
              actions.onToggleCheck(item);
            } else {
              actions.onIncrement(item);
            }
          },
          onUndoOne: () => actions.onDecrement(item),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({super.key, required this.label, required this.rows});

  final String label;
  final List<AppRowItem> rows;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.habitTodayPaddingH,
            AppSpacing.s4,
            AppSizes.habitTodayPaddingH,
            AppSpacing.s2,
          ),
          child: Semantics(
            header: true,
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.role(
                      AppTextRole.captionStrong,
                      colors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Text(
                  '${rows.length}',
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textMuted.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
        AppAnimatedRows(
          items: rows,
          builder: (context, entries) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < entries.length; i++)
                entries[i].build(
                  gap: i < entries.length - 1 ? AppSizes.habitCardGap : 0,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
