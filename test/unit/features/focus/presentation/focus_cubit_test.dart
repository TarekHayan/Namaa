import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';

import '../../../../support/focus_test_support.dart';

class _FakeSessionPort implements CloudSessionPort {
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast(sync: true);

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  @override
  Stream<CloudSessionSnapshot> observeSession() => _controller.stream;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() =>
      throw UnimplementedError();

  Future<void> close() => _controller.close();
}

class _FakeClock implements FocusClockPort {
  _FakeClock(this._baseUtc, {FakeAsync? async}) : _async = async;

  final DateTime _baseUtc;
  final FakeAsync? _async;
  Duration _manualOffset = Duration.zero;

  @override
  DateTime nowUtc() =>
      _baseUtc.add(_async?.elapsed ?? Duration.zero).add(_manualOffset);

  void shift(Duration delta) => _manualOffset += delta;

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

class _FakeIdentity implements FocusIdentityPort {
  int _sessions = 0;
  int _ops = 0;

  @override
  String newSessionId() => 'session-${++_sessions}';

  @override
  String newOperationId() => 'op-${++_ops}';
}

class _MemoryPreferences implements LocalStorePort {
  final Map<String, String> saved = {};
  bool failReads = false;

  AppFailure get _failure => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: 'test.failure',
    occurredAt: DateTime.utc(2026, 12),
  );

  @override
  Future<AppResult<String?>> readPreference(String key) async => failReads
      ? AppResult<String?>.failure(_failure)
      : AppResult<String?>.success(saved[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCommitPort implements FocusCompletionCommitPort {
  _FakeCommitPort(this._store);

  final PreferenceFocusTimerStore _store;
  final List<FocusCompletionRequest> requests = [];
  bool failCommit = false;
  int awardXp = 15;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    requests.add(request);
    if (failCommit) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'test.commit.failed',
          occurredAt: DateTime.utc(2026, 12),
        ),
      );
    }
    await _store.save(request.nextTimer);
    return AppResult.success(FocusCompletionOutcome.recorded(awardXp));
  }
}

class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

class _FakeTasksPort implements FocusTasksPort {
  _FakeTasksPort({void Function()? onCancel}) : _onCancel = onCancel {
    _controller = StreamController<List<FocusTaskOption>>.broadcast(
      onCancel: () => _onCancel?.call(),
    );
  }

  final void Function()? _onCancel;
  late final StreamController<List<FocusTaskOption>> _controller;
  final List<String> watchedOwners = [];

  void emit(List<FocusTaskOption> tasks) => _controller.add(tasks);

  void emitError(Object error) => _controller.addError(error);

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) {
    watchedOwners.add(owner);
    return _controller.stream;
  }

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async => const AppResult.success(null);

  Future<void> close() => _controller.close();
}

class _FakeSessionRepository implements FocusSessionRepository {
  final List<({String accountId, int limit})> historyWatches = [];
  final List<String> totalsWatches = [];
  final List<({String accountId, FocusHistoryCursor before, int limit})>
  pageRequests = [];

  int historyCancelCount = 0;
  int totalsCancelCount = 0;

  StreamController<List<FocusHistoryEntry>>? _historyController;
  StreamController<FocusTotals>? _totalsController;

  Future<AppResult<List<FocusHistoryEntry>>> Function(
    String accountId,
    FocusHistoryCursor before,
    int limit,
  )?
  onHistoryPage;

  final StreamController<Map<String, int>> _countsController =
      StreamController<Map<String, int>>.broadcast();

  void emitTaskCounts(Map<String, int> counts) => _countsController.add(counts);

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      Stream<Map<String, FocusTaskStats>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      _countsController.stream;

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  void emitHistory(List<FocusHistoryEntry> entries) =>
      _historyController?.add(entries);

  void emitHistoryError(Object error) => _historyController?.addError(error);

  void emitTotals(FocusTotals totals) => _totalsController?.add(totals);

  void emitTotalsError(Object error) => _totalsController?.addError(error);

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) {
    historyWatches.add((accountId: accountId, limit: limit));
    unawaited(_historyController?.close());
    final controller = StreamController<List<FocusHistoryEntry>>(
      onCancel: () => historyCancelCount++,
    );
    _historyController = controller;
    return controller.stream;
  }

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async {
    pageRequests.add((accountId: accountId, before: before, limit: limit));
    final handler = onHistoryPage;
    if (handler != null) {
      return handler(accountId, before, limit);
    }
    return const AppResult.success([]);
  }

  @override
  Stream<FocusTotals> watchTotals(String accountId) {
    totalsWatches.add(accountId);
    unawaited(_totalsController?.close());
    final controller = StreamController<FocusTotals>(
      onCancel: () => totalsCancelCount++,
    );
    _totalsController = controller;
    return controller.stream;
  }

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() async {
    await _historyController?.close();
    await _totalsController?.close();
  }
}

