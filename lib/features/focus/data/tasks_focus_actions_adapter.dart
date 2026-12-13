import 'dart:async';

import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

/// Writes Focus makes to a task, through the Tasks use cases so the task's
/// own rules, outbox and sync apply as they do from the Tasks tab.
final class TasksFocusActionsAdapter implements FocusTaskActionsPort {
  const TasksFocusActionsAdapter({
    required TaskCommands commands,
    required TaskCompletionService completionService,
    TaskSyncService? syncService,
  }) : _commands = commands,
       _completionService = completionService,
       _syncService = syncService;

  final TaskCommands _commands;
  final TaskCompletionService _completionService;
  final TaskSyncService? _syncService;

  @override
  Future<AppResult<void>> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  ) async {
    final TaskFocusPlan taskPlan;
    try {
      taskPlan = TaskFocusPlan(
        focusMinutes: plan.focusMinutes,
        shortBreakMinutes: plan.shortBreakMinutes,
        longBreakMinutes: plan.longBreakMinutes,
        longBreakEvery: plan.longBreakEvery,
      );
    } on ArgumentError {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.validation,
          messageKey: 'focus.plan.invalid',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    }
    final result = await _commands.editTask(
      EditTaskInput(taskId: taskId, focusPlan: taskPlan),
      expectedAccountId: owner,
    );
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    _sync();
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> completeTask(String owner, String taskId) async {
    final result = await _completionService.completeTask(
      taskId,
      expectedAccountId: owner,
    );
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    _sync();
    return const AppResult.success(null);
  }

  void _sync() {
    final service = _syncService;
    if (service != null) unawaited(service.synchronize());
  }
}
