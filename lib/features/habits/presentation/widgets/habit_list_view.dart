import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_list_heading.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_row.dart';

const Key kHabitsEmptyKey = Key('habits_empty');
const Key kHabitsEmptyCreateKey = Key('habits_empty_create');
const Key kHabitsProgressKey = Key('habits_progress');
const Key kHabitsSummaryKey = Key('habits_summary');
const Key kHabitsSyncingKey = Key('habits_syncing');
const Key kHabitsDueGroupKey = Key('habits_due_group');
const Key kHabitsNotDueGroupKey = Key('habits_not_due_group');

/// What a row of the list does; the page implements them so toasts and the
/// sheet are the same everywhere.
final class HabitRowActions {
  const HabitRowActions({
    required this.onOpen,
    required this.onToggleCheck,
    required this.onIncrement,
  });

  final ValueChanged<HabitToday> onOpen;
  final ValueChanged<HabitToday> onToggleCheck;
  final ValueChanged<HabitToday> onIncrement;
}

/// The scrolling body of the Habits tab: the summary line with its progress
/// bar, then «مطلوبة اليوم» and «غير مطلوبة اليوم» (an empty group is hidden),
/// each one surface holding its rows, or the first-use state when there is no
/// habit yet.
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
  });

  final List<HabitToday> today;
  final HabitsStrings strings;
  final HabitRowActions actions;
  final FocusNode Function(String habitId) focusNodeFor;

  /// «جارٍ المزامنة…» is shown: a sync has lasted a while.
  final bool syncingVisible;
  final VoidCallback onCreate;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (today.isEmpty) {
      return ListView(
        padding: padding,
        children: [
          KeyedSubtree(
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
        ],
      );
    }
    final groups = HabitGroups.of(today);
    var entrance = 0;
    final children = <Widget>[
      KeyedSubtree(
        key: kHabitsSummaryKey,
        child: AppListHeading(
          text: groups.due.isEmpty
              ? strings.noneDue
              : strings.summary(groups.doneCount, groups.due.length),
          meter: groups.due.isEmpty ? null : groups.progress,
          meterKey: kHabitsProgressKey,
          note: syncingVisible
              ? AppSyncingNote(key: kHabitsSyncingKey, text: strings.syncing)
              : null,
        ),
      ),
      if (groups.due.isNotEmpty)
        _Group(
          key: kHabitsDueGroupKey,
          label: strings.groupDue,
          rows: [for (final item in groups.due) _row(item, entrance++)],
        ),
      if (groups.notDue.isNotEmpty)
        _Group(
          key: kHabitsNotDueGroupKey,
          label: strings.groupNotDue,
          rows: [for (final item in groups.notDue) _row(item, entrance++)],
        ),
    ];
    return AppEntranceScope(
      pageKey: 'habits',
      child: ListView(
        padding: padding,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: i == 1 ? AppSpacing.s3 : AppSpacing.s4),
            children[i],
          ],
        ],
      ),
    );
  }

  AppRowItem _row(HabitToday item, int index) => AppRowItem(
    id: item.habit.id,
    child: AppStaggeredEntrance(index: index, child: _habitRow(item)),
  );

  Widget _habitRow(HabitToday item) {
    final habit = item.habit;
    return HabitRow(
      key: ValueKey<String>('habit-tile-${habit.id}'),
      id: habit.id,
      name: habit.name,
      weekdays: habit.currentRevision.weekdays.toSet(),
      streak: item.currentStreak,
      target: habit.dailyTarget,
      count: item.day?.count ?? 0,
      done: item.isCompleted,
      due: item.isDue,
      strings: strings,
      focusNode: focusNodeFor(habit.id),
      onOpen: () => actions.onOpen(item),
      onToggleCheck: () => actions.onToggleCheck(item),
      onIncrement: () => actions.onIncrement(item),
    );
  }
}

/// A group's label and, under it, one surface holding its rows.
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
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
          child: Semantics(
            header: true,
            child: Text(
              label,
              style: AppTypography.role(
                AppTextRole.captionStrong,
                colors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        AppCard(
          elevated: true,
          child: ClipRRect(
            borderRadius: AppRadii.lgAll,
            child: AppAnimatedRows(
              items: rows,
              builder: (context, entries) => Column(
                children: [
                  for (var i = 0; i < entries.length; i++)
                    entries[i].build(
                      leading: i > 0
                          ? Divider(height: 1, color: colors.border)
                          : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
