/// Read-only ports from the «إنجاز» overview to Tasks, Projects, Habits,
/// Focus and XP. Each is implemented by a data adapter so the overview never
/// reaches into another feature's storage or UI.
library;

import '../domain/overview_models.dart';

abstract interface class OverviewTasksPort {
  /// Every non-deleted standalone and project task of [ownerId], in repository
  /// order.
  Stream<List<OverviewTask>> watchTasks(String ownerId);
}

abstract interface class OverviewProjectsPort {
  /// Every live project of [ownerId] with progress, finish timestamp and
  /// open-task dates.
  Stream<List<OverviewProject>> watchProjects(String ownerId);
}

/// Confirmed habit and day records, projected for a local day.
abstract interface class OverviewHabitSnapshot {
  /// Every non-deleted habit of the owner with today's status, current streak,
  /// and 14-day due/done history ending on [today].
  List<OverviewHabit> project(DateTime today);
}

abstract interface class OverviewHabitsPort {
  Stream<OverviewHabitSnapshot> watchHabits(String ownerId);
}

abstract interface class OverviewFocusPort {
  /// Every completed Focus session of [ownerId].
  Stream<List<OverviewFocusSession>> watchSessions(String ownerId);
}

abstract interface class OverviewXpPort {
  /// Every XP award of [ownerId] from the shared award ledger.
  Stream<List<OverviewXpAward>> watchAwards(String ownerId);
}
