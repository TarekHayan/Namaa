import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_review_queries.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';
import 'package:namma_project/features/tasks/presentation/task_defaults.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

/// Presentation controller over the single repository-owned Task stream.
final class TasksCubit extends Cubit<TasksState> {
  TasksCubit({
    required TaskRepository repository,
    required TaskCommands commands,
    required TaskCompletionService completionService,
    required AwardLedgerPort awardLedger,
    required DateTime Function() localDate,
    DateTime Function()? nowUtc,
    TaskSyncService? syncService,
    TaskPlacementNamesSource? projectNames,
  }) : _repository = repository,
       _commands = commands,
       _completionService = completionService,
       _awardLedger = awardLedger,
       _localDate = localDate,
       _nowUtc = nowUtc ?? _systemUtcNow,
       _syncService = syncService,
       _projectNames = projectNames,
       super(const TasksInitial()) {
    _syncSubscription = syncService?.snapshots.listen(_onSyncSnapshot);
  }

  final TaskRepository _repository;
  final TaskCommands _commands;
  final TaskCompletionService _completionService;
  final AwardLedgerPort _awardLedger;
  final DateTime Function() _localDate;
  final DateTime Function() _nowUtc;
  final TaskSyncService? _syncService;

  /// Where the names of project tasks come from (011). Without it the list
  /// shows standalone tasks only.
  final TaskPlacementNamesSource? _projectNames;

  StreamSubscription<List<Task>>? _tasksSubscription;
  StreamSubscription<List<Task>>? _projectTasksSubscription;
  StreamSubscription<TaskPlacementNameIndex>? _namesSubscription;
  List<Task> _projectTasks = const [];
  TaskPlacementNameIndex _names = TaskPlacementNameIndex.empty;
  StreamSubscription<List<TaskConflictRecord>>? _conflictsSubscription;
  StreamSubscription<List<TaskCompletionAward>>? _awardsSubscription;
  StreamSubscription<TaskSyncSnapshot>? _syncSubscription;
  Timer? _dayChangeTimer;
  bool _isPaused = false;
  List<TaskConflictView> _latestConflicts = const [];
  List<TaskCompletionAward> _latestAwards = const [];
  String? _accountId;

  Future<void> load(String accountId) async {
    if (_accountId == accountId &&
        _tasksSubscription != null &&
        state is! TasksFailure) {
      if (_dayChangeTimer == null) _scheduleDayChange();
      return;
    }
    _accountId = accountId;
    await _tasksSubscription?.cancel();
    await _conflictsSubscription?.cancel();
    await _awardsSubscription?.cancel();
    await _projectTasksSubscription?.cancel();
    await _namesSubscription?.cancel();
    _projectTasksSubscription = null;
    _namesSubscription = null;
    _projectTasks = const [];
    _names = TaskPlacementNameIndex.empty;
    _dayChangeTimer?.cancel();
    _latestConflicts = const [];
    _latestAwards = const [];
    emit(const TasksLoading());
    _conflictsSubscription = _repository
        .watchConflicts(accountId)
        .listen(
          _onConflicts,
          onError: (Object error, StackTrace stackTrace) {
            final current = state;
            if (current is TasksReady) {
              emit(
                current.copyWith(
                  syncStatus: TasksSyncStatus.recoverableFailure,
                ),
              );
            }
          },
        );
    _awardsSubscription = _awardLedger
        .watchAwards(accountId)
        .listen(_onAwards, onError: _onObservedDataError);
    _tasksSubscription = _repository
        .watchTasks(accountId)
        .listen(_onTasks, onError: _onObservedDataError);
    final names = _projectNames;
    if (names != null) {
      _projectTasksSubscription = _repository
          .watchProjectTasks(accountId)
          .listen(_onProjectTasks, onError: _onObservedDataError);
      _namesSubscription = names
          .watch(accountId)
          .listen(_onNames, onError: _onObservedDataError);
    }
    _scheduleDayChange();
    await _syncService?.synchronizeOnTasksEntry();
  }

  Future<AppResult<Task>> createTask(CreateTaskInput input) =>
      _saveAndSync(_commands.createTask(input, expectedAccountId: _accountId));

  /// Saves a task with only a title and the defaults ([TaskDefaults]), on the
  /// day the lists were last projected for. The matrix gives the
  /// [quadrant] of the part it adds to.
  Future<AppResult<Task>> quickAddTask(
    String title, {
    EisenhowerQuadrant quadrant = TaskDefaults.quadrant,
  }) {
    final current = state;
    return createTask(
      CreateTaskInput(
        title: title,
        scheduledDate: current is TasksReady ? current.today : null,
        category: TaskDefaults.category,
        quadrant: quadrant,
      ),
    );
  }

