import '../domain/focus_session.dart';
import 'focus_strings.dart';

/// Formats the completion timestamp line of a history row from [session]'s
/// stored [FocusSession.localDate] and [FocusSession.localOffsetMinutes],
/// never the device's current time zone, relative to [today].
String formatFocusHistoryWhen(
  FocusSession session,
  DateTime today,
  FocusStrings strings,
) {
  final todayDate = DateTime(today.year, today.month, today.day);
  final yesterdayDate = DateTime(today.year, today.month, today.day - 1);
  final sessionDate = DateTime.parse(session.localDate);

  final String dayText;
  if (sessionDate == todayDate) {
    dayText = strings.taskToday;
  } else if (sessionDate == yesterdayDate) {
    dayText = strings.historyYesterday;
  } else {
    dayText = strings.formatHistoryDay(
      sessionDate,
      includeYear: sessionDate.year != todayDate.year,
    );
  }

  // Offset is applied in UTC so DateTime arithmetic avoids device DST rules.
  final localWallTime = session.completedAtUtc.toUtc().add(
    Duration(minutes: session.localOffsetMinutes),
  );
  final timeText = strings.formatHistoryTime(localWallTime);
  return '$dayText · $timeText';
}
