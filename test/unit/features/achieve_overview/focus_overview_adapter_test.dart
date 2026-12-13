import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/achieve_overview/data/focus_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

import '../../../support/focus_test_support.dart';

final class _FakeSessionPort implements CloudSessionPort {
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

final class _FakeClock implements FocusClockPort {
  _FakeClock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

final class _FakeIdentity implements FocusIdentityPort {
  int _sessions = 0;
  int _ops = 0;

  @override
  String newSessionId() => 'session-${++_sessions}';

  @override
  String newOperationId() => 'op-${++_ops}';
}

final class _MemoryTimerStatePort implements FocusTimerStatePort {
  FocusTimerSnapshot? snapshot;

  @override
  Future<AppResult<FocusTimerSnapshot?>> read() async =>
      AppResult.success(snapshot);

  @override
  Future<AppResult<void>> save(FocusTimerSnapshot value) async {
    snapshot = value;
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> clear() async {
    snapshot = null;
    return const AppResult.success(null);
  }

  @override
  Future<bool> readChimeMuted() async => false;

  @override
  Future<void> saveChimeMuted(bool value) async {}

  @override
  Future<bool> readFloatingTimer() async => false;

  @override
  Future<void> saveFloatingTimer(bool value) async {}

  @override
  Future<bool> readNotificationsAsked() async => false;

  @override
  Future<void> markNotificationsAsked() async {}
}

final class _FakeCommitPort implements FocusCompletionCommitPort {
  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async => const AppResult.success(FocusCompletionOutcome.recorded(15));
}

final class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

final class _FakeSessionRepository implements FocusSessionRepository {
  final StreamController<FocusDay> _dayController =
      StreamController<FocusDay>.broadcast();
  final List<({String accountId, String localDate})> watchedDays = [];

  void emitDay(FocusDay day) => _dayController.add(day);

  void emitDayError(Object error) => _dayController.addError(error);

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      Stream<Map<String, FocusTaskStats>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) {
    watchedDays.add((accountId: accountId, localDate: localDate));
    return _dayController.stream;
  }

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) => const Stream.empty();

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async => const AppResult.success([]);

  @override
  Stream<FocusTotals> watchTotals(String accountId) => const Stream.empty();

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() => _dayController.close();
}

/// T075: `FocusOverviewAdapter` reads only `FocusSessionRepository.watchDay`
/// and `FocusTimerService.state`, and stores nothing.
void main() {
  late _FakeSessionPort session;
  late _FakeClock clock;
  late _FakeSessionRepository sessions;
  late FocusTimerService timerService;
  late FocusOverviewAdapter adapter;

  final t0 = DateTime.utc(2026, 12, 3, 10);

  setUp(() async {
    session = _FakeSessionPort();
    clock = _FakeClock(t0);
    sessions = _FakeSessionRepository();
    timerService = FocusTimerService(
      session: session,
      stateStore: _MemoryTimerStatePort(),
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _FakeIdentity(),
        commit: _FakeCommitPort(),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: _FakeIdentity(),
      chime: _FakeChime(),
    );
    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    adapter = FocusOverviewAdapter(sessions, timerService);
  });

  tearDown(() async {
    await timerService.dispose();
    await sessions.close();
    await session.close();
  });

  group('boundary', () {
    test(
      'adapter imports only Focus application/domain and exposes only watchFocus',
      () {
        final source = File(
          'lib/features/achieve_overview/data/focus_overview_adapter.dart',
        ).readAsStringSync();
        expect(source, isNot(contains('features/focus/data/')));
        expect(source, isNot(contains('features/focus/presentation/')));
        expect(source, contains('features/focus/application/'));
        expect(source, contains('watchDay'));
        expect(source, contains('.state'));

        final portSource = File(
          'lib/features/achieve_overview/application/overview_ports.dart',
        ).readAsStringSync();
        final match = RegExp(
          r'abstract interface class OverviewFocusPort\s*\{([\s\S]*?)\}',
        ).firstMatch(portSource);
        expect(match, isNotNull);
        final statements = match!
            .group(1)!
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty && !line.startsWith('//'))
            .join(' ')
            .split(';')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
        expect(statements, hasLength(1));
        expect(statements.single, contains('watchFocus'));
      },
    );
  });

