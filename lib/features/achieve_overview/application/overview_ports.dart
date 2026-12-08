/// The overview's boundaries to the Tasks, Habits, Mind Maps and Focus owners.
/// Each is read through a small port with an adapter in the data layer, so the
/// overview never reaches into another feature's storage or screens.
library;

import 'package:namma_project/core/domain/results/app_result.dart';

import '../domain/overview_models.dart';

abstract interface class OverviewTasksPort {
  /// Every task of the owner that is not deleted, in the owner's order. Errors
  /// and unexpected closure are the overview's failure.
  Stream<List<OverviewTask>> watchTasks(String ownerId);

  /// Checks a task of [day] off through the Tasks completion path (the
  /// points and the sync), and says what it earned.
  Future<AppResult<OverviewCompletion>> complete({
    required String ownerId,
    required String taskId,
    required DateTime day,
  });

  Future<AppResult<void>> reopen({
    required String ownerId,
    required String taskId,
    required DateTime day,
  });
}

/// One confirmed pair of habit and day records, projected for a day.
abstract interface class OverviewHabitSnapshot {
  /// Every habit of the owner with its record for [dateKey] (`yyyy-MM-dd`).
  List<OverviewHabit> project(String dateKey);
}

abstract interface class OverviewHabitsPort {
  Stream<OverviewHabitSnapshot> watchHabits(String ownerId);

  Future<AppResult<void>> checkIn({
    required String ownerId,
    required String habitId,
    required String dateKey,
  });

  Future<AppResult<void>> undo({
    required String ownerId,
    required String habitId,
    required String dateKey,
  });

  Future<AppResult<void>> increment({
    required String ownerId,
    required String habitId,
    required String dateKey,
  });
}

abstract interface class OverviewMapsPort {
  /// The most recently edited map of the owner with its progress, or null
  /// when there is none.
  Stream<OverviewMap?> watchLatest(String ownerId);
}

abstract interface class OverviewFocusPort {
  /// Today's completed Focus sessions and minutes for [localDate]
  /// (`yyyy-MM-dd`), plus any active running or paused timer for [ownerId].
  Stream<OverviewFocus> watchFocus(String ownerId, {required String localDate});
}
