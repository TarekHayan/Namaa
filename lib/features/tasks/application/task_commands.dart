import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';

export 'package:namma_project/features/tasks/application/task_command_support.dart'
    show IdProvider, InstantProvider, taskCommandFailure;

final class CreateTaskInput {
  const CreateTaskInput({
    required this.title,
    this.description,
    this.scheduledDate,
    this.scheduledTime,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    this.category = TaskCategory.work,
    this.quadrant = EisenhowerQuadrant.urgentImportant,
    this.estimatedDurationMinutes,
    this.focusPlan,
    this.checklistItems = const <ChecklistItem>[],
  });

  final String title;
  final String? description;
  final DateTime? scheduledDate;
  final DateTime? scheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final TaskCategory category;
  final EisenhowerQuadrant quadrant;
  final int? estimatedDurationMinutes;

  /// The task's own focus settings; needs [estimatedDurationMinutes] and may
  /// not be longer than it.
  final TaskFocusPlan? focusPlan;
  final List<ChecklistItem> checklistItems;
}

final class EditTaskInput {
  const EditTaskInput({
    required this.taskId,
    this.title,
    this.description,
    this.clearDescription = false,
    this.scheduledDate,
    this.scheduledTime,
    this.clearScheduledTime = false,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    this.clearTargetDeadline = false,
    this.category,
    this.quadrant,
    this.estimatedDurationMinutes,
    this.clearEstimatedDuration = false,
    this.focusPlan,
    this.clearFocusPlan = false,
  });

  final String taskId;
  final String? title;
  final String? description;
  final bool clearDescription;
  final DateTime? scheduledDate;
  final DateTime? scheduledTime;
  final bool clearScheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final bool clearTargetDeadline;
  final TaskCategory? category;
  final EisenhowerQuadrant? quadrant;
  final int? estimatedDurationMinutes;
  final bool clearEstimatedDuration;

  /// Sets the task's own focus settings. Checked against the duration the
  /// task will have after this edit.
  final TaskFocusPlan? focusPlan;

  /// Removes the task's focus settings.
  final bool clearFocusPlan;
}

/// One step of the checklist as the editor wants it saved. [id] is null for a
/// step that does not exist yet.
final class ChecklistStepInput {
  const ChecklistStepInput({
    this.id,
    required this.text,
    this.completed = false,
  });

  final String? id;
  final String text;
  final bool completed;
}

/// Account-scoped local-first create/edit/move/delete use cases.
final class TaskCommands {
  TaskCommands({
    required TaskRepository repository,
    required CloudSessionPort session,
    InstantProvider? nowUtc,
    InstantProvider? localDate,
    IdProvider? nextTaskId,
    IdProvider? nextOperationId,
    IdProvider? nextChecklistItemId,
  }) : _repository = repository,
       _session = session,
       _nowUtc = nowUtc ?? systemUtcNow,
       _localDate = localDate ?? _systemLocalDate,
       _nextTaskId = nextTaskId ?? newUuidV4,
       _nextOperationId = nextOperationId ?? newUuidV4,
       _nextChecklistItemId = nextChecklistItemId ?? newUuidV4;

  final TaskRepository _repository;
  final CloudSessionPort _session;
  final InstantProvider _nowUtc;
  final InstantProvider _localDate;
  final IdProvider _nextTaskId;
  final IdProvider _nextOperationId;
  final IdProvider _nextChecklistItemId;

