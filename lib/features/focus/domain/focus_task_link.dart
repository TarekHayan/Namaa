/// The most code points a linked task's title snapshot keeps; the server
/// checks the same limit (migration 0018).
const int kFocusTaskTitleMaxLength = 2000;

/// The optional link from a timer to one of the owner's tasks. It keeps the
/// task's title as it was when linked, so a later edit or delete of the task
/// never changes it (FR-013, FR-014).
final class FocusTaskLink {
  /// Restores a stored link; the snapshot must already follow the rules.
  FocusTaskLink({required this.taskId, required this.titleSnapshot}) {
    if (taskId.trim().isEmpty || !isValidTitle(titleSnapshot)) {
      throw ArgumentError('Invalid Focus task link');
    }
  }

  /// Takes the snapshot of [title]: trimmed, and cut to
  /// [kFocusTaskTitleMaxLength] code points when it is longer.
  factory FocusTaskLink.snapshot({
    required String taskId,
    required String title,
  }) => FocusTaskLink(
    taskId: taskId,
    // Trimmed again because the cut can end on a space.
    titleSnapshot: String.fromCharCodes(
      title.trim().runes.take(kFocusTaskTitleMaxLength),
    ).trim(),
  );

  final String taskId;
  final String titleSnapshot;

  /// Whether [title] is a stored snapshot: trimmed, not blank and at most
  /// [kFocusTaskTitleMaxLength] code points.
  static bool isValidTitle(String title) =>
      title.isNotEmpty &&
      title == title.trim() &&
      title.runes.length <= kFocusTaskTitleMaxLength;

  @override
  bool operator ==(Object other) =>
      other is FocusTaskLink &&
      other.taskId == taskId &&
      other.titleSnapshot == titleSnapshot;

  @override
  int get hashCode => Object.hash(taskId, titleSnapshot);
}
