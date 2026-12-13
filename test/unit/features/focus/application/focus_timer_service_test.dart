import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

class _FakeSessionPort implements CloudSessionPort {
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast(sync: true);

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  void emitError(Object error) => _controller.addError(error);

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

  DateTime _baseUtc;
  final FakeAsync? _async;
  Duration _manualOffset = Duration.zero;

  @override
  DateTime nowUtc() =>
      _baseUtc.add(_async?.elapsed ?? Duration.zero).add(_manualOffset);

  void shift(Duration delta) => _manualOffset += delta;

  void setNow(DateTime utc) {
    _baseUtc = utc.toUtc();
    _manualOffset = Duration.zero;
  }

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

class _SteppedBackClock implements FocusClockPort {
  _SteppedBackClock(this._baseUtc, this._async);

  final DateTime _baseUtc;
  final FakeAsync _async;
  Duration _offset = Duration.zero;
  Duration? _pendingStepBack;
  bool _armedForSecondRead = false;

  void stepBackOnceBy(Duration delta) => _pendingStepBack = delta;

  @override
  DateTime nowUtc() {
    if (_armedForSecondRead) {
      _armedForSecondRead = false;
      _offset -= _pendingStepBack!;
      _pendingStepBack = null;
    } else if (_pendingStepBack != null &&
        _async.elapsed >= const Duration(minutes: 25)) {
      _armedForSecondRead = true;
    }
    return _baseUtc.add(_async.elapsed).add(_offset);
  }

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
  bool failWrites = false;
  Completer<AppResult<String?>>? blockedTimerRead;
  Completer<AppResult<void>>? blockedSave;
  int timerReads = 0;
  int timerSaves = 0;

  AppFailure get _failure => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: 'test.failure',
    occurredAt: DateTime.utc(2026, 11, 24),
  );

  @override
  Future<AppResult<String?>> readPreference(String key) {
    if (key == PreferenceFocusTimerStore.timerKey) {
      timerReads++;
      final blocked = blockedTimerRead;
      if (blocked != null) {
        blockedTimerRead = null;
        return blocked.future;
      }
    }
    return Future<AppResult<String?>>.value(
      failReads
          ? AppResult<String?>.failure(_failure)
          : AppResult<String?>.success(saved[key]),
    );
  }

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    final blocked = blockedSave;
    if (blocked != null) {
      blockedSave = null;
      final res = await blocked.future;
      if (res.failureOrNull != null) return res;
      saved[key] = value;
      return res;
    }
    if (failWrites) return AppResult<void>.failure(_failure);
    if (key == PreferenceFocusTimerStore.timerKey) timerSaves++;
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
  final Set<String> recordedIds = {};
  bool failCommit = false;
  Completer<AppResult<FocusCompletionOutcome>>? blockedCommit;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    requests.add(request);
    final blocked = blockedCommit;
    if (blocked != null) {
      blockedCommit = null;
      return blocked.future;
    }
    if (failCommit) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'test.commit.failed',
          occurredAt: DateTime.utc(2026, 11, 24),
        ),
      );
    }
    final isNew = recordedIds.add(request.session.sessionId);
    await _store.save(request.nextTimer);
    return AppResult.success(
      isNew
          ? const FocusCompletionOutcome.recorded(15)
          : const FocusCompletionOutcome.alreadyRecorded(15),
    );
  }
}

class _FakeChime implements FocusChimePort {
  int plays = 0;
  bool throwSync = false;
  bool failAsync = false;

  @override
  Future<void> play() {
    plays++;
    if (throwSync) throw StateError('audio sync error');
    if (failAsync) return Future<void>.error(StateError('audio async error'));
    return Future<void>.value();
  }
}

class _FakeAlertTitles implements FocusAlertTitles {
  String focusTitle = 'Focus session finished';
  String breakTitle = 'Break finished';

  @override
  String titleFor(FocusMode mode) =>
      mode == FocusMode.focus ? focusTitle : breakTitle;
}

class _FakeAlertPort implements FocusAlertPort {
  @override
  bool schedulesWhenClosed = true;

  FocusAlertPermission permissionResult = FocusAlertPermission.granted;
  Completer<FocusAlertPermission>? blockedPermission;
  bool throwSyncOnPermission = false;
  bool failAsyncOnPermission = false;
  bool throwSyncOnSchedule = false;
  bool failAsyncOnSchedule = false;
  bool throwSyncOnCancel = false;
  bool failAsyncOnCancel = false;
  bool throwSyncOnDismiss = false;
  bool failAsyncOnDismiss = false;

  int permissionRequests = 0;
  final List<({DateTime endsAtUtc, FocusMode mode, String title})> scheduled =
      [];
  int cancellations = 0;
  int dismissals = 0;
  final List<String> callOrder = [];

  @override
  Future<FocusAlertPermission> requestPermissionOnce() {
    permissionRequests++;
    callOrder.add('requestPermissionOnce');
    if (throwSyncOnPermission) throw StateError('permission sync error');
    if (failAsyncOnPermission) {
      return Future<FocusAlertPermission>.error(
        StateError('permission async error'),
      );
    }
    final blocked = blockedPermission;
    if (blocked != null) {
      blockedPermission = null;
      return blocked.future;
    }
    return Future<FocusAlertPermission>.value(permissionResult);
  }

  @override
  Future<void> scheduleEnd({
    required DateTime endsAtUtc,
    required FocusMode mode,
    required String title,
  }) {
    scheduled.add((endsAtUtc: endsAtUtc, mode: mode, title: title));
    callOrder.add('scheduleEnd:${mode.code}:$title');
    if (throwSyncOnSchedule) throw StateError('schedule sync error');
    if (failAsyncOnSchedule) {
      return Future<void>.error(StateError('schedule async error'));
    }
    return Future<void>.value();
  }

  @override
  Future<void> cancel() {
    cancellations++;
    callOrder.add('cancel');
    if (throwSyncOnCancel) throw StateError('cancel sync error');
    if (failAsyncOnCancel) {
      return Future<void>.error(StateError('cancel async error'));
    }
    return Future<void>.value();
  }

  @override
  Future<void> dismissShown() {
    dismissals++;
    callOrder.add('dismissShown');
    if (throwSyncOnDismiss) throw StateError('dismiss sync error');
    if (failAsyncOnDismiss) {
      return Future<void>.error(StateError('dismiss async error'));
    }
    return Future<void>.value();
  }
}

class _FakeTasksPort implements FocusTasksPort {
  final Map<String, FocusTaskOption> byId = {};
  int readCalls = 0;

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      Stream<List<FocusTaskOption>>.value(const []);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async {
    readCalls++;
    return AppResult.success(byId[taskId]);
  }
}

