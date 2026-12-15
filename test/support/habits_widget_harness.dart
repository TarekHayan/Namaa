/// A widget-test harness for the Habits screen: an in-memory habit repository
/// behind the real cubit and commands, and a `pump` that mounts the screen in
/// the Achieve world with the app's themes.
///
/// The test clock is Monday 2026-10-12, 11:00 on the device.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/application/habit_remote_reader.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';

import 'habits_test_support.dart';

/// The test clock's day.
const String kHabitsToday = '2026-10-12';

/// A habit created on [since] with [weekdays] and [target]. Its first schedule
/// began on [since].
Habit testHabit({
  required String id,
  String? name,
  Set<int> weekdays = HabitsTestSchedules.daily,
  int target = 1,
  String since = '2026-10-01',
  int? reminder,
  DateTime? updatedAt,
}) {
  final created = DateTime.utc(2026, 10, 1, 9);
  final habit = Habit.create(
    id: id,
    accountId: kHabitsPreviewAccountId,
    name: name ?? id,
    weekdays: weekdays,
    revisionId: '$id-revision-1',
    createdAt: created,
    effectiveLocalDate: since,
    utcOffsetMinutes: 120,
    reminderMinuteOfDay: reminder,
    dailyTarget: target,
  );
  if (updatedAt == null) return habit;
  return Habit.restore(
    id: habit.id,
    accountId: habit.accountId,
    name: habit.name,
    scheduleRevisions: habit.scheduleRevisions,
    createdAt: habit.createdAt,
    updatedAt: updatedAt,
    reminderMinuteOfDay: reminder,
  );
}

/// A habit whose days changed: each pair is a revision's start date and days.
Habit testHabitWithRevisions({
  required String id,
  String? name,
  required int target,
  required List<(String, Set<int>)> revisions,
}) => Habit.restore(
  id: id,
  accountId: kHabitsPreviewAccountId,
  name: name ?? id,
  scheduleRevisions: [
    for (var i = 0; i < revisions.length; i++)
      HabitScheduleRevision(
        revisionId: '$id-revision-$i',
        effectiveAt: DateTime.utc(2026, 10, 1 + i, 9),
        effectiveLocalDate: revisions[i].$1,
        utcOffsetMinutes: 120,
        weekdays: revisions[i].$2,
        dailyTarget: target,
      ),
  ],
  createdAt: DateTime.utc(2026, 10, 1, 9),
  updatedAt: DateTime.utc(2026, 10, 1 + revisions.length, 9),
);

/// The record of [habit] on [date]: completed when [count] reaches its target.
HabitDay testDay(Habit habit, String date, {int? count}) {
  final target = habit.dailyTarget;
  final n = count ?? target;
  final at = DateTime.utc(2026, 10, 12, 8);
  final reached = n >= target;
  return HabitDay.restore(
    accountId: habit.accountId,
    habitId: habit.id,
    localDate: date,
    completedAt: reached ? at : null,
    count: n,
    earnedWhileDue: reached,
    earnedAgainstRevisionId: reached ? habit.currentRevision.revisionId : null,
    recordedUtcOffsetMinutes: 120,
    updatedAt: at,
  );
}

AppFailure habitsTestFailure([String key = 'habits.test.write_failed']) =>
    AppFailure.recoverable(
      category: AppFailureCategory.persistence,
      messageKey: key,
      occurredAt: DateTime.utc(2026, 10, 12),
    );

/// An in-memory repository with streams like the real one.
final class FakeHabitRepository implements HabitRepository {
  final Map<String, Habit> _habits = {};
  final Map<String, HabitDay> _days = {};
  final StreamController<List<Habit>> _habitChanges =
      StreamController<List<Habit>>.broadcast(sync: true);
  final StreamController<List<HabitDay>> _dayChanges =
      StreamController<List<HabitDay>>.broadcast(sync: true);

  /// While set, the first lists are held back until it completes, so a test
  /// can look at the loading state.
  Completer<void>? gate;

