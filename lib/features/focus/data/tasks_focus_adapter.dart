import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Read-only adapter exposing Tasks to Focus through [TaskRepository] without
/// any write capability (FR-014).
final class TasksFocusAdapter implements FocusTasksPort {
  const TasksFocusAdapter({
    required TaskRepository repository,
    required CloudSessionPort session,
  }) : _repository = repository,
       _session = session;

  final TaskRepository _repository;
  final CloudSessionPort _session;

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
    StreamSubscription<List<Task>>? tasksSubscription;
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
        tasksSubscription = _repository.watchTasks(owner).listen((tasks) async {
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
                    (task) =>
                        task.accountId == owner &&
                        !task.isCompleted &&
                        !task.isDeleted,
                  )
                  .map(_project),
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
    return AppResult.success(_project(task));
  }

  static FocusTaskOption _project(Task task) => FocusTaskOption(
    id: task.id,
    title: task.title,
    scheduledDate: task.scheduledDate,
    scheduledTime: task.scheduledTime,
    doFirst: task.quadrant == EisenhowerQuadrant.urgentImportant,
    estimatedMinutes: task.estimatedDurationMinutes,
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
