import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/checklist_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../application/map_task_link_port.dart';

final class TasksMapLinkAdapter implements MapTaskLinkPort {
  const TasksMapLinkAdapter({
    required TaskRepository repository,
    required TaskCompletionService completionService,
    required TaskCommands commands,
    required CloudSessionPort session,
    TaskSyncService? syncService,
  }) : _repository = repository,
       _completionService = completionService,
       _commands = commands,
       _session = session,
       _syncService = syncService;

  final TaskRepository _repository;
  final TaskCompletionService _completionService;
  final TaskCommands _commands;
  final CloudSessionPort _session;
  final TaskSyncService? _syncService;

  Future<bool> _current(String owner) async =>
      (await _session.obtainSyncContext()).valueOrNull?.accountId == owner;

  AppFailure _accountFailure() => AppFailure.recoverable(
    category: AppFailureCategory.authorization,
    messageKey: 'mind_maps.error.account',
    occurredAt: DateTime.now().toUtc(),
  );

  @override
  Future<AppResult<void>> ensurePickerReady(String expectedOwner) async {
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    final sync = _syncService;
    if (sync != null && !sync.isReadyForAccount(expectedOwner)) {
      final result = await sync.synchronizeOnTasksEntry();
      if (result.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
    }
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    return AppResult.success(null);
  }

  @override
  Stream<List<MapLinkedTask>> watchAccessibleTasks(String expectedOwner) {
    late StreamController<List<MapLinkedTask>> controller;
    StreamSubscription<List<Task>>? tasksSubscription;
    StreamSubscription<CloudSessionSnapshot>? sessionSubscription;
    var active = true;
    // Each Task list waits on a session check before it is published. A newer
    // list can finish that check first, so only the newest list may publish.
    var latestEmission = 0;
    controller = StreamController<List<MapLinkedTask>>(
      onListen: () async {
        if (!await _current(expectedOwner) || !active) {
          controller.add(const []);
          return;
        }
        sessionSubscription = _session.observeSession().listen((snapshot) {
          if (snapshot.accountId != expectedOwner ||
              snapshot.status != CloudSessionStatus.signedIn) {
            controller.add(const []);
            unawaited(tasksSubscription?.cancel());
            tasksSubscription = null;
          }
        });
        tasksSubscription = _repository.watchTasks(expectedOwner).listen((
          tasks,
        ) async {
          final emission = ++latestEmission;
          if (!active) return;
          final current = await _current(expectedOwner);
          if (!active || emission != latestEmission) return;
          if (!current) {
            controller.add(const []);
            return;
          }
          controller.add(
            List.unmodifiable(
              tasks
                  .where(
                    (task) =>
                        task.accountId == expectedOwner && !task.isDeleted,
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
  Future<AppResult<MapLinkedTask>> readLinkedTask(
    String expectedOwner,
    String taskId,
  ) async {
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    final result = await _repository.readTask(
      accountId: expectedOwner,
      taskId: taskId,
    );
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    final task = result.valueOrNull;
    return AppResult.success(
      task == null || task.accountId != expectedOwner || task.isDeleted
          ? MapLinkedTask.unavailable(taskId)
          : _project(task),
    );
  }

  @override
  Future<AppResult<void>> complete(String expectedOwner, String taskId) =>
      _change(expectedOwner, taskId, true);

  @override
  Future<AppResult<void>> reopen(String expectedOwner, String taskId) =>
      _change(expectedOwner, taskId, false);

  Future<AppResult<void>> _change(
    String owner,
    String taskId,
    bool complete,
  ) async {
    if (!await _current(owner)) return AppResult.failure(_accountFailure());
    final result = complete
        ? await _completionService.completeTask(
            taskId,
            expectedAccountId: owner,
          )
        : await _completionService.reopenTask(taskId, expectedAccountId: owner);
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (!await _current(owner)) return AppResult.failure(_accountFailure());
    if (_syncService != null) unawaited(_syncService.synchronize());
    return AppResult.success(null);
  }

  @override
  Future<AppResult<void>> setStepCompleted(
    String expectedOwner,
    String taskId,
    String stepId, {
    required bool completed,
  }) => _changeStep(
    expectedOwner,
    () => _commands.setChecklistItemCompleted(
      taskId: taskId,
      itemId: stepId,
      completed: completed,
      expectedAccountId: expectedOwner,
    ),
  );

  @override
  Future<AppResult<void>> renameStep(
    String expectedOwner,
    String taskId,
    String stepId,
    String text,
  ) => _changeStep(
    expectedOwner,
    () => _commands.editChecklistItem(
      taskId: taskId,
      itemId: stepId,
      text: text,
      expectedAccountId: expectedOwner,
    ),
  );

  @override
  Future<AppResult<String>> createTaskFromMap(
    String expectedOwner,
    String title,
    List<MapStepDraft> steps,
  ) async {
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    final result = await _commands.createTask(
      CreateTaskInput(
        title: title,
        checklistItems: [
          for (final (index, step) in steps.indexed)
            ChecklistItem(
              id: step.id,
              text: step.text.trim(),
              completed: false,
              order: index,
              kind: _kindOf(step.kind),
              parentId: step.parentId,
            ),
        ],
      ),
      expectedAccountId: expectedOwner,
    );
    final task = result.valueOrNull;
    if (task == null) return AppResult.failure(result.failureOrNull!);
    if (!await _current(expectedOwner)) {
      return AppResult.failure(_accountFailure());
    }
    if (_syncService != null) unawaited(_syncService.synchronize());
    return AppResult.success(task.id);
  }

  @override
  Future<AppResult<void>> addStep(
    String expectedOwner,
    String taskId,
    MapStepDraft step,
  ) => _changeStep(
    expectedOwner,
    () => _commands.addChecklistItem(
      taskId: taskId,
      text: step.text,
      itemId: step.id,
      kind: _kindOf(step.kind),
      parentId: step.parentId,
      expectedAccountId: expectedOwner,
    ),
  );

  @override
  Future<AppResult<void>> removeStep(
    String expectedOwner,
    String taskId,
    String stepId,
  ) => _changeStep(
    expectedOwner,
    () => _commands.removeChecklistItem(
      taskId: taskId,
      itemId: stepId,
      expectedAccountId: expectedOwner,
    ),
  );

  @override
  Future<AppResult<void>> moveStep(
    String expectedOwner,
    String taskId,
    String stepId,
    String? parentId,
  ) => _changeStep(
    expectedOwner,
    () => _commands.moveChecklistItem(
      taskId: taskId,
      itemId: stepId,
      parentId: parentId,
      expectedAccountId: expectedOwner,
    ),
  );

  static ChecklistItemKind _kindOf(MapLinkedStepKind kind) => switch (kind) {
    MapLinkedStepKind.step => ChecklistItemKind.step,
    MapLinkedStepKind.group => ChecklistItemKind.group,
    MapLinkedStepKind.note => ChecklistItemKind.note,
  };

  static MapLinkedStepKind _linkedKindOf(ChecklistItemKind kind) =>
      switch (kind) {
        ChecklistItemKind.step => MapLinkedStepKind.step,
        ChecklistItemKind.group => MapLinkedStepKind.group,
        ChecklistItemKind.note => MapLinkedStepKind.note,
      };

  Future<AppResult<void>> _changeStep(
    String owner,
    Future<AppResult<Task>> Function() change,
  ) async {
    if (!await _current(owner)) return AppResult.failure(_accountFailure());
    final result = await change();
    if (result.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (!await _current(owner)) return AppResult.failure(_accountFailure());
    if (_syncService != null) unawaited(_syncService.synchronize());
    return AppResult.success(null);
  }

  static MapLinkedTask _project(Task task) {
    // Tree order: a parent comes before the entries under it, and a group's
    // done state is derived from the steps under it.
    final tree = ChecklistTree(task.checklistItems);
    final steps = <ChecklistItem>[];
    void walk(String? parentId) {
      for (final item in tree.childrenOf(parentId)) {
        steps.add(item);
        walk(item.id);
      }
    }

    walk(null);
    return MapLinkedTask.available(
      id: task.id,
      title: task.title,
      completed: task.isCompleted,
      completionChangedAt: task.completionChangedAt,
      steps: [
        for (final step in steps)
          MapLinkedStep(
            id: step.id,
            text: step.text,
            completed: tree.isDone(step),
            kind: _linkedKindOf(step.kind),
            parentId: step.parentId,
          ),
      ],
    );
  }
}