  Future<AppResult<Task>> editTask(EditTaskInput input) =>
      _saveAndSync(_commands.editTask(input, expectedAccountId: _accountId));

  Future<AppResult<Task>> moveTask({
    required String taskId,
    required EisenhowerQuadrant quadrant,
  }) => _saveAndSync(
    _commands.moveTask(
      taskId: taskId,
      quadrant: quadrant,
      expectedAccountId: _accountId,
    ),
  );

  Future<AppResult<void>> deleteTask(String taskId) =>
      _saveAndSync(_commands.deleteTask(taskId, expectedAccountId: _accountId));

  Future<AppResult<Task>> completeTask(String taskId) => _saveAndSync(
    _completionService.completeTask(taskId, expectedAccountId: _accountId),
  );

  Future<AppResult<Task>> reopenTask(String taskId) => _saveAndSync(
    _completionService.reopenTask(taskId, expectedAccountId: _accountId),
  );

  Future<AppResult<T>> _saveAndSync<T>(Future<AppResult<T>> write) async {
    final result = await write;
    final service = _syncService;
    if (result.failureOrNull == null && service != null) {
      unawaited(service.synchronize());
    }
    return result;
  }

  void resume() {
    _isPaused = false;
    final current = state;
    if (current is TasksReady) {
      _emitProjection(current);
    }
    if (_accountId != null) _scheduleDayChange();
    final service = _syncService;
    if (service != null) {
      unawaited(service.synchronize());
    }
  }

  /// Projects the lists again for the current day and instant, for example
  /// after a completion was refused because the day had changed.
  void refresh() {
    final current = state;
    if (current is TasksReady) _emitProjection(current);
  }

  void _scheduleDayChange() {
    _dayChangeTimer?.cancel();
    if (_isPaused) {
      _dayChangeTimer = null;
      return;
    }
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    var delay = nextDay.difference(now);
    final nowUtc = _nowUtc();
    final current = state;
    if (current is TasksReady) {
      // One pass for the nearest open deadline still ahead of now.
      DateTime? nearest;
      for (final task in current.shownTasks) {
        final deadline = task.targetDeadline?.toUtc();
        if (task.isCompleted ||
            task.isDeleted ||
            deadline == null ||
            !deadline.isAfter(nowUtc)) {
          continue;
        }
        if (nearest == null || deadline.isBefore(nearest)) nearest = deadline;
      }
      if (nearest != null) {
        // The overdue query uses strict 'before', so reproject just after it.
        final untilOverdue =
            nearest.difference(nowUtc) + const Duration(milliseconds: 1);
        if (untilOverdue < delay) delay = untilOverdue;
      }
    }
    _dayChangeTimer = Timer(delay, () {
      final current = state;
      if (!isClosed && current is TasksReady) {
        _emitProjection(current);
      }
      if (!isClosed) _scheduleDayChange();
    });
  }

  void pause() {
    _isPaused = true;
    _dayChangeTimer?.cancel();
    _dayChangeTimer = null;
  }

  void _onConflicts(List<TaskConflictRecord> conflicts) {
    _latestConflicts = [
      for (final conflict in conflicts)
        TaskConflictView(
          conflictId: conflict.id,
          taskId: conflict.taskId,
          activeTitle: conflict.activeTitle,
          retainedTitle: conflict.retainedTitle,
        ),
    ];
    final current = state;
    if (current is TasksReady) {
      emit(current.copyWith(conflicts: _latestConflicts));
    }
  }

  void _onAwards(List<TaskCompletionAward> awards) {
    _latestAwards = List<TaskCompletionAward>.unmodifiable(awards);
    final current = state;
    if (current is TasksReady) {
      emit(current.copyWith(taskCompletionAwards: _latestAwards));
    }
  }

  void _onObservedDataError(Object error, StackTrace stackTrace) {
    final current = state;
    if (current is TasksReady) {
      emit(current.copyWith(syncStatus: TasksSyncStatus.recoverableFailure));
      return;
    }
    emit(
      TasksFailure(
        error is AppFailure
            ? error
            : AppFailure.recoverable(
                category: AppFailureCategory.persistence,
                messageKey: 'foundation.database.unreadable',
                occurredAt: DateTime.now().toUtc(),
              ),
      ),
    );
  }

  void selectFilter(TaskListFilter filter) {
    final current = state;
    if (current is! TasksReady) {
      return;
    }
    _emitProjection(current.copyWith(filter: filter));
  }

  void selectCategory(TaskCategory? category) {
    final current = state;
    if (current is! TasksReady) {
      return;
    }
    _emitProjection(current.copyWith(selectedCategory: category));
  }

