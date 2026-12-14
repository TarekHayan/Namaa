import '../application/focus_tasks_port.dart';
import '../domain/focus_task_sessions.dart';
import 'focus_strings.dart';

/// Builds the picker's secondary metadata line for [task] relative to [today].
///
/// Scheduled today with a time uses the formatted time; today without a time
/// uses [FocusStrings.taskToday]; tomorrow uses [FocusStrings.taskTomorrow];
/// any other day uses [FocusStrings.formatTaskDay]. Tasks in «افعل أولاً» append
/// `' · ${strings.taskDoFirst}'`.
///
/// A task with an estimate ends with its [progress]: «جلسة X من N».
String formatFocusTaskMeta(
  FocusTaskOption task,
  DateTime today,
  FocusStrings strings, {
  FocusTaskProgress? progress,
}) {
  final todayDate = DateTime(today.year, today.month, today.day);
  final day = task.scheduledDate;
  final tomorrowDate = DateTime(today.year, today.month, today.day + 1);

  final String? when;
  if (day == null) {
    when = null;
  } else {
    final scheduledDate = DateTime(day.year, day.month, day.day);
    if (scheduledDate == todayDate) {
      final scheduledTime = task.scheduledTime;
      when = scheduledTime != null
          ? strings.formatTaskTime(scheduledTime)
          : strings.taskToday;
    } else if (scheduledDate == tomorrowDate) {
      when = strings.taskTomorrow;
    } else {
      when = strings.formatTaskDay(day);
    }
  }

  final parts = <String>[
    ?task.branchName,
    ?when,
    if (task.doFirst) strings.taskDoFirst,
  ];
  final base = parts.join(' · ');
  final sessions = formatFocusTaskProgress(progress, strings);
  return sessions == null ? base : '$base · $sessions';
}

/// «جلسة X من N», or «اكتملت الجلسات N من N» when every session is done; null
/// for a task with no estimate.
String? formatFocusTaskProgress(
  FocusTaskProgress? progress,
  FocusStrings strings,
) {
  if (progress == null) return null;
  return progress.allDone
      ? strings.sessionsAllDone(progress.total)
      : strings.sessionOf(progress.current, progress.total);
}
