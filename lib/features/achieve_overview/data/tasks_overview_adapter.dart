library;

import 'dart:async';

import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's tasks and checks them off through the Tasks completion
/// service, the same path the Tasks tab uses (points, outbox and sync).
final class TasksOverviewAdapter implements OverviewTasksPort {
  const TasksOverviewAdapter(
    this._repository, {
    required TaskCompletionService completionService,
    required AwardLedgerPort awardLedger,
    TaskSyncService? syncService,
  }) : _completionService = completionService,
       _awardLedger = awardLedger,
       _syncService = syncService;

  final TaskRepository _repository;
  final TaskCompletionService _completionService;
  final AwardLedgerPort _awardLedger;
  final TaskSyncService? _syncService;

  @override
  Stream<List<OverviewTask>> watchTasks(String ownerId) =>
      _repository.watchTasks(ownerId).map((tasks) {
        final seen = <String>{};
        return List.unmodifiable([
          for (final task in tasks)
            if (task.accountId == ownerId &&
                !task.isDeleted &&
                task.scheduledDate != null &&
                seen.add(task.id))
              OverviewTask(
                id: task.id,
                title: task.title,
                scheduledDate: task.scheduledDate!,
                scheduledMinuteOfDay: task.scheduledTime == null
                    ? null
                    : task.scheduledTime!.hour * 60 +
                          task.scheduledTime!.minute,
                isCompleted: task.isCompleted,
                isUrgentImportant:
                    task.quadrant == EisenhowerQuadrant.urgentImportant,
              ),
        ]);
      });

  @override
  Future<AppResult<OverviewCompletion>> complete({
    required String ownerId,
    required String taskId,
    required DateTime day,
  }) async {
    final earned = await _awardLedger.readAward(
      accountId: ownerId,
      source: kTaskDoneAwardSource,
      sourceId: taskId,
    );
    final firstAward =
        earned.failureOrNull == null && earned.valueOrNull == null;
    final result = await _completionService.completeTask(
      taskId,
      expectedAccountId: ownerId,
      expectedLocalDate: DateTime(day.year, day.month, day.day),
    );
    final failure = result.failureOrNull;
    if (failure != null) return AppResult.failure(failure);
    _sync();
    return AppResult.success(
      OverviewCompletion(xp: firstAward ? kTaskCompletionXp : 0),
    );
  }

  @override
  Future<AppResult<void>> reopen({
    required String ownerId,
    required String taskId,
    required DateTime day,
  }) async {
    final result = await _completionService.reopenTask(
      taskId,
      expectedAccountId: ownerId,
      expectedLocalDate: DateTime(day.year, day.month, day.day),
    );
    final failure = result.failureOrNull;
    if (failure != null) return AppResult<void>.failure(failure);
    _sync();
    return const AppResult.success(null);
  }

  void _sync() {
    final service = _syncService;
    if (service != null) unawaited(service.synchronize());
  }
}
