/// Date rules shared by projects, branches and the date hint (011).
abstract final class ProjectDates {
  /// The calendar day (local, midnight) of a day-only value.
  static DateTime dayOf(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// The calendar day a deadline falls on: in the stored offset when there is
  /// one, else in the device zone (same meaning as on a Task).
  static DateTime deadlineDay(DateTime deadline, int? utcOffsetMinutes) {
    if (utcOffsetMinutes == null) {
      return dayOf(deadline.toLocal());
    }
    final shifted = deadline.toUtc().add(Duration(minutes: utcOffsetMinutes));
    return DateTime(shifted.year, shifted.month, shifted.day);
  }

  /// A deadline is rejected when its day is before the start day (FR-009).
  /// With a day-only start, a deadline on the start day is allowed.
  static bool isDeadlineAfterStart({
    required DateTime? startDate,
    required DateTime? deadline,
    required int? deadlineUtcOffsetMinutes,
  }) {
    if (startDate == null || deadline == null) return true;
    return !deadlineDay(
      deadline,
      deadlineUtcOffsetMinutes,
    ).isBefore(dayOf(startDate));
  }
}