  /// Makes the watch streams fail.
  bool failWatching = false;

  /// Refuses a habit write when this returns true for it.
  bool Function(HabitWriteRequest request)? failHabitWhen;

  /// While set, a habit write waits for it, so a test can look at «جارٍ الحفظ…».
  Completer<void>? habitWriteGate;

  /// While set, a day write waits for it, as a slow store does, so the page
  /// shows its own count until the write lands.
  Completer<void>? dayWriteGate;

  /// Refuses a day write when this returns true for it.
  bool Function(HabitDayWriteRequest request)? failDayWhen;

  /// Every write that reached the store, in order.
  final List<HabitWriteRequest> habitWrites = [];
  final List<HabitDayWriteRequest> dayWrites = [];

  List<Habit> get habits => _habits.values.toList(growable: false);
  Habit habit(String id) => _habits[id]!;
  HabitDay? day(String habitId, String date) =>
      _days['$kHabitsPreviewAccountId:$habitId:$date'];

  void seed({
    Iterable<Habit> habits = const [],
    Iterable<HabitDay> days = const [],
  }) {
    for (final habit in habits) {
      _habits[habit.id] = habit;
    }
    for (final day in days) {
      _days['${day.accountId}:${day.habitId}:${day.localDate}'] = day;
    }
  }

  /// Changes a habit as if it came from another device.
  void replaceHabit(Habit habit) {
    _habits[habit.id] = habit;
    _habitChanges.add(habits);
  }

  Future<void> close() async {
    await _habitChanges.close();
    await _dayChanges.close();
  }

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();

  @override
  Future<AppResult<Habit?>> readHabit({
    required String accountId,
    required String habitId,
  }) async => AppResult.success(
    _habits[habitId]?.accountId == accountId ? _habits[habitId] : null,
  );

  @override
  Future<AppResult<HabitDay?>> readDay({
    required String accountId,
    required String habitId,
    required String localDate,
  }) async => AppResult.success(_days['$accountId:$habitId:$localDate']);

  @override
  Stream<List<Habit>> watchHabits(
    String accountId,
  ) => Stream<List<Habit>>.multi((controller) async {
    await gate?.future;
    if (failWatching) {
      controller.addError(StateError('watch failed'));
      return;
    }
    controller.add(
      habits.where((h) => h.accountId == accountId && !h.isDeleted).toList(),
    );
    final subscription = _habitChanges.stream.listen(
      (rows) => controller.add(
        rows.where((h) => h.accountId == accountId && !h.isDeleted).toList(),
      ),
    );
    controller.onCancel = subscription.cancel;
  });

  @override
  Stream<List<HabitDay>> watchDays(String accountId) =>
      Stream<List<HabitDay>>.multi((controller) async {
        await gate?.future;
        if (failWatching) {
          await controller.close();
          return;
        }
        controller.add(
          _days.values.where((d) => d.accountId == accountId).toList(),
        );
        final subscription = _dayChanges.stream.listen(
          (rows) => controller.add(
            rows.where((d) => d.accountId == accountId).toList(),
          ),
        );
        controller.onCancel = subscription.cancel;
      });

  @override
  Future<AppResult<void>> commitHabit(HabitWriteRequest request) async {
    await habitWriteGate?.future;
    if (failHabitWhen?.call(request) ?? false) {
      return AppResult.failure(habitsTestFailure());
    }
    habitWrites.add(request);
    _habits[request.habit.id] = request.habit;
    _habitChanges.add(habits);
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> commitDay(HabitDayWriteRequest request) async {
    await dayWriteGate?.future;
    if (failDayWhen?.call(request) ?? false) {
      return AppResult.failure(habitsTestFailure());
    }
    dayWrites.add(request);
    final day = request.day;
    _days['${day.accountId}:${day.habitId}:${day.localDate}'] = day;
    _dayChanges.add(_days.values.toList());
    return const AppResult.success(null);
  }
}

/// Conflicts the test can push to the screen.
final class FakeHabitConflictReader implements HabitConflictReaderPort {
  final StreamController<List<HabitConflictView>> _controller =
      StreamController<List<HabitConflictView>>.broadcast(sync: true);

