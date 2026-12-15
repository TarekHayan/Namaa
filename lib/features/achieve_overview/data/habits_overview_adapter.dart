library;

import 'dart:async';

import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's habits and day records for the read-only overview.
final class HabitsOverviewAdapter implements OverviewHabitsPort {
  const HabitsOverviewAdapter(this._repository, {HabitSyncService? syncService})
    : _syncService = syncService;

  final HabitRepository _repository;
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
  List<OverviewHabit> project(DateTime today) {
    final normalizedToday = overviewDateOnly(today);
    final dateKey = overviewDateKey(normalizedToday);
    final todayItems = HabitQueries.today(
      accountId: _ownerId,
      localDate: dateKey,
      habits: _habits,
      days: _days,
    );

    final latestByHabitAndDate = <String, Map<String, HabitDay>>{};
    final earliestDayByHabit = <String, DateTime>{};
    for (final day in _days) {
      final byDate = latestByHabitAndDate.putIfAbsent(day.habitId, () => {});
      final previous = byDate[day.localDate];
      if (previous == null || day.updatedAt.isAfter(previous.updatedAt)) {
        byDate[day.localDate] = day;
      }
      final parsed = parseHabitLocalDate(day.localDate);
      final dayLocal = DateTime(parsed.year, parsed.month, parsed.day);
      final currentEarliest = earliestDayByHabit[day.habitId];
      if (currentEarliest == null || dayLocal.isBefore(currentEarliest)) {
        earliestDayByHabit[day.habitId] = dayLocal;
      }
    }

    final windowDays = [
      for (var i = kOverviewWeekDays * 2 - 1; i >= 0; i--)
        overviewAddDays(normalizedToday, -i),
    ];
    final windowKeys = [for (final d in windowDays) overviewDateKey(d)];

    return List.unmodifiable([
      for (final item in todayItems)
        _mapHabit(
          item,
          windowDays: windowDays,
          windowKeys: windowKeys,
          byDate: latestByHabitAndDate[item.habit.id] ?? const {},
          earliestLoggedDay: earliestDayByHabit[item.habit.id],
        ),
    ]);
  }

  static OverviewHabit _mapHabit(
    HabitToday item, {
    required List<DateTime> windowDays,
    required List<String> windowKeys,
    required Map<String, HabitDay> byDate,
    required DateTime? earliestLoggedDay,
  }) {
    final habit = item.habit;
    var earliest = overviewDateOnly(habit.createdAt.toLocal());
    for (final rev in habit.scheduleRevisions) {
      final parsed = parseHabitLocalDate(rev.effectiveLocalDate);
      final revDay = DateTime(parsed.year, parsed.month, parsed.day);
      if (revDay.isBefore(earliest)) earliest = revDay;
    }
    if (earliestLoggedDay != null && earliestLoggedDay.isBefore(earliest)) {
      earliest = earliestLoggedDay;
    }

    final recentDays = <OverviewHabitDayStatus>[];
    for (var i = 0; i < windowDays.length; i++) {
      final d = windowDays[i];
      final key = windowKeys[i];
      final record = byDate[key];
      final done =
          record != null && record.isCompleted && record.earnedWhileDue;
      final due = habit.isDueOn(key) || done;
      recentDays.add(OverviewHabitDayStatus(date: d, due: due, done: done));
    }

    return OverviewHabit(
      id: habit.id,
      name: habit.name,
      target: habit.dailyTarget,
      todayCount: item.day?.count ?? 0,
      todayDone: item.isCompleted,
      todayDue: item.isDue,
      streak: item.currentStreak,
      earliestDate: earliest,
      recentDays: List.unmodifiable(recentDays),
    );
  }
}