  Future<AppResult<Task>> createTask(
    CreateTaskInput input, {
    String? expectedAccountId,
  }) async {
    final titleFailure = _validateTitle(input.title);
    if (titleFailure != null) {
      return AppResult<Task>.failure(titleFailure);
    }
    final contextResult = await _session.obtainSyncContext();
    final context = contextResult.valueOrNull;
    if (context == null) {
      return AppResult<Task>.failure(
        contextResult.failureOrNull ?? taskSignInFailure(_nowUtc()),
      );
    }
    if (expectedAccountId != null && context.accountId != expectedAccountId) {
      return AppResult<Task>.failure(taskSignInFailure(_nowUtc()));
    }
    final now = _nowUtc();
    try {
      final scheduledDate = input.scheduledDate ?? _localDate();
      _requireDeadlineAfterStart(
        scheduledDate,
        input.scheduledTime,
        input.targetDeadline,
      );
      _requireFocusPlanFits(input.focusPlan, input.estimatedDurationMinutes);
      final task = Task.create(
        id: _nextTaskId(),
        accountId: context.accountId,
        title: input.title,
        description: input.description,
        scheduledDate: scheduledDate,
        scheduledTime: input.scheduledTime,
        targetDeadline: input.targetDeadline,
        targetDeadlineUtcOffsetMinutes: input.targetDeadlineUtcOffsetMinutes,
        category: input.category,
        quadrant: input.quadrant,
        estimatedDurationMinutes: input.estimatedDurationMinutes,
        focusPlan: input.focusPlan,
        checklistItems: input.checklistItems,
        createdAt: now,
      );
      return _commit(task, ChangeKind.create, now);
    } on ArgumentError catch (error) {
      return AppResult<Task>.failure(_validationFailure(now, error));
    }
  }

  Future<AppResult<Task>> editTask(
    EditTaskInput input, {
    String? expectedAccountId,
  }) async {
    final title = input.title;
    if (title != null) {
      final titleFailure = _validateTitle(title);
      if (titleFailure != null) {
        return AppResult<Task>.failure(titleFailure);
      }
    }
    return _changeExisting(
      input.taskId,
      (task, now) => _applyEdit(task, input, now),
      expectedAccountId: expectedAccountId,
    );
  }

  /// Creates a task and its whole checklist as one local write (one task
  /// row, one outbox operation), so a failure leaves nothing saved.
  Future<AppResult<Task>> createTaskWithChecklist(
    CreateTaskInput input,
    List<ChecklistStepInput> steps, {
    String? expectedAccountId,
  }) {
    final stepFailure = _validateSteps(steps);
    if (stepFailure != null) {
      return Future<AppResult<Task>>.value(
        AppResult<Task>.failure(stepFailure),
      );
    }
    return createTask(
      CreateTaskInput(
        title: input.title,
        description: input.description,
        scheduledDate: input.scheduledDate,
        scheduledTime: input.scheduledTime,
        targetDeadline: input.targetDeadline,
        targetDeadlineUtcOffsetMinutes: input.targetDeadlineUtcOffsetMinutes,
        category: input.category,
        quadrant: input.quadrant,
        estimatedDurationMinutes: input.estimatedDurationMinutes,
        focusPlan: input.focusPlan,
        checklistItems: [
          for (var index = 0; index < steps.length; index += 1)
            ChecklistItem(
              id: _nextChecklistItemId(),
              text: steps[index].text.trim(),
              completed: steps[index].completed,
              order: index,
            ),
        ],
      ),
      expectedAccountId: expectedAccountId,
    );
  }

  /// Applies the field edits and the checklist diff (steps removed, added,
  /// retexted, checked) to one task as a single local write: one
  /// transaction, one outbox operation. Any failure writes nothing.
  Future<AppResult<Task>> editTaskWithChecklist(
    EditTaskInput input,
    List<ChecklistStepInput> steps, {
    String? expectedAccountId,
  }) async {
    final title = input.title;
    if (title != null) {
      final titleFailure = _validateTitle(title);
      if (titleFailure != null) {
        return AppResult<Task>.failure(titleFailure);
      }
    }
    final stepFailure = _validateSteps(steps);
    if (stepFailure != null) {
      return AppResult<Task>.failure(stepFailure);
    }
    return _changeExisting(
      input.taskId,
      (task, now) => _applySteps(_applyEdit(task, input, now), steps, now),
      expectedAccountId: expectedAccountId,
    );
  }

