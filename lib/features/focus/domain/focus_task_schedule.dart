/// The break that follows a focus session of a task's schedule.
enum FocusScheduledBreak { none, shortBreak, longBreak }

/// How a task's estimated duration is spent in focus sessions (010,
/// 2026-12-13): sessions of [focusMinutes] each, the last one only what is
/// left, so the total never passes the duration. A long break follows every
/// [longBreakEvery]-th session and a short break the others; nothing follows
/// the final session. Breaks never count toward the duration.
///
/// Pure: [focusedMinutes] is the sum of the task's completed focus sessions.
final class FocusTaskSchedule {
  const FocusTaskSchedule._({
    required this.durationMinutes,
    required this.focusMinutes,
    required this.longBreakEvery,
    required this.focusedMinutes,
  });

  /// The schedule of a task, or null when there is no usable duration or
  /// focus length. [longBreakEvery] is clamped to at least 1.
  static FocusTaskSchedule? of({
    required int? durationMinutes,
    required int focusMinutes,
    int longBreakEvery = 4,
    int focusedMinutes = 0,
  }) {
    if (durationMinutes == null || durationMinutes < 1 || focusMinutes < 1) {
      return null;
    }
    return FocusTaskSchedule._(
      durationMinutes: durationMinutes,
      focusMinutes: focusMinutes,
      longBreakEvery: longBreakEvery < 1 ? 1 : longBreakEvery,
      focusedMinutes: focusedMinutes < 0 ? 0 : focusedMinutes,
    );
  }

  final int durationMinutes;
  final int focusMinutes;
  final int longBreakEvery;
  final int focusedMinutes;

  /// How many focus sessions the duration needs.
  int get totalSessions => (durationMinutes + focusMinutes - 1) ~/ focusMinutes;

  /// The focused minutes reached the duration.
  bool get done => focusedMinutes >= durationMinutes;

  /// Whole focus sessions already done, never above [totalSessions].
  int get completedSessions {
    if (done) return totalSessions;
    final whole = focusedMinutes ~/ focusMinutes;
    return whole > totalSessions ? totalSessions : whole;
  }

  /// The 1-based number of the session that comes next; the last one once
  /// [done].
  int get nextSessionNumber => done ? totalSessions : completedSessions + 1;

  /// The length of the next focus session: a full one, or only what is left
  /// of the duration. Zero when [done].
  int get nextFocusMinutes {
    if (done) return 0;
    final remaining = durationMinutes - focusedMinutes;
    return remaining < focusMinutes ? remaining : focusMinutes;
  }

  /// The break after the next focus session (none when it is the last).
  FocusScheduledBreak get breakAfterNext =>
      done ? FocusScheduledBreak.none : breakAfter(nextSessionNumber);

  /// The break after focus session [sessionNumber] (1-based): none after the
  /// final session, long after every [longBreakEvery]-th, else short.
  FocusScheduledBreak breakAfter(int sessionNumber) {
    if (sessionNumber >= totalSessions) return FocusScheduledBreak.none;
    return sessionNumber % longBreakEvery == 0
        ? FocusScheduledBreak.longBreak
        : FocusScheduledBreak.shortBreak;
  }

  @override
  bool operator ==(Object other) =>
      other is FocusTaskSchedule &&
      other.durationMinutes == durationMinutes &&
      other.focusMinutes == focusMinutes &&
      other.longBreakEvery == longBreakEvery &&
      other.focusedMinutes == focusedMinutes;

  @override
  int get hashCode => Object.hash(
    durationMinutes,
    focusMinutes,
    longBreakEvery,
    focusedMinutes,
  );
}
