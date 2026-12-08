import 'dart:async';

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
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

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

class _FakeFocusTasks implements FocusTasksPort {
  _FakeFocusTasks({this.taskResult});

  AppResult<FocusTaskOption?>? taskResult;
  bool throwsOnRead = false;
  Completer<AppResult<FocusTaskOption?>>? blockedRead;
  int readCalls = 0;
  final List<(String owner, String taskId)> readArgs = [];

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      Stream<List<FocusTaskOption>>.value(const []);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async {
    readCalls++;
    readArgs.add((owner, taskId));
    final blocked = blockedRead;
    if (blocked != null) {
      blockedRead = null;
      return blocked.future;
    }
    if (throwsOnRead) {
      throw StateError('tasks read exploded');
    }
    return taskResult ?? const AppResult.success(null);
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
        tasks: _FakeFocusTasks(),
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
          tasks: _FakeFocusTasks(),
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
        final tasks = _FakeFocusTasks(
          taskResult: AppResult.success(
            FocusTaskOption(
              id: 'task-1',
              title: 'Night review',
              scheduledDate: DateTime(2026, 11, 24),
              doFirst: false,
            ),
          ),
        );
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
          tasks: tasks,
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
          tasks: _FakeFocusTasks(),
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
          tasks: _FakeFocusTasks(),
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

    test(
      'FR-014: linked completion reads task once, writes no task or task_done award',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        const codec = TaskPayloadCodec();
        final taskRepository = DriftTaskRepository(database: db, codec: codec);
        final task = Task.create(
          id: 'task-1',
          accountId: 'owner-a',
          title: 'Original title',
          scheduledDate: DateTime(2026, 11, 24),
          createdAt: DateTime.utc(2026, 11, 24, 8),
        );
        expect(
          (await taskRepository.applyInboundTask(task)).failureOrNull,
          isNull,
        );

        final fakeTasks = _FakeFocusTasks(
          taskResult: AppResult.success(
            FocusTaskOption(
              id: 'task-1',
              title: 'Refreshed task title',
              scheduledDate: DateTime(2026, 11, 24),
              doFirst: true,
            ),
          ),
        );
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: unitOfWork,
          tasks: fakeTasks,
        );
        final timer = FocusTimer.initial()
            .linkTask(
              FocusTaskLink.snapshot(taskId: 'task-1', title: 'Original title'),
            )
            .start(start, 'session-fr014');

        final result = await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(result.valueOrNull, const FocusCompletionOutcome.recorded(15));
        expect(fakeTasks.readCalls, 1);

        final sessions = await db.select(db.focusSessions).get();
        expect(sessions.single.taskId, 'task-1');
        expect(sessions.single.taskTitle, 'Refreshed task title');

        final awards = await db.select(db.xpAwards).get();
        expect(awards, hasLength(1));
        expect(awards.single.source, kFocusDoneAwardSource);
        expect(awards.where((a) => a.source != kFocusDoneAwardSource), isEmpty);

        final storedTask = (await db.select(db.taskRecords).get()).single;
        expect(storedTask.completedAt, isNull);
        expect(storedTask.title, 'Original title');
        expect(storedTask.updatedAt, task.updatedAt);
      },
    );
  });

  group('T054: CompleteFocusSession task-title refresh', () {
    test('no task link makes zero readTask calls', () async {
      final start = DateTime.utc(2026, 11, 24, 10);
      final clock = _FakeClock(start.add(const Duration(minutes: 25)));
      final spyCommit = _SpyCommit();
      final tasks = _FakeFocusTasks();
      final command = CompleteFocusSession(
        clock: clock,
        identity: _SequentialIdentity(),
        commit: spyCommit,
        tasks: tasks,
      );

      final timer = FocusTimer.initial().start(start, 'session-no-task');
      final res = await command.execute(
        owner: 'owner-a',
        timer: timer,
        isCurrentOwner: (_) => true,
      );
      expect(res.valueOrNull, const FocusCompletionOutcome.recorded(15));
      expect(tasks.readCalls, 0);
      expect(spyCommit.requests.single.session.taskId, isNull);
      expect(spyCommit.requests.single.session.taskTitle, isNull);
    });

    test(
      'refreshes title once through FocusTaskLink.snapshot when readTask returns a task',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        final spyCommit = _SpyCommit();
        final longTitle = '  ${'b' * 2050}  ';
        final tasks = _FakeFocusTasks(
          taskResult: AppResult.success(
            FocusTaskOption(
              id: 'task-1',
              title: longTitle,
              scheduledDate: DateTime(2026, 11, 24),
              doFirst: false,
            ),
          ),
        );
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
          tasks: tasks,
        );

        final timer = FocusTimer.initial()
            .linkTask(FocusTaskLink.snapshot(taskId: 'task-1', title: 'Old'))
            .start(start, 'session-refresh');
        final res = await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(res.valueOrNull, const FocusCompletionOutcome.recorded(15));
        expect(tasks.readCalls, 1);
        expect(tasks.readArgs.single, ('owner-a', 'task-1'));
        expect(spyCommit.requests.single.session.taskId, 'task-1');
        expect(spyCommit.requests.single.session.taskTitle, 'b' * 2000);
      },
    );

    test(
      'keeps stored snapshot when task is gone, read fails, or read throws',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        final spyCommit = _SpyCommit();
        final tasks = _FakeFocusTasks();
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
          tasks: tasks,
        );

        final link = FocusTaskLink.snapshot(
          taskId: 'task-1',
          title: 'Kept snapshot',
        );
        final timer = FocusTimer.initial()
            .linkTask(link)
            .start(start, 'session-gone');

        // 1. Null (task deleted/missing).
        tasks.taskResult = const AppResult.success(null);
        await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(spyCommit.requests.last.session.taskTitle, 'Kept snapshot');

        // 2. AppFailure from readTask.
        tasks.taskResult = AppResult.failure(
          AppFailure.recoverable(
            category: AppFailureCategory.persistence,
            messageKey: 'tasks.read.failed',
            occurredAt: start,
          ),
        );
        await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(spyCommit.requests.last.session.taskTitle, 'Kept snapshot');

        // 3. Exception thrown by readTask.
        tasks.throwsOnRead = true;
        await command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (_) => true,
        );
        expect(spyCommit.requests.last.session.taskTitle, 'Kept snapshot');
        expect(tasks.readCalls, 3);
      },
    );

    test(
      're-checks owner after readTask and aborts with staleOwner if owner changed',
      () async {
        final start = DateTime.utc(2026, 11, 24, 10);
        final clock = _FakeClock(start.add(const Duration(minutes: 25)));
        final spyCommit = _SpyCommit();
        final tasks = _FakeFocusTasks();
        final completer = Completer<AppResult<FocusTaskOption?>>();
        tasks.blockedRead = completer;

        var currentOwner = 'owner-a';
        final command = CompleteFocusSession(
          clock: clock,
          identity: _SequentialIdentity(),
          commit: spyCommit,
          tasks: tasks,
        );

        final timer = FocusTimer.initial()
            .linkTask(FocusTaskLink.snapshot(taskId: 'task-1', title: 'Old'))
            .start(start, 'session-race');
        final pending = command.execute(
          owner: 'owner-a',
          timer: timer,
          isCurrentOwner: (id) => id == currentOwner,
        );

        currentOwner = 'owner-b';
        completer.complete(
          AppResult.success(
            FocusTaskOption(
              id: 'task-1',
              title: 'Updated',
              scheduledDate: DateTime(2026, 11, 24),
              doFirst: false,
            ),
          ),
        );

        final result = await pending;
        expect(
          result.failureOrNull?.category,
          AppFailureCategory.authorization,
        );
        expect(result.failureOrNull?.messageKey, 'focus.complete.stale_owner');
        expect(spyCommit.requests, isEmpty);
      },
    );
  });
}
