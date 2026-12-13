/// What the habit sheet asks the page to do for today's record and for
/// deleting. The page implements them so a failed change shows the same calm
/// toast whether it came from a row or from the sheet. Each resolves to
/// whether the change was saved.
abstract interface class HabitActions {
  /// Checks the habit in for today (a target of one).
  Future<bool> checkIn(String habitId);

  /// Takes today's check-in or count back to zero.
  Future<bool> undo(String habitId);

  /// Adds [delta] (negative to subtract) to today's count.
  Future<bool> adjust(String habitId, int delta);

  /// Deletes the habit.
  Future<bool> delete(String habitId);
}
