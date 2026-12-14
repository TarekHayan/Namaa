import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Read-only adapter exposing Tasks to Focus through [TaskRepository] without
/// any write capability (FR-014).
final class TasksFocusAdapter implements FocusTasksPort {
  const TasksFocusAdapter({
    required TaskRepository repository,
    required CloudSessionPort session,
    TaskPlacementNamesSource? projectNames,
  }) : _repository = repository,
       _session = session,
       _projectNames = projectNames;

  final TaskRepository _repository;
  final CloudSessionPort _session;

  /// Where the names of project tasks come from; without it only standalone
  /// tasks are offered (011).
  final TaskPlacementNamesSource? _projectNames;

  Future<bool> _current(String owner) async =>
      owner.trim().isNotEmpty &&
      (await _session.obtainSyncContext()).valueOrNull?.accountId == owner;

  AppFailure _accountFailure() => AppFailure.recoverable(
    category: AppFailureCategory.authorization,
    messageKey: 'focus.tasks.account',
    occurredAt: DateTime.now().toUtc(),
  );

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) {
    late StreamController<List<FocusTaskOption>> controller;
    StreamSubscription<List<_Row>>? tasksSubscription;
    StreamSubscription<CloudSessionSnapshot>? sessionSubscription;
    var active = true;
    // Each Task list waits on a session check before it is published. A newer
    // list can finish that check first, so only the newest list may publish.
    var latestEmission = 0;

    controller = StreamController<List<FocusTaskOption>>(
      onListen: () async {
        final isCurrent = await _current(owner);
        if (!active || controller.isClosed) return;
        if (!isCurrent) {
          controller.add(const []);
          return;
        }
        sessionSubscription = _session.observeSession().listen((snapshot) {
          if (!active || controller.isClosed) return;
          if (snapshot.accountId != owner ||
              snapshot.status != CloudSessionStatus.signedIn) {
            latestEmission++;
            controller.add(const []);
            unawaited(tasksSubscription?.cancel());
            tasksSubscription = null;
          }
        });
        tasksSubscription = _rows(owner).listen((tasks) async {
          final emission = ++latestEmission;
          if (!active || controller.isClosed) return;
          final current = await _current(owner);
          if (!active || controller.isClosed || emission != latestEmission) {
            return;
          }
          if (!current) {
            controller.add(const []);
            return;
          }
          controller.add(
            List.unmodifiable(
              tasks
                  .where(
                    (row) =>
                        row.task.accountId == owner &&
                        !row.task.isCompleted &&
                        !row.task.isDeleted,
                  )
                  .map((row) => _project(row.task, row.names)),
            ),
          );
        }, onError: controller.addError);
      },
      onCancel: () async {
        active = false;
        await tasksSubscription?.cancel();
        await sessionSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async {
    if (!await _current(owner)) {
      return AppResult.failure(_accountFailure());
    }
    final result = await _repository.readTask(accountId: owner, taskId: taskId);
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (!await _current(owner)) {
      return AppResult.failure(_accountFailure());
    }
    final task = result.valueOrNull;
    if (task == null || task.accountId != owner || task.isDeleted) {
      return const AppResult.success(null);
    }
    TaskPlacementNames? names;
    final placement = task.placement;
    final source = _projectNames;
    if (placement != null && source != null) {
      names = (await source.watch(owner).first).forPlacement(placement);
    }
    return AppResult.success(_project(task, names));
  }

  /// Standalone tasks, then the project tasks of live projects with their
  /// names; emits when any of the three sources changes.
  Stream<List<_Row>> _rows(String owner) {
    final source = _projectNames;
    if (source == null) {
      return _repository
          .watchTasks(owner)
          .map((tasks) => [for (final task in tasks) _Row(task, null)]);
    }
    late StreamController<List<_Row>> controller;
    final subscriptions = <StreamSubscription<Object?>>[];
    List<Task>? standalone;
    List<Task>? projectTasks;
    TaskPlacementNameIndex? index;
    void emit() {
      final plain = standalone;
      final inProjects = projectTasks;
      final names = index;
      if (plain == null || inProjects == null || names == null) return;
      controller.add([
        for (final task in plain) _Row(task, null),
        for (final task in inProjects)
          if (task.placement case final placement?)
            if (names.forPlacement(placement) case final found?)
              _Row(task, found),
      ]);
    }

    controller = StreamController<List<_Row>>(
      onListen: () {
        subscriptions.addAll([
          _repository.watchTasks(owner).listen((tasks) {
            standalone = tasks;
            emit();
          }, onError: controller.addError),
          _repository.watchProjectTasks(owner).listen((tasks) {
            projectTasks = tasks;
            emit();
          }, onError: controller.addError),
          source.watch(owner).listen((value) {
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

  static FocusTaskOption _project(Task task, TaskPlacementNames? names) =>
      FocusTaskOption(
        id: task.id,
        title: task.title,
        scheduledDate: task.scheduledDate,
        scheduledTime: task.scheduledTime,
        doFirst: task.quadrant == EisenhowerQuadrant.urgentImportant,
        estimatedMinutes: task.estimatedDurationMinutes,
        projectName: names?.project,
        branchName: names?.branch,
        focusPlan: switch (task.focusPlan) {
          final plan? => FocusTaskPlan(
            focusMinutes: plan.focusMinutes,
            shortBreakMinutes: plan.shortBreakMinutes,
            longBreakMinutes: plan.longBreakMinutes,
            longBreakEvery: plan.longBreakEvery,
          ),
          null => null,
        },
      );
}

/// A task and, for a project task, the names it is shown with.
final class _Row {
  const _Row(this.task, this.names);

  final Task task;
  final TaskPlacementNames? names;
}