  Task _applyEdit(Task task, EditTaskInput input, DateTime now) {
    final scheduledDate = input.scheduledDate;
    var scheduledTime = input.clearScheduledTime
        ? null
        : input.scheduledTime ?? task.scheduledTime;
    if (scheduledDate != null &&
        scheduledTime != null &&
        input.scheduledTime == null) {
      // A kept time of day follows the task to its new date.
      scheduledTime = DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledTime.hour,
        scheduledTime.minute,
      );
    }
    final deadline = input.clearTargetDeadline
        ? null
        : input.targetDeadline ?? task.targetDeadline;
    final effectiveDate = scheduledDate ?? task.scheduledDate;
    final unchanged =
        effectiveDate == task.scheduledDate &&
        scheduledTime == task.scheduledTime &&
        deadline == task.targetDeadline;
    // A stored task with an older, impossible deadline still loads and can be
    // edited in other ways; the rule applies when the dates change.
    if (!unchanged) {
      _requireDeadlineAfterStart(effectiveDate, scheduledTime, deadline);
    }
    final duration = input.clearEstimatedDuration
        ? null
        : input.estimatedDurationMinutes ?? task.estimatedDurationMinutes;
    TaskFocusPlan? focusPlan;
    if (input.clearFocusPlan) {
      focusPlan = null;
    } else if (input.focusPlan != null) {
      // An explicit plan must fit the duration the task ends up with.
      _requireFocusPlanFits(input.focusPlan, duration);
      focusPlan = input.focusPlan;
    } else {
      // A kept plan follows the duration: cleared removes it, lowered below
      // the focus length lowers the focus length to it (2026-12-13).
      focusPlan = TaskRules.reconcileFocusPlan(
        plan: task.focusPlan,
        durationMinutes: duration,
      ).plan;
    }
    return task.copyWith(
      title: input.title,
      description: input.clearDescription
          ? null
          : input.description ?? task.description,
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      targetDeadline: input.clearTargetDeadline
          ? null
          : input.targetDeadline ?? task.targetDeadline,
      targetDeadlineUtcOffsetMinutes: input.clearTargetDeadline
          ? null
          : input.targetDeadlineUtcOffsetMinutes ??
                task.targetDeadlineUtcOffsetMinutes,
      category: input.category,
      quadrant: input.quadrant,
      estimatedDurationMinutes: input.clearEstimatedDuration
          ? null
          : input.estimatedDurationMinutes ?? task.estimatedDurationMinutes,
      focusPlan: focusPlan,
      updatedAt: now,
    );
  }

  /// Brings the task's checklist in line with [steps]: steps missing from
  /// the list are removed, steps without an id are appended, the rest keep
  /// their identity and order and take the new text and check state.
  Task _applySteps(Task task, List<ChecklistStepInput> steps, DateTime now) {
    final byId = {for (final item in task.checklistItems) item.id: item};
    final result = <ChecklistItem>[];
    var nextOrder = task.checklistItems.isEmpty
        ? 0
        : task.checklistItems
                  .map((item) => item.order)
                  .reduce((left, right) => left > right ? left : right) +
              1;
    final added = <ChecklistItem>[];
    for (final step in steps) {
      final id = step.id?.trim();
      if (id == null) {
        added.add(
          ChecklistItem.create(
            id: _nextChecklistItemId(),
            text: step.text,
            order: nextOrder,
          ).setCompleted(step.completed),
        );
        nextOrder += 1;
        continue;
      }
      if (!byId.containsKey(id)) throw const _ChecklistItemNotFound();
    }
    for (final step in steps) {
      final id = step.id?.trim();
      if (id == null) continue;
      final edited = byId[id]!.editText(step.text);
      // Only a step is ticked by hand; a group's done state is derived.
      result.add(edited.isStep ? edited.setCompleted(step.completed) : edited);
    }
    result.sort((left, right) => left.order.compareTo(right.order));
    // What hung under a removed group or step goes with it.
    final kept = {for (final item in result) item.id};
    var dropped = true;
    while (dropped) {
      dropped = false;
      result.removeWhere((item) {
        final parent = item.parentId;
        final orphan = parent != null && !kept.contains(parent);
        if (orphan) {
          kept.remove(item.id);
          dropped = true;
        }
        return orphan;
      });
    }
    return task.copyWith(
      checklistItems: <ChecklistItem>[...result, ...added],
      updatedAt: now,
    );
  }

  AppFailure? _validateSteps(List<ChecklistStepInput> steps) {
    for (final step in steps) {
      final failure = _validateChecklistText(step.text);
      if (failure != null) return failure;
    }
    return null;
  }

  Future<AppResult<Task>> moveTask({
    required String taskId,
    required EisenhowerQuadrant quadrant,
    String? expectedAccountId,
  }) => _changeExisting(
    taskId,
    (task, now) => task.copyWith(quadrant: quadrant, updatedAt: now),
    expectedAccountId: expectedAccountId,
  );

  /// Adds a step to a task. A Mind Map linked to the task passes the new
  /// idea's [itemId], its [kind] and the [parentId] it sits under, so the
  /// step and the idea share one id.
  Future<AppResult<Task>> addChecklistItem({
    required String taskId,
    required String text,
    String? expectedAccountId,
    String? itemId,
    ChecklistItemKind kind = ChecklistItemKind.step,
    String? parentId,
  }) {
    final validation = _validateChecklistText(text);
    if (validation != null) {
      return Future<AppResult<Task>>.value(AppResult<Task>.failure(validation));
    }
    return _changeExisting(
      taskId,
      (task, now) => task.addChecklistItem(
        id: itemId ?? _nextChecklistItemId(),
        text: text,
        updatedAt: now,
        kind: kind,
        parentId: parentId,
      ),
      expectedAccountId: expectedAccountId,
    );
  }

  Future<AppResult<Task>> editChecklistItem({
    required String taskId,
    required String itemId,
    required String text,
    String? expectedAccountId,
  }) {
    final validation = _validateChecklistText(text);
    if (validation != null) {
      return Future<AppResult<Task>>.value(AppResult<Task>.failure(validation));
    }
    return _changeExisting(taskId, (task, now) {
      _requireChecklistItem(task, itemId);
      return task.editChecklistItem(itemId: itemId, text: text, updatedAt: now);
    }, expectedAccountId: expectedAccountId);
  }

  Future<AppResult<Task>> setChecklistItemCompleted({
    required String taskId,
    required String itemId,
    required bool completed,
    String? expectedAccountId,
  }) => _changeExisting(taskId, (task, now) {
    _requireChecklistItem(task, itemId);
    return task.setChecklistItemCompleted(
      itemId: itemId,
      completed: completed,
      updatedAt: now,
    );
  }, expectedAccountId: expectedAccountId);

  /// Moves a step, group or note under another group of the same task.
  Future<AppResult<Task>> moveChecklistItem({
    required String taskId,
    required String itemId,
    required String? parentId,
    String? expectedAccountId,
  }) => _changeExisting(taskId, (task, now) {
    _requireChecklistItem(task, itemId);
    return task.moveChecklistItem(
      itemId: itemId,
      parentId: parentId,
      updatedAt: now,
    );
  }, expectedAccountId: expectedAccountId);

  Future<AppResult<Task>> removeChecklistItem({
    required String taskId,
    required String itemId,
    String? expectedAccountId,
  }) => _changeExisting(taskId, (task, now) {
    _requireChecklistItem(task, itemId);
    return task.removeChecklistItem(itemId: itemId, updatedAt: now);
  }, expectedAccountId: expectedAccountId);

  Future<AppResult<void>> deleteTask(
    String taskId, {
    String? expectedAccountId,
  }) async {
    final changed = await _changeExisting(
      taskId,
      (task, now) => task.markDeleted(now),
      kind: ChangeKind.delete,
      expectedAccountId: expectedAccountId,
    );
    final failure = changed.failureOrNull;
    return failure == null
        ? AppResult<void>.success(null)
        : AppResult<void>.failure(failure);
  }

  Future<AppResult<Task>> _changeExisting(
    String taskId,
    Task Function(Task task, DateTime now) change, {
    ChangeKind kind = ChangeKind.update,
    String? expectedAccountId,
  }) async {
    final contextResult = await _session.obtainSyncContext();
    final context = contextResult.valueOrNull;
    if (context == null) {
      return AppResult<Task>.failure(
        contextResult.failureOrNull ?? taskSignInFailure(_nowUtc()),
      );
    }
    if (expectedAccountId != null && context.accountId != expectedAccountId) {
      return AppResult<Task>.failure(taskSignInFailure(_nowUtc()));
    }
    // The aggregate must be read and written under the same repository lock.
    // Otherwise simultaneous checklist edits can each overwrite the other's
    // copy of the parent Task (and its owned checklist payload).
    return _repository.runInTransaction(() async {
      final read = await _repository.readTask(
        accountId: context.accountId,
        taskId: taskId,
      );
      final readFailure = read.failureOrNull;
      if (readFailure != null) {
        return AppResult<Task>.failure(readFailure);
      }
      final task = read.valueOrNull;
      if (task == null ||
          task.accountId != context.accountId ||
          task.isDeleted) {
        return AppResult<Task>.failure(taskNotFoundFailure(_nowUtc()));
      }
      final requestedNow = _nowUtc();
      final now = advancedVersionInstant(requestedNow, task.updatedAt);
      try {
        return await _commit(change(task, now), kind, now);
      } on _ChecklistItemNotFound {
        return AppResult<Task>.failure(_checklistNotFoundFailure(now));
      } on ArgumentError catch (error) {
        return AppResult<Task>.failure(_validationFailure(now, error));
      }
    });
  }

  Future<AppResult<Task>> _commit(
    Task task,
    ChangeKind kind,
    DateTime queuedAt,
  ) async {
    final currentSession = await _session.obtainSyncContext();
    if (currentSession.valueOrNull?.accountId != task.accountId) {
      return AppResult<Task>.failure(taskSignInFailure(_nowUtc()));
    }
    final result = await _repository.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: _nextOperationId(),
        kind: kind,
        queuedAt: queuedAt,
      ),
    );
    final failure = result.failureOrNull;
    return failure == null
        ? AppResult<Task>.success(task)
        : AppResult<Task>.failure(failure);
  }

  AppFailure? _validateTitle(String title) => title.trim().isEmpty
      ? taskCommandFailure(
          category: AppFailureCategory.validation,
          messageKey: 'tasks.validation.title_required',
          occurredAt: _nowUtc(),
        )
      : null;

  AppFailure? _validateChecklistText(String text) => text.trim().isEmpty
      ? taskCommandFailure(
          category: AppFailureCategory.validation,
          messageKey: 'tasks.validation.checklist_text_required',
          occurredAt: _nowUtc(),
        )
      : null;

  static void _requireDeadlineAfterStart(
    DateTime scheduledDate,
    DateTime? scheduledTime,
    DateTime? deadline,
  ) {
    if (!TaskRules.isDeadlineAfterStart(
      scheduledDate: scheduledDate,
      scheduledTime: scheduledTime,
      deadline: deadline,
    )) {
      throw ArgumentError.value(
        deadline,
        'targetDeadline',
        'must be after the start',
      );
    }
  }

  static void _requireFocusPlanFits(TaskFocusPlan? plan, int? durationMinutes) {
    if (!TaskRules.isFocusPlanValid(
      plan: plan,
      durationMinutes: durationMinutes,
    )) {
      throw ArgumentError.value(
        plan,
        'focusPlan',
        'needs an estimated duration of at least the focus length',
      );
    }
  }

  static void _requireChecklistItem(Task task, String itemId) {
    final normalizedId = itemId.trim();
    if (normalizedId.isEmpty ||
        !task.checklistItems.any((item) => item.id == normalizedId)) {
      throw const _ChecklistItemNotFound();
    }
  }

  static AppFailure _validationFailure(DateTime now, ArgumentError error) =>
      taskCommandFailure(
        category: AppFailureCategory.validation,
        messageKey: 'tasks.validation.invalid_value',
        occurredAt: now,
        technicalCause: error.name,
      );

  static AppFailure _checklistNotFoundFailure(DateTime now) =>
      taskCommandFailure(
        category: AppFailureCategory.notFound,
        messageKey: 'tasks.error.checklist_not_found',
        occurredAt: now,
      );

  static DateTime _systemLocalDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }
}

final class _ChecklistItemNotFound implements Exception {
  const _ChecklistItemNotFound();
}
