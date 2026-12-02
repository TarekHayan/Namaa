import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';

import '../test/support/foundation_test_support.dart';

/// T041: Focus US1 end-to-end flow over the real [FocusTimerService], real
/// encrypted Drift database ([PreferenceFocusTimerStore], [DriftFocusUnitOfWork],
/// [DriftFocusSessionRepository], [DriftAwardLedger]), and an injected clock.
///
/// Covers quickstart scenarios 2, 3, 12, 13, 14 and 19 deterministically.
///
/// Run locally on Windows:
/// `flutter test integration_test/focus_flow_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const owner = 'focus-flow-owner';
  const otherOwner = 'focus-flow-other-owner';
  final key = List<int>.generate(32, (i) => i + 91);

  testWidgets('US1 flow: live end, pause/resume, background, closed-app '
      'restore, sign-out discard, and mute persistence', (tester) async {
    final temp = TemporaryDatabasePath();
    final path = temp.allocate();
    final clock = _MutableClock(DateTime.utc(2026, 12, 1, 9));
    final chime = _RecordingChime();

    FoundationDatabase? db;
    PreferenceFocusTimerStore? store;
    DriftFocusSessionRepository? repository;
    FocusTimerService? service;
    late _SwitchableSession session;
    final events = <FocusEvent>[];
    StreamSubscription<FocusEvent>? eventSub;

    Future<void> openApp({required String initialOwner}) async {
      db = await FoundationDatabase.openEncrypted(path: path, key: key);
      store = PreferenceFocusTimerStore(DriftLocalStore(db!));
      repository = DriftFocusSessionRepository(db!);
      session = _SwitchableSession(
        CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: initialOwner,
        ),
      );
      service = FocusTimerService(
        session: session,
        stateStore: store!,
        completeSession: CompleteFocusSession(
          clock: clock,
          identity: const UuidFocusIdentity(),
          commit: DriftFocusUnitOfWork(
            database: db!,
            awards: DriftAwardLedger(db!),
          ),
        ),
        clock: clock,
        identity: const UuidFocusIdentity(),
        chime: chime,
      );
      eventSub = service!.events.listen(events.add);
      await waitForReady(service!, owner: initialOwner);
    }

    Future<void> closeApp() async {
      await eventSub?.cancel();
      eventSub = null;
      await service?.dispose();
      service = null;
      await session.close();
      await db?.close();
      db = null;
      store = null;
      repository = null;
    }

    addTearDown(() async {
      await closeApp();
      temp.dispose();
    });

    Future<int> sessionCount() async =>
        (await db!.rawScalar('SELECT count(*) FROM focus_sessions'))! as int;
    Future<int> awardCount() async =>
        (await db!.rawScalar(
              "SELECT count(*) FROM xp_awards WHERE source = 'focus_done'",
            ))!
            as int;
    Future<int> outboxCount() async =>
        (await db!.rawScalar(
              "SELECT count(*) FROM pending_changes WHERE entity_type = 'focus_session'",
            ))!
            as int;

    await openApp(initialOwner: owner);

    // Scenario 2: Start 25/5 with injected clock, fire the live end timer once.
    events.clear();
    chime.plays = 0;
    await service!.start();
    final sessionId2 = service!.current.timer.sessionId!;
    final plannedEnd2 = service!.current.timer.plannedEndUtc!;
    expect(plannedEnd2, clock.now.add(const Duration(minutes: 25)));

    // Move near the planned end, re-arm a short real timer slice, then pass
    // the planned end so the live timer fires cleanly without real waiting.
    clock.now = plannedEnd2.subtract(const Duration(milliseconds: 50));
    await service!.recheck();
    clock.now = plannedEnd2;
    await service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(service!.current.timer.mode, FocusMode.shortBreak);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 5),
    );
    expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
    expect(chime.plays, 1);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);
    final stored2 = (await repository!.read(owner, sessionId2)).valueOrNull;
    expect(stored2, isNotNull);
    expect(stored2!.session.durationMinutes, 25);
    expect(stored2.session.completedAtUtc, plannedEnd2);
    expect(stored2.xp, 15);
    final sessionRow2 = (await db!.select(db!.focusSessions).get()).singleWhere(
      (r) => r.sessionId == sessionId2,
    );
    expect(sessionRow2.completedAt, focusUtcText(plannedEnd2));

    // Scenario 3: Pause at 20:00 remaining for 3 minutes, then resume.
    // Close and reopen on a clean idle focus state (without completing the
    // short break yet so Focus idle 25:00 starts cleanly — or clear snapshot
    // and reopen). Let's reset to clean focus state cleanly by clearing the
    // stored snapshot for a fresh session, or signing in fresh on owner:
    await closeApp();
    clock.now = DateTime.utc(2026, 12, 1, 10);
    await openApp(initialOwner: owner);
    // Notice after short-break idle we want a Focus session: let's clear the
    // snapshot before reopen? Wait: short-break idle was persisted in
    // foundation_preferences! Instead, clear only snapshot key for Scenario 3
    // test setup, then start fresh 25:00 focus run:
    await closeApp();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    await PreferenceFocusTimerStore(DriftLocalStore(db!)).clear();
    await db!.close();
    db = null;
    await openApp(initialOwner: owner);

    await service!.start();
    final sessionId3 = service!.current.timer.sessionId!;
    final initialPlannedEnd3 = service!.current.timer.plannedEndUtc!;
    expect(service!.current.timer.mode, FocusMode.focus);

    clock.now = clock.now.add(const Duration(minutes: 5));
    await service!.pause();
    expect(service!.current.timer.status, FocusTimerStatus.paused);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 20),
    );

    clock.now = clock.now.add(const Duration(minutes: 3));
    await service!.resume();
    expect(service!.current.timer.status, FocusTimerStatus.running);
    final shiftedPlannedEnd3 = service!.current.timer.plannedEndUtc!;
    expect(
      shiftedPlannedEnd3,
      initialPlannedEnd3.add(const Duration(minutes: 3)),
    );
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 20),
    );

    // Scenario 12: Simulated background past planned end -> lifecycle recheck()
    // records once at the planned end, no second record, no chime.
    events.clear();
    chime.plays = 0;
    clock.now = shiftedPlannedEnd3.add(const Duration(seconds: 2));
    await service!.recheck();
    await service!.recheck();

    expect(service!.current.timer.mode, FocusMode.shortBreak);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(await sessionCount(), 2);
    expect(await awardCount(), 2);
    expect(await outboxCount(), 2);
    final stored3 = (await repository!.read(owner, sessionId3)).valueOrNull;
    expect(stored3, isNotNull);
    expect(stored3!.session.completedAtUtc, shiftedPlannedEnd3);
    expect(stored3.xp, 15);
    expect(events, isEmpty);
    expect(chime.plays, 0);

    // Scenario 13: Closed app during running focus; reopen 10 min after planned
    // end -> completed once at its planned end, on short break idle, no chime.
    await closeApp();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    await PreferenceFocusTimerStore(DriftLocalStore(db!)).clear();
    await db!.close();
    db = null;

    clock.now = DateTime.utc(2026, 12, 1, 11);
    await openApp(initialOwner: owner);
    await service!.start();
    final sessionId13 = service!.current.timer.sessionId!;
    final plannedEnd13 = service!.current.timer.plannedEndUtc!;
    await closeApp();

    clock.now = plannedEnd13.add(const Duration(minutes: 10));
    events.clear();
    chime.plays = 0;
    await openApp(initialOwner: owner);

    expect(service!.current.timer.mode, FocusMode.shortBreak);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(await sessionCount(), 3);
    expect(await awardCount(), 3);
    expect(await outboxCount(), 3);
    final stored13 = (await repository!.read(owner, sessionId13)).valueOrNull;
    expect(stored13, isNotNull);
    expect(stored13!.session.completedAtUtc, plannedEnd13);
    expect(stored13.xp, 15);
    expect(chime.plays, 0);
    expect(events, isEmpty);

    // Scenario 14: Sign-out during running focus discards it; nothing recorded
    // and switching to another owner sees clean initial state.
    await closeApp();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    await PreferenceFocusTimerStore(DriftLocalStore(db!)).clear();
    await db!.close();
    db = null;

    clock.now = DateTime.utc(2026, 12, 1, 12);
    await openApp(initialOwner: owner);
    await service!.start();
    final discardedSessionId = service!.current.timer.sessionId!;
    final wouldHaveEndedAt = service!.current.timer.plannedEndUtc!;

    session.emit(
      const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
    );
    if (service!.current.owner != null) {
      await service!.state.firstWhere((view) => view.owner == null);
    }
    await service!.recheck();
    expect(service!.current.owner, isNull);
    expect(service!.current.timer, FocusTimer.initial());
    expect((await store!.read()).valueOrNull, isNull);

    clock.now = wouldHaveEndedAt.add(const Duration(minutes: 5));
    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: otherOwner,
      ),
    );
    await waitForReady(service!, owner: otherOwner);
    expect(service!.current.timer, FocusTimer.initial());
    expect(
      (await repository!.read(owner, discardedSessionId)).valueOrNull,
      isNull,
    );
    expect(await sessionCount(), 3);
    expect(await awardCount(), 3);

    // Scenario 19: Mute completion chime -> live end plays no chime; restart
    // keeps muted state.
    await closeApp();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    await PreferenceFocusTimerStore(DriftLocalStore(db!)).clear();
    await db!.close();
    db = null;

    clock.now = DateTime.utc(2026, 12, 1, 13);
    await openApp(initialOwner: owner);
    await service!.setChimeMuted(true);
    expect(service!.current.chimeMuted, isTrue);

    chime.plays = 0;
    events.clear();
    await service!.start();
    final plannedEnd19 = service!.current.timer.plannedEndUtc!;
    clock.now = plannedEnd19.subtract(const Duration(milliseconds: 50));
    await service!.recheck();
    clock.now = plannedEnd19;
    await service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(chime.plays, 0);
    expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
    expect(await sessionCount(), 4);
    expect(await awardCount(), 4);

    // Restart: mute flag stays true.
    await closeApp();
    await openApp(initialOwner: owner);
    expect(service!.current.chimeMuted, isTrue);
  });

  testWidgets('US2 flow: presets, nudges, limits, reset, skip, and break end', (
    tester,
  ) async {
    final temp = TemporaryDatabasePath();
    final path = temp.allocate();
    final clock = _MutableClock(DateTime.utc(2026, 12, 2, 9));
    final chime = _RecordingChime();

    FoundationDatabase? db;
    PreferenceFocusTimerStore? store;
    DriftFocusSessionRepository? repository;
    FocusTimerService? service;
    _SwitchableSession? session;
    final events = <FocusEvent>[];
    StreamSubscription<FocusEvent>? eventSub;

    Future<void> openApp() async {
      db = await FoundationDatabase.openEncrypted(path: path, key: key);
      store = PreferenceFocusTimerStore(DriftLocalStore(db!));
      repository = DriftFocusSessionRepository(db!);
      session = _SwitchableSession(
        const CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: owner,
        ),
      );
      service = FocusTimerService(
        session: session!,
        stateStore: store!,
        completeSession: CompleteFocusSession(
          clock: clock,
          identity: const UuidFocusIdentity(),
          commit: DriftFocusUnitOfWork(
            database: db!,
            awards: DriftAwardLedger(db!),
          ),
        ),
        clock: clock,
        identity: const UuidFocusIdentity(),
        chime: chime,
      );
      eventSub = service!.events.listen(events.add);
      await waitForReady(service!, owner: owner);
    }

    Future<void> closeApp() async {
      await eventSub?.cancel();
      eventSub = null;
      await service?.dispose();
      service = null;
      await session?.close();
      session = null;
      await db?.close();
      db = null;
      store = null;
      repository = null;
    }

    addTearDown(() async {
      await closeApp();
      temp.dispose();
    });

    Future<int> sessionCount() async =>
        (await db!.rawScalar('SELECT count(*) FROM focus_sessions'))! as int;
    Future<int> awardCount() async =>
        (await db!.rawScalar(
              "SELECT count(*) FROM xp_awards WHERE source = 'focus_done'",
            ))!
            as int;
    Future<int> outboxCount() async =>
        (await db!.rawScalar(
              "SELECT count(*) FROM pending_changes WHERE entity_type = 'focus_session'",
            ))!
            as int;

    await openApp();

    // Scenario 5: choose 50/10 (50 / 10 / 20), start, move clock to 40:00 left,
    // +1 gives 41:00 left, length 51, preset custom; let it end -> 51 min & 31 XP.
    await service!.selectPreset(FocusPreset.p50x10);
    expect(service!.current.timer.preset, FocusPreset.p50x10);
    expect(
      service!.current.timer.lengths,
      FocusLengths(
        focusMinutes: 50,
        shortBreakMinutes: 10,
        longBreakMinutes: 20,
      ),
    );
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 50),
    );

    await service!.start();
    final sessionId5 = service!.current.timer.sessionId!;
    clock.now = clock.now.add(const Duration(minutes: 10));
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 40),
    );

    await service!.nudge(1);
    expect(service!.current.timer.preset, FocusPreset.custom);
    expect(service!.current.timer.lengths.focusMinutes, 51);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 41),
    );

    final plannedEnd5 = service!.current.timer.plannedEndUtc!;
    events.clear();
    clock.now = plannedEnd5.subtract(const Duration(milliseconds: 50));
    await service!.recheck();
    clock.now = plannedEnd5;
    await service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.shortBreak &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(events, const [FocusEvent.completed(31, FocusMode.focus)]);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);

    final stored5 = (await repository!.read(owner, sessionId5)).valueOrNull;
    expect(stored5, isNotNull);
    expect(stored5!.session.durationMinutes, 51);
    expect(stored5.xp, 31);
    final dbSessionRow = (await db!.select(db!.focusSessions).get())
        .singleWhere((r) => r.sessionId == sessionId5);
    expect(dbSessionRow.durationMinutes, 51);
    final dbAwardRow = (await db!.select(db!.xpAwards).get()).singleWhere(
      (r) => r.source == 'focus_done' && r.sourceId == sessionId5,
    );
    expect(dbAwardRow.amount, 31);

    // Scenario 6: -1 at 1:30 left and +1 at length 180 are refused:
    // nothing saved, nothing changed.
    await service!.selectMode(FocusMode.focus);
    await service!.selectPreset(FocusPreset.p25x5);
    for (var i = 0; i < 23; i++) {
      await service!.nudge(-1);
    }
    expect(service!.current.timer.lengths.focusMinutes, 2);
    await service!.start();
    clock.now = clock.now.add(const Duration(seconds: 30));
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(seconds: 90),
    );
    expect(service!.current.canNudgeDown(clock.now), isFalse);

    final minTimerBefore = service!.current.timer;
    final minSnapshotBefore = (await store!.read()).valueOrNull;
    await service!.nudge(-1);
    expect(service!.current.timer, minTimerBefore);
    expect((await store!.read()).valueOrNull, minSnapshotBefore);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    await service!.reset();

    await service!.selectPreset(FocusPreset.p50x10);
    for (var i = 0; i < 130; i++) {
      await service!.nudge(1);
    }
    expect(service!.current.timer.lengths.focusMinutes, 180);
    expect(service!.current.canNudgeUp(clock.now), isFalse);

    final maxTimerBefore = service!.current.timer;
    final maxSnapshotBefore = (await store!.read()).valueOrNull;
    await service!.nudge(1);
    expect(service!.current.timer, maxTimerBefore);
    expect((await store!.read()).valueOrNull, maxSnapshotBefore);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);

    // Scenario 7: reset running focus, skip focus, skip break, let break finish:
    // no session or award added; reset returns to full length; skip advances mode;
    // finished break moves to focus idle.
    await service!.selectPreset(FocusPreset.p25x5);
    await service!.start();
    clock.now = clock.now.add(const Duration(minutes: 5));
    await service!.reset();
    expect(service!.current.timer.mode, FocusMode.focus);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 25),
    );
    expect(service!.current.timer.sessionId, isNull);
    expect(
      (await store!.read()).valueOrNull!.timer.status,
      FocusTimerStatus.idle,
    );
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);

    // Skip running focus -> short break idle.
    await service!.start();
    clock.now = clock.now.add(const Duration(minutes: 3));
    await service!.skip();
    expect(service!.current.timer.mode, FocusMode.shortBreak);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 5),
    );
    expect((await store!.read()).valueOrNull!.timer.mode, FocusMode.shortBreak);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);

    // Skip running break -> focus idle.
    await service!.start();
    clock.now = clock.now.add(const Duration(minutes: 1));
    await service!.skip();
    expect(service!.current.timer.mode, FocusMode.focus);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 25),
    );
    expect((await store!.read()).valueOrNull!.timer.mode, FocusMode.focus);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);

    // Let a break finish -> focus idle, no session or award added.
    await service!.selectMode(FocusMode.shortBreak);
    await service!.start();
    final plannedEndBreak = service!.current.timer.plannedEndUtc!;
    events.clear();
    clock.now = plannedEndBreak.subtract(const Duration(milliseconds: 50));
    await service!.recheck();
    clock.now = plannedEndBreak;
    await service!.state.firstWhere(
      (view) =>
          view.timer.mode == FocusMode.focus &&
          view.timer.status == FocusTimerStatus.idle,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );

    expect(service!.current.timer.mode, FocusMode.focus);
    expect(service!.current.timer.status, FocusTimerStatus.idle);
    expect(
      service!.current.timer.remainingAt(clock.now),
      const Duration(minutes: 25),
    );
    expect(events, const [FocusEvent.completed(0, FocusMode.shortBreak)]);
    expect((await store!.read()).valueOrNull!.timer.mode, FocusMode.focus);
    expect(await sessionCount(), 1);
    expect(await awardCount(), 1);
    expect(await outboxCount(), 1);
  });
}

Future<void> waitForReady(
  FocusTimerService service, {
  required String owner,
}) async {
  bool isTargetReady(FocusTimerView view) =>
      view.owner == owner && view.loadStatus == FocusTimerLoadStatus.ready;
  if (isTargetReady(service.current)) return;
  await service.state.firstWhere(isTargetReady);
}

final class _MutableClock implements FocusClockPort {
  _MutableClock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 0;

  @override
  String localDateAt(DateTime utc) {
    final d = utc.toUtc();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }
}

final class _RecordingChime implements FocusChimePort {
  var plays = 0;

  @override
  Future<void> play() async {
    plays++;
  }
}

final class _SwitchableSession implements CloudSessionPort {
  _SwitchableSession(this._initial);

  final CloudSessionSnapshot _initial;
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast();

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: _initial.accountId!));

  @override
  Stream<CloudSessionSnapshot> observeSession() async* {
    yield _initial;
    yield* _controller.stream;
  }

  Future<void> close() => _controller.close();
}
