import 'package:namma_project/features/tasks/domain/task.dart';

/// The actions a task sheet runs at once, outside «حفظ». The page that opened
/// the sheet implements them, so a completion shows the same toast whether it
/// came from a row or from the sheet.
abstract interface class TaskActions {
  /// Completes [task]; resolves to the updated task, or null when it failed.
  Future<Task?> complete(Task task);

  /// Reopens [task]; resolves to the updated task, or null when it failed.
  Future<Task?> reopen(Task task);

  /// Deletes [task]; resolves to whether it was deleted.
  Future<bool> delete(Task task);
}
