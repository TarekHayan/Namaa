library;

import 'dart:async';

import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's non-deleted standalone and project tasks for the read-only
/// overview.
final class TasksOverviewAdapter implements OverviewTasksPort {
  const TasksOverviewAdapter(this._repository);

  final TaskRepository _repository;

  @override
  Stream<List<OverviewTask>> watchTasks(String ownerId) {
    late StreamController<List<OverviewTask>> controller;
    StreamSubscription<List<Task>>? standaloneSub;
    StreamSubscription<List<Task>>? projectSub;
    List<Task>? standalone;
    List<Task>? project;
    var stopped = false;

    void emit() {
      final a = standalone;
      final b = project;
      if (stopped || a == null || b == null) return;
      final seen = <String>{};
      final combined = <OverviewTask>[];
      for (final task in [...a, ...b]) {
        if (task.accountId != ownerId || task.isDeleted || !seen.add(task.id)) {
          continue;
        }
        combined.add(_mapTask(task));
      }
      controller.add(List.unmodifiable(combined));
    }

    void fail(Object error, StackTrace stack) {
      if (stopped) return;
      stopped = true;
      controller.addError(error, stack);
      unawaited(standaloneSub?.cancel());
      unawaited(projectSub?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<List<OverviewTask>>(
      onListen: () {
        standaloneSub = _repository.watchTasks(ownerId).listen((value) {
          standalone = value;
          emit();
        }, onError: fail);
        projectSub = _repository.watchProjectTasks(ownerId).listen((value) {
          project = value;
          emit();
        }, onError: fail);
      },
      onCancel: () async {
        stopped = true;
        await standaloneSub?.cancel();
        await projectSub?.cancel();
      },
    );
    return controller.stream;
  }

  static OverviewTask _mapTask(Task task) => OverviewTask(
    id: task.id,
    title: task.title,
    scheduledDate: task.scheduledDate,
    scheduledMinuteOfDay: task.scheduledTime == null
        ? null
        : task.scheduledTime!.hour * 60 + task.scheduledTime!.minute,
    isCompleted: task.isCompleted,
    priority: switch (task.quadrant) {
      EisenhowerQuadrant.urgentImportant => OverviewPriority.doFirst,
      EisenhowerQuadrant.notUrgentImportant => OverviewPriority.schedule,
      EisenhowerQuadrant.urgentNotImportant => OverviewPriority.delegate,
      EisenhowerQuadrant.notUrgentNotImportant => OverviewPriority.eliminate,
    },
    completedAtUtc: task.completedAt,
    createdAtUtc: task.createdAt,
    deadlineUtc: task.targetDeadline,
    projectId: task.placement?.projectId,
  );
}
