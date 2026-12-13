import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_floating_timer.dart';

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

  @override
  DateTime nowUtc() => _baseUtc.add(_async?.elapsed ?? Duration.zero);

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

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult<String?>.success(saved[key]);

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

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    requests.add(request);
    await _store.save(request.nextTimer);
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

class _ControlledPreferences extends _MemoryPreferences {
  Completer<AppResult<String?>>? blockedTimerRead;

  @override
  Future<AppResult<String?>> readPreference(String key) {
    if (key == PreferenceFocusTimerStore.timerKey) {
      final blocked = blockedTimerRead;
      if (blocked != null) {
        blockedTimerRead = null;
        return blocked.future;
      }
    }
    return super.readPreference(key);
  }
}

void main() {
  final t0 = DateTime.utc(2026, 12, 1, 9);

  ({
    _FakeSessionPort session,
    _FakeClock clock,
    _ControlledPreferences prefs,
    PreferenceFocusTimerStore store,
    _FakeCommitPort commit,
    FocusTimerService service,
  })
  createService({FakeAsync? async}) {
    final session = _FakeSessionPort();
    final clock = _FakeClock(t0, async: async);
    final prefs = _ControlledPreferences();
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

  group('FocusFloatingTimerCubit', () {
    test(
      'hidden when floating option is off or timer is idle; visible for running and paused focus or break',
      () async {
        final h = createService();
        final cubit = FocusFloatingTimerCubit(
          service: h.service,
          clock: h.clock,
        );
        addTearDown(() async {
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(cubit.state.visible, isFalse);

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        // Option off + idle -> hidden.
        expect(cubit.state.visible, isFalse);

        // Option off + running -> hidden.
        await h.service.start();
        await flush();
        expect(cubit.state.visible, isFalse);

        // Turn option on while running -> visible immediately.
        await h.service.setFloatingTimer(true);
        await flush();
        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        // Pause -> still visible.
        await h.service.pause();
        await flush();
        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.status, FocusTimerStatus.paused);

        // Reset to idle -> hidden.
        await h.service.reset();
        await flush();
        expect(cubit.state.visible, isFalse);

        // Short break running & paused -> visible.
        await h.service.selectMode(FocusMode.shortBreak);
        await h.service.start();
        await flush();
        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        await h.service.pause();
        await flush();
        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.status, FocusTimerStatus.paused);

        // Long break running -> visible.
        await h.service.selectMode(FocusMode.longBreak);
        await h.service.start();
        await flush();
        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.mode, FocusMode.longBreak);

        // Turn option off while running -> hidden immediately.
        await h.service.setFloatingTimer(false);
        await flush();
        expect(cubit.state.visible, isFalse);
      },
    );

    test(
      'restores floating option on startup and hides on sign-out, failed load, and owner switch',
      () async {
        final h = createService();
        h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey] = 'true';
        await h.store.save(
          FocusTimerSnapshot(
            owner: 'owner-a',
            timer: FocusTimer.initial().start(t0, 's-1'),
          ),
        );

        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-a',
          ),
        );
        await flush();

        final cubit = FocusFloatingTimerCubit(
          service: h.service,
          clock: h.clock,
        );
        addTearDown(() async {
          await cubit.close();
          await h.service.dispose();
          await h.session.close();
        });

        expect(cubit.state.visible, isTrue);
        expect(cubit.state.timer.sessionId, 's-1');

        // Switching owner hides while loading, then stays hidden for idle owner-b.
        final blocked = Completer<AppResult<String?>>();
        h.prefs.blockedTimerRead = blocked;
        h.session.emit(
          const CloudSessionSnapshot(
            status: CloudSessionStatus.signedIn,
            accountId: 'owner-b',
          ),
        );
        await Future<void>.microtask(() {});
        expect(cubit.state.visible, isFalse);

        blocked.complete(const AppResult.success(null));
        await flush();
        expect(cubit.state.visible, isFalse);

        // Start for owner-b -> visible, then sign-out -> hidden immediately.
        await h.service.start();
        await flush();
        expect(cubit.state.visible, isTrue);

        h.session.emit(
          const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
        );
        await Future<void>.microtask(() {});
        expect(cubit.state.visible, isFalse);
      },
    );

    test(
      'hides on read failure and never stops FocusTimerService on close',
      () {
        fakeAsync((async) {
          final h = createService(async: async);
          h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey] = 'true';
          h.session.emit(
            const CloudSessionSnapshot(
              status: CloudSessionStatus.signedIn,
              accountId: 'owner-a',
            ),
          );
          async.flushMicrotasks();

          final cubit = FocusFloatingTimerCubit(
            service: h.service,
            clock: h.clock,
          );
          h.service.start();
          async.flushMicrotasks();
          expect(cubit.state.visible, isTrue);

          cubit.close();
          async.flushMicrotasks();
          expect(cubit.isClosed, isTrue);

          async.elapse(const Duration(minutes: 25));
          async.flushMicrotasks();
          expect(h.commit.requests, hasLength(1));
          expect(h.service.current.timer.mode, FocusMode.shortBreak);

          h.service.dispose();
          h.session.close();
          async.flushMicrotasks();
        });
      },
    );

    test('remains hidden if loading fails', () async {
      final h = createService();
      h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey] = 'true';
      h.prefs.blockedTimerRead = Completer<AppResult<String?>>()
        ..complete(
          AppResult.failure(
            AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: 'test.fail',
              occurredAt: t0,
            ),
          ),
        );
      final cubit = FocusFloatingTimerCubit(service: h.service, clock: h.clock);
      addTearDown(() async {
        await cubit.close();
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

      expect(cubit.state.visible, isFalse);
    });
  });
}
