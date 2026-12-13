import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';

/// One completed focus session. It is never edited or deleted (FR-012). Its
/// XP is not a field here: it is the `focus_done` award whose source ID is
/// [sessionId].
final class FocusSession {
  FocusSession({
    required this.accountId,
    required this.sessionId,
    required this.durationMinutes,
    required this.taskId,
    required this.taskTitle,
    required this.completedAtUtc,
    required this.localDate,
    required this.localOffsetMinutes,
  }) {
    final id = taskId;
    final title = taskTitle;
    if (accountId.trim().isEmpty ||
        sessionId.trim().isEmpty ||
        durationMinutes < kFocusMinMinutes ||
        durationMinutes > kFocusMaxMinutes ||
        (id == null) != (title == null) ||
        (id != null && id.trim().isEmpty) ||
        (title != null && !FocusTaskLink.isValidTitle(title)) ||
        !completedAtUtc.isUtc ||
        localOffsetMinutes.abs() > 1080 ||
        localDate != localDateFor(completedAtUtc, localOffsetMinutes)) {
      throw ArgumentError('Invalid Focus session');
    }
  }

  final String accountId;
  final String sessionId;
  final int durationMinutes;

  /// The linked task and its title snapshot: both present or both absent.
  final String? taskId;
  final String? taskTitle;

  /// The planned end of the run.
  final DateTime completedAtUtc;

  /// The device's civil date at [completedAtUtc], as `YYYY-MM-DD`.
  final String localDate;

  /// The device's UTC offset at [completedAtUtc].
  final int localOffsetMinutes;

  /// The civil date (`YYYY-MM-DD`) of [utc] at [offsetMinutes].
  static String localDateFor(DateTime utc, int offsetMinutes) {
    final local = utc.toUtc().add(Duration(minutes: offsetMinutes));
    String pad(int value, int width) => '$value'.padLeft(width, '0');
    return '${pad(local.year, 4)}-${pad(local.month, 2)}-${pad(local.day, 2)}';
  }

  @override
  bool operator ==(Object other) =>
      other is FocusSession &&
      other.accountId == accountId &&
      other.sessionId == sessionId &&
      other.durationMinutes == durationMinutes &&
      other.taskId == taskId &&
      other.taskTitle == taskTitle &&
      other.completedAtUtc == completedAtUtc &&
      other.localDate == localDate &&
      other.localOffsetMinutes == localOffsetMinutes;

  @override
  int get hashCode => Object.hash(
    accountId,
    sessionId,
    durationMinutes,
    taskId,
    taskTitle,
    completedAtUtc,
    localDate,
    localOffsetMinutes,
  );
}
