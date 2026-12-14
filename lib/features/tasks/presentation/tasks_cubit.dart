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
  /// day the lists were last projected for.
  Future<AppResult<Task>> quickAddTask(String title) {
    final current = state;
    return createTask(
      CreateTaskInput(
        title: title,
        scheduledDate: current is TasksReady ? current.today : null,
        category: TaskDefaults.category,
        quadrant: TaskDefaults.quadrant,
      ),
    );
  }

  Future<AppResult<Task>> editTask(EditTaskInput input) =>
      _saveAndSync(_commands.editTask(input, expectedAccountId: _accountId));

  /// Saves a new task and its whole checklist as one write.
  Future<AppResult<Task>> createTaskWithChecklist(
    CreateTaskInput input,
    List<ChecklistStepInput> steps,
  ) => _saveAndSync(
    _commands.createTaskWithChecklist(
      input,
      steps,
      expectedAccountId: _accountId,
    ),
  );

  /// Saves the field edits and the checklist diff of a task as one write.
  Future<AppResult<Task>> editTaskWithChecklist(
    EditTaskInput input,
    List<ChecklistStepInput> steps,
  ) => _saveAndSync(
    _commands.editTaskWithChecklist(
      input,
      steps,
      expectedAccountId: _accountId,
    ),
  );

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

  Future<AppResult<Task>> addChecklistItem({
    required String taskId,
    required String text,
  }) => _saveAndSync(
    _commands.addChecklistItem(
      taskId: taskId,
      text: text,
      expectedAccountId: _accountId,
    ),
  );

  Future<AppResult<Task>> editChecklistItem({
    required String taskId,
    required String itemId,
    required String text,
  }) => _saveAndSync(
    _commands.editChecklistItem(
      taskId: taskId,
      itemId: itemId,
      text: text,
      expectedAccountId: _accountId,
    ),
  );

  Future<AppResult<Task>> setChecklistItemCompleted({
    required String taskId,
    required String itemId,
    required bool completed,
  }) => _saveAndSync(
    _commands.setChecklistItemCompleted(
      taskId: taskId,
      itemId: itemId,
      completed: completed,
      expectedAccountId: _accountId,
    ),
  );

  Future<AppResult<Task>> removeChecklistItem({
    required String taskId,
    required String itemId,
  }) => _saveAndSync(
    _commands.removeChecklistItem(
      taskId: taskId,
      itemId: itemId,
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
      for (final task in current.allTasks) {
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

  /// The project tasks the «اليوم» filter adds (011): dated for today, or
  /// open and late, of a live project, in the chosen category. Undated ones
  /// never show here.
  List<({Task task, TaskPlacementNames names})> _projectToday(
    DateTime today,
    DateTime nowUtc,
    TaskCategory? category,
  ) {
    final scoped = _projectTasks.where(
      (task) =>
          !task.isDeleted &&
          task.scheduledDate != null &&
          (category == null || task.category == category),
    );
    final late = TaskReviewQueries.overdue(
      scoped,
      localDate: today,
      nowUtc: nowUtc,
    ).map((task) => task.id).toSet();
    final onToday = TaskRules.scheduledOn(scoped, today).map((t) => t.id);
    final shown = {...onToday, ...late};
    return [
      for (final task in scoped)
        if (shown.contains(task.id) && task.placement != null)
          if (_names.forPlacement(task.placement!) case final names?)
            (task: task, names: names),
    ];
  }

  void _emitProjection(TasksReady base) {
    final today = _day(_localDate());
    final nowUtc = _nowUtc();
    final category = base.selectedCategory;
    final scoped = category == null
        ? base.allTasks
        : base.allTasks.where((task) => task.category == category);
    final scheduledToday = TaskRules.scheduledOn(scoped, today);
    final projectToday = base.filter == TaskListFilter.today
        ? _projectToday(today, nowUtc, category)
        : const <({Task task, TaskPlacementNames names})>[];
    final projectDueToday = projectToday.where(
      (entry) => TaskRules.scheduledOn([entry.task], today).isNotEmpty,
    );
    final visible = switch (base.filter) {
      TaskListFilter.today => [
        ...scheduledToday,
        for (final entry in projectToday) entry.task,
      ],
      TaskListFilter.all => TaskRules.all(scoped),
      TaskListFilter.completed => TaskReviewQueries.completedHistory(scoped),
    };
    emit(
      base.copyWith(
        visibleTasks: visible,
        matrix: TaskRules.matrix(scoped),
        today: today,
        nowUtc: nowUtc,
        earlierCount: TaskRules.openBefore(scoped, today).length,
        scheduledTodayCount: scheduledToday.length + projectDueToday.length,
        completedTodayCount:
            scheduledToday.where((task) => task.isCompleted).length +
            projectDueToday.where((entry) => entry.task.isCompleted).length,
        projectTaskNames: {
          for (final entry in projectToday)
            entry.task.id: TaskProjectNames(
              project: entry.names.project,
              branch: entry.names.branch,
              projectId: entry.names.projectId,
            ),
        },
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
