import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/domain/habit.dart';

/// Today's habits split into the two groups of the list, in creation order
/// inside each. A completed habit stays where it is.
final class HabitGroups {
  HabitGroups._({
    required List<HabitToday> due,
    required List<HabitToday> notDue,
    required this.doneCount,
  }) : due = List.unmodifiable(due),
       notDue = List.unmodifiable(notDue);

  factory HabitGroups.of(Iterable<HabitToday> today) {
    final due = <HabitToday>[];
    final notDue = <HabitToday>[];
    for (final item in today) {
      (item.isDue ? due : notDue).add(item);
    }
    return HabitGroups._(
      due: due,
      notDue: notDue,
      doneCount: due.where((item) => item.isCompleted).length,
    );
  }

  /// The habits required today.
  final List<HabitToday> due;

  /// The habits not required today.
  final List<HabitToday> notDue;

  /// How many of [due] are completed.
  final int doneCount;

  /// The share of today's required habits that are done (0 to 1); 0 when
  /// none is required.
  double get progress => due.isEmpty ? 0 : doneCount / due.length;
}

/// The weekday numbers (Monday is 1 and Sunday is 7) in the order a week is
/// shown, starting from [firstWeekday]: Saturday in Arabic, Sunday in English.
List<int> habitWeekOrder(int firstWeekday) => List.unmodifiable([
  for (var i = 0; i < 7; i++) (firstWeekday - 1 + i) % 7 + 1,
]);

/// One stretch of the days a habit repeats on: a single day ([first] equals
/// [last]) or a range of three or more consecutive days.
final class HabitDayRun {
  const HabitDayRun(this.first, this.last);

  final int first;
  final int last;

  bool get isRange => first != last;
}

/// The days of [weekdays] as the row shows them, walking [order]: runs of
/// three or more consecutive days are one range, and every other day stands
/// alone. The week is a circle, so a run may cross the end of the week
/// (Saturday to Monday). The runs come in the order their first day has in
/// the week. All seven days are one range around the whole week, which the
/// caller words as «كل يوم» instead.
List<HabitDayRun> habitDayRuns(Set<int> weekdays, List<int> order) {
  final count = order.length;
  final chosen = [for (final day in order) weekdays.contains(day)];
  if (count == 0 || !chosen.contains(true)) return const [];
  if (!chosen.contains(false)) return [HabitDayRun(order.first, order.last)];
  // Start the walk just after a day that is not chosen, so no run is cut in
  // two by the end of the list.
  final gap = chosen.indexOf(false);
  final found = <(int, HabitDayRun)>[];
  var k = 1;
  while (k < count) {
    if (!chosen[(gap + k) % count]) {
      k++;
      continue;
    }
    var end = k;
    while (end + 1 < count && chosen[(gap + end + 1) % count]) {
      end++;
    }
    final first = (gap + k) % count;
    if (end - k + 1 >= 3) {
      found.add((first, HabitDayRun(order[first], order[(gap + end) % count])));
    } else {
      for (var j = k; j <= end; j++) {
        final position = (gap + j) % count;
        found.add((position, HabitDayRun(order[position], order[position])));
      }
    }
    k = end + 1;
  }
  found.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final entry in found) entry.$2];
}

/// What one day of the history strip shows.
enum HabitCellKind {
  /// Completed.
  done,

  /// Required and not completed. It is never drawn as a miss.
  open,

  /// Not required that day, or before the habit's first schedule began.
  notDue,

  /// Today (see [HabitStripCell.completed] for whether it is done).
  today,

  /// A day that has not come yet.
  future,
}

/// One day of the history strip.
final class HabitStripCell {
  const HabitStripCell({
    required this.localDate,
    required this.kind,
    this.completed = false,
  });

  final String localDate;
  final HabitCellKind kind;

  /// The day is completed (also true for [HabitCellKind.today]).
  final bool completed;
}

/// The last [weeks] weeks of [habit] as a grid read row by row, a week to a
/// row in the order of [weekOrder], ending with the week of [today]. The days
/// after today in that week are [HabitCellKind.future]. [completedDates] are
/// the dates the habit was completed (`HabitHistory.completedDates`).
List<HabitStripCell> habitHistoryStrip({
  required Habit habit,
  required Iterable<String> completedDates,
  required String today,
  required List<int> weekOrder,
  int weeks = 5,
}) {
  final done = completedDates.toSet();
  final todayDate = parseHabitLocalDate(today);
  final todayColumn = weekOrder.indexOf(todayDate.weekday);
  final total = weeks * 7;
  final todayPosition = (weeks - 1) * 7 + todayColumn;
  final start = todayDate.subtract(Duration(days: todayPosition));
  return List.unmodifiable([
    for (var i = 0; i < total; i++)
      _cell(
        habit: habit,
        date: habitLocalDate(start.add(Duration(days: i))),
        done: done,
        isToday: i == todayPosition,
        isFuture: i > todayPosition,
      ),
  ]);
}

HabitStripCell _cell({
  required Habit habit,
  required String date,
  required Set<String> done,
  required bool isToday,
  required bool isFuture,
}) {
  final completed = done.contains(date);
  if (isFuture) {
    return HabitStripCell(localDate: date, kind: HabitCellKind.future);
  }
  if (isToday) {
    return HabitStripCell(
      localDate: date,
      kind: HabitCellKind.today,
      completed: completed,
    );
  }
  if (completed) {
    return HabitStripCell(
      localDate: date,
      kind: HabitCellKind.done,
      completed: true,
    );
  }
  return HabitStripCell(
    localDate: date,
    kind: habit.isDueOn(date) ? HabitCellKind.open : HabitCellKind.notDue,
  );
}

/// One entry of a habit's schedule record: what a revision of the schedule
/// started with, and the revision it replaced ([previous] is null for the one
/// the habit started with).
final class HabitScheduleChange {
  const HabitScheduleChange({required this.revision, this.previous});

  final HabitScheduleRevision revision;
  final HabitScheduleRevision? previous;

  bool get isStart => previous == null;
}

/// The schedule record of [habit], newest first.
List<HabitScheduleChange> habitScheduleChanges(Habit habit) {
  final revisions = habit.scheduleRevisions;
  return List.unmodifiable([
    for (var i = revisions.length - 1; i >= 0; i--)
      HabitScheduleChange(
        revision: revisions[i],
        previous: i == 0 ? null : revisions[i - 1],
      ),
  ]);
}
