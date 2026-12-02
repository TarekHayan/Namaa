import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';

import '../../../../support/foundation_test_support.dart';

class _FakeClock implements FocusClockPort {
  _FakeClock(this._nowUtc);

  DateTime _nowUtc;
  static const int _offsetMinutes = 120;

  @override
  DateTime nowUtc() => _nowUtc;

  void setNow(DateTime utc) => _nowUtc = utc.toUtc();

  @override
  int localOffsetMinutesAt(DateTime utc) => _offsetMinutes;

  @override
  String localDateAt(DateTime utc) =>
      FocusSession.localDateFor(utc, _offsetMinutes);
}

class _SequentialIdentity implements FocusIdentityPort {
  int _session = 0;
  int _operation = 0;

  @override
  String newSessionId() => 'session-${++_session}';

  @override
  String newOperationId() => 'op-${++_operation}';
}

class _SpyCommit implements FocusCompletionCommitPort {
  final List<FocusCompletionRequest> requests = [];

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    requests.add(request);
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

/// T027: `CompleteFocusSession` command.
void main() {
  group('CompleteFocusSession guards and session mapping', () {
    test('returns null and commits nothing when not a due focus run', () async {
      final start = DateTime.utc(2026, 11, 24, 10);
      final clock = _FakeClock(start.add(const Duration(minutes: 30)));
      final spyCommit = _SpyCommit();
      final command = CompleteFocusSession(
        clock: clock,
        identity: _SequentialIdentity(),
        commit: spyCommit,
      );

      final runningFocus = FocusTimer.initial().start(start, 'session-1');
      final pausedFocus = runningFocus.pause(
        start.add(const Duration(minutes: 5)),
      );
      final dueBreak = FocusTimer(
        mode: FocusMode.shortBreak,
        preset: FocusPreset.p25x5,
        lengths: FocusPreset.p25x5.lengths!,
        status: FocusTimerStatus.idle,
        plannedEndUtc: null,
        remaining: const Duration(minutes: 5),
        sessionId: null,
      ).start(start);

      for (final timer in [FocusTimer.initial(), pausedFocus, dueBreak]) {
        final result = await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (id) => id == 'owner-a',
        );
        expect(result.failureOrNull, isNull);
        expect(result.valueOrNull, isNull);
      }

      // Running focus before its planned end is not due yet.
      clock.setNow(start.add(const Duration(minutes: 24, seconds: 59)));
      final notDue = await command.execute(
        owner: 'owner-a',
        timer: runningFocus,
        isCurrentOwner: (id) => id == 'owner-a',
      );
      expect(notDue.failureOrNull, isNull);
      expect(notDue.valueOrNull, isNull);
      expect(spyCommit.requests, isEmpty);
    });

    test(
      'non-current owner returns focus.complete.stale_owner without commit',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        final spyCommit = _SpyCommit();
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
        );

        final result = await command.execute(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(start, 'session-1'),
          isCurrentOwner: (id) => id == 'owner-b',
        );
        expect(
          result.failureOrNull?.category,
          AppFailureCategory.authorization,
        );
        expect(result.failureOrNull?.messageKey, 'focus.complete.stale_owner');
        expect(spyCommit.requests, isEmpty);
      },
    );

