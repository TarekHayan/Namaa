/// How many focus sessions of [focusMinutes] a task estimated at
/// [estimatedMinutes] needs: the estimate split into sessions, rounded up.
/// Zero when there is no usable estimate.
int focusSessionsNeeded({
  required int? estimatedMinutes,
  required int focusMinutes,
}) {
  if (estimatedMinutes == null || estimatedMinutes < 1 || focusMinutes < 1) {
    return 0;
  }
  return (estimatedMinutes + focusMinutes - 1) ~/ focusMinutes;
}

/// Where a task stands against its estimate: [completed] focus sessions linked
/// to it so far, out of [total] needed. It only describes progress; the timer
/// never stops when every session is done.
final class FocusTaskProgress {
  const FocusTaskProgress({required this.total, required this.completed})
    : assert(total > 0),
      assert(completed >= 0);

  /// The progress of a task, or null when it has no estimate.
  static FocusTaskProgress? of({
    required int? estimatedMinutes,
    required int focusMinutes,
    required int completedSessions,
  }) {
    final total = focusSessionsNeeded(
      estimatedMinutes: estimatedMinutes,
      focusMinutes: focusMinutes,
    );
    if (total == 0) return null;
    return FocusTaskProgress(total: total, completed: completedSessions);
  }

  final int total;
  final int completed;

  /// Every needed session is done.
  bool get allDone => completed >= total;

  /// The session the next run is: the completed ones plus one, never above
  /// [total].
  int get current => allDone ? total : completed + 1;

  @override
  bool operator ==(Object other) =>
      other is FocusTaskProgress &&
      other.total == total &&
      other.completed == completed;

  @override
  int get hashCode => Object.hash(total, completed);
}
