import '../application/focus_tasks_port.dart';
import 'focus_strings.dart';

/// Builds the picker's secondary metadata line for [task] relative to [today].
///
/// Scheduled today with a time uses the formatted time; today without a time
/// uses [FocusStrings.taskToday]; tomorrow uses [FocusStrings.taskTomorrow];
/// any other day uses [FocusStrings.formatTaskDay]. Tasks in «افعل أولاً» append
/// `' · ${strings.taskDoFirst}'`.
String formatFocusTaskMeta(
  FocusTaskOption task,
  DateTime today,
  FocusStrings strings,
) {
  final todayDate = DateTime(today.year, today.month, today.day);
  final scheduledDate = DateTime(
    task.scheduledDate.year,
    task.scheduledDate.month,
    task.scheduledDate.day,
  );
  final tomorrowDate = DateTime(today.year, today.month, today.day + 1);

  final String when;
  if (scheduledDate == todayDate) {
    final scheduledTime = task.scheduledTime;
    when = scheduledTime != null
        ? strings.formatTaskTime(scheduledTime)
        : strings.taskToday;
  } else if (scheduledDate == tomorrowDate) {
    when = strings.taskTomorrow;
  } else {
    when = strings.formatTaskDay(task.scheduledDate);
  }

  return task.doFirst ? '$when · ${strings.taskDoFirst}' : when;
}
