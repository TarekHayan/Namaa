library;

import 'package:flutter/foundation.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../domain/overview_models.dart';

/// The owners the overview reads. In a real account all four are the
/// account; in the debug preview Habits and Focus keep their own trial owners.
@immutable
final class OverviewScope {
  const OverviewScope({
    required this.taskOwnerId,
    required this.habitOwnerId,
    required this.mapOwnerId,
    required this.focusOwnerId,
  });

  /// One owner for every source (a real account).
  const OverviewScope.account(String accountId)
    : taskOwnerId = accountId,
      habitOwnerId = accountId,
      mapOwnerId = accountId,
      focusOwnerId = accountId;

  final String taskOwnerId;
  final String habitOwnerId;
  final String mapOwnerId;
  final String focusOwnerId;

  @override
  bool operator ==(Object other) =>
      other is OverviewScope &&
      other.taskOwnerId == taskOwnerId &&
      other.habitOwnerId == habitOwnerId &&
      other.mapOwnerId == mapOwnerId &&
      other.focusOwnerId == focusOwnerId;

  @override
  int get hashCode =>
      Object.hash(taskOwnerId, habitOwnerId, mapOwnerId, focusOwnerId);
}

sealed class OverviewState {
  const OverviewState();
}

/// Waiting for the first values of every source.
final class OverviewLoading extends OverviewState {
  const OverviewLoading();
}

/// A source failed to load; the page offers a retry.
final class OverviewFailure extends OverviewState {
  const OverviewFailure(this.failure);

  final AppFailure failure;
}

final class OverviewReady extends OverviewState {
  OverviewReady({
    required this.today,
    required List<OverviewTask> todayTasks,
    required List<OverviewHabit> habits,
    required this.latestMap,
    required this.totalTasks,
    this.focus = OverviewFocus.empty,
  }) : todayTasks = List.unmodifiable(todayTasks),
       habits = List.unmodifiable(habits);

  /// The local calendar day everything was projected for.
  final DateTime today;

  /// Today's tasks, completed ones too, timed first.
  final List<OverviewTask> todayTasks;

  /// Every habit with today's record.
  final List<OverviewHabit> habits;
  final OverviewMap? latestMap;

  /// How many tasks the owner has on any day.
  final int totalTasks;

  /// Today's Focus summary and any active timer.
  final OverviewFocus focus;

  int get scheduledToday => todayTasks.length;
  int get completedToday => todayTasks.where((t) => t.isCompleted).length;
  int get openToday => scheduledToday - completedToday;

  /// Today had tasks and every one is done.
  bool get allDone => scheduledToday > 0 && openToday == 0;

  /// The habits required today.
  List<OverviewHabit> get dueHabits => [
    for (final habit in habits)
      if (habit.due) habit,
  ];
  int get dueHabitCount => dueHabits.length;
  int get doneHabitCount => dueHabits.where((h) => h.done).length;

  /// No tasks, habits, maps or Focus today at all: the first visit.
  bool get isNewUser =>
      totalTasks == 0 &&
      habits.isEmpty &&
      latestMap == null &&
      focus.todaySessions == 0 &&
      focus.live == null;
}