/// T029: FocusTimerService orchestration, owner scope, restore, queue,
/// end timer, live vs silent completions, and chime.
void main() {
  final t0 = DateTime.utc(2026, 11, 24, 10);

  ({
    _FakeSessionPort session,
    _FakeClock clock,
    _MemoryPreferences prefs,
    PreferenceFocusTimerStore store,
    _FakeCommitPort commit,
    _FakeChime chime,
    _FakeTasksPort tasks,
    _FakeAlertPort alerts,
    _FakeAlertTitles alertTitles,
    FocusTimerService service,
  })
  createHarness({FakeAsync? async, bool wireAlerts = false}) {
    final session = _FakeSessionPort();
    final clock = _FakeClock(t0, async: async);
    final prefs = _MemoryPreferences();
    final store = PreferenceFocusTimerStore(prefs);
    final commit = _FakeCommitPort(store);
    final chime = _FakeChime();
    final tasks = _FakeTasksPort();
    final alerts = _FakeAlertPort();
    final alertTitles = _FakeAlertTitles();
    final service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _FakeIdentity(),
        commit: commit,
        tasks: tasks,
      ),
      clock: clock,
      identity: _FakeIdentity(),
      chime: chime,
      alerts: wireAlerts ? alerts : null,
      alertTitles: wireAlerts ? alertTitles : null,
    );
    return (
      session: session,
      clock: clock,
      prefs: prefs,
      store: store,
      commit: commit,
      chime: chime,
      tasks: tasks,
      alerts: alerts,
      alertTitles: alertTitles,
      service: service,
    );
  }

  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  group('session status and owner scoping', () {
    test(
      'starts loading with no owner and ignores actions until ready',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        expect(h.service.current.owner, isNull);
        expect(h.service.current.timer, FocusTimer.initial());
        expect(h.service.current.chimeMuted, isFalse);
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.loading);

        await h.service.start();
        await h.service.pause();
        await h.service.resume();
        expect(h.prefs.saved, isEmpty);
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.loading);
      },
    );

    test(
      'unknown, blank signedIn, repeated signedIn, and errors are no-ops',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final running = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(t0, 'stored-run'),
        );
        await h.store.save(running);

        final views = <FocusTimerView>[];
        final sub = h.service.state.listen(views.add);
        addTearDown(sub.cancel);

        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.unknown),
        );
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedIn),
        );
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: '  ',
          ),
        );
        h.session.emitError(StateError('stream hiccup'));
        await flush();

        // Stored state must not have been cleared by unknown/errors.
        expect(views, isEmpty);
        expect((await h.store.read()).valueOrNull, running);

        // First signedIn restores the stored run without clearing it first.
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h.service.current.owner, 'owner-a');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, running.timer);

        // Repeated signedIn with same ID or unknown changes nothing.
        views.clear();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.unknown),
        );
        h.session.emitError(StateError('later hiccup'));
        await flush();
        expect(views, isEmpty);
      },
    );

    test(
      'signedOut first in run clears stored state; switch clears old owner',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(t0, 'stale-run'),
          ),
        );

        // signedOut first in a run clears stored state.
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        await flush();
        expect((await h.store.read()).valueOrNull, isNull);
        expect(h.service.current.owner, isNull);

        // Owner A starts a session, then switches to Owner B.
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.start();
        expect(h.service.current.timer.status, FocusTimerStatus.running);

        final views = <FocusTimerView>[];
        final sub = h.service.state.listen(views.add);
        addTearDown(sub.cancel);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        // Synchronously after the switch, current already dropped owner-a.
        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.timer, FocusTimer.initial());
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.loading);

        await flush();
        expect(views.first.owner, 'owner-b');
        expect(views.first.loadStatus, FocusTimerLoadStatus.loading);
        expect((await h.store.read()).valueOrNull, isNull);
        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
        expect(h.commit.requests, isEmpty);
      },
    );

    test(
      'stored state of another owner is cleared on sign-in and never recorded',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        // Due focus run belonging to owner-a stored on device.
        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(
              t0.subtract(const Duration(minutes: 30)),
              'other-session',
            ),
          ),
        );

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await flush();

        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
        expect((await h.store.read()).valueOrNull, isNull);
        expect(h.commit.requests, isEmpty);
      },
    );

    test(
      'older generation read result is dropped without changing view',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final blockedRead = Completer<AppResult<String?>>();
        h.prefs.blockedTimerRead = blockedRead;

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        // Switch to owner-b while owner-a's read is still waiting.
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );

        blockedRead.complete(
          AppResult.success(
            PreferenceFocusTimerStore.encodeSnapshot(
              FocusTimerSnapshot(
                owner: 'owner-a',
                timer: FocusTimer.initial().start(t0, 'stale-a'),
              ),
            ),
          ),
        );
        await flush();

        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
      },
    );

    test(
      'sign-out during in-flight commit clears store and emits nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final events = <FocusEvent>[];
        final sub = h.service.events.listen(events.add);
        addTearDown(sub.cancel);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.start();

        // Advance clock so run is due, then pause() enters commit held open.
        h.clock.shift(const Duration(minutes: 25));
        final blockedCommit = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = blockedCommit;

        final pauseFuture = h.service.pause();
        await flush();
        expect(h.commit.requests, hasLength(1));

        // User signs out while commit is still running.
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        expect(h.service.current.owner, isNull);
        expect(h.service.current.timer, FocusTimer.initial());

        // Commit completes and writes owner-a's nextTimer to preferences.
        final committedReq = h.commit.requests.single;
        await h.store.save(committedReq.nextTimer);
        blockedCommit.complete(
          const AppResult.success(FocusCompletionOutcome.recorded(15)),
        );
        await pauseFuture;
        await flush();

        // After queue drains: stored state is cleared, old nextTimer not shown,
        // and no event or chime fired.
        expect((await h.store.read()).valueOrNull, isNull);
        expect(h.service.current.owner, isNull);
        expect(h.service.current.timer, FocusTimer.initial());
        expect(events, isEmpty);
        expect(h.chime.plays, 0);
      },
    );

    test('queued completion reached after sign-out records nothing', () async {
      final h = createHarness();
      addTearDown(() async {
        await h.service.dispose();
        await h.session.close();
      });

      // Hold the initial restore read open, queue a recheck/completion behind
      // it, then sign out before the read finishes.
      await h.store.save(
        FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(
            t0.subtract(const Duration(minutes: 30)),
            's-late',
          ),
        ),
      );
      final blockedRead = Completer<AppResult<String?>>();
      h.prefs.blockedTimerRead = blockedRead;

      h.session.emit(
        const CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: 'owner-a',
        ),
      );
      await flush();
      final recheckFuture = h.service.recheck();
      h.session.emit(
        const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
      );
      blockedRead.complete(
        AppResult.success(h.prefs.saved[PreferenceFocusTimerStore.timerKey]),
      );
      await recheckFuture;
      // Drain the queue past the sign-out clear job.
      await h.service.recheck();
      await flush();

      expect(h.commit.requests, isEmpty);
      expect((await h.store.read()).valueOrNull, isNull);
    });

    test(
      'queued pause completion reached after sign-out records nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.start();
        h.clock.shift(const Duration(minutes: 25));

        // Hold the queue with a blocked read on retry/recheck? Use a blocked
        // save via blockedTimerRead on a second session switch, or block commit
        // for a prior job: here a blocked chime read on restore is not needed—
        // pause() queued right before signedOut in the same turn runs after
        // signedOut has already incremented _generation.
        final pauseFuture = h.service.pause();
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        await pauseFuture;
        await h.service.recheck();
        await flush();

        expect(h.commit.requests, isEmpty);
        expect((await h.store.read()).valueOrNull, isNull);
      },
    );

    test(
      'sign-out clear runs at its queue place even if same owner signs back in',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.start();
        h.clock.shift(const Duration(minutes: 25));

        final blockedCommit = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = blockedCommit;
        final recheckFuture = h.service.recheck();
        await flush();

        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        // Simulate a prior stored run still on disk for owner-a before clear runs.
        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(t0, 'discarded-run'),
          ),
        );
        blockedCommit.complete(
          const AppResult.success(FocusCompletionOutcome.recorded(15)),
        );
        await recheckFuture;
        await h.service.recheck();
        await flush();

        expect(h.service.current.owner, 'owner-a');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
        expect((await h.store.read()).valueOrNull, isNull);
      },
    );

    test(
      'initial signedOut followed immediately by signedIn for stored owner clears without restoring',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(t0, 'stale-run'),
          ),
        );

        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await h.service.recheck();
        await flush();

        expect(h.service.current.owner, 'owner-a');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
        expect((await h.store.read()).valueOrNull, isNull);
      },
    );

    test(
      'start captures generation on call so account switch before job runs does nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final blockedSave = Completer<AppResult<void>>();
        h.prefs.blockedSave = blockedSave;
        final chimeFuture = h.service.setChimeMuted(true);
        await flush();

        final startFuture = h.service.start();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );

        blockedSave.complete(const AppResult.success(null));
        await chimeFuture;
        await startFuture;
        await h.service.recheck();
        await flush();

        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, FocusTimer.initial());
        expect((await h.store.read()).valueOrNull, isNull);
      },
    );
  });

  group('failed reads, failed saves, retry, recheck, and chime choice', () {
    test(
      'failed first read blocks start and retry() restores stored run',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final stored = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(t0, 'saved-run'),
        );
        await h.store.save(stored);
        h.prefs.failReads = true;

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        expect(h.service.current.owner, 'owner-a');
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.failed);
        expect(h.service.current.timer, FocusTimer.initial());

        // start() does nothing and saves nothing while failed.
        await h.service.start();
        expect((await h.store.read()).failureOrNull, isNotNull);

        // Recovery via retry() restores the stored running timer.
        h.prefs.failReads = false;
        await h.service.retry();
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);
        expect(h.service.current.timer, stored.timer);
      },
    );

    test(
      'save-then-emit order, failed save reports saveFailed and keeps the old state',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final events = <FocusEvent>[];
        final eventSub = h.service.events.listen(events.add);
        addTearDown(eventSub.cancel);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        // Verify save happens before emission.
        String? persistedAtEmit;
        final stateSub = h.service.state.listen((view) {
          if (view.timer.status == FocusTimerStatus.running) {
            persistedAtEmit = h.prefs.saved[PreferenceFocusTimerStore.timerKey];
          }
        });
        addTearDown(stateSub.cancel);

        // Wait for async broadcast state listener to receive the emission.
        await h.service.start();
        await flush();
        expect(persistedAtEmit, isNotNull);
        final readsBeforeRecheck = h.prefs.timerReads;

        // A failed preference write on pause keeps the timer running, shows
        // saveFailed and emits the saveFailed event (finding 2).
        h.prefs.failWrites = true;
        await h.service.pause();
        await flush();
        expect(h.service.current.timer.status, FocusTimerStatus.running);
        expect(h.service.current.saveFailed, isTrue);
        expect(events, [const FocusEvent.saveFailed()]);

        await h.service.recheck();
        expect(h.prefs.timerReads, readsBeforeRecheck);
        expect(h.service.current.timer.status, FocusTimerStatus.running);
      },
    );

    test(
      'setChimeMuted works with no owner and persists across restart',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        expect(h.service.current.owner, isNull);
        await h.service.setChimeMuted(true);
        expect(h.service.current.chimeMuted, isTrue);
        expect(h.prefs.saved[PreferenceFocusTimerStore.chimeMutedKey], 'true');
        expect(await h.store.readChimeMuted(), isTrue);
      },
    );

    test(
      'an unexpected error in one queued job does not stall later jobs',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        // Force an unexpected exception inside completeSession on a due run.
        await h.service.start();
        h.clock.shift(const Duration(minutes: 25));
        final explodingCommit = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = explodingCommit;
        final pauseFuture = h.service.pause();
        await flush();
        explodingCommit.completeError(StateError('unexpected commit throw'));
        await pauseFuture;

        // Subsequent queued work still executes normally.
        await h.service.setChimeMuted(true);
        expect(h.service.current.chimeMuted, isTrue);
      },
    );
  });

  group('end timer, restore, live vs silent completions, and dispose', () {
    test(
      'no emissions during 24 min; early wake re-arms; live completion once',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);

          final views = <FocusTimerView>[];
          final events = <FocusEvent>[];
          final vSub = h.service.state.listen(views.add);
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          h.service.start();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          views.clear();

          // Elapse 24 minutes: zero emissions while running.
          async.elapse(const Duration(minutes: 24));
          expect(views, isEmpty);
          expect(h.commit.requests, isEmpty);

          // Simulate clock lagging 2 seconds behind elapsed time when the timer
          // fires at 25:00 -> must re-arm for 2 seconds and NOT complete yet.
          h.clock.shift(const Duration(seconds: -2));
          async.elapse(const Duration(minutes: 1));
          expect(views, isEmpty);
          expect(h.commit.requests, isEmpty);

          // Elapse remaining 2 seconds -> completes live once, plays chime once.
          async.elapse(const Duration(seconds: 2));
          expect(h.commit.requests, hasLength(1));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          // Duplicate recheck at the end records nothing more.
          h.service.recheck();
          async.flushMicrotasks();
          expect(h.commit.requests, hasLength(1));

          vSub.cancel();
          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'end timer capped at 10 s catches forward clock jumps within 10 s silently',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          h.service.start();
          async.flushMicrotasks();

          // 1 s passes, then system clock jumps +30 min (sleep/clock change);
          // within 10 s the capped end timer wakes, sees it is due, and records silently.
          async.elapse(const Duration(seconds: 1));
          h.clock.shift(const Duration(minutes: 30));
          async.elapse(const Duration(seconds: 10));

          expect(h.commit.requests, hasLength(1));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, isEmpty);
          expect(h.chime.plays, 0);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test('muted or late (>5 s) or restore or recheck completions are silent', () {
      fakeAsync((async) {
        final h = createHarness(async: async);
        final events = <FocusEvent>[];
        final eSub = h.service.events.listen(events.add);

        // 1. Muted live completion: event emits, chime does NOT play.
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();
        h.service.setChimeMuted(true);
        h.service.start();
        async.elapse(const Duration(minutes: 25));
        expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
        expect(h.chime.plays, 0);

        // 2. Break completion when live and unmuted emits (0, shortBreak) + chime.
        h.service.setChimeMuted(false);
        events.clear();
        h.service.start();
        async.elapse(const Duration(minutes: 5));
        expect(events, [const FocusEvent.completed(0, FocusMode.shortBreak)]);
        expect(h.chime.plays, 1);
        expect(h.service.current.timer.mode, FocusMode.focus);
        expect(h.service.current.timer.status, FocusTimerStatus.idle);

        // 3. > 5 s late (pause after 6 s past end) records silently.
        events.clear();
        h.chime.plays = 0;
        h.service.start();
        async.flushMicrotasks();
        // Shift clock past end + 6 s before timer fires, then tap pause().
        h.clock.shift(const Duration(minutes: 25, seconds: 6));
        h.service.pause();
        async.flushMicrotasks();
        expect(h.service.current.timer.mode, FocusMode.shortBreak);
        expect(events, isEmpty);
        expect(h.chime.plays, 0);

        eSub.cancel();
        h.service.dispose();
        h.session.close();
        async.flushMicrotasks();
      });
    });

    test('null outcome from CompleteFocusSession re-arms without saveFailed', () {
      fakeAsync((async) {
        final session = _FakeSessionPort();
        final clock = _SteppedBackClock(t0, async);
        final prefs = _MemoryPreferences();
        final store = PreferenceFocusTimerStore(prefs);
        final commit = _FakeCommitPort(store);
        final chime = _FakeChime();
        final service = FocusTimerService(
          session: session,
          stateStore: store,
          completeSession: CompleteFocusSession(
            clock: clock,
            identity: _FakeIdentity(),
            commit: commit,
            tasks: _FakeTasksPort(),
          ),
          clock: clock,
          identity: _FakeIdentity(),
          chime: chime,
        );

        final events = <FocusEvent>[];
        final eSub = service.events.listen(events.add);

        session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();
        service.start();
        async.flushMicrotasks();

        // At 25:00, service reads t0+25m (due), then CompleteFocusSession reads
        // t0+24m58s (2s earlier -> returns null). Must stay running, emit no
        // event, and arm end timer for 2s.
        clock.stepBackOnceBy(const Duration(seconds: 2));
        async.elapse(const Duration(minutes: 25));

        expect(commit.requests, isEmpty);
        expect(events, isEmpty);
        expect(service.current.timer.status, FocusTimerStatus.running);

        // Wait the remaining 2 seconds -> completes once cleanly.
        async.elapse(const Duration(seconds: 2));
        expect(commit.requests, hasLength(1));
        expect(service.current.timer.mode, FocusMode.shortBreak);
        expect(service.current.timer.status, FocusTimerStatus.idle);
        expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
        expect(chime.plays, 1);

        eSub.cancel();
        service.dispose();
        session.close();
        async.flushMicrotasks();
      });
    });

    test(
      'pause() on a run due <= 5 s ago completes live with event and chime',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          h.service.start();
          async.flushMicrotasks();

          // Jump clock 25m03s forward before end timer fires, then tap pause.
          h.clock.shift(const Duration(minutes: 25, seconds: 3));
          h.service.pause();
          async.flushMicrotasks();

          expect(h.commit.requests, hasLength(1));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'restore handles due focus (silent), due break (silent), and paused',
      () async {
        // 1. Due focus on restore: recorded silently at plannedEnd.
        final h1 = createHarness();
        final dueFocus = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(
            t0.subtract(const Duration(minutes: 26)),
            'due-s1',
          ),
        );
        await h1.store.save(dueFocus);
        final events1 = <FocusEvent>[];
        final eSub1 = h1.service.events.listen(events1.add);

        h1.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        expect(h1.commit.requests, hasLength(1));
        expect(h1.service.current.timer.mode, FocusMode.shortBreak);
        expect(h1.service.current.timer.status, FocusTimerStatus.idle);
        expect(events1, isEmpty);
        expect(h1.chime.plays, 0);
        await eSub1.cancel();
        await h1.service.dispose();
        await h1.session.close();

        // 2. Due break on restore: moves to focus idle silently, no command call.
        final h2 = createHarness();
        final dueBreak = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer(
            mode: FocusMode.shortBreak,
            preset: FocusPreset.p25x5,
            lengths: FocusPreset.p25x5.lengths!,
            status: FocusTimerStatus.idle,
            plannedEndUtc: null,
            remaining: const Duration(minutes: 5),
            sessionId: null,
          ).start(t0.subtract(const Duration(minutes: 6))),
        );
        await h2.store.save(dueBreak);
        h2.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h2.commit.requests, isEmpty);
        expect(h2.service.current.timer.mode, FocusMode.focus);
        expect(h2.service.current.timer.status, FocusTimerStatus.idle);
        await h2.service.dispose();
        await h2.session.close();

        // 3. Paused on restore: stays paused unchanged.
        final h3 = createHarness();
        final paused = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial()
              .start(t0, 'paused-s1')
              .pause(t0.add(const Duration(minutes: 5))),
        );
        await h3.store.save(paused);
        h3.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h3.service.current.timer, paused.timer);
        await h3.service.dispose();
        await h3.session.close();
      },
    );

    test(
      'failed commit emits saveFailed, keeps due timer, retries on recheck',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          h.commit.failCommit = true;
          h.service.start();
          async.elapse(const Duration(minutes: 25));

          expect(events, [const FocusEvent.saveFailed()]);
          expect(h.service.current.saveFailed, isTrue);
          expect(h.service.current.timer.mode, FocusMode.focus);
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          expect(h.chime.plays, 0);

          // No automatic retry loop on elapsed time.
          events.clear();
          async.elapse(const Duration(minutes: 5));
          expect(events, isEmpty);
          expect(h.commit.requests, hasLength(1));

          // Failed recheck keeps saveFailed true and emits saveFailed again.
          h.service.recheck();
          async.flushMicrotasks();
          expect(h.service.current.saveFailed, isTrue);
          expect(events, [const FocusEvent.saveFailed()]);
          events.clear();

          // Next recheck succeeds in the foreground -> clears saveFailed and
          // confirms the completion like a live one (event + chime).
          h.commit.failCommit = false;
          h.service.recheck();
          async.flushMicrotasks();
          expect(h.commit.requests, hasLength(3));
          expect(h.service.current.saveFailed, isFalse);
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, [FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          // Finish short break to return to focus idle, then fail commit on a focus run.
          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(h.service.current.timer.mode, FocusMode.focus);

          // Sign-out also clears saveFailed when a failure is active.
          h.commit.failCommit = true;
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.service.current.saveFailed, isTrue);
          h.session.emit(
            const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
          );
          async.flushMicrotasks();
          expect(h.service.current.saveFailed, isFalse);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test('chime sync/async failures never break queue or throw', () {
      fakeAsync((async) {
        final h = createHarness(async: async);
        h.chime.throwSync = true;

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();
        h.service.start();
        async.elapse(const Duration(minutes: 25));
        expect(h.service.current.timer.mode, FocusMode.shortBreak);
        expect(h.chime.plays, 1);

        // Next run with async chime error still continues working.
        h.chime.throwSync = false;
        h.chime.failAsync = true;
        h.service.start();
        async.elapse(const Duration(minutes: 5));
        expect(h.service.current.timer.mode, FocusMode.focus);
        expect(h.chime.plays, 2);

        h.service.dispose();
        h.session.close();
        async.flushMicrotasks();
      });
    });

    test(
      'after dispose(), calls do nothing and nothing is emitted or saved',
      () async {
        final h = createHarness();
        addTearDown(h.session.close);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        final savedBefore = Map.of(h.prefs.saved);

        var stateEmissions = 0;
        var eventEmissions = 0;
        final sSub = h.service.state.listen((_) => stateEmissions++);
        final eSub = h.service.events.listen((_) => eventEmissions++);
        addTearDown(sSub.cancel);
        addTearDown(eSub.cancel);

        await h.service.dispose();
        await h.service.start();
        await h.service.pause();
        await h.service.resume();
        await h.service.reset();
        await h.service.skip();
        await h.service.nudge(1);
        await h.service.selectMode(FocusMode.shortBreak);
        await h.service.selectPreset(FocusPreset.p50x10);
        await h.service.setChimeMuted(true);
        await h.service.recheck();
        await h.service.retry();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await flush();

        expect(stateEmissions, 0);
        expect(eventEmissions, 0);
        expect(h.prefs.saved, savedBefore);
      },
    );
  });

  group('T045: controls (selectMode, selectPreset, nudge, reset, skip)', () {
    test(
      'controls ignore loading, failed, signedOut, and generation change',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        // While loading: all controls are ignored.
        await h.service.selectMode(FocusMode.shortBreak);
        await h.service.selectPreset(FocusPreset.p50x10);
        await h.service.nudge(1);
        await h.service.reset();
        await h.service.skip();
        expect(h.prefs.timerSaves, 0);
        expect(h.service.current.timer, FocusTimer.initial());

        // While failed: all controls are ignored.
        h.prefs.failReads = true;
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.failed);
        await h.service.selectPreset(FocusPreset.p50x10);
        await h.service.nudge(1);
        await h.service.skip();
        expect(h.prefs.timerSaves, 0);

        // Recover to ready.
        h.prefs.failReads = false;
        await h.service.retry();
        expect(h.service.current.loadStatus, FocusTimerLoadStatus.ready);

        // Generation change before queued control executes drops it.
        final blockedSave = Completer<AppResult<void>>();
        h.prefs.blockedSave = blockedSave;
        final chimeFuture = h.service.setChimeMuted(true);
        await flush();

        final presetFuture = h.service.selectPreset(FocusPreset.p50x10);
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        blockedSave.complete(const AppResult.success(null));
        await chimeFuture;
        await presetFuture;
        await h.service.recheck();
        await flush();

        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.timer, FocusTimer.initial());
        expect((await h.store.read()).valueOrNull, isNull);
      },
    );

    test(
      'each changing control saves once (before emit) and emits once; no-ops save and emit nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final views = <FocusTimerView>[];
        String? persistedOnLastEmit;
        final sub = h.service.state.listen((view) {
          views.add(view);
          persistedOnLastEmit =
              h.prefs.saved[PreferenceFocusTimerStore.timerKey];
        });
        addTearDown(sub.cancel);

        // No-op controls on initial idle 25/5 focus save nothing and emit nothing.
        await h.service.reset();
        await h.service.selectMode(FocusMode.focus);
        await h.service.selectPreset(FocusPreset.p25x5);
        expect(views, isEmpty);
        expect(h.prefs.timerSaves, 0);

        // selectPreset(p50x10): saves once, emits once.
        await h.service.selectPreset(FocusPreset.p50x10);
        await flush();
        expect(views, hasLength(1));
        expect(h.prefs.timerSaves, 1);
        expect(persistedOnLastEmit, isNotNull);
        expect(h.service.current.timer.preset, FocusPreset.p50x10);
        expect(h.service.current.timer.lengths.focusMinutes, 50);

        // nudge(+1): saves once, emits once, keeps custom lengths on device.
        views.clear();
        await h.service.nudge(1);
        await flush();
        expect(views, hasLength(1));
        expect(h.prefs.timerSaves, 2);
        expect(h.service.current.timer.preset, FocusPreset.custom);
        expect(h.service.current.timer.lengths.focusMinutes, 51);
        expect(h.service.current.timer.lengths.shortBreakMinutes, 10);
        expect(h.service.current.timer.lengths.longBreakMinutes, 20);

        // Restarting a service over the same store keeps the custom lengths.
        final h2 = createHarness();
        addTearDown(() async {
          await h2.service.dispose();
          await h2.session.close();
        });
        await h2.store.save((await h.store.read()).valueOrNull!);
        h2.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h2.service.current.timer.preset, FocusPreset.custom);
        expect(h2.service.current.timer.lengths.focusMinutes, 51);

        final views2 = <FocusTimerView>[];
        final sub2 = h2.service.state.listen(views2.add);
        addTearDown(sub2.cancel);

        // selectMode(shortBreak): saves once, emits once.
        await h2.service.selectMode(FocusMode.shortBreak);
        await flush();
        expect(views2, hasLength(1));
        expect(h2.prefs.timerSaves, 2);
        expect(h2.service.current.timer.mode, FocusMode.shortBreak);
        expect(h2.service.current.timer.remaining, const Duration(minutes: 10));

        // skip() from shortBreak idle -> focus idle: saves once, emits once.
        views2.clear();
        await h2.service.skip();
        await flush();
        expect(views2, hasLength(1));
        expect(h2.prefs.timerSaves, 3);
        expect(h2.service.current.timer.mode, FocusMode.focus);
        expect(h2.service.current.timer.remaining, const Duration(minutes: 51));

        // reset() from running -> idle: saves once, emits once.
        views2.clear();
        await h2.service.start();
        await h2.service.reset();
        await flush();
        expect(views2, hasLength(2));
        expect(h2.prefs.timerSaves, 5);
        expect(h2.service.current.timer.status, FocusTimerStatus.idle);
        expect(h2.service.current.timer.sessionId, isNull);
        expect(h2.service.current.timer.lengths.focusMinutes, 51);
      },
    );

    test(
      'refused nudge on running/idle limits saves nothing and emits nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer(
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
            ),
          ),
        );
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final views = <FocusTimerView>[];
        final sub = h.service.state.listen(views.add);
        addTearDown(sub.cancel);
        final savesBefore = h.prefs.timerSaves;

        await h.service.nudge(1);
        await flush();
        expect(views, isEmpty);
        expect(h.prefs.timerSaves, savesBefore);
        expect(h.service.current.timer.lengths.focusMinutes, 180);
      },
    );

    test(
      'FocusTimerView.canNudgeUp/Down check loadStatus and running remaining at now',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);

          // Loading -> both false.
          expect(h.service.current.canNudgeUp(h.clock.nowUtc()), isFalse);
          expect(h.service.current.canNudgeDown(h.clock.nowUtc()), isFalse);

          // Failed -> both false.
          h.prefs.failReads = true;
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          expect(h.service.current.loadStatus, FocusTimerLoadStatus.failed);
          expect(h.service.current.canNudgeUp(h.clock.nowUtc()), isFalse);
          expect(h.service.current.canNudgeDown(h.clock.nowUtc()), isFalse);

          // Ready idle 25:00 -> both true.
          h.prefs.failReads = false;
          h.service.retry();
          async.flushMicrotasks();
          expect(h.service.current.canNudgeUp(h.clock.nowUtc()), isTrue);
          expect(h.service.current.canNudgeDown(h.clock.nowUtc()), isTrue);

          // Start 25:00; at 23:00 elapsed (2:00 left) canNudgeDown is true;
          // at 23:30 elapsed (1:30 left) canNudgeDown becomes false with no emission;
          // at 25:00 (due) both become false.
          h.service.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 23));
          expect(h.service.current.canNudgeDown(h.clock.nowUtc()), isTrue);
          expect(h.service.current.canNudgeUp(h.clock.nowUtc()), isTrue);

          async.elapse(const Duration(seconds: 30));
          expect(h.service.current.canNudgeDown(h.clock.nowUtc()), isFalse);
          expect(h.service.current.canNudgeUp(h.clock.nowUtc()), isTrue);

          final plannedEnd = h.service.current.timer.plannedEndUtc!;
          expect(h.service.current.canNudgeUp(plannedEnd), isFalse);
          expect(h.service.current.canNudgeDown(plannedEnd), isFalse);

          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'reset, skip, selectMode, selectPreset and setCustomLengths on a running timer cancel the end timer and record nothing',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          for (final stopControl in [
            () => h.service.reset(),
            () => h.service.skip(),
            () => h.service.selectMode(FocusMode.longBreak),
            () => h.service.selectPreset(FocusPreset.p50x10),
            () => h.service.setCustomLengths(
              FocusLengths(
                focusMinutes: 40,
                shortBreakMinutes: 7,
                longBreakMinutes: 18,
              ),
            ),
          ]) {
            h.service.selectPreset(FocusPreset.p25x5);
            h.service.selectMode(FocusMode.focus);
            h.service.start();
            async.elapse(const Duration(minutes: 10));
            stopControl();
            async.flushMicrotasks();

            expect(h.service.current.timer.status, FocusTimerStatus.idle);
            expect(h.service.current.timer.sessionId, isNull);

            // Advance well past original planned end: end timer was cancelled.
            async.elapse(const Duration(minutes: 30));
            expect(h.commit.requests, isEmpty);
            expect(h.chime.plays, 0);
            expect(events.whereType<FocusCompletedEvent>(), isEmpty);
            expect(events.whereType<FocusSaveFailedEvent>(), isEmpty);
          }

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'nudge while running re-arms end timer to new planned end and records nudged duration',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          // +1 near the end (0:05 left -> 1:05 left) postpones completion by 1 minute.
          h.service.start();
          async.elapse(const Duration(minutes: 24, seconds: 55));
          h.service.nudge(1);
          async.flushMicrotasks();
          expect(h.service.current.timer.lengths.focusMinutes, 26);

          // At the old planned end (5 s later), nothing completed yet.
          async.elapse(const Duration(seconds: 5));
          expect(h.commit.requests, isEmpty);
          expect(h.service.current.timer.status, FocusTimerStatus.running);

          // At the new planned end (60 s later), completes with 26 minutes.
          async.elapse(const Duration(minutes: 1));
          expect(h.commit.requests, hasLength(1));
          expect(h.commit.requests.single.session.durationMinutes, 26);
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          // -1 while running brings planned end earlier by 1 minute.
          h.chime.plays = 0;
          h.service.selectPreset(FocusPreset.p25x5);
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          events.clear();
          h.service.start();
          async.elapse(const Duration(minutes: 23));
          h.service.nudge(-1);
          async.flushMicrotasks();
          expect(h.service.current.timer.lengths.focusMinutes, 24);

          async.elapse(const Duration(minutes: 1));
          expect(h.commit.requests, hasLength(2));
          expect(h.commit.requests.last.session.durationMinutes, 24);
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'controls on a due running timer complete the session first (and retry failed save)',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          // Live-eligible due run when selectMode(longBreak) is called:
          // completes focus -> shortBreak idle (does NOT switch to longBreak).
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 25, seconds: 2));
          h.service.selectMode(FocusMode.longBreak);
          async.flushMicrotasks();

          expect(h.commit.requests, hasLength(1));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          // Failed save leaves run due; reset() retries the save instead of discarding.
          events.clear();
          h.chime.plays = 0;
          h.service.selectMode(FocusMode.focus);
          h.commit.failCommit = true;
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.service.current.saveFailed, isTrue);
          expect(h.service.current.timer.status, FocusTimerStatus.running);

          events.clear();
          h.commit.failCommit = false;
          h.service.reset();
          async.flushMicrotasks();
          expect(h.commit.requests, hasLength(3));
          expect(h.service.current.saveFailed, isFalse);
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          // >5s after planned end (actually at 25:00 since fakeAsync didn't advance? Wait:
          // in fakeAsync, clock.nowUtc() IS plannedEndUtc, so now - plannedEnd <= 5s!).
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test('break reaching zero records nothing and earns nothing (US2 AS5)', () {
      fakeAsync((async) {
        final h = createHarness(async: async);
        final events = <FocusEvent>[];
        final eSub = h.service.events.listen(events.add);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();

        for (final breakMode in [FocusMode.shortBreak, FocusMode.longBreak]) {
          h.chime.plays = 0;
          h.service.selectMode(breakMode);
          async.flushMicrotasks();
          events.clear();
          h.service.start();
          async.elapse(
            Duration(minutes: FocusPreset.p25x5.lengths!.minutesFor(breakMode)),
          );
          expect(h.commit.requests, isEmpty);
          expect(events, [FocusEvent.completed(0, breakMode)]);
          expect(h.chime.plays, 1);
          expect(h.service.current.timer.mode, FocusMode.focus);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
        }

        eSub.cancel();
        h.service.dispose();
        h.session.close();
        async.flushMicrotasks();
      });
    });

    test(
      'FocusEvent.modeChanged emits only when selectMode or skip changes mode, never on completions/restore/owner change/reset/preset/nudge/no-ops',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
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

          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          // 1. Restore to shortBreak -> no modeChanged.
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(events, isEmpty);

          // 2. selectMode and skip emit FocusEvent.modeChanged(mode, fullLength)
          //    after saving and updating current state.
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          expect(events, const [FocusEvent.modeChanged(FocusMode.focus, 25)]);
          events.clear();

          // Nudge(+1) -> no modeChanged; lengths become (26, 5, 15).
          h.service.nudge(1);
          async.flushMicrotasks();
          expect(events, isEmpty);

          // Skip from idle focus -> shortBreak (5 min).
          h.service.skip();
          async.flushMicrotasks();
          expect(events, const [
            FocusEvent.modeChanged(FocusMode.shortBreak, 5),
          ]);
          events.clear();

          // Nudge(+1) in shortBreak -> 6 min; skip from idle shortBreak -> focus (26 min).
          h.service.nudge(1);
          async.flushMicrotasks();
          expect(events, isEmpty);
          h.service.skip();
          async.flushMicrotasks();
          expect(events, const [FocusEvent.modeChanged(FocusMode.focus, 26)]);
          events.clear();

          // selectPreset(p50x10) -> no modeChanged; lengths become (50, 10, 20).
          h.service.selectPreset(FocusPreset.p50x10);
          async.flushMicrotasks();
          expect(events, isEmpty);

          // selectMode(longBreak) from running -> modeChanged(longBreak, 20).
          h.service.start();
          async.flushMicrotasks();
          h.service.selectMode(FocusMode.longBreak);
          async.flushMicrotasks();
          expect(events, const [
            FocusEvent.modeChanged(FocusMode.longBreak, 20),
          ]);
          events.clear();

          // skip from paused longBreak -> modeChanged(focus, 50).
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 1));
          h.service.pause();
          async.flushMicrotasks();
          h.service.skip();
          async.flushMicrotasks();
          expect(events, const [FocusEvent.modeChanged(FocusMode.focus, 50)]);
          events.clear();

          // 3. No-ops, reset, and same-mode stop emit no modeChanged.
          h.service.selectMode(FocusMode.focus);
          h.service.selectPreset(FocusPreset.p50x10);
          h.service.reset();
          h.service.start();
          async.flushMicrotasks();
          h.service.reset();
          async.flushMicrotasks();
          h.service.start();
          async.flushMicrotasks();
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          expect(h.service.current.timer.mode, FocusMode.focus);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(events, isEmpty);

          // 4. Completions (live and silent) never emit modeChanged.
          h.service.selectPreset(FocusPreset.p25x5);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
          events.clear();

          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(events, const [FocusEvent.completed(0, FocusMode.shortBreak)]);
          events.clear();

          // 5. Controls replaced by completion because run is due never emit modeChanged:
          //    live-eligible due selectMode(longBreak) -> completed(15) only.
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 25, seconds: 2));
          h.service.selectMode(FocusMode.longBreak);
          async.flushMicrotasks();
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
          events.clear();

          //    silent due skip() on focus (> 5s late) -> no events at all.
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          events.clear();
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 25, seconds: 10));
          h.service.skip();
          async.flushMicrotasks();
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(events, isEmpty);

          //    due skip() after failed save -> completed(15) only, no modeChanged.
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          events.clear();
          h.commit.failCommit = true;
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(events, const [FocusEvent.saveFailed()]);
          events.clear();
          h.commit.failCommit = false;
          h.service.skip();
          async.flushMicrotasks();
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
          events.clear();

          // 6. Owner change never emits modeChanged.
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-b',
            ),
          );
          async.flushMicrotasks();
          expect(events, isEmpty);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );
  });

  group('T054: linkTask', () {
    FocusTaskOption option(String id, String title) => FocusTaskOption(
      id: id,
      title: title,
      scheduledDate: DateTime(2026, 11, 24),
      doFirst: false,
    );

    test(
      'ignores loading, failed, disposed and stale-generation calls; equal link saves and emits nothing',
      () async {
        final h = createHarness();
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        final taskA = option('task-a', 'Write docs');

        // Loading before sign-in -> ignored.
        await h.service.linkTask(taskA);
        expect(h.prefs.timerSaves, 0);
        expect(h.service.current.timer.taskLink, isNull);

        // Failed load -> ignored.
        h.prefs.failReads = true;
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.linkTask(taskA);
        expect(h.prefs.timerSaves, 0);

        // Retry succeeds -> ready.
        h.prefs.failReads = false;
        await h.service.retry();
        await flush();

        final views = <FocusTimerView>[];
        final events = <FocusEvent>[];
        final vSub = h.service.state.listen(views.add);
        final eSub = h.service.events.listen(events.add);
        addTearDown(() async {
          await vSub.cancel();
          await eSub.cancel();
        });

        // Equal null link -> saves and emits nothing.
        await h.service.linkTask(null);
        expect(h.prefs.timerSaves, 0);
        expect(views, isEmpty);

        // Link task A -> saves once, emits once, no events, no chime.
        await h.service.linkTask(taskA);
        await flush();
        expect(h.prefs.timerSaves, 1);
        expect(views, hasLength(1));
        expect(
          views.single.timer.taskLink,
          FocusTaskLink.snapshot(taskId: 'task-a', title: 'Write docs'),
        );
        expect(events, isEmpty);
        expect(h.chime.plays, 0);

        // Linking same task (even with surrounding whitespace) -> no save, no emit.
        views.clear();
        await h.service.linkTask(option('task-a', '  Write docs  '));
        expect(h.prefs.timerSaves, 1);
        expect(views, isEmpty);

        // Generation change before queued linkTask finishes -> dropped.
        final blockedSave = Completer<AppResult<void>>();
        h.prefs.blockedSave = blockedSave;
        final pendingLink = h.service.linkTask(option('task-b', 'Other'));
        await flush();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        blockedSave.complete(const AppResult.success(null));
        await pendingLink;
        await flush();
        expect(h.service.current.owner, 'owner-b');
        expect(h.service.current.timer.taskLink, isNull);

        // Dispose -> ignored.
        await h.service.dispose();
        await h.service.linkTask(taskA);
      },
    );

    test(
      'linkTask never resets or re-arms running timer, survives mode changes, can change/clear before end, and records final link',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          final taskA = option('task-a', 'First task');
          final taskB = option('task-b', 'Second task');
          h.tasks.byId['task-a'] = taskA;
          h.tasks.byId['task-b'] = option('task-b', 'Second task renamed');

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          // Link while idle, switch modes, start running.
          h.service.linkTask(taskA);
          h.service.selectMode(FocusMode.shortBreak);
          h.service.selectMode(FocusMode.focus);
          h.service.start();
          async.flushMicrotasks();
          final plannedEnd = h.service.current.timer.plannedEndUtc!;
          final sessionId = h.service.current.timer.sessionId!;
          expect(h.service.current.timer.taskLink?.taskId, 'task-a');

          // Advance 10 min, change link to task B while running -> timer untouched.
          events.clear();
          async.elapse(const Duration(minutes: 10));
          h.service.linkTask(taskB);
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          expect(h.service.current.timer.plannedEndUtc, plannedEnd);
          expect(h.service.current.timer.sessionId, sessionId);
          expect(h.service.current.timer.taskLink?.taskId, 'task-b');
          expect(events, isEmpty);
          expect(h.chime.plays, 0);

          // Advance remaining 15 min -> completes on schedule with task B refreshed title.
          async.elapse(const Duration(minutes: 15));
          expect(h.commit.requests, hasLength(1));
          expect(h.commit.requests.single.session.taskId, 'task-b');
          expect(
            h.commit.requests.single.session.taskTitle,
            'Second task renamed',
          );
          expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          // Start another run with link, then clear before completion -> recorded with null task.
          events.clear();
          h.service.selectMode(FocusMode.focus);
          h.service.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 5));
          h.service.linkTask(null);
          async.flushMicrotasks();
          expect(h.service.current.timer.taskLink, isNull);

          async.elapse(const Duration(minutes: 20));
          expect(h.commit.requests, hasLength(2));
          expect(h.commit.requests.last.session.taskId, isNull);
          expect(h.commit.requests.last.session.taskTitle, isNull);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'linkTask on an already-due running timer completes first with OLD link, then applies NEW link to next state',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          final taskA = option('task-a', 'Old linked task');
          final taskB = option('task-b', 'Next linked task');
          h.tasks.byId['task-a'] = taskA;
          h.tasks.byId['task-b'] = taskB;

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          h.service.linkTask(taskA);
          h.service.start();
          async.flushMicrotasks();

          // Jump past plannedEndUtc (within 5s live window) without letting timer fire yet.
          h.clock.shift(const Duration(minutes: 25, seconds: 2));
          h.service.linkTask(taskB);
          async.flushMicrotasks();

          expect(h.commit.requests, hasLength(1));
          expect(h.commit.requests.single.session.taskId, 'task-a');
          expect(h.commit.requests.single.session.taskTitle, 'Old linked task');
          expect(events, const [FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 1);

          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          expect(
            h.service.current.timer.taskLink,
            FocusTaskLink.snapshot(taskId: 'task-b', title: 'Next linked task'),
          );
          final storedSnap = PreferenceFocusTimerStore.decodeSnapshot(
            h.prefs.saved[PreferenceFocusTimerStore.timerKey]!,
          );
          expect(storedSnap?.timer.taskLink?.taskId, 'task-b');

          // Failed completion on a due timer keeps saveFailed=true and old link for retry.
          events.clear();
          h.chime.plays = 0;
          h.service.selectMode(FocusMode.focus);
          h.commit.failCommit = true;
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 25, seconds: 2));
          h.service.linkTask(null);
          async.flushMicrotasks();

          expect(h.service.current.saveFailed, isTrue);
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          expect(h.service.current.timer.taskLink?.taskId, 'task-b');

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );
  });

  group('T070: completion alerts (FocusAlertPort)', () {
    test(
      'requestPermissionOnce runs on first start on device only and denied/unsupported change nothing',
      () async {
        for (final permission in FocusAlertPermission.values) {
          final h = createHarness(wireAlerts: true);
          h.alerts.permissionResult = permission;
          await h.service.setAppForeground(false);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          await flush();

          expect(h.alerts.permissionRequests, 0);
          expect(await h.store.readNotificationsAsked(), isFalse);

          // First start on device asks once, marks preference, and schedules.
          await h.service.start();
          expect(h.alerts.permissionRequests, 1);
          expect(await h.store.readNotificationsAsked(), isTrue);
          expect(
            h.prefs.saved[PreferenceFocusTimerStore.notificationsAskedKey],
            'true',
          );
          expect(h.alerts.callOrder.take(2), [
            'requestPermissionOnce',
            'scheduleEnd:focus:Focus session finished',
          ]);
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          expect(events, isEmpty);

          // Pause, resume, reset, second start, and owner switch never ask again.
          await h.service.pause();
          await h.service.resume();
          await h.service.reset();
          await h.service.selectMode(FocusMode.shortBreak);
          await h.service.start();
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-b',
            ),
          );
          await flush();
          await h.service.start();
          expect(h.alerts.permissionRequests, 1);
          expect(events.where((e) => e is! FocusModeChangedEvent), isEmpty);

          // A fresh service instance reading the same preferences does not ask.
          final session2 = _FakeSessionPort();
          final store2 = PreferenceFocusTimerStore(h.prefs);
          final alerts2 = _FakeAlertPort();
          final service2 = FocusTimerService(
            session: session2,
            stateStore: store2,
            completeSession: CompleteFocusSession(
              clock: h.clock,
              identity: _FakeIdentity(),
              commit: _FakeCommitPort(store2),
              tasks: h.tasks,
            ),
            clock: h.clock,
            identity: _FakeIdentity(),
            chime: _FakeChime(),
            alerts: alerts2,
            alertTitles: h.alertTitles,
          );
          session2.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-c',
            ),
          );
          await flush();
          await service2.setAppForeground(false);
          await service2.start();
          expect(alerts2.permissionRequests, 0);
          expect(alerts2.scheduled, hasLength(1));

          await service2.dispose();
          await session2.close();
          await eSub.cancel();
          await h.service.dispose();
          await h.session.close();
        }
      },
    );

    test(
      'scheduleEnd fires with mode title and planned end on start, resume, running nudge, and running restore/retry/recheck',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        await h.service.setAppForeground(false);

        // Start focus -> focus title.
        await h.service.start();
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 25)),
          mode: FocusMode.focus,
          title: 'Focus session finished',
        ));

        // Nudge +1 while running -> rescheduled to +26m.
        await h.service.nudge(1);
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 26)),
          mode: FocusMode.focus,
          title: 'Focus session finished',
        ));

        // Pause 5 min in, wait 3 min, change title language, then resume ->
        // rescheduled to new planned end with updated localized title.
        h.clock.shift(const Duration(minutes: 5));
        await h.service.pause();
        final scheduledCountAtPause = h.alerts.scheduled.length;
        // Nudge while paused neither schedules nor cancels.
        final cancelsAtPause = h.alerts.cancellations;
        await h.service.nudge(-1);
        expect(h.alerts.scheduled, hasLength(scheduledCountAtPause));
        expect(h.alerts.cancellations, cancelsAtPause);

        h.clock.shift(const Duration(minutes: 3));
        h.alertTitles.focusTitle = 'انتهت جلسة التركيز';
        await h.service.resume();
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 28)),
          mode: FocusMode.focus,
          title: 'انتهت جلسة التركيز',
        ));
        expect(h.alerts.permissionRequests, 1);

        // Recheck while running and not due -> reschedules.
        h.alertTitles.focusTitle = 'Focus session finished';
        await h.service.recheck();
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 28)),
          mode: FocusMode.focus,
          title: 'Focus session finished',
        ));

        // Short break and long break use break title.
        await h.service.selectMode(FocusMode.shortBreak);
        await h.service.start();
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 13)),
          mode: FocusMode.shortBreak,
          title: 'Break finished',
        ));

        await h.service.selectMode(FocusMode.longBreak);
        await h.service.start();
        expect(h.alerts.scheduled.last, (
          endsAtUtc: t0.add(const Duration(minutes: 23)),
          mode: FocusMode.longBreak,
          title: 'Break finished',
        ));

        // Idle nudge neither schedules nor cancels.
        await h.service.reset();
        final scheduledBeforeIdleNudge = h.alerts.scheduled.length;
        final cancelsBeforeIdleNudge = h.alerts.cancellations;
        await h.service.nudge(1);
        expect(h.alerts.scheduled, hasLength(scheduledBeforeIdleNudge));
        expect(h.alerts.cancellations, cancelsBeforeIdleNudge);

        // Restore running timer at owner load (and retry after failed read).
        final hRestore = createHarness(wireAlerts: true);
        await hRestore.service.setAppForeground(false);
        addTearDown(() async {
          await hRestore.service.dispose();
          await hRestore.session.close();
        });
        final runningSnap = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(t0, 'restore-run'),
        );
        await hRestore.store.save(runningSnap);
        hRestore.prefs.failReads = true;
        hRestore.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(hRestore.alerts.scheduled, isEmpty);

        hRestore.prefs.failReads = false;
        await hRestore.service.retry();
        expect(hRestore.alerts.permissionRequests, 0);
        expect(hRestore.alerts.scheduled, [
          (
            endsAtUtc: t0.add(const Duration(minutes: 25)),
            mode: FocusMode.focus,
            title: 'Focus session finished',
          ),
        ]);
      },
    );

    test(
      'setCustomLengths on a running timer cancels the alert and the end timer; a no-op saves nothing; custom lengths restore',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final lengths = FocusLengths(
          focusMinutes: 40,
          shortBreakMinutes: 7,
          longBreakMinutes: 18,
        );
        await h.service.start();
        final cancelsBefore = h.alerts.cancellations;
        await h.service.setCustomLengths(lengths);
        expect(h.alerts.cancellations, cancelsBefore + 1);
        final timer = h.service.current.timer;
        expect(timer.preset, FocusPreset.custom);
        expect(timer.lengths, lengths);
        expect(timer.status, FocusTimerStatus.idle);
        expect(timer.remaining, const Duration(minutes: 40));
        expect(timer.sessionId, isNull);

        final savesBefore = h.prefs.timerSaves;
        await h.service.setCustomLengths(lengths);
        expect(h.prefs.timerSaves, savesBefore);

        final h2 = createHarness();
        addTearDown(() async {
          await h2.service.dispose();
          await h2.session.close();
        });
        await h2.store.save((await h.store.read()).valueOrNull!);
        h2.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();
        expect(h2.service.current.timer.preset, FocusPreset.custom);
        expect(h2.service.current.timer.lengths, lengths);
      },
    );

    test(
      'cancel fires on pause, reset, skip, mode change, preset change, sign-out and owner switch',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        // Pause
        await h.service.start();
        await h.service.pause();
        expect(h.alerts.cancellations, 1);

        // Reset
        await h.service.resume();
        await h.service.reset();
        expect(h.alerts.cancellations, 2);

        // Skip
        await h.service.start();
        await h.service.skip();
        expect(h.alerts.cancellations, 3);

        // Mode change
        await h.service.start();
        await h.service.selectMode(FocusMode.longBreak);
        expect(h.alerts.cancellations, 4);

        // Preset change
        await h.service.start();
        await h.service.selectPreset(FocusPreset.p50x10);
        expect(h.alerts.cancellations, 5);

        // Owner switch
        await h.service.start();
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await flush();
        expect(h.alerts.cancellations, 6);
        expect(h.commit.requests, isEmpty);

        // Sign-out
        await h.service.start();
        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        await flush();
        expect(h.alerts.cancellations, 7);
        expect(h.commit.requests, isEmpty);
      },
    );

    test(
      'dismissShown runs after live focus and break completions only, never on silent or failed completions',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async, wireAlerts: true);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          // Live focus completion -> dismissShown called once, cancel not called.
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.alerts.dismissals, 1);
          expect(h.alerts.cancellations, 0);

          // Live break completion -> dismissShown called again.
          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(h.alerts.dismissals, 2);
          expect(h.alerts.cancellations, 0);

          // Live completion when muted -> dismissShown still called.
          h.service.setChimeMuted(true);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.alerts.dismissals, 3);

          // Late (> 5 s) silent completion via pause() -> no dismissShown.
          h.service.selectMode(FocusMode.focus);
          async.flushMicrotasks();
          final cancelsBeforeLate = h.alerts.cancellations;
          h.service.start();
          async.flushMicrotasks();
          h.clock.shift(const Duration(minutes: 25, seconds: 6));
          h.service.pause();
          async.flushMicrotasks();
          expect(h.alerts.dismissals, 3);
          expect(h.alerts.cancellations, cancelsBeforeLate);

          // Failed completion -> no dismissShown.
          h.service.selectMode(FocusMode.focus);
          h.commit.failCommit = true;
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.service.current.saveFailed, isTrue);
          expect(h.alerts.dismissals, 3);

          // A successful retry in the foreground confirms like a live
          // completion, so the shown alert is dismissed.
          h.commit.failCommit = false;
          h.service.recheck();
          async.flushMicrotasks();
          expect(h.service.current.saveFailed, isFalse);
          expect(h.alerts.dismissals, 4);

          // Restore of due focus is silent -> no dismissShown.
          final hDue = createHarness(wireAlerts: true);
          hDue.store.save(
            FocusTimerSnapshot(
              owner: 'owner-a',
              timer: FocusTimer.initial().start(
                t0.subtract(const Duration(minutes: 26)),
                'due-restore',
              ),
            ),
          );
          async.flushMicrotasks();
          hDue.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          expect(hDue.commit.requests, hasLength(1));
          expect(hDue.alerts.dismissals, 0);
          expect(hDue.alerts.scheduled, isEmpty);

          hDue.service.dispose();
          hDue.session.close();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'dismissShown is skipped at live focus and break completions while the app is in the background',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async, wireAlerts: true);
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          h.service.setAppForeground(false);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.alerts.dismissals, 0);

          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(h.alerts.dismissals, 0);

          h.service.setAppForeground(true);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.alerts.dismissals, 1);

          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'the chime plays only in the foreground: background live focus and break completions are silent',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async);
          final events = <FocusEvent>[];
          final eSub = h.service.events.listen(events.add);
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          h.service.setAppForeground(false);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(events, [const FocusEvent.completed(15, FocusMode.focus)]);
          expect(h.chime.plays, 0);

          events.clear();
          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(events, [const FocusEvent.completed(0, FocusMode.shortBreak)]);
          expect(h.chime.plays, 0);

          h.service.setAppForeground(true);
          h.service.start();
          async.elapse(const Duration(minutes: 25));
          expect(h.chime.plays, 1);

          eSub.cancel();
          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test(
      'one sound per end: moving to the background schedules the end alert, returning to the foreground cancels it',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        await h.service.start();
        expect(h.alerts.scheduled, isEmpty);

        await h.service.setAppForeground(false);
        expect(h.alerts.scheduled, [
          (
            endsAtUtc: t0.add(const Duration(minutes: 25)),
            mode: FocusMode.focus,
            title: 'Focus session finished',
          ),
        ]);
        final cancels = h.alerts.cancellations;

        await h.service.setAppForeground(true);
        expect(h.alerts.cancellations, cancels + 1);

        // Repeating the same state does nothing.
        await h.service.setAppForeground(true);
        expect(h.alerts.cancellations, cancels + 1);
        expect(h.alerts.scheduled, hasLength(1));
      },
    );

    test(
      'going to the background schedules nothing for an idle, paused, or already due timer',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        await h.service.setAppForeground(false);
        expect(h.alerts.scheduled, isEmpty);
        await h.service.setAppForeground(true);

        await h.service.start();
        h.clock.shift(const Duration(minutes: 5));
        await h.service.pause();
        await h.service.setAppForeground(false);
        expect(h.alerts.scheduled, isEmpty);
        await h.service.setAppForeground(true);

        await h.service.resume();
        h.clock.shift(const Duration(minutes: 30));
        await h.service.setAppForeground(false);
        expect(h.alerts.scheduled, isEmpty);
      },
    );

    test(
      'start and resume in the foreground schedule nothing; in the background they do',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        await h.service.start();
        await h.service.pause();
        await h.service.resume();
        await h.service.recheck();
        expect(h.alerts.scheduled, isEmpty);

        await h.service.pause();
        await h.service.setAppForeground(false);
        await h.service.resume();
        expect(h.alerts.scheduled, hasLength(1));
      },
    );

    test(
      'alert port errors and slow permission prompts never break, delay, or reorder timer state changes',
      () {
        fakeAsync((async) {
          final h = createHarness(async: async, wireAlerts: true);

          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          // While requestPermissionOnce is pending, running state is already saved
          // and emitted; sign-out during the prompt prevents stale scheduleEnd.
          final blockedPerm = Completer<FocusAlertPermission>();
          h.alerts.blockedPermission = blockedPerm;
          h.service.start();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          expect(h.prefs.saved[PreferenceFocusTimerStore.timerKey], isNotNull);

          h.session.emit(
            const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
          );
          blockedPerm.complete(FocusAlertPermission.granted);
          async.flushMicrotasks();
          expect(h.alerts.scheduled, isEmpty);
          expect(h.alerts.cancellations, 1);
          expect(
            h.prefs.saved[PreferenceFocusTimerStore.notificationsAskedKey],
            'true',
          );

          // Re-sign in and test sync throws on every alert method.
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();
          h.alerts.throwSyncOnPermission = true;
          h.alerts.throwSyncOnSchedule = true;
          h.alerts.throwSyncOnCancel = true;
          h.alerts.throwSyncOnDismiss = true;

          h.service.start();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          h.service.pause();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.paused);
          h.service.resume();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          h.service.nudge(1);
          async.flushMicrotasks();
          expect(h.service.current.timer.lengths.focusMinutes, 26);

          async.elapse(const Duration(minutes: 26));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);
          expect(h.commit.requests, hasLength(1));

          // Test async errors on every alert method.
          h.alerts.throwSyncOnPermission = false;
          h.alerts.throwSyncOnSchedule = false;
          h.alerts.throwSyncOnCancel = false;
          h.alerts.throwSyncOnDismiss = false;
          h.alerts.failAsyncOnPermission = true;
          h.alerts.failAsyncOnSchedule = true;
          h.alerts.failAsyncOnCancel = true;
          h.alerts.failAsyncOnDismiss = true;

          h.service.start();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.running);
          h.service.reset();
          async.flushMicrotasks();
          expect(h.service.current.timer.status, FocusTimerStatus.idle);
          h.service.start();
          async.elapse(const Duration(minutes: 5));
          expect(h.service.current.timer.mode, FocusMode.focus);

          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    group('T073 floating timer preference', () {
      test(
        'defaults to false and setFloatingTimer saves focus.floating_timer and emits view',
        () {
          fakeAsync((async) {
            final h = createHarness(async: async);
            h.session.emit(
              const CloudSessionSnapshot(
                status: CloudSessionStatus.signedIn,
                accountId: 'owner-a',
              ),
            );
            async.flushMicrotasks();

            expect(h.service.current.floatingTimer, isFalse);

            h.service.setFloatingTimer(true);
            async.flushMicrotasks();

            expect(h.service.current.floatingTimer, isTrue);
            expect(
              h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey],
              'true',
            );

            h.service.setFloatingTimer(false);
            async.flushMicrotasks();

            expect(h.service.current.floatingTimer, isFalse);
            expect(
              h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey],
              'false',
            );

            h.service.dispose();
            h.session.close();
            async.flushMicrotasks();
          });
        },
      );

      test(
        'restores floatingTimer true across restart and preserves it when a due timer completes at startup',
        () {
          fakeAsync((async) {
            final h1 = createHarness(async: async);
            h1.session.emit(
              const CloudSessionSnapshot(
                status: CloudSessionStatus.signedIn,
                accountId: 'owner-a',
              ),
            );
            async.flushMicrotasks();

            h1.service.setFloatingTimer(true);
            h1.service.start();
            async.flushMicrotasks();
            expect(h1.service.current.floatingTimer, isTrue);
            expect(h1.service.current.timer.status, FocusTimerStatus.running);

            final saved = Map<String, String>.from(h1.prefs.saved);
            h1.service.dispose();
            h1.session.close();
            async.flushMicrotasks();

            // Simulate elapsed time past the 25-minute focus end before restart.
            final h2 = createHarness(async: async);
            h2.prefs.saved.addAll(saved);
            h2.clock.shift(const Duration(minutes: 26));
            h2.session.emit(
              const CloudSessionSnapshot(
                status: CloudSessionStatus.signedIn,
                accountId: 'owner-a',
              ),
            );
            async.flushMicrotasks();

            expect(h2.service.current.loadStatus, FocusTimerLoadStatus.ready);
            expect(h2.service.current.floatingTimer, isTrue);
            expect(h2.service.current.timer.mode, FocusMode.shortBreak);
            expect(h2.commit.requests, hasLength(1));

            h2.service.dispose();
            h2.session.close();
            async.flushMicrotasks();
          });
        },
      );
    });
  });

  group('review fixes (2026-12-09)', () {
    Future<void> signIn(dynamic h) async {
      h.session.emit(
        const CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: 'owner-a',
        ),
      );
      await flush();
    }

    test('a failed save on start publishes saveFailed and the event', () async {
      final h = createHarness();
      addTearDown(() async {
        await h.service.dispose();
        await h.session.close();
      });
      final events = <FocusEvent>[];
      final sub = h.service.events.listen(events.add);
      addTearDown(sub.cancel);
      await signIn(h);

      h.prefs.failWrites = true;
      await h.service.start();
      await flush();

      expect(h.service.current.timer.status, FocusTimerStatus.idle);
      expect(h.service.current.saveFailed, isTrue);
      expect(events, [const FocusEvent.saveFailed()]);
    });

    test(
      'the permission dialog does not block pause; the alert is scheduled after it',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        await signIn(h);
        await h.service.setAppForeground(false);

        final permission = Completer<FocusAlertPermission>();
        h.alerts.blockedPermission = permission;
        final started = h.service.start();
        await flush();
        expect(h.service.current.timer.status, FocusTimerStatus.running);
        expect(h.alerts.permissionRequests, 1);

        // pause() must finish while the dialog is still open.
        await h.service.pause().timeout(const Duration(seconds: 2));
        expect(h.service.current.timer.status, FocusTimerStatus.paused);

        permission.complete(FocusAlertPermission.granted);
        await started;
        // The timer was paused meanwhile, so no stale alert is scheduled.
        expect(h.alerts.scheduled, isEmpty);
      },
    );

    test(
      'the permission dialog does not stall the queue before scheduling',
      () async {
        final h = createHarness(wireAlerts: true);
        addTearDown(() async {
          await h.service.dispose();
          await h.session.close();
        });
        await signIn(h);
        await h.service.setAppForeground(false);
        final permission = Completer<FocusAlertPermission>();
        h.alerts.blockedPermission = permission;
        final started = h.service.start();
        await flush();
        permission.complete(FocusAlertPermission.granted);
        await started;
        expect(h.alerts.scheduled, hasLength(1));
      },
    );

    test('the persisted next timer is the one published on completion', () {
      fakeAsync((async) {
        final h = createHarness(async: async);
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        async.flushMicrotasks();
        h.service.start();
        async.elapse(const Duration(minutes: 25));
        expect(h.commit.requests, hasLength(1));
        expect(
          h.service.current.timer,
          h.commit.requests.single.nextTimer.timer,
        );
        h.service.dispose();
        h.session.close();
        async.flushMicrotasks();
      });
    });
  });
}
