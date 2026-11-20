import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/domain/habit.dart';

import '../../../../support/habits_test_support.dart';
import '../../../../support/habits_widget_harness.dart';

const List<int> _arabicWeek = [6, 7, 1, 2, 3, 4, 5];
const List<int> _englishWeek = [7, 1, 2, 3, 4, 5, 6];

HabitToday _today(Habit habit, {required bool due, bool done = false}) {
  final history = HabitHistory(
    habit: habit,
    currentStreak: 0,
    isTodayPending: due && !done,
    completedDates: const [],
  );
  return HabitToday(
    habit: habit,
    isDue: due,
    day: done ? testDay(habit, kHabitsToday) : null,
    history: history,
  );
}

void main() {
  group('HabitGroups', () {
    test('splits due from not due in creation order and counts done', () {
      final a = testHabit(id: 'a');
      final b = testHabit(id: 'b');
      final c = testHabit(id: 'c');
      final d = testHabit(id: 'd');
      final groups = HabitGroups.of([
        _today(a, due: true, done: true),
        _today(b, due: false),
        _today(c, due: true),
        _today(d, due: true, done: true),
      ]);
      expect(groups.due.map((e) => e.habit.id), ['a', 'c', 'd']);
      expect(groups.notDue.map((e) => e.habit.id), ['b']);
      expect(groups.doneCount, 2);
      expect(groups.progress, closeTo(2 / 3, 1e-9));
    });

    test('a day with nothing due has no progress', () {
      final groups = HabitGroups.of([_today(testHabit(id: 'a'), due: false)]);
      expect(groups.due, isEmpty);
      expect(groups.doneCount, 0);
      expect(groups.progress, 0);
    });
  });

  group('week order', () {
    test('starts from the first weekday', () {
      expect(habitWeekOrder(DateTime.saturday), _arabicWeek);
      expect(habitWeekOrder(DateTime.sunday), _englishWeek);
      expect(habitWeekOrder(DateTime.monday), [1, 2, 3, 4, 5, 6, 7]);
    });
  });

  group('habitDayRuns', () {
    List<String> runs(Set<int> days, List<int> order) => [
      for (final run in habitDayRuns(days, order))
        run.isRange ? '${run.first}-${run.last}' : '${run.first}',
    ];

    test('three or more consecutive days are one range', () {
      expect(runs({7, 1, 2, 3, 4}, _englishWeek), ['7-4']);
      expect(runs({6, 7, 1, 2, 3, 4}, _arabicWeek), ['6-4']);
    });

    test('one or two consecutive days stand alone', () {
      expect(runs({1, 2}, _arabicWeek), ['1', '2']);
      expect(runs({5}, _arabicWeek), ['5']);
    });

    test('the rest are listed after the range, in the order of the week', () {
      expect(runs({6, 7, 1, 3}, _arabicWeek), ['6-1', '3']);
      expect(runs({6, 1, 3}, _arabicWeek), ['6', '1', '3']);
    });

    test('the week is a circle: a run may cross the end of the week', () {
      // Saturday to Monday is three consecutive days in both weeks.
      expect(runs({6, 7, 1}, _arabicWeek), ['6-1']);
      expect(runs({6, 7, 1}, _englishWeek), ['6-1']);
      // Thursday to Saturday crosses the end of the Arabic week only.
      expect(runs({4, 5, 6}, _arabicWeek), ['4-6']);
      expect(runs({4, 5, 6}, _englishWeek), ['4-6']);
      // Saturday to Thursday leaves out Friday, wherever the week starts.
      expect(runs({6, 7, 1, 2, 3, 4}, _englishWeek), ['6-4']);
    });

    test('runs come in the order their first day has in the week', () {
      expect(runs({3, 6, 7, 1}, _englishWeek), ['3', '6-1']);
      expect(runs({3, 6, 7, 1}, _arabicWeek), ['6-1', '3']);
    });

    test('every day is one range around the whole week', () {
      expect(runs({1, 2, 3, 4, 5, 6, 7}, _arabicWeek), ['6-5']);
    });
  });

  group('habitHistoryStrip', () {
    // Monday 2026-10-12. The habit started on Thursday 2026-10-01 and repeats
    // on Monday, Wednesday and Friday.
    final habit = testHabit(
      id: 'h',
      weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
    );

    List<HabitStripCell> strip(List<int> order, Iterable<String> done) =>
        habitHistoryStrip(
          habit: habit,
          completedDates: done,
          today: kHabitsToday,
          weekOrder: order,
        );

    HabitStripCell cell(List<HabitStripCell> cells, String date) =>
        cells.singleWhere((c) => c.localDate == date);

    test('has five weeks ending with the week of today', () {
      final cells = strip(_englishWeek, const []);
      expect(cells, hasLength(35));
      // Sunday-first: today (Monday) is column 1 of the last row.
      expect(cells[28 + 1].localDate, kHabitsToday);
      expect(cells[28 + 1].kind, HabitCellKind.today);
      expect(cells.first.localDate, '2026-09-13');
      // Arabic week: today is column 2 of the last row.
      final arabic = strip(_arabicWeek, const []);
      expect(arabic[28 + 2].localDate, kHabitsToday);
      expect(arabic.first.localDate, '2026-09-12');
    });

    test('marks done, open, not due, before the start, today and future', () {
      final cells = strip(_englishWeek, const ['2026-10-05', '2026-10-10']);
      // A completed due day.
      expect(cell(cells, '2026-10-05').kind, HabitCellKind.done);
      // A day done although it was not due (a day the schedule dropped).
      expect(cell(cells, '2026-10-10').kind, HabitCellKind.done);
      // Wednesday 2026-10-07 was due and not done: open, never a miss.
      expect(cell(cells, '2026-10-07').kind, HabitCellKind.open);
      // Tuesday 2026-10-06 was not due.
      expect(cell(cells, '2026-10-06').kind, HabitCellKind.notDue);
      // Monday 2026-09-28 is before the habit began: not due, not open.
      expect(cell(cells, '2026-09-28').kind, HabitCellKind.notDue);
      expect(cell(cells, '2026-09-30').kind, HabitCellKind.notDue);
      expect(cell(cells, kHabitsToday).kind, HabitCellKind.today);
      expect(cell(cells, kHabitsToday).completed, isFalse);
      // Days after today in the last week are empty.
      expect(cell(cells, '2026-10-13').kind, HabitCellKind.future);
      expect(cell(cells, '2026-10-17').kind, HabitCellKind.future);
    });

    test('today done is marked completed', () {
      final cells = strip(_arabicWeek, const [kHabitsToday]);
      expect(cell(cells, kHabitsToday).kind, HabitCellKind.today);
      expect(cell(cells, kHabitsToday).completed, isTrue);
    });
  });

  group('habitScheduleChanges', () {
    test('lists the newest first and marks the start', () {
      final habit = testHabitWithRevisions(
        id: 'h',
        target: 8,
        revisions: [
          ('2026-10-01', {6, 7, 1, 2, 3, 4}),
          ('2026-10-08', HabitsTestSchedules.daily),
        ],
      );
      final changes = habitScheduleChanges(habit);
      expect(changes, hasLength(2));
      expect(changes.first.revision.effectiveLocalDate, '2026-10-08');
      expect(changes.first.isStart, isFalse);
      expect(changes.first.previous?.effectiveLocalDate, '2026-10-01');
      expect(changes.last.revision.effectiveLocalDate, '2026-10-01');
      expect(changes.last.isStart, isTrue);
    });
  });
}
