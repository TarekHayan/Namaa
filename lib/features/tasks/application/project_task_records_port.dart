import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Raw project-task records, deleted ones included, for the pair bridge
/// (011 research R7 and R8): it must see a deleted counterpart to bring it
/// back or to tell a gap from a deletion.
abstract interface class ProjectTaskRecordsPort {
  /// Every stored task placed in [projectId], live or deleted.
  Future<AppResult<List<Task>>> readProjectTasks({
    required String accountId,
    required String projectId,
  });
}
