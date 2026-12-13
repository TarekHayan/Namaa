/// A task's own focus (Pomodoro) settings as Focus sees them, read through
/// the Tasks port (010, 2026-12-13). Focus never writes it.
final class FocusTaskPlan {
  const FocusTaskPlan({
    required this.focusMinutes,
    required this.shortBreakMinutes,
    required this.longBreakMinutes,
    required this.longBreakEvery,
  });

  final int focusMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;

  /// A long break follows every this many focus sessions.
  final int longBreakEvery;

  @override
  bool operator ==(Object other) =>
      other is FocusTaskPlan &&
      other.focusMinutes == focusMinutes &&
      other.shortBreakMinutes == shortBreakMinutes &&
      other.longBreakMinutes == longBreakMinutes &&
      other.longBreakEvery == longBreakEvery;

  @override
  int get hashCode => Object.hash(
    focusMinutes,
    shortBreakMinutes,
    longBreakMinutes,
    longBreakEvery,
  );
}