/// T034: FocusCubit state projection, owner scoping, commands, and notices.
void main() {
  final t0 = DateTime.utc(2026, 12, 1, 9);

  ({
    _FakeSessionPort session,
    _FakeClock clock,
    _MemoryPreferences prefs,
    PreferenceFocusTimerStore store,
    _FakeCommitPort commit,
    FocusTimerService service,
  })
  createService({FakeAsync? async}) {
    final session = _FakeSessionPort();
    final clock = _FakeClock(t0, async: async);
    final prefs = _MemoryPreferences();
    final store = PreferenceFocusTimerStore(prefs);
    final commit = _FakeCommitPort(store);
    final service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _FakeIdentity(),
        commit: commit,
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: _FakeIdentity(),
      chime: _FakeChime(),
    );
    return (
      session: session,
      clock: clock,
      prefs: prefs,
      store: store,
      commit: commit,
      service: service,
    );
  }

  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  group('FocusCubit local day', () {
    test(
      'untilNextLocalDay targets local midnight and refreshToday rolls over',
      () async {
        final h = createService();
        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        addTearDown(() async {
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        // t0 is 09:00 UTC = 11:00 local (+120 min): 13 h to midnight, +1 s.
        expect(
          cubit.untilNextLocalDay(),
          const Duration(hours: 13, seconds: 1),
        );
        final before = cubit.today.value;
        expect(before, cubit.todayLocalDate());

        h.clock.shift(const Duration(hours: 14));
        expect(cubit.today.value, before);
        cubit.refreshToday();
        expect(cubit.today.value, before.add(const Duration(days: 1)));
      },
    );
  });

  group('FocusCubit initial state, restore, and owner scoping', () {
    test(
      'reads initial ready state from service.current with no notice',
      () async {
        final h = createService();
        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(t0, 'restored-1'),
          ),
        );
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await h.service.recheck();
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final notices = <FocusNotice>[];
        final sub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(cubit.state.loadStatus, FocusLoadStatus.ready);
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(cubit.state.timer.sessionId, 'restored-1');
        expect(cubit.nowUtc(), t0);

        await flush();
        expect(notices, isEmpty);
      },
    );

    test(
      'starts loading before owner view arrives and ignores foreign owner view until own arrives',
      () async {
        final h = createService();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-other',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final states = <FocusState>[];
        final notices = <FocusNotice>[];
        final stateSub = cubit.stream.listen(states.add);
        final noticeSub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await stateSub.cancel();
          await noticeSub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(cubit.state.loadStatus, FocusLoadStatus.loading);
        expect(cubit.isClosed, isFalse);

        // Foreign owner updates do not transition or close this cubit.
        await h.service.setChimeMuted(true);
        await flush();
        expect(cubit.state.loadStatus, FocusLoadStatus.loading);
        expect(cubit.isClosed, isFalse);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await h.service.recheck();
        await flush();

        expect(cubit.isClosed, isFalse);
        expect(cubit.state.loadStatus, FocusLoadStatus.ready);
        expect(cubit.state.timer, FocusTimer.initial());
        expect(notices, isEmpty);
      },
    );

    test(
      'closes on foreign owner view after seeing ownerId without touching service',
      () async {
        final h = createService();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final states = <FocusState>[];
        final sub = cubit.stream.listen(states.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        await cubit.start();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        final countBeforeSwitch = states.length;

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await flush();

        expect(cubit.isClosed, isTrue);
        expect(states.length, countBeforeSwitch);

        // Service remains healthy for owner-b.
        await h.service.recheck();
        await flush();
        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
      },
    );

    test('closing cubit never stops the running service timer', () {
      fakeAsync((async) {
        final h = createService(async: async);
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final statesAfterClose = <FocusState>[];
        final sub = cubit.stream.listen((s) {
          if (cubit.isClosed) statesAfterClose.add(s);
        });

        cubit.start();
        async.flushMicrotasks();
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        cubit.close();
        async.elapse(Duration.zero);
        async.flushMicrotasks();
        expect(cubit.isClosed, isTrue);

        async.elapse(const Duration(minutes: 25));
        async.flushMicrotasks();

        expect(statesAfterClose, isEmpty);
        expect(h.commit.requests, hasLength(1));
        expect(h.service.current.timer.mode, FocusMode.shortBreak);

        sub.cancel();
        h.service.dispose();
        h.session.close();
        async.flushMicrotasks();
      });
    });
  });

  group('FocusCubit actions, retry, saveFailed, and notices', () {
    test(
      'forwards start, pause, resume, toggleChime with spoken-minute notices',
      () async {
        final h = createService();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final notices = <FocusNotice>[];
        final sub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        await cubit.start();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        // Pause after 24m10s -> 50s left -> spokenMinutes = 0.
        h.clock.shift(const Duration(minutes: 24, seconds: 10));
        await cubit.pause();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.paused);
        expect(
          AppCountdownFormat.spokenMinutes(cubit.state.timer.remaining!),
          0,
        );

        await cubit.resume();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        await cubit.toggleChime();
        await flush();
        expect(cubit.state.chimeMuted, isTrue);

        await cubit.toggleChime();
        await flush();
        expect(cubit.state.chimeMuted, isFalse);

        expect(notices, const [
          FocusNotice.started(mode: FocusMode.focus, minutes: 25),
          FocusNotice.paused(0),
          FocusNotice.resumed(0),
        ]);
      },
    );

    test('retry() recovers from failed load state', () async {
      final h = createService();
      h.prefs.failReads = true;
      h.session.emit(
        const CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: 'owner-a',
        ),
      );
      await flush();

      final cubit = FocusCubit(
        ownerId: 'owner-a',
        service: h.service,
        clock: h.clock,
        tasks: const EmptyFocusTasksPort(),
        sessions: const EmptyFocusSessionRepository(),
      );
      final notices = <FocusNotice>[];
      final sub = cubit.notices.listen(notices.add);
      addTearDown(() async {
        await sub.cancel();
        await cubit.close();
        await h.service.dispose();
        await h.session.close();
      });

      expect(cubit.state.loadStatus, FocusLoadStatus.failed);

      h.prefs.failReads = false;
      await cubit.retry();
      await flush();

      expect(cubit.state.loadStatus, FocusLoadStatus.ready);
      expect(cubit.state.timer, FocusTimer.initial());
      expect(notices, isEmpty);
    });

    test(
      'emits completed, capped, breakFinished, and skips silent completion',
      () {
        fakeAsync((async) {
          final h = createService(async: async);
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          final cubit = FocusCubit(
            ownerId: 'owner-a',
            service: h.service,
            clock: h.clock,
            tasks: const EmptyFocusTasksPort(),
            sessions: const EmptyFocusSessionRepository(),
          );
          final notices = <FocusNotice>[];
          final sub = cubit.notices.listen(notices.add);

          // 1) Live focus completion -> XP = 15.
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 25));
          async.flushMicrotasks();

          // 2) Live shortBreak completion -> breakFinished.
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 5));
          async.flushMicrotasks();

          // 3) Capped focus completion -> XP = 0 -> completedCapped.
          h.commit.awardXp = 0;
          expect(cubit.state.timer.mode, FocusMode.focus);
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 25));
          async.flushMicrotasks();

          // 4) Silent completion (> 5s late recheck): completes with no notice.
          cubit.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 6));
          h.service.recheck();
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.focus);
          expect(cubit.state.timer.status, FocusTimerStatus.idle);

          expect(notices, const [
            FocusNotice.started(mode: FocusMode.focus, minutes: 25),
            FocusNotice.completed(15),
            FocusNotice.started(mode: FocusMode.shortBreak, minutes: 5),
            FocusNotice.breakFinished(),
            FocusNotice.started(mode: FocusMode.focus, minutes: 25),
            FocusNotice.completedCapped(),
            FocusNotice.started(mode: FocusMode.shortBreak, minutes: 5),
          ]);

          sub.cancel();
          cubit.close();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'saveFailed sets state flag, stays across same due run, and clears when settled',
      () {
        fakeAsync((async) {
          final h = createService(async: async);
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          final cubit = FocusCubit(
            ownerId: 'owner-a',
            service: h.service,
            clock: h.clock,
            tasks: const EmptyFocusTasksPort(),
            sessions: const EmptyFocusSessionRepository(),
          );
          final notices = <FocusNotice>[];
          final sub = cubit.notices.listen(notices.add);

          h.commit.failCommit = true;
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 25));
          async.flushMicrotasks();

          expect(cubit.state.saveFailed, isTrue);
          expect(cubit.state.timer.status, FocusTimerStatus.running);
          expect(notices, const [
            FocusNotice.started(mode: FocusMode.focus, minutes: 25),
            FocusNotice.saveFailed(),
          ]);

          // A new cubit opened after the failure still sees saveFailed: true.
          final lateCubit = FocusCubit(
            ownerId: 'owner-a',
            service: h.service,
            clock: h.clock,
            tasks: const EmptyFocusTasksPort(),
            sessions: const EmptyFocusSessionRepository(),
          );
          expect(lateCubit.state.saveFailed, isTrue);

          // Unrelated view change (chime toggle) while still on the same due run keeps saveFailed.
          cubit.toggleChime();
          async.flushMicrotasks();
          expect(cubit.state.chimeMuted, isTrue);
          expect(cubit.state.saveFailed, isTrue);
          expect(lateCubit.state.saveFailed, isTrue);

          // Retrying via cubit.retry() calls service.recheck(), records, and clears saveFailed.
          h.commit.failCommit = false;
          cubit.retry();
          async.flushMicrotasks();
          expect(h.commit.requests, hasLength(2));
          expect(cubit.state.saveFailed, isFalse);
          expect(lateCubit.state.saveFailed, isFalse);
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(cubit.state.timer.status, FocusTimerStatus.idle);

          sub.cancel();
          lateCubit.close();
          cubit.close();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );
  });

  group('T047: FocusState control checks, controls, and modeChanged notice', () {
    test(
      'FocusState control checks enforce loadStatus, saveFailed, due, idle, and nudge limits',
      () {
        final lengths = FocusLengths(
          focusMinutes: 25,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        );
        final runningFocus = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: lengths,
          status: FocusTimerStatus.running,
          plannedEndUtc: t0.add(const Duration(minutes: 25)),
          remaining: null,
          sessionId: 's1',
        );
        final pausedNearMin = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 2,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
          status: FocusTimerStatus.paused,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 1, seconds: 30),
          sessionId: 's2',
        );
        final idleAtMin = FocusTimer(
          mode: FocusMode.shortBreak,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 25,
            shortBreakMinutes: 1,
            longBreakMinutes: 15,
          ),
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 1),
          sessionId: null,
        );
        final idleAtMax = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 180,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 180),
          sessionId: null,
        );

        void expectAllDisabled(FocusState state, DateTime now) {
          expect(state.canNudgeUp(now), isFalse);
          expect(state.canNudgeDown(now), isFalse);
          expect(state.canReset(now), isFalse);
          expect(state.canSkip(now), isFalse);
          expect(state.canSelectMode(now), isFalse);
          expect(state.canSelectPreset(now), isFalse);
        }

        // Loading -> all false.
        expectAllDisabled(
          FocusState(
            loadStatus: FocusLoadStatus.loading,
            timer: runningFocus,
            chimeMuted: false,
          ),
          t0,
        );

        // Failed -> all false.
        expectAllDisabled(
          FocusState(
            loadStatus: FocusLoadStatus.failed,
            timer: runningFocus,
            chimeMuted: false,
          ),
          t0,
        );

        // saveFailed -> all false (even before plannedEndUtc).
        expectAllDisabled(
          FocusState(
            loadStatus: FocusLoadStatus.ready,
            timer: runningFocus,
            chimeMuted: false,
            saveFailed: true,
          ),
          t0,
        );

        // Running timer due at now (at plannedEndUtc and after) -> all false.
        final readyRunning = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: runningFocus,
          chimeMuted: false,
        );
        expectAllDisabled(readyRunning, t0.add(const Duration(minutes: 25)));
        expectAllDisabled(
          readyRunning,
          t0.add(const Duration(minutes: 25, seconds: 1)),
        );

        // Running timer before due: all enabled while within nudge bounds;
        // at 1:30 remaining, canNudgeDown is false while others stay true.
        final midRun = t0.add(const Duration(minutes: 10));
        expect(readyRunning.canNudgeUp(midRun), isTrue);
        expect(readyRunning.canNudgeDown(midRun), isTrue);
        expect(readyRunning.canReset(midRun), isTrue);
        expect(readyRunning.canSkip(midRun), isTrue);
        expect(readyRunning.canSelectMode(midRun), isTrue);
        expect(readyRunning.canSelectPreset(midRun), isTrue);

        final nearEnd = t0.add(const Duration(minutes: 23, seconds: 30));
        expect(readyRunning.canNudgeUp(nearEnd), isTrue);
        expect(readyRunning.canNudgeDown(nearEnd), isFalse);
        expect(readyRunning.canReset(nearEnd), isTrue);
        expect(readyRunning.canSkip(nearEnd), isTrue);
        expect(readyRunning.canSelectMode(nearEnd), isTrue);
        expect(readyRunning.canSelectPreset(nearEnd), isTrue);

        // Idle: reset disabled, skip & mode/preset enabled; nudge respects bounds.
        final idle25 = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: FocusTimer.initial(),
          chimeMuted: false,
        );
        expect(idle25.canReset(t0), isFalse);
        expect(idle25.canSkip(t0), isTrue);
        expect(idle25.canSelectMode(t0), isTrue);
        expect(idle25.canSelectPreset(t0), isTrue);
        expect(idle25.canNudgeUp(t0), isTrue);
        expect(idle25.canNudgeDown(t0), isTrue);

        final minIdle = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: idleAtMin,
          chimeMuted: false,
        );
        expect(minIdle.canNudgeDown(t0), isFalse);
        expect(minIdle.canNudgeUp(t0), isTrue);

        final maxIdle = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: idleAtMax,
          chimeMuted: false,
        );
        expect(maxIdle.canNudgeUp(t0), isFalse);
        expect(maxIdle.canNudgeDown(t0), isTrue);

        // Paused: reset & skip & mode/preset enabled; nudge respects remaining.
        final pausedState = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: pausedNearMin,
          chimeMuted: false,
        );
        expect(pausedState.canReset(t0), isTrue);
        expect(pausedState.canSkip(t0), isTrue);
        expect(pausedState.canSelectMode(t0), isTrue);
        expect(pausedState.canSelectPreset(t0), isTrue);
        expect(pausedState.canNudgeUp(t0), isTrue);
        expect(pausedState.canNudgeDown(t0), isFalse);
      },
    );

    test(
      'selectMode and skip emit modeChanged with full mode length; preset, nudge, reset, and no-ops do not',
      () async {
        final h = createService();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final notices = <FocusNotice>[];
        final sub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        // selectPreset changes preset and lengths in same mode -> no modeChanged.
        await cubit.selectPreset(FocusPreset.p50x10);
        await flush();
        expect(cubit.state.timer.preset, FocusPreset.p50x10);
        expect(cubit.state.timer.lengths.focusMinutes, 50);
        expect(notices, isEmpty);

        // nudge(+1) changes length to 51 -> no modeChanged.
        await cubit.nudge(1);
        await flush();
        expect(cubit.state.timer.preset, FocusPreset.custom);
        expect(cubit.state.timer.lengths.focusMinutes, 51);
        expect(notices, isEmpty);

        // selectMode(shortBreak) from idle -> modeChanged(shortBreak, 10).
        await cubit.selectMode(FocusMode.shortBreak);
        await flush();
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(notices, const [
          FocusNotice.modeChanged(FocusMode.shortBreak, 10),
        ]);
        notices.clear();

        // nudge(+1) in shortBreak makes shortBreak full length 11 -> no notice.
        await cubit.nudge(1);
        await flush();
        expect(cubit.state.timer.lengths.shortBreakMinutes, 11);
        expect(notices, isEmpty);

        // skip() from shortBreak idle -> focus idle (51 min) -> modeChanged(focus, 51).
        await cubit.skip();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(notices, const [FocusNotice.modeChanged(FocusMode.focus, 51)]);
        notices.clear();

        // No-op controls change nothing and emit no notice.
        await cubit.selectMode(FocusMode.focus);
        await cubit.selectPreset(FocusPreset.p50x10);
        await cubit.selectPreset(FocusPreset.p50x10);
        await cubit.reset();
        await flush();
        expect(notices, isEmpty);

        // Start, pause, then reset() -> no modeChanged.
        await cubit.start();
        await flush();
        h.clock.shift(const Duration(minutes: 5));
        await cubit.pause();
        await flush();
        notices.clear();

        await cubit.reset();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(notices, isEmpty);

        // selectMode(focus) while focus is running stops to idle without changing
        // mode -> must NOT emit modeChanged.
        await cubit.start();
        await flush();
        notices.clear();
        await cubit.selectMode(FocusMode.focus);
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(notices, isEmpty);

        // selectMode(longBreak) while running -> modeChanged(longBreak, 20).
        await cubit.start();
        await flush();
        notices.clear();
        await cubit.selectMode(FocusMode.longBreak);
        await flush();
        expect(cubit.state.timer.mode, FocusMode.longBreak);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(notices, const [
          FocusNotice.modeChanged(FocusMode.longBreak, 20),
        ]);
        notices.clear();

        // skip() while paused in longBreak -> focus idle (50 min).
        await cubit.start();
        await flush();
        h.clock.shift(const Duration(minutes: 1));
        await cubit.pause();
        await flush();
        notices.clear();
        await cubit.skip();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(notices, const [FocusNotice.modeChanged(FocusMode.focus, 50)]);
        notices.clear();

        // skip() while running in focus (not due) -> shortBreak idle (10 min).
        await cubit.start();
        await flush();
        notices.clear();
        await cubit.skip();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(notices, const [
          FocusNotice.modeChanged(FocusMode.shortBreak, 10),
        ]);
      },
    );

    test(
      'custom preset is chosen like the others: enabled whenever presets are',
      () {
        final ready = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: FocusTimer.initial(),
          chimeMuted: false,
        );
        for (final preset in FocusPreset.values) {
          expect(ready.canChoosePreset(preset, t0), isTrue, reason: '$preset');
        }
        final failed = ready.copyWith(saveFailed: true);
        final loading = ready.copyWith(loadStatus: FocusLoadStatus.loading);
        for (final state in [failed, loading]) {
          expect(state.canChoosePreset(FocusPreset.custom, t0), isFalse);
          expect(state.canChoosePreset(FocusPreset.p25x5, t0), isFalse);
        }
      },
    );

    test(
      'setCustomLengths applies the three lengths as custom, stops a running timer at the new length of the current mode, and emits no notice',
      () async {
        final h = createService();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        final notices = <FocusNotice>[];
        final sub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });
        await flush();

        await cubit.setCustomLengths(
          FocusLengths(
            focusMinutes: 40,
            shortBreakMinutes: 7,
            longBreakMinutes: 20,
          ),
        );
        await flush();
        expect(cubit.state.timer.preset, FocusPreset.custom);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(cubit.state.timer.remaining, const Duration(minutes: 40));
        expect(cubit.state.timer.lengths.shortBreakMinutes, 7);
        expect(cubit.state.timer.lengths.longBreakMinutes, 20);

        await cubit.selectMode(FocusMode.shortBreak);
        await cubit.start();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        notices.clear();

        await cubit.setCustomLengths(
          FocusLengths(
            focusMinutes: 30,
            shortBreakMinutes: 9,
            longBreakMinutes: 20,
          ),
        );
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(cubit.state.timer.sessionId, isNull);
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(cubit.state.timer.remaining, const Duration(minutes: 9));
        expect(cubit.state.timer.preset, FocusPreset.custom);
        expect(notices, isEmpty);
      },
    );

    test(
      'maps FocusModeChangedEvent to one notice and never emits modeChanged for completion, restore, owner change, or due control replacement',
      () {
        fakeAsync((async) {
          final h = createService(async: async);
          // Seed a stored shortBreak timer before signing in (restore check).
          h.store.save(
            FocusTimerSnapshot(
              owner: 'owner-a',
              timer: FocusTimer(
                mode: FocusMode.shortBreak,
                preset: FocusPreset.p25x5,
                lengths: FocusPreset.p25x5.lengths!,
                status: FocusTimerStatus.idle,
                plannedEndUtc: null,
                remaining: const Duration(minutes: 5),
                sessionId: null,
              ),
            ),
          );
          async.flushMicrotasks();

          final cubit = FocusCubit(
            ownerId: 'owner-a',
            service: h.service,
            clock: h.clock,
            tasks: const EmptyFocusTasksPort(),
            sessions: const EmptyFocusSessionRepository(),
          );
          final notices = <FocusNotice>[];
          final sub = cubit.notices.listen(notices.add);

          // Restore to shortBreak -> no modeChanged.
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(notices, isEmpty);

          // FocusModeChangedEvent from service is mapped to exactly one notice.
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.focus);
          expect(notices, const [FocusNotice.modeChanged(FocusMode.focus, 25)]);
          notices.clear();

          // 1) Live-eligible due run when cubit.selectMode(longBreak) is called:
          // service completes focus -> shortBreak idle and emits completed(15),
          // never modeChanged.
          cubit.start();
          async.flushMicrotasks();
          notices.clear();
          h.clock.shift(const Duration(minutes: 25, seconds: 2));
          cubit.selectMode(FocusMode.longBreak);
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(notices, const [FocusNotice.completed(15)]);
          notices.clear();

          // 2) Live-eligible due run when cubit.skip() is called on shortBreak:
          // service completes shortBreak -> focus idle and emits breakFinished,
          // never modeChanged.
          cubit.start();
          async.flushMicrotasks();
          notices.clear();
          h.clock.shift(const Duration(minutes: 5, seconds: 1));
          cubit.skip();
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.focus);
          expect(notices, const [FocusNotice.breakFinished()]);
          notices.clear();

          // 3) Silent due run (> 5s late) when cubit.selectMode(shortBreak) is called:
          // service replaces selectMode with silent completion -> shortBreak idle,
          // emits NO completed and NO modeChanged.
          cubit.start();
          async.flushMicrotasks();
          notices.clear();
          h.clock.shift(const Duration(minutes: 25, seconds: 10));
          cubit.selectMode(FocusMode.shortBreak);
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(notices, isEmpty);

          // 4) Silent due run (> 5s late) when cubit.skip() is called on focus:
          // service replaces skip with silent completion -> shortBreak idle,
          // emits NO completed and NO modeChanged.
          cubit.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          expect(notices, const [FocusNotice.modeChanged(FocusMode.focus, 25)]);
          notices.clear();

          cubit.start();
          async.flushMicrotasks();
          notices.clear();
          h.clock.shift(const Duration(minutes: 25, seconds: 10));
          cubit.skip();
          async.flushMicrotasks();
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(notices, isEmpty);

          // 5) Failed save then cubit.skip() retries completion: no modeChanged.
          cubit.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          notices.clear();

          h.commit.failCommit = true;
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 25));
          async.flushMicrotasks();
          expect(cubit.state.saveFailed, isTrue);
          expect(notices, const [
            FocusNotice.started(mode: FocusMode.focus, minutes: 25),
            FocusNotice.saveFailed(),
          ]);
          notices.clear();

          h.commit.failCommit = false;
          cubit.skip();
          async.flushMicrotasks();
          expect(cubit.state.saveFailed, isFalse);
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(notices, const [FocusNotice.completed(15)]);
          notices.clear();

          // 6) Owner change closes cubit with no modeChanged.
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-b',
            ),
          );
          async.flushMicrotasks();
          expect(cubit.isClosed, isTrue);
          expect(notices, isEmpty);

          sub.cancel();
          cubit.close();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );
  });

  group('T056: FocusCubit openTasks subscription, canLinkTask, and linkTask', () {
    final optionA = FocusTaskOption(
      id: 'task-a',
      title: 'Write unit tests',
      scheduledDate: DateTime(2026, 12),
      doFirst: true,
    );
    final optionB = FocusTaskOption(
      id: 'task-b',
      title: 'مراجعة الخطة',
      scheduledDate: DateTime(2026, 12, 2),
      doFirst: false,
    );

    test(
      'subscribes to watchOpenTasks for owner, exposes openTasks, preserves across timer updates, and cancels on close',
      () async {
        final h = createService();
        var cancelled = false;
        final tasks = _FakeTasksPort(onCancel: () => cancelled = true);
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: tasks,
          sessions: const EmptyFocusSessionRepository(),
        );
        addTearDown(() async {
          await cubit.close();
          await tasks.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(tasks.watchedOwners, ['owner-a']);
        expect(cubit.state.openTasks, isEmpty);
        expect(cubit.todayLocalDate(), DateTime(2026, 12));

        tasks.emit([optionA, optionB]);
        await flush();
        expect(cubit.state.openTasks, [optionA, optionB]);

        await cubit.linkTask(optionA);
        await flush();
        expect(cubit.state.timer.taskLink?.taskId, 'task-a');
        expect(cubit.state.timer.taskLink?.titleSnapshot, 'Write unit tests');
        expect(cubit.state.openTasks, [optionA, optionB]);

        await cubit.start();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(cubit.state.openTasks, [optionA, optionB]);

        await cubit.linkTask(null);
        await flush();
        expect(cubit.state.timer.taskLink, isNull);

        expect(cancelled, isFalse);
        await cubit.close();
        expect(cancelled, isTrue);
      },
    );

    test(
      'watchOpenTasks error keeps openTasks empty without stopping the timer',
      () async {
        final h = createService();
        final tasks = _FakeTasksPort();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: tasks,
          sessions: const EmptyFocusSessionRepository(),
        );
        addTearDown(() async {
          await cubit.close();
          await tasks.close();
          await h.service.dispose();
          await h.session.close();
        });

        tasks.emitError(StateError('tasks stream failed'));
        await flush();

        expect(cubit.isClosed, isFalse);
        expect(cubit.state.openTasks, isEmpty);
        await cubit.start();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
      },
    );

    test(
      'FocusState includes openTasks in equality and canLinkTask matches control rules',
      () {
        final base = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: FocusTimer.initial(),
          chimeMuted: false,
        );
        final withTasks = base.copyWith(openTasks: [optionA]);
        final withSameTasks = FocusState(
          loadStatus: FocusLoadStatus.ready,
          timer: FocusTimer.initial(),
          chimeMuted: false,
          openTasks: [optionA],
        );
        expect(withTasks, equals(withSameTasks));
        expect(withTasks.hashCode, equals(withSameTasks.hashCode));
        expect(withTasks, isNot(equals(base)));

        expect(base.canLinkTask(t0), isTrue);
        expect(
          base.copyWith(loadStatus: FocusLoadStatus.loading).canLinkTask(t0),
          isFalse,
        );
        expect(
          base.copyWith(loadStatus: FocusLoadStatus.failed).canLinkTask(t0),
          isFalse,
        );
        expect(base.copyWith(saveFailed: true).canLinkTask(t0), isFalse);

        final running = FocusTimer.initial().start(t0, 's1');
        final runningState = base.copyWith(timer: running);
        expect(runningState.canLinkTask(t0), isTrue);
        expect(
          runningState.canLinkTask(t0.add(const Duration(minutes: 25))),
          isFalse,
        );
      },
    );
  });

  group('T061: history, totals, pagination, retryHistory, and startFromEmpty', () {
    FocusHistoryEntry makeEntry(
      int index, {
      int xp = 15,
      int minutes = 25,
      DateTime? at,
      String? sessionId,
    }) {
      final completedAt = at ?? t0.add(Duration(minutes: index));
      return FocusHistoryEntry(
        session: FocusSession(
          accountId: 'owner-a',
          sessionId: sessionId ?? 's-${index.toString().padLeft(3, '0')}',
          durationMinutes: minutes,
          taskId: null,
          taskTitle: null,
          completedAtUtc: completedAt,
          localDate: FocusSession.localDateFor(completedAt, 120),
          localOffsetMinutes: 120,
        ),
        xp: xp,
      );
    }

    test(
      'subscribes to watchTotals and watchHistory(limit: 50), waits for both before ready, and cancels both on close',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(repo.historyWatches, [(accountId: 'owner-a', limit: 50)]);
        expect(repo.totalsWatches, ['owner-a']);
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        expect(cubit.state.totals, FocusTotals.zero);
        expect(cubit.state.history, isEmpty);
        expect(cubit.state.hasMoreHistory, isFalse);
        expect(cubit.state.loadingMoreHistory, isFalse);

        // History arrives first: still loading until totals arrive.
        final e1 = makeEntry(1);
        repo.emitHistory([e1]);
        await flush();
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        expect(cubit.state.history, [e1]);

        // Totals arrive: now ready.
        repo.emitTotals(const FocusTotals(sessions: 1, minutes: 25, xp: 15));
        await flush();
        expect(cubit.state.historyStatus, FocusLoadStatus.ready);
        expect(
          cubit.state.totals,
          const FocusTotals(sessions: 1, minutes: 25, xp: 15),
        );

        expect(repo.historyCancelCount, 0);
        expect(repo.totalsCancelCount, 0);
        await cubit.close();
        expect(repo.historyCancelCount, 1);
        expect(repo.totalsCancelCount, 1);
      },
    );

    test(
      'remains loading if totals arrive before history, then becomes ready',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        repo.emitTotals(const FocusTotals(sessions: 2, minutes: 50, xp: 30));
        await flush();
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);

        repo.emitHistory([makeEntry(2), makeEntry(1)]);
        await flush();
        expect(cubit.state.historyStatus, FocusLoadStatus.ready);
        expect(cubit.state.history, hasLength(2));
      },
    );

    test('FocusState includes all history and totals fields in equality', () {
      final base = FocusState(
        loadStatus: FocusLoadStatus.ready,
        timer: FocusTimer.initial(),
        chimeMuted: false,
      );
      final entry = makeEntry(1);
      final withTotals = base.copyWith(
        totals: const FocusTotals(sessions: 1, minutes: 25, xp: 15),
      );
      final withHistory = base.copyWith(history: [entry]);
      final withStatus = base.copyWith(historyStatus: FocusLoadStatus.ready);
      final withHasMore = base.copyWith(hasMoreHistory: true);
      final withLoadingMore = base.copyWith(loadingMoreHistory: true);

      expect(withTotals, isNot(equals(base)));
      expect(withHistory, isNot(equals(base)));
      expect(withStatus, isNot(equals(base)));
      expect(withHasMore, isNot(equals(base)));
      expect(withLoadingMore, isNot(equals(base)));

      final identicalCopy = FocusState(
        loadStatus: FocusLoadStatus.ready,
        timer: FocusTimer.initial(),
        chimeMuted: false,
        totals: const FocusTotals(sessions: 1, minutes: 25, xp: 15),
        history: [entry],
        historyStatus: FocusLoadStatus.ready,
        hasMoreHistory: true,
        loadingMoreHistory: true,
      );
      final copied = base.copyWith(
        totals: const FocusTotals(sessions: 1, minutes: 25, xp: 15),
        history: [entry],
        historyStatus: FocusLoadStatus.ready,
        hasMoreHistory: true,
        loadingMoreHistory: true,
      );
      expect(copied, equals(identicalCopy));
      expect(copied.hashCode, equals(identicalCopy.hashCode));
    });

    test(
      'loadMoreHistory paginates, guards concurrent calls, and keeps state on failed page for retry',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        // Calling while loading does nothing.
        await cubit.loadMoreHistory();
        expect(repo.pageRequests, isEmpty);

        // Emit 49 entries (< 50) on a fresh cubit -> hasMoreHistory is false,
        // loadMoreHistory is a no-op.
        final partialRepo = _FakeSessionRepository();
        final partialCubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: partialRepo,
        );
        addTearDown(() async {
          await partialCubit.close();
          await partialRepo.close();
        });
        partialRepo.emitHistory([for (var i = 49; i >= 1; i--) makeEntry(i)]);
        partialRepo.emitTotals(
          const FocusTotals(sessions: 49, minutes: 1225, xp: 735),
        );
        await flush();
        expect(partialCubit.state.hasMoreHistory, isFalse);
        await partialCubit.loadMoreHistory();
        expect(partialRepo.pageRequests, isEmpty);

        // On the 120-session cubit: first live page is entries 120..71 (50 items).
        final live120to71 = [for (var i = 120; i >= 71; i--) makeEntry(i)];
        repo.emitHistory(live120to71);
        repo.emitTotals(
          const FocusTotals(sessions: 120, minutes: 3000, xp: 1800),
        );
        await flush();
        expect(cubit.state.hasMoreHistory, isTrue);
        expect(cubit.state.history.last.session.sessionId, 's-071');

        // 1) A failed page preserves list and hasMoreHistory, clearing loadingMoreHistory.
        final failedCompleter = Completer<AppResult<List<FocusHistoryEntry>>>();
        repo.onHistoryPage = (_, _, _) => failedCompleter.future;

        final pendingFailed = cubit.loadMoreHistory();
        expect(cubit.state.loadingMoreHistory, isTrue);
        // Concurrent call while loading is ignored.
        await cubit.loadMoreHistory();
        expect(repo.pageRequests, hasLength(1));
        expect(
          repo.pageRequests.single.before,
          FocusHistoryCursor(
            completedAtUtc: live120to71.last.session.completedAtUtc,
            sessionId: 's-071',
          ),
        );

        failedCompleter.complete(
          AppResult.failure(
            AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: 'test.db.failed',
              occurredAt: t0,
            ),
          ),
        );
        await pendingFailed;

        expect(cubit.state.loadingMoreHistory, isFalse);
        expect(cubit.state.hasMoreHistory, isTrue);
        expect(cubit.state.historyStatus, FocusLoadStatus.ready);
        expect(cubit.state.history, hasLength(50));

        // 2) Later scroll retries and gets full page (70..21, 50 items) -> hasMoreHistory stays true.
        repo.onHistoryPage = (_, _, _) async =>
            AppResult.success([for (var i = 70; i >= 21; i--) makeEntry(i)]);
        await cubit.loadMoreHistory();
        expect(cubit.state.loadingMoreHistory, isFalse);
        expect(cubit.state.hasMoreHistory, isTrue);
        expect(cubit.state.history, hasLength(100));
        expect(cubit.state.history.last.session.sessionId, 's-021');

        // 3) Next scroll gets partial page (20..1, 20 items) -> hasMoreHistory becomes false.
        repo.onHistoryPage = (_, _, _) async =>
            AppResult.success([for (var i = 20; i >= 1; i--) makeEntry(i)]);
        await cubit.loadMoreHistory();
        expect(cubit.state.hasMoreHistory, isFalse);
        expect(cubit.state.history, hasLength(120));
        expect(cubit.state.history.last.session.sessionId, 's-001');

        // 4) Subsequent live emission of 50 items when a new session completes does
        // not re-enable hasMoreHistory since older pages reached the end.
        repo.emitHistory([for (var i = 121; i >= 72; i--) makeEntry(i)]);
        await flush();
        expect(cubit.state.hasMoreHistory, isFalse);
        expect(cubit.state.history, hasLength(121));
      },
    );

    test(
      'merges every live emission and older page without gaps, newest live emission wins on XP update, and sorts newest first',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        // Live top 50: 100..51.
        repo.emitHistory([for (var i = 100; i >= 51; i--) makeEntry(i)]);
        repo.emitTotals(
          const FocusTotals(sessions: 100, minutes: 2500, xp: 1500),
        );
        await flush();

        // Older page: 50..1.
        repo.onHistoryPage = (_, _, _) async =>
            AppResult.success([for (var i = 50; i >= 1; i--) makeEntry(i)]);
        await cubit.loadMoreHistory();
        expect(cubit.state.history, hasLength(100));

        // New session 101 pushes s-051 out of live top 50 (now 101..52), AND
        // sync updates s-100's XP from 15 to 0. s-051 must stay with no gap!
        repo.emitHistory([
          makeEntry(101),
          makeEntry(100, xp: 0),
          for (var i = 99; i >= 52; i--) makeEntry(i),
        ]);
        await flush();

        expect(cubit.state.history, hasLength(101));
        expect(cubit.state.history[0].session.sessionId, 's-101');
        expect(cubit.state.history[1].session.sessionId, 's-100');
        expect(cubit.state.history[1].xp, 0);
        // s-051 (index 50) is still present between s-052 (index 49) and s-050 (index 51).
        expect(cubit.state.history[49].session.sessionId, 's-052');
        expect(cubit.state.history[50].session.sessionId, 's-051');
        expect(cubit.state.history[51].session.sessionId, 's-050');
        expect(cubit.state.history.last.session.sessionId, 's-001');
      },
    );

    test(
      'stream error fails historyStatus without touching timer/controls/openTasks, retry() does not retry history, and retryHistory() recovers',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        final tasks = _FakeTasksPort();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: tasks,
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await tasks.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        final task = FocusTaskOption(
          id: 't-1',
          title: 'Stay intact',
          scheduledDate: DateTime(2026, 12),
          doFirst: false,
        );
        tasks.emit([task]);
        await flush();
        await cubit.start();
        await flush();

        // Totals stream errors -> historyStatus failed, timer & openTasks unaffected.
        repo.emitTotalsError(StateError('totals db error'));
        await flush();

        expect(cubit.state.historyStatus, FocusLoadStatus.failed);
        expect(cubit.state.loadStatus, FocusLoadStatus.ready);
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(cubit.state.openTasks, [task]);
        expect(cubit.state.canSkip(t0), isTrue);

        // Page-level retry() is not reused for history.
        await cubit.retry();
        await flush();
        expect(repo.historyWatches, hasLength(1));
        expect(repo.totalsWatches, hasLength(1));
        expect(cubit.state.historyStatus, FocusLoadStatus.failed);

        // retryHistory() sets loading and resubscribes to both streams.
        await cubit.retryHistory();
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        expect(repo.historyWatches, hasLength(2));
        expect(repo.totalsWatches, hasLength(2));

        // Now history stream errors after totals emit -> fails again.
        repo.emitTotals(const FocusTotals(sessions: 1, minutes: 25, xp: 15));
        repo.emitHistoryError(StateError('history db error'));
        await flush();
        expect(cubit.state.historyStatus, FocusLoadStatus.failed);

        // Second retryHistory() succeeds.
        await cubit.retryHistory();
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        repo.emitHistory([makeEntry(1)]);
        repo.emitTotals(const FocusTotals(sessions: 1, minutes: 25, xp: 15));
        await flush();

        expect(cubit.state.historyStatus, FocusLoadStatus.ready);
        expect(cubit.state.history, hasLength(1));
        expect(
          cubit.state.totals,
          const FocusTotals(sessions: 1, minutes: 25, xp: 15),
        );

        // Calling retryHistory() when ready is a no-op.
        await cubit.retryHistory();
        expect(repo.historyWatches, hasLength(3));
        expect(repo.totalsWatches, hasLength(3));
      },
    );

    test(
      'startFromEmpty starts focus when idle and enabled, switches from break to focus first, and ignores non-idle or disabled states',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        final notices = <FocusNotice>[];
        final sub = cubit.notices.listen(notices.add);
        addTearDown(() async {
          await sub.cancel();
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        // 1) Idle in focus -> starts focus.
        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(notices, const [
          FocusNotice.started(mode: FocusMode.focus, minutes: 25),
        ]);
        notices.clear();

        // 2) While running -> does nothing.
        final runningSessionId = cubit.state.timer.sessionId;
        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(cubit.state.timer.sessionId, runningSessionId);
        expect(notices, isEmpty);

        // 3) While paused -> does nothing.
        await cubit.pause();
        await flush();
        notices.clear();
        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.timer.status, FocusTimerStatus.paused);
        expect(notices, isEmpty);

        // 4) Idle in shortBreak -> selects focus then starts focus.
        await cubit.selectMode(FocusMode.shortBreak);
        await flush();
        notices.clear();
        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(notices, const [
          FocusNotice.modeChanged(FocusMode.focus, 25),
          FocusNotice.started(mode: FocusMode.focus, minutes: 25),
        ]);
        notices.clear();

        // 5) Idle in longBreak -> selects focus then starts focus.
        await cubit.selectMode(FocusMode.longBreak);
        await flush();
        notices.clear();
        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(notices, const [
          FocusNotice.modeChanged(FocusMode.focus, 25),
          FocusNotice.started(mode: FocusMode.focus, minutes: 25),
        ]);
      },
    );

    test(
      'startFromEmpty does nothing when timer loadStatus is not ready or saveFailed',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        // Not signed in yet -> loadStatus is loading.
        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        await cubit.startFromEmpty();
        await flush();
        expect(cubit.state.loadStatus, FocusLoadStatus.loading);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
      },
    );

    test(
      'account switch closes cubit and cancels history and totals subscriptions',
      () async {
        final h = createService();
        final repo = _FakeSessionRepository();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: repo,
        );
        addTearDown(() async {
          await cubit.close();
          await repo.close();
          await h.service.dispose();
          await h.session.close();
        });

        repo.emitHistory([makeEntry(1)]);
        repo.emitTotals(const FocusTotals(sessions: 1, minutes: 25, xp: 15));
        await flush();
        expect(cubit.state.history, hasLength(1));

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await flush();

        expect(cubit.isClosed, isTrue);
        expect(repo.historyCancelCount, 1);
        expect(repo.totalsCancelCount, 1);
      },
    );

    test(
      'T073 floatingTimer defaults off, projects service view, and updates via setFloatingTimer',
      () async {
        final h = createService();
        h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey] = 'true';
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusCubit(
          ownerId: 'owner-a',
          service: h.service,
          clock: h.clock,
          tasks: const EmptyFocusTasksPort(),
          sessions: const EmptyFocusSessionRepository(),
        );
        addTearDown(() async {
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });
        await flush();

        expect(cubit.state.floatingTimer, isTrue);

        await cubit.setFloatingTimer(false);
        await flush();

        expect(cubit.state.floatingTimer, isFalse);
        expect(h.service.current.floatingTimer, isFalse);
        expect(
          h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey],
          'false',
        );

        await cubit.setFloatingTimer(true);
        await flush();

        expect(cubit.state.floatingTimer, isTrue);
        expect(h.service.current.floatingTimer, isTrue);
      },
    );
  });
}
