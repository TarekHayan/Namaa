import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';

sealed class HabitsState {
  const HabitsState();
}

final class HabitsInitial extends HabitsState {
  const HabitsInitial();
}

final class HabitsLoading extends HabitsState {
  const HabitsLoading();
}

final class HabitsFailure extends HabitsState {
  const HabitsFailure(this.failure);
  final AppFailure failure;
}

final class HabitsReady extends HabitsState {
  HabitsReady({
    required this.accountId,
    required this.localDate,
    required Iterable<HabitToday> today,
    this.syncSnapshot = const HabitSyncSnapshot(status: HabitSyncStatus.idle),
    this.conflicts = const [],
  }) : today = List.unmodifiable(today);

  final String accountId;

  /// Today on this device (`yyyy-MM-dd`), the day [today] was built for.
  final String localDate;
  final List<HabitToday> today;
  final HabitSyncSnapshot syncSnapshot;
  final List<HabitConflictView> conflicts;
}
