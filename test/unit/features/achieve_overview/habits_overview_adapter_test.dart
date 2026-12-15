import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/data/habits_overview_adapter.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/application/habit_remote_reader.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';

class _Repository implements HabitRepository {
  final habits = StreamController<List<Habit>>.broadcast(sync: true);
  final days = StreamController<List<HabitDay>>.broadcast(sync: true);
  @override
  Stream<List<Habit>> watchHabits(String accountId) => habits.stream;
  @override
  Stream<List<HabitDay>> watchDays(String accountId) => days.stream;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session implements CloudSessionPort {
  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);
  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();
  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      const AppResult.success(CloudSyncContext(accountId: 'owner'));
}

class _Connectivity implements ConnectivityPort {
  @override
  ConnectivityStatus get current => ConnectivityStatus.online;
  @override
  Stream<ConnectivityStatus> get changes => const Stream.empty();
}

class _Outbound implements PendingSynchronizationEngine {
  int runs = 0;
  @override
  Future<AppResult<SyncSummary>> synchronize() async {
    runs++;
    return const AppResult.success(
      SyncSummary(
        acknowledged: 0,
        conflictsRecorded: 0,
        equalTimestampConflicts: 0,
        recoverableFailures: 0,
      ),
    );
  }
}

class _Reader implements HabitRemoteReaderPort {
  @override
  Future<AppResult<HabitRemoteSnapshot>> readAll(String accountId) async =>
      AppResult.success(HabitRemoteSnapshot(habits: const [], days: const []));
}

class _Reconciler implements HabitReconciliationPort {
  @override
  Future<AppResult<HabitReconciliationSummary>> reconcile({
    required String accountId,
    required HabitRemoteSnapshot remote,
  }) async => const AppResult.success(
    HabitReconciliationSummary(
      imported: 0,
      conflictsRecorded: 0,
      equalTimestampConflicts: 0,
    ),
  );
}

void main() {
  test('first listen triggers one habits entry sync', () async {
    final repository = _Repository();
    final outbound = _Outbound();
    final service = HabitSyncService(
      session: _Session(),
      connectivity: _Connectivity(),
      outbound: outbound,
      remoteReader: _Reader(),
      reconciler: _Reconciler(),
    );
    addTearDown(service.dispose);
    final adapter = HabitsOverviewAdapter(repository, syncService: service);
    final stream = adapter.watchHabits('owner');
    expect(outbound.runs, 0);
    final sub = stream.listen((_) {});
    await Future<void>.delayed(Duration.zero);
    expect(outbound.runs, 1);
    await sub.cancel();
  });

  test('projects streak and 14-day due/done history', () async {
    final repository = _Repository();
    addTearDown(() async {
      await repository.habits.close();
      await repository.days.close();
    });
    final adapter = HabitsOverviewAdapter(repository);
    OverviewHabitSnapshot? latest;
    final sub = adapter.watchHabits(kHabitsPreviewAccountId).listen((s) {
      latest = s;
    });
    addTearDown(sub.cancel);

    final created = DateTime.utc(2026, 12, 10, 8);
    final h = Habit.create(
      id: 'h1',
      accountId: kHabitsPreviewAccountId,
      name: 'Water',
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      revisionId: 'r1',
      createdAt: created,
      effectiveLocalDate: '2026-12-10',
      utcOffsetMinutes: 0,
      dailyTarget: 4,
    );
    repository.habits.add([h]);
    repository.days.add([
      HabitDay.completed(
        accountId: kHabitsPreviewAccountId,
        habitId: 'h1',
        localDate: '2026-12-14',
        completedAt: DateTime.utc(2026, 12, 14, 18),
        earnedAgainstRevisionId: 'r1',
        recordedUtcOffsetMinutes: 0,
        count: 4,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    final projected = latest!.project(DateTime(2026, 12, 15));
    expect(projected, hasLength(1));
    final item = projected.single;
    expect(item.streak, 1);
    expect(item.todayDue, isTrue);
    expect(item.todayDone, isFalse);
    expect(item.recentDays, hasLength(14));
    expect(item.recentDays[12].done, isTrue); // Dec 14
    expect(item.recentDays[13].due, isTrue); // Dec 15
    expect(item.recentDays[13].done, isFalse);
  });
}
