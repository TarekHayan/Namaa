/// What the «إنجاز» overview shows, as plain values. They carry no storage
/// type of Tasks, Habits or Mind Maps: the data adapters translate.
library;

/// One task as the overview needs it.
final class OverviewTask {
  const OverviewTask({
    required this.id,
    required this.title,
    required this.scheduledDate,
    required this.isCompleted,
    required this.isUrgentImportant,
    this.scheduledMinuteOfDay,
  });

  final String id;
  final String title;

  /// The calendar day the task is scheduled for (year, month and day only).
  final DateTime scheduledDate;

  /// The minute of the day (0 to 1439) the task is timed at, if it is.
  final int? scheduledMinuteOfDay;
  final bool isCompleted;

  /// In the «افعل أولاً» quadrant.
  final bool isUrgentImportant;

  bool isOn(DateTime day) =>
      scheduledDate.year == day.year &&
      scheduledDate.month == day.month &&
      scheduledDate.day == day.day;
}

/// One habit with today's record, as a habit row shows it.
final class OverviewHabit {
  const OverviewHabit({
    required this.id,
    required this.name,
    required this.weekdays,
    required this.streak,
    required this.target,
    required this.count,
    required this.done,
    required this.due,
  });

  final String id;
  final String name;

  /// The days the habit repeats on (Monday is 1, Sunday is 7).
  final Set<int> weekdays;
  final int streak;

  /// The daily target; above one the habit is a counter.
  final int target;
  final int count;
  final bool done;

  /// The habit is required today.
  final bool due;
}

/// The most recently edited map and its progress.
final class OverviewMap {
  const OverviewMap({
    required this.id,
    required this.title,
    required this.nodeCount,
    required this.completedCount,
    required this.progressPercent,
  });

  final String id;
  final String title;
  final int nodeCount;
  final int completedCount;
  final int progressPercent;
}

/// The result of checking a task off.
final class OverviewCompletion {
  const OverviewCompletion({required this.xp});

  /// The points this completion earned; zero when the task had already
  /// earned them.
  final int xp;
}

/// A day as the Habits records key it: `yyyy-MM-dd`.
String overviewDateKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
