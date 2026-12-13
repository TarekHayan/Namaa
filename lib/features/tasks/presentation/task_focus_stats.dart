/// What a task has had in focus, as the Tasks list and sheet show it: its
/// completed focus sessions, their minutes and when the last one ended.
/// Tasks does not know Focus: the app builds these from the Focus history
/// (010, 2026-12-13).
final class TaskFocusStats {
  const TaskFocusStats({
    required this.sessions,
    required this.minutes,
    required this.lastSessionAt,
  });

  final int sessions;
  final int minutes;

  /// When the last session ended.
  final DateTime lastSessionAt;
}

/// Watches the focus stats of every task of an account, by task ID. Tasks
/// with no session are absent.
typedef TaskFocusStatsWatcher =
    Stream<Map<String, TaskFocusStats>> Function(String accountId);