  group('watchFocus', () {
    test(
      'projects today totals and idle/running/paused timer transitions',
      () async {
        final emissions = <OverviewFocus>[];
        final sub = adapter
            .watchFocus('owner-a', localDate: '2026-12-03')
            .listen(emissions.add);
        addTearDown(sub.cancel);

        // Waits for watchDay before emitting.
        await Future<void>.delayed(Duration.zero);
        expect(emissions, isEmpty);
        expect(sessions.watchedDays, [
          (accountId: 'owner-a', localDate: '2026-12-03'),
        ]);

        sessions.emitDay(const FocusDay(sessions: 2, minutes: 50));
        await Future<void>.delayed(Duration.zero);
        expect(
          emissions.last,
          const OverviewFocus(todaySessions: 2, todayMinutes: 50),
        );

        await timerService.start();
        await pumpEventQueue();
        expect(
          emissions.last,
          OverviewFocus(
            todaySessions: 2,
            todayMinutes: 50,
            live: OverviewFocusTimer.running(
              mode: OverviewFocusMode.focus,
              plannedEndUtc: t0.add(const Duration(minutes: 25)),
            ),
          ),
        );

        clock.now = t0.add(const Duration(minutes: 10));
        await timerService.pause();
        await pumpEventQueue();
        expect(
          emissions.last,
          const OverviewFocus(
            todaySessions: 2,
            todayMinutes: 50,
            live: OverviewFocusTimer.paused(
              mode: OverviewFocusMode.focus,
              remaining: Duration(minutes: 15),
            ),
          ),
        );

        clock.now = t0.add(const Duration(minutes: 12));
        await timerService.resume();
        await pumpEventQueue();
        expect(
          emissions.last,
          OverviewFocus(
            todaySessions: 2,
            todayMinutes: 50,
            live: OverviewFocusTimer.running(
              mode: OverviewFocusMode.focus,
              plannedEndUtc: t0.add(const Duration(minutes: 27)),
            ),
          ),
        );

        await timerService.selectMode(FocusMode.shortBreak);
        await timerService.start();
        await pumpEventQueue();
        expect(emissions.last.live?.mode, OverviewFocusMode.shortBreak);

        await timerService.selectMode(FocusMode.longBreak);
        await timerService.start();
        await pumpEventQueue();
        expect(emissions.last.live?.mode, OverviewFocusMode.longBreak);

        await timerService.reset();
        await pumpEventQueue();
        expect(
          emissions.last,
          const OverviewFocus(todaySessions: 2, todayMinutes: 50),
        );

        sessions.emitDay(const FocusDay(sessions: 3, minutes: 75));
        await Future<void>.delayed(Duration.zero);
        expect(
          emissions.last,
          const OverviewFocus(todaySessions: 3, todayMinutes: 75),
        );
      },
    );

    test(
      'hides live timer when FocusTimerService belongs to another owner',
      () async {
        await timerService.start();

        final emissions = <OverviewFocus>[];
        final sub = adapter
            .watchFocus('owner-b', localDate: '2026-12-03')
            .listen(emissions.add);
        addTearDown(sub.cancel);

        sessions.emitDay(const FocusDay(sessions: 1, minutes: 25));
        await Future<void>.delayed(Duration.zero);
        expect(
          emissions.last,
          const OverviewFocus(todaySessions: 1, todayMinutes: 25),
        );
      },
    );

    test('forwards watchDay errors', () async {
      final errors = <Object>[];
      final sub = adapter
          .watchFocus('owner-a', localDate: '2026-12-03')
          .listen((_) {}, onError: errors.add);
      addTearDown(sub.cancel);

      sessions.emitDayError(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'db.failed',
          occurredAt: t0,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));
    });
  });
}