    test(
      'uses plannedEnd, clock zone at plannedEnd, and midnight boundary',
      () async {
        // Started at 23:40 local (21:40 UTC at +120); ends at 00:05 local next day.
        final start = DateTime.utc(2026, 11, 24, 21, 40);
        final clock = _FakeClock(DateTime.utc(2026, 11, 24, 22, 10));
        final spyCommit = _SpyCommit();
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
        );
        final task = FocusTaskLink(
          taskId: 'task-1',
          titleSnapshot: 'Night review',
        );
        final customLengths = FocusLengths(
          focusMinutes: 25,
          shortBreakMinutes: 7,
          longBreakMinutes: 15,
        );
        final timer = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.custom,
          lengths: customLengths,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 25),
          sessionId: null,
          taskLink: task,
        ).start(start, 'session-midnight');

        final result = await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(result.valueOrNull, const FocusCompletionOutcome.recorded(15));
        final committed = spyCommit.requests.single;
        expect(committed.operationId, 'op-1');
        expect(committed.session.sessionId, 'session-midnight');
        expect(committed.session.durationMinutes, 25);
        expect(committed.session.taskId, 'task-1');
        expect(committed.session.taskTitle, 'Night review');
        expect(
          committed.session.completedAtUtc,
          DateTime.utc(2026, 11, 24, 22, 5),
        );
        expect(committed.session.localDate, '2026-11-25');
        expect(committed.session.localOffsetMinutes, 120);
        expect(committed.nextTimer.owner, 'owner-a');
        expect(committed.nextTimer.timer.mode, FocusMode.shortBreak);
        expect(committed.nextTimer.timer.status, FocusTimerStatus.idle);
        expect(committed.nextTimer.timer.remaining, const Duration(minutes: 7));
        expect(committed.nextTimer.timer.taskLink, task);
      },
    );
  });

  group('CompleteFocusSession over encrypted DriftFocusUnitOfWork', () {
    final key = List<int>.generate(32, (i) => 0x70 + i);
    late TemporaryDatabasePath path;
    late FoundationDatabase db;
    late DriftFocusUnitOfWork unitOfWork;
    late PreferenceFocusTimerStore timerStore;

    setUp(() async {
      path = TemporaryDatabasePath();
      db = await FoundationDatabase.openEncrypted(
        path: path.allocate(),
        key: key,
      );
      unitOfWork = DriftFocusUnitOfWork(
        database: db,
        awards: DriftAwardLedger(db),
      );
      timerStore = PreferenceFocusTimerStore(DriftLocalStore(db));
    });

    tearDown(() async {
      await db.close();
      path.dispose();
    });

    test(
      '100 repeated and concurrent calls record once and keep first op ID',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 26)));
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: unitOfWork,
        );
        final dueTimer = FocusTimer.initial().start(start, 'session-100');

        final concurrentBatch = await Future.wait([
          for (var i = 0; i < 20; i++)
            command.execute(
              owner: 'owner-a',
              timer: dueTimer,
              isCurrentOwner: (_) => true,
            ),
        ]);
        final sequentialRest = <AppResult<FocusCompletionOutcome?>>[
          for (var i = 20; i < 100; i++)
            await command.execute(
              owner: 'owner-a',
              timer: dueTimer,
              isCurrentOwner: (_) => true,
            ),
        ];

        final outcomes = [
          for (final r in [...concurrentBatch, ...sequentialRest])
            r.valueOrNull!,
        ];
        expect(outcomes, hasLength(100));
        expect(outcomes.whereType<FocusCompletionRecorded>(), hasLength(1));
        expect(
          outcomes.whereType<FocusCompletionAlreadyRecorded>(),
          hasLength(99),
        );
        expect(outcomes.every((o) => o.xp == 15), isTrue);

        expect(await db.select(db.focusSessions).get(), hasLength(1));
        expect(await db.select(db.xpAwards).get(), hasLength(1));
        final outbox = await db.select(db.pendingChanges).get();
        expect(outbox, hasLength(1));
        expect(outbox.single.operationId, 'op-1');
      },
    );

    test(
      'persistence failure keeps timer state unadvanced so retry succeeds',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: unitOfWork,
        );
        final runningTimer = FocusTimer.initial().start(start, 'session-retry');
        final runningSnapshot = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: runningTimer,
        );
        await timerStore.save(runningSnapshot);

        await db.customStatement(
          'CREATE TRIGGER fail_sessions_once BEFORE INSERT ON focus_sessions '
          "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
        );
        final failed = await command.execute(
          owner: 'owner-a',
          timer: runningTimer,
          isCurrentOwner: (_) => true,
        );
        expect(failed.failureOrNull?.category, AppFailureCategory.persistence);
        expect((await timerStore.read()).valueOrNull, runningSnapshot);
        expect(await db.select(db.focusSessions).get(), isEmpty);

        await db.customStatement('DROP TRIGGER fail_sessions_once');
        final retried = await command.execute(
          owner: 'owner-a',
          timer: runningTimer,
          isCurrentOwner: (_) => true,
        );
        expect(retried.valueOrNull, const FocusCompletionOutcome.recorded(15));
        final restored = (await timerStore.read()).valueOrNull;
        expect(restored!.timer.mode, FocusMode.shortBreak);
        expect(restored.timer.status, FocusTimerStatus.idle);
      },
    );
  });
}