  void _onTasks(List<Task> tasks) {
    final current = state;
    final ready = current is TasksReady
        ? current.copyWith(allTasks: tasks)
        : TasksReady(
            allTasks: tasks,
            visibleTasks: const <Task>[],
            matrix: const <EisenhowerQuadrant, List<Task>>{},
            filter: TaskListFilter.today,
            today: _day(_localDate()),
            nowUtc: _nowUtc(),
            syncStatus: _syncStatus(_syncService?.snapshot),
            conflicts: _latestConflicts,
            taskCompletionAwards: _latestAwards,
          );
    _emitProjection(ready);
    _scheduleDayChange();
  }

  void _onProjectTasks(List<Task> tasks) {
    _projectTasks = tasks;
    final current = state;
    if (current is TasksReady) _emitProjection(current);
  }

  void _onNames(TaskPlacementNameIndex index) {
    _names = index;
    final current = state;
    if (current is TasksReady) _emitProjection(current);
  }

  void _emitProjection(TasksReady base) {
    final today = _day(_localDate());
    final nowUtc = _nowUtc();
    final category = base.selectedCategory;
    bool inCategory(Task task) => category == null || task.category == category;

    // The dated tasks of live projects stand beside the standalone ones; an
    // undated one shows only in its project (011 FR-017).
    final projectTasks = <Task>[];
    final projectNames = <String, TaskProjectNames>{};
    for (final task in _projectTasks) {
      final placement = task.placement;
      if (task.isDeleted || task.scheduledDate == null || placement == null) {
        continue;
      }
      final names = _names.forPlacement(placement);
      if (names == null) continue;
      projectTasks.add(task);
      projectNames[task.id] = TaskProjectNames(
        project: names.project,
        branch: names.branch,
        projectId: names.projectId,
      );
    }
    final next = base.copyWith(
      projectTasks: projectTasks,
      projectTaskNames: projectNames,
    );
    final scoped = next.shownTasks.where(inCategory).toList(growable: false);
    final standalone = base.allTasks.where(inCategory);
    final scopedProject = projectTasks.where(inCategory);
    final scheduledToday = TaskRules.scheduledOn(standalone, today);
    final projectDueToday = TaskRules.scheduledOn(scopedProject, today);
    // «اليوم» also keeps the late project tasks.
    final projectShownToday = {
      for (final task in projectDueToday) task.id,
      for (final task in TaskReviewQueries.overdue(
        scopedProject,
        localDate: today,
        nowUtc: nowUtc,
      ))
        task.id,
    };
    final visible = switch (base.filter) {
      TaskListFilter.today => [
        ...scheduledToday,
        ...scopedProject.where((task) => projectShownToday.contains(task.id)),
      ],
      TaskListFilter.all => TaskRules.all(scoped),
      TaskListFilter.completed => TaskReviewQueries.completedHistory(scoped),
    };
    emit(
      next.copyWith(
        visibleTasks: visible,
        matrix: TaskRules.matrix(scoped),
        today: today,
        nowUtc: nowUtc,
        earlierCount: TaskRules.openBefore(standalone, today).length,
        scheduledTodayCount: scheduledToday.length + projectDueToday.length,
        completedTodayCount:
            scheduledToday.where((task) => task.isCompleted).length +
            projectDueToday.where((task) => task.isCompleted).length,
      ),
    );
  }

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  void _onSyncSnapshot(TaskSyncSnapshot snapshot) {
    final current = state;
    if (current is! TasksReady) {
      return;
    }
    emit(
      current.copyWith(
        syncStatus: _syncStatus(snapshot),
        lastFailure: snapshot.lastFailure,
      ),
    );
  }

  static TasksSyncStatus _syncStatus(TaskSyncSnapshot? snapshot) =>
      switch (snapshot?.status) {
        TaskInitialSyncStatus.synchronizing => TasksSyncStatus.synchronizing,
        TaskInitialSyncStatus.ready =>
          snapshot?.lastFailure == null
              ? TasksSyncStatus.ready
              : TasksSyncStatus.recoverableFailure,
        TaskInitialSyncStatus.failed => TasksSyncStatus.recoverableFailure,
        _ => TasksSyncStatus.idle,
      };

  static DateTime _systemUtcNow() => DateTime.now().toUtc();

  @override
  Future<void> close() async {
    pause();
    await _tasksSubscription?.cancel();
    await _conflictsSubscription?.cancel();
    await _awardsSubscription?.cancel();
    await _projectTasksSubscription?.cancel();
    await _namesSubscription?.cancel();
    await _syncSubscription?.cancel();
    return super.close();
  }
}
