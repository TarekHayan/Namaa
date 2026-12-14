import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// The tasks that still hold steps an older build stored (011 FR-029a), for
/// `DetachTaskLinks`: the one reader of old steps.
abstract interface class TaskStepRecordsPort {
  /// Every live task of [accountId], standalone or in a project, whose stored
  /// steps are not empty.
  Future<AppResult<List<Task>>> readLiveTasksWithSteps(String accountId);
}
