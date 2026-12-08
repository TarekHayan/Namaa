import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

enum TaskListFilter { today, all, completed, overdue }

enum TasksSyncStatus { idle, synchronizing, ready, recoverableFailure }

final class TaskConflictView {
  const TaskConflictView({
    required this.conflictId,
    required this.taskId,
    required this.activeTitle,
    required this.retainedTitle,
  });

  final String conflictId;
  final String taskId;
  final String activeTitle;
  final String retainedTitle;
}

sealed class TasksState {
  const TasksState();
}

final class TasksInitial extends TasksState {
  const TasksInitial();
}

final class TasksLoading extends TasksState {
  const TasksLoading();
}

final class TasksFailure extends TasksState {
  const TasksFailure(this.failure);

  final AppFailure failure;
}

final class TasksReady extends TasksState {
  TasksReady({
    required List<Task> allTasks,
    required List<Task> visibleTasks,
    required Map<EisenhowerQuadrant, List<Task>> matrix,
    required this.filter,
    required this.today,
    required this.nowUtc,
    this.selectedCategory,
    this.overdueCount = 0,
    this.earlierCount = 0,
    this.scheduledTodayCount = 0,
    this.completedTodayCount = 0,
    this.syncStatus = TasksSyncStatus.idle,
    List<TaskConflictView> conflicts = const <TaskConflictView>[],
    List<TaskCompletionAward> taskCompletionAwards =
        const <TaskCompletionAward>[],
    this.lastFailure,
  }) : allTasks = List<Task>.unmodifiable(allTasks),
       visibleTasks = List<Task>.unmodifiable(visibleTasks),
       matrix = Map<EisenhowerQuadrant, List<Task>>.unmodifiable({
         for (final entry in matrix.entries)
           entry.key: List<Task>.unmodifiable(entry.value),
       }),
       conflicts = List<TaskConflictView>.unmodifiable(conflicts),
       taskCompletionAwards = List<TaskCompletionAward>.unmodifiable(
         taskCompletionAwards,
       );

  static const Object _unchanged = Object();

  final List<Task> allTasks;
  final List<Task> visibleTasks;
  final Map<EisenhowerQuadrant, List<Task>> matrix;
  final TaskListFilter filter;

  /// The local calendar day and the UTC instant the projection was made for.
  /// Overdue reasons and day labels read these so they agree with the lists.
  final DateTime today;
  final DateTime nowUtc;
  final TaskCategory? selectedCategory;

  /// Counts after the category choice: open tasks whose day or deadline
  /// passed, open tasks scheduled before [today], and today's tasks (all, and
  /// the completed ones).
  final int overdueCount;
  final int earlierCount;
  final int scheduledTodayCount;
  final int completedTodayCount;
  final TasksSyncStatus syncStatus;
  final List<TaskConflictView> conflicts;
  final List<TaskCompletionAward> taskCompletionAwards;
  final AppFailure? lastFailure;

  /// Task XP is always derived from the shared immutable ledger query.
  int get earnedTaskXp =>
      taskCompletionAwards.fold<int>(0, (total, award) => total + award.amount);

  TaskCompletionAward? awardForTask(String taskId) {
    for (final award in taskCompletionAwards) {
      if (award.source == kTaskDoneAwardSource && award.sourceId == taskId) {
        return award;
      }
    }
    return null;
  }

  TasksReady copyWith({
    List<Task>? allTasks,
    List<Task>? visibleTasks,
    Map<EisenhowerQuadrant, List<Task>>? matrix,
    TaskListFilter? filter,
    DateTime? today,
    DateTime? nowUtc,
    Object? selectedCategory = _unchanged,
    int? overdueCount,
    int? earlierCount,
    int? scheduledTodayCount,
    int? completedTodayCount,
    TasksSyncStatus? syncStatus,
    List<TaskConflictView>? conflicts,
    List<TaskCompletionAward>? taskCompletionAwards,
    Object? lastFailure = _unchanged,
  }) => TasksReady(
    allTasks: allTasks ?? this.allTasks,
    visibleTasks: visibleTasks ?? this.visibleTasks,
    matrix: matrix ?? this.matrix,
    filter: filter ?? this.filter,
    today: today ?? this.today,
    nowUtc: nowUtc ?? this.nowUtc,
    selectedCategory: identical(selectedCategory, _unchanged)
        ? this.selectedCategory
        : selectedCategory as TaskCategory?,
    overdueCount: overdueCount ?? this.overdueCount,
    earlierCount: earlierCount ?? this.earlierCount,
    scheduledTodayCount: scheduledTodayCount ?? this.scheduledTodayCount,
    completedTodayCount: completedTodayCount ?? this.completedTodayCount,
    syncStatus: syncStatus ?? this.syncStatus,
    conflicts: conflicts ?? this.conflicts,
    taskCompletionAwards: taskCompletionAwards ?? this.taskCompletionAwards,
    lastFailure: identical(lastFailure, _unchanged)
        ? this.lastFailure
        : lastFailure as AppFailure?,
  );
}
