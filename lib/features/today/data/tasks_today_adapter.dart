library;

import 'dart:async';

import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_review_queries.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../application/today_tasks_port.dart';
import '../domain/today_calendar.dart';
import '../domain/today_models.dart';

final class TasksTodayAdapter implements TodayTasksPort {
  const TasksTodayAdapter(
    this._repository, {
    TaskCompletionService? completionService,
    TaskSyncService? syncService,
    TaskPlacementNamesSource? projectNames,
  }) : _completionService = completionService,
       _syncService = syncService,
       _projectNames = projectNames;
  final TaskRepository _repository;
  final TaskCompletionService? _completionService;
  final TaskSyncService? _syncService;

  /// Where the names of project tasks come from. Without it only standalone
  /// tasks are read (011).
  final TaskPlacementNamesSource? _projectNames;

  @override
  Stream<TodayTaskReadSnapshot> watchTasks(String ownerId) {
    final names = _projectNames;
    if (names == null) {
      return _repository
          .watchTasks(ownerId)
          .map((tasks) => _Snapshot(ownerId, tasks));
    }
    return _combined(ownerId, names);
  }

  /// Standalone tasks, project tasks and the project names, together: it
  /// emits once all three have a value and again when any of them changes.
  Stream<TodayTaskReadSnapshot> _combined(
    String ownerId,
    TaskPlacementNamesSource names,
  ) {
    late StreamController<TodayTaskReadSnapshot> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    List<Task>? standalone;
    List<Task>? projectTasks;
    TaskPlacementNameIndex? index;
    void emit() {
      if (standalone == null || projectTasks == null || index == null) return;
      controller.add(
        _Snapshot(
          ownerId,
          standalone!,
          projectTasks: projectTasks!,
          names: index,
        ),
      );
    }

    controller = StreamController<TodayTaskReadSnapshot>(
      onListen: () {
        subscriptions.addAll([
          _repository.watchTasks(ownerId).listen((tasks) {
            standalone = tasks;
            emit();
          }, onError: controller.addError),
          _repository.watchProjectTasks(ownerId).listen((tasks) {
            projectTasks = tasks;
            emit();
          }, onError: controller.addError),
          names.watch(ownerId).listen((value) {
            index = value;
            emit();
          }, onError: controller.addError),
        ]);
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }

  @override
  Future<AppResult<void>> setCompleted({
    required String ownerId,
    required String taskId,
    required TodayLocalDate expectedLocalDate,
    required bool completed,
  }) async {
    final service = _completionService;
    if (service == null) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'today.action.unavailable',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    }
    final day = DateTime(
      expectedLocalDate.year,
      expectedLocalDate.month,
      expectedLocalDate.day,
    );
    final result = completed
        ? await service.completeTask(
            taskId,
            expectedAccountId: ownerId,
            expectedLocalDate: day,
          )
        : await service.reopenTask(
            taskId,
            expectedAccountId: ownerId,
            expectedLocalDate: day,
          );
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (_syncService != null) unawaited(_syncService.synchronize());
    return const AppResult.success(null);
  }
}

final class _Snapshot implements TodayTaskReadSnapshot {
  _Snapshot(
    this.ownerId,
    Iterable<Task> tasks, {
    Iterable<Task> projectTasks = const <Task>[],
    TaskPlacementNameIndex? names,
  }) : _tasks = List.unmodifiable([
         ...tasks.where(
           (task) =>
               task.accountId == ownerId &&
               !task.isDeleted &&
               task.scheduledDate != null,
         ),
         // A project task shows only with a date and a live project (011).
         ...projectTasks.where(
           (task) =>
               task.accountId == ownerId &&
               !task.isDeleted &&
               task.scheduledDate != null &&
               task.placement != null &&
               names?.forPlacement(task.placement!) != null,
         ),
       ]),
       _names = names;

  @override
  final String ownerId;
  final List<Task> _tasks;
  final TaskPlacementNameIndex? _names;

  @override
  List<TodayTaskReference> project(TodayCalendar calendar) {
    final overdue = TaskReviewQueries.overdue(
      _tasks,
      localDate: DateTime(
        calendar.localDate.year,
        calendar.localDate.month,
        calendar.localDate.day,
      ),
      nowUtc: calendar.nowUtc,
    ).map((task) => task.id).toSet();
    return List.unmodifiable([
      for (var index = 0; index < _tasks.length; index++)
        _reference(_tasks[index], index, overdue),
    ]);
  }

  TodayTaskReference _reference(Task task, int index, Set<String> overdue) {
    final placement = task.placement;
    final names = placement == null ? null : _names?.forPlacement(placement);
    return TodayTaskReference(
      taskId: task.id,
      ownerId: ownerId,
      title: task.title,
      scheduledLocalDate: TodayLocalDate.fromCivil(task.scheduledDate!),
      scheduledMinuteOfDay: task.scheduledTime == null
          ? null
          : task.scheduledTime!.hour * 60 + task.scheduledTime!.minute,
      estimatedDurationMinutes: task.estimatedDurationMinutes,
      isCompleted: task.isCompleted,
      isUrgentImportant: task.quadrant == EisenhowerQuadrant.urgentImportant,
      isOverdue: overdue.contains(task.id),
      ownerOrder: index,
      projectName: names?.project,
      branchName: names?.branch,
    );
  }
}
