import 'package:namma_project/features/focus/domain/focus_lengths.dart';

/// The lengths the user had chosen before a task's focus setup lent its own
/// to the timer; given back when the task is unlinked, finished or has no
/// setup.
final class FocusUserLengths {
  const FocusUserLengths({required this.preset, required this.lengths});

  final FocusPreset preset;
  final FocusLengths lengths;
}

/// The «المهمة خلصت؟» question that was not answered yet.
final class FocusPendingDone {
  const FocusPendingDone({
    required this.owner,
    required this.taskId,
    required this.title,
  });

  final String owner;
  final String taskId;
  final String title;

  @override
  bool operator ==(Object other) =>
      other is FocusPendingDone &&
      other.owner == owner &&
      other.taskId == taskId &&
      other.title == title;

  @override
  int get hashCode => Object.hash(owner, taskId, title);
}

/// Device-only persistence for the task plan coordinator, next to the
/// timer's own snapshot (never synced). Reads never throw: a value that is
/// absent, unreadable or belongs to another owner reads as null.
abstract interface class FocusTaskPlanStatePort {
  Future<FocusUserLengths?> readUserLengths(String owner);

  Future<void> saveUserLengths(String owner, FocusUserLengths lengths);

  Future<void> clearUserLengths();

  Future<FocusPendingDone?> readPendingDone(String owner);

  Future<void> savePendingDone(FocusPendingDone pending);

  Future<void> clearPendingDone();
}
