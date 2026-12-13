import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';

/// The two writes Focus makes to a task, through Tasks (010, 2026-12-13).
/// Everything else Focus knows about tasks is read through `FocusTasksPort`.
abstract interface class FocusTaskActionsPort {
  /// Saves [plan] as the focus setup of the task [taskId] of [owner]. Tasks
  /// checks it: the task needs a duration and the focus length may not pass
  /// it, otherwise the result is a validation failure and nothing is saved.
  Future<AppResult<void>> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  );

  /// Completes the task [taskId] of [owner] through the same path as the
  /// Tasks tab (its points, outbox and sync).
  Future<AppResult<void>> completeTask(String owner, String taskId);
}
