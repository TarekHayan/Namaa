import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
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
}

final class EditTaskInput {
  const EditTaskInput({
    required this.taskId,
    this.title,
    this.description,
    this.clearDescription = false,
    this.scheduledDate,
    this.clearScheduledDate = false,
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

  /// Removes the date (and with it the time of day). Valid only for a task
  /// that sits in a project; a standalone task always has a date.
  final bool clearScheduledDate;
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

/// Account-scoped local-first create/edit/move/delete use cases.
final class TaskCommands {
  TaskCommands({
    required TaskRepository repository,
    required CloudSessionPort session,
    InstantProvider? nowUtc,
    InstantProvider? localDate,
    IdProvider? nextTaskId,
    IdProvider? nextOperationId,
  }) : _repository = repository,
       _session = session,
       _nowUtc = nowUtc ?? systemUtcNow,
       _localDate = localDate ?? _systemLocalDate,
       _nextTaskId = nextTaskId ?? newUuidV4,
       _nextOperationId = nextOperationId ?? newUuidV4;

  final TaskRepository _repository;
  final CloudSessionPort _session;
  final InstantProvider _nowUtc;
  final InstantProvider _localDate;
  final IdProvider _nextTaskId;
  final IdProvider _nextOperationId;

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

  Task _applyEdit(Task task, EditTaskInput input, DateTime now) {
    if (input.clearScheduledDate &&
        (task.placement == null || input.scheduledDate != null)) {
      throw ArgumentError.value(
        input.clearScheduledDate,
        'clearScheduledDate',
        'is valid only for a placed task, without a new date',
      );
    }
    final scheduledDate = input.scheduledDate;
    var scheduledTime = input.clearScheduledTime || input.clearScheduledDate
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
    final effectiveDate = input.clearScheduledDate
        ? null
        : scheduledDate ?? task.scheduledDate;
    final unchanged =
        effectiveDate == task.scheduledDate &&
        scheduledTime == task.scheduledTime &&
        deadline == task.targetDeadline;
    // A stored task with an older, impossible deadline still loads and can be
    // edited in other ways; the rule applies when the dates change.
    if (!unchanged && effectiveDate != null) {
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
      scheduledDate: effectiveDate,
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

  Future<AppResult<Task>> moveTask({
    required String taskId,
    required EisenhowerQuadrant quadrant,
    String? expectedAccountId,
  }) => _changeExisting(
    taskId,
    (task, now) => task.copyWith(quadrant: quadrant, updatedAt: now),
    expectedAccountId: expectedAccountId,
  );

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
    // Otherwise simultaneous edits can each overwrite the other's copy of the
    // Task.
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

  static AppFailure _validationFailure(DateTime now, ArgumentError error) =>
      taskCommandFailure(
        category: AppFailureCategory.validation,
        messageKey: 'tasks.validation.invalid_value',
        occurredAt: now,
        technicalCause: error.name,
      );

  static DateTime _systemLocalDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }
}
