library;

import 'dart:async';

import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's habits with their day records and records a check-in
/// through the Habits commands, the same path the Habits tab uses.
final class HabitsOverviewAdapter implements OverviewHabitsPort {
  const HabitsOverviewAdapter(
    this._repository, {
    required HabitCommands commands,
    HabitSyncService? syncService,
  }) : _commands = commands,
       _syncService = syncService;

  final HabitRepository _repository;
  final HabitCommands _commands;
  final HabitSyncService? _syncService;

  @override
  Stream<OverviewHabitSnapshot> watchHabits(String ownerId) {
    late StreamController<OverviewHabitSnapshot> controller;
    StreamSubscription<List<Habit>>? habitSub;
    StreamSubscription<List<HabitDay>>? daySub;
    List<Habit>? habits;
    List<HabitDay>? days;
    var stopped = false;

    void emitPair() {
      if (!stopped && habits != null && days != null) {
        controller.add(_Snapshot(ownerId, habits!, days!));
      }
    }

    void fail(Object error, StackTrace stack) {
      if (stopped) return;
      stopped = true;
      controller.addError(error, stack);
      unawaited(habitSub?.cancel());
      unawaited(daySub?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<OverviewHabitSnapshot>(
      onListen: () {
        // Entering the overview refreshes habits from the cloud, like the
        // Habits tab does on entry.
        unawaited(_syncService?.synchronizeOnHabitsEntry());
        habitSub = _repository.watchHabits(ownerId).listen((value) {
          habits = value;
          emitPair();
        }, onError: fail);
        daySub = _repository.watchDays(ownerId).listen((value) {
          days = value;
          emitPair();
        }, onError: fail);
      },
      onCancel: () async {
        stopped = true;
        await habitSub?.cancel();
        await daySub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<AppResult<void>> checkIn({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) => _after(
    _commands.completeHabitToday(
      habitId,
      expectedAccountId: ownerId,
      expectedLocalDate: dateKey,
    ),
  );

  @override
  Future<AppResult<void>> undo({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) => _after(
    _commands.undoHabitToday(
      habitId,
      expectedAccountId: ownerId,
      expectedLocalDate: dateKey,
    ),
  );

  @override
  Future<AppResult<void>> increment({
    required String ownerId,
    required String habitId,
    required String dateKey,
  }) => _after(
    _commands.adjustHabitToday(
      habitId,
      delta: 1,
      expectedAccountId: ownerId,
      expectedLocalDate: dateKey,
    ),
  );

  Future<AppResult<void>> _after(Future<AppResult<HabitDay>> write) async {
    final result = await write;
    final failure = result.failureOrNull;
    if (failure != null) return AppResult<void>.failure(failure);
    final service = _syncService;
    if (service != null) unawaited(service.synchronize());
    return const AppResult.success(null);
  }
}

final class _Snapshot implements OverviewHabitSnapshot {
  _Snapshot(this._ownerId, Iterable<Habit> habits, Iterable<HabitDay> days)
    : _habits = List.unmodifiable(
        habits.where(
          (habit) => habit.accountId == _ownerId && !habit.isDeleted,
        ),
      ),
      _days = List.unmodifiable(days.where((day) => day.accountId == _ownerId));

  final String _ownerId;
  final List<Habit> _habits;
  final List<HabitDay> _days;

  @override
  List<OverviewHabit> project(String dateKey) {
    final today = HabitQueries.today(
      accountId: _ownerId,
      localDate: dateKey,
      habits: _habits,
      days: _days,
    );
    return List.unmodifiable([
      for (final item in today)
        OverviewHabit(
          id: item.habit.id,
          name: item.habit.name,
          weekdays: item.habit.currentRevision.weekdays.toSet(),
          streak: item.currentStreak,
          target: item.habit.dailyTarget,
          count: item.day?.count ?? 0,
          done: item.isCompleted,
          due: item.isDue,
        ),
    ]);
  }
}