  void emit(List<HabitConflictView> conflicts) => _controller.add(conflicts);

  void emitError(Object error) => _controller.addError(error);

  Future<void> close() => _controller.close();

  @override
  Stream<List<HabitConflictView>> watchConflicts(String accountId) =>
      _controller.stream;
}

/// How the sync service of a harness behaves.
enum HabitsSyncMode {
  /// No sync service at all.
  none,

  /// A sync that never finishes.
  hold,

  /// A sync that fails (the device is offline).
  fail,
}

/// The cubit, its in-memory ports and a way to mount the screen.
final class HabitsWidgetHarness {
  HabitsWidgetHarness({
    HabitsSyncMode sync = HabitsSyncMode.none,
    this.session = const HabitsPreviewSession(),
  }) {
    final ids = HabitsTestIds();
    final commands = HabitCommands(
      repository: repository,
      session: session,
      nowUtc: clock.utcNow,
      localCalendar: clock.captureLocalCalendar,
      nextHabitId: ids.nextHabitId,
      nextRevisionId: ids.nextRevisionId,
      nextOperationId: ids.nextOperationId,
    );
    if (sync != HabitsSyncMode.none) {
      syncService = HabitSyncService(
        session: session,
        connectivity: _Connectivity(
          sync == HabitsSyncMode.fail
              ? ConnectivityStatus.offline
              : ConnectivityStatus.online,
        ),
        outbound: _Outbound(syncGate),
        remoteReader: _Reader(),
        reconciler: _Reconciler(),
      );
    }
    cubit = HabitsCubit(
      repository: repository,
      commands: commands,
      localCalendar: clock.captureLocalCalendar,
      syncService: syncService,
      conflictReader: conflicts,
    );
  }

  final HabitsTestClock clock = HabitsTestClock();
  final FakeHabitRepository repository = FakeHabitRepository();
  final FakeHabitConflictReader conflicts = FakeHabitConflictReader();
  final CloudSessionPort session;
  final Completer<void> syncGate = Completer<void>();
  HabitSyncService? syncService;
  late final HabitsCubit cubit;

  Future<void> dispose() async {
    if (!syncGate.isCompleted) syncGate.complete();
    if (!cubit.isClosed) await cubit.close();
    await syncService?.dispose();
    await repository.close();
    await conflicts.close();
  }

  /// Mounts the Habits screen. [size] is the window, [locale] the language
  /// ('ar' is right to left), [textScale] the
  /// user's text size.
  Future<void> pump(
    WidgetTester tester, {
    String? accountId = kHabitsPreviewAccountId,
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    OwnerEntryIntent? entryIntent,
    CloudSessionPort? sessionOverride,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: AppWorld.achieve,
          child: HabitsScreen(
            cubit: cubit,
            accountId: accountId,
            stringsResolver: resolveHabitsStrings,
            session: sessionOverride ?? session,
            entryIntent: entryIntent,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}

final class _Connectivity implements ConnectivityPort {
  const _Connectivity(this.current);

  @override
  final ConnectivityStatus current;

  @override
  Stream<ConnectivityStatus> get changes => const Stream.empty();
}

final class _Outbound implements PendingSynchronizationEngine {
  _Outbound(this.gate);

  final Completer<void> gate;

  @override
  Future<AppResult<SyncSummary>> synchronize() async {
    await gate.future;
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

final class _Reader implements HabitRemoteReaderPort {
  @override
  Future<AppResult<HabitRemoteSnapshot>> readAll(String accountId) async =>
      AppResult.success(HabitRemoteSnapshot(habits: [], days: []));
}

final class _Reconciler implements HabitReconciliationPort {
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
