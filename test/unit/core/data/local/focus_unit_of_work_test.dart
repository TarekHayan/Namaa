import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart' as domain_xp;

import '../../../../support/foundation_test_support.dart';

/// T023: one-transaction Focus session completion, cap calculation,
/// idempotency, owner re-check, and rollback across all four tables.
void main() {
  final key = List<int>.generate(32, (i) => 0x50 + i);
  late TemporaryDatabasePath path;
  late FoundationDatabase db;
  late DriftAwardLedger awards;
  late DriftFocusUnitOfWork unitOfWork;
  late PreferenceFocusTimerStore timerStore;

  setUp(() async {
    path = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: path.allocate(),
      key: key,
    );
    awards = DriftAwardLedger(db);
    unitOfWork = DriftFocusUnitOfWork(database: db, awards: awards);
    timerStore = PreferenceFocusTimerStore(DriftLocalStore(db));
  });

  tearDown(() async {
    await db.close();
    path.dispose();
  });

  FocusTimerSnapshot breakIdle({
    String owner = 'owner-a',
    FocusTaskLink? taskLink,
  }) => FocusTimerSnapshot(
    owner: owner,
    timer: FocusTimer(
      mode: FocusMode.shortBreak,
      preset: FocusPreset.p25x5,
      lengths: FocusPreset.p25x5.lengths!,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: const Duration(minutes: 5),
      sessionId: null,
      taskLink: taskLink,
    ),
  );

  FocusSession buildSession({
    String owner = 'owner-a',
    String sessionId = 'session-1',
    int minutes = 25,
    FocusTaskLink? taskLink,
    DateTime? completedAt,
    String localDate = '2026-11-24',
    int offsetMinutes = 120,
  }) => FocusSession(
    accountId: owner,
    sessionId: sessionId,
    durationMinutes: minutes,
    taskId: taskLink?.taskId,
    taskTitle: taskLink?.titleSnapshot,
    completedAtUtc: completedAt ?? DateTime.utc(2026, 11, 24, 10, 25),
    localDate: localDate,
    localOffsetMinutes: offsetMinutes,
  );

  Future<void> seedPulledSession({
    required String owner,
    required String sessionId,
    required int minutes,
    required int xp,
    required DateTime completedAt,
    String localDate = '2026-11-24',
  }) async {
    await db
        .into(db.focusSessions)
        .insert(
          FocusSessionsCompanion.insert(
            accountId: owner,
            sessionId: sessionId,
            durationMinutes: minutes,
            completedAt: focusUtcText(completedAt),
            localDate: localDate,
            localOffsetMinutes: 120,
          ),
        );
    await db
        .into(db.xpAwards)
        .insert(
          XpAwardsCompanion.insert(
            accountId: owner,
            source: domain_xp.kFocusDoneAwardSource,
            sourceId: sessionId,
            amount: xp,
            awardedAt: completedAt,
          ),
        );
  }

  test(
    'new session writes session, provisional award, outbox, and next timer',
    () async {
      final task = FocusTaskLink(
        taskId: 'task-1',
        titleSnapshot: 'Draft specs',
      );
      final completedAt = DateTime.utc(2026, 11, 24, 10, 25);
      final session = buildSession(taskLink: task, completedAt: completedAt);
      final nextTimer = breakIdle(taskLink: task);

      final result = await unitOfWork.commit(
        FocusCompletionRequest(
          session: session,
          operationId: 'op-1',
          nextTimer: nextTimer,
        ),
      );
      expect(result.valueOrNull, const FocusCompletionOutcome.recorded(15));

      final sessionRow = await (db.select(
        db.focusSessions,
      )..where((t) => t.sessionId.equals('session-1'))).getSingle();
      expect(sessionRow.accountId, 'owner-a');
      expect(sessionRow.durationMinutes, 25);
      expect(sessionRow.taskId, 'task-1');
      expect(sessionRow.taskTitle, 'Draft specs');
      expect(sessionRow.completedAt, '2026-11-24T10:25:00.000000Z');
      expect(sessionRow.localDate, '2026-11-24');
      expect(sessionRow.localOffsetMinutes, 120);

      final awardRow = await (db.select(
        db.xpAwards,
      )..where((t) => t.sourceId.equals('session-1'))).getSingle();
      expect(awardRow.accountId, 'owner-a');
      expect(awardRow.source, domain_xp.kFocusDoneAwardSource);
      expect(awardRow.amount, 15);
      expect(awardRow.awardedAt.toUtc(), completedAt);

      final outboxRow = await (db.select(
        db.pendingChanges,
      )..where((t) => t.operationId.equals('op-1'))).getSingle();
      expect(outboxRow.accountId, 'owner-a');
      expect(outboxRow.entityType, kFocusSessionEntityType);
      expect(outboxRow.entityId, 'session-1');
      expect(outboxRow.kind, ChangeKind.create);
      expect(outboxRow.state, PendingChangeState.pending);
      expect(outboxRow.versionTimestamp.toUtc(), completedAt);
      expect(outboxRow.baseUpdatedAt, isNull);
      final payload =
          jsonDecode(outboxRow.serializedChange) as Map<String, dynamic>;
      expect(payload, {
        'session_id': 'session-1',
        'local_date': '2026-11-24',
        'duration_minutes': 25,
        'task_id': 'task-1',
        'task_title': 'Draft specs',
        'completed_at': '2026-11-24T10:25:00.000000Z',
        'local_offset_minutes': 120,
      });

      expect((await timerStore.read()).valueOrNull, nextTimer);
    },
  );

  test(
    'unlinked session writes null task_id and task_title in payload',
    () async {
      final session = buildSession(sessionId: 'session-no-task');
      final result = await unitOfWork.commit(
        FocusCompletionRequest(
          session: session,
          operationId: 'op-no-task',
          nextTimer: breakIdle(),
        ),
      );
      expect(result.valueOrNull, const FocusCompletionOutcome.recorded(15));

      final outboxRow = await (db.select(
        db.pendingChanges,
      )..where((t) => t.operationId.equals('op-no-task'))).getSingle();
      final payload =
          jsonDecode(outboxRow.serializedChange) as Map<String, dynamic>;
      expect(payload.keys.toSet(), {
        'session_id',
        'local_date',
        'duration_minutes',
        'task_id',
        'task_title',
        'completed_at',
        'local_offset_minutes',
      });
      expect(payload['task_id'], isNull);
      expect(payload['task_title'], isNull);
    },
  );

  test(
    'daily cap uses owner focus_done awards of the same local_date only',
    () async {
      // Non-focus awards, another owner's focus award, and another day's focus
      // award must not count toward owner-a's 2026-11-24 cap.
      await db
          .into(db.xpAwards)
          .insert(
            XpAwardsCompanion.insert(
              accountId: 'owner-a',
              source: 'task_done',
              sourceId: 'task-99',
              amount: 20,
              awardedAt: DateTime.utc(2026, 11, 24, 8),
            ),
          );
      await seedPulledSession(
        owner: 'owner-b',
        sessionId: 'other-owner-s1',
        minutes: 50,
        xp: 30,
        completedAt: DateTime.utc(2026, 11, 24, 8),
      );
      await seedPulledSession(
        owner: 'owner-a',
        sessionId: 'prev-day-s1',
        minutes: 180,
        xp: 108,
        completedAt: DateTime.utc(2026, 11, 23, 12),
        localDate: '2026-11-23',
      );
      // Pulled sessions on the same local_date summing to 100 XP.
      await seedPulledSession(
        owner: 'owner-a',
        sessionId: 'pulled-1',
        minutes: 100,
        xp: 60,
        completedAt: DateTime.utc(2026, 11, 24, 7),
      );
      await seedPulledSession(
        owner: 'owner-a',
        sessionId: 'pulled-2',
        minutes: 67,
        xp: 40,
        completedAt: DateTime.utc(2026, 11, 24, 9),
      );

      // 50 minutes (normally 30 XP) gets only the remaining 20 XP.
      final partialResult = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(sessionId: 's-partial', minutes: 50),
          operationId: 'op-partial',
          nextTimer: breakIdle(),
        ),
      );
      expect(
        partialResult.valueOrNull,
        const FocusCompletionOutcome.recorded(20),
      );

      // Next 25-minute session is capped at 0 XP, still stored with an award row.
      final cappedResult = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(
            sessionId: 's-capped',
            completedAt: DateTime.utc(2026, 11, 24, 11),
          ),
          operationId: 'op-capped',
          nextTimer: breakIdle(),
        ),
      );
      expect(
        cappedResult.valueOrNull,
        const FocusCompletionOutcome.recorded(0),
      );
      final cappedAward = await (db.select(
        db.xpAwards,
      )..where((t) => t.sourceId.equals('s-capped'))).getSingle();
      expect(cappedAward.amount, 0);
    },
  );

  test(
    'returns the already stored award amount when an award row exists',
    () async {
      await db
          .into(db.xpAwards)
          .insert(
            XpAwardsCompanion.insert(
              accountId: 'owner-a',
              source: domain_xp.kFocusDoneAwardSource,
              sourceId: 'session-preaward',
              amount: 10,
              awardedAt: DateTime.utc(2026, 11, 24, 10, 25),
            ),
          );

      final result = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(sessionId: 'session-preaward'),
          operationId: 'op-preaward',
          nextTimer: breakIdle(),
        ),
      );
      expect(result.valueOrNull, const FocusCompletionOutcome.recorded(10));
    },
  );

  test(
    'second commit of the same session returns alreadyRecorded without writes',
    () async {
      final first = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(),
          operationId: 'op-1',
          nextTimer: breakIdle(),
        ),
      );
      expect(first.valueOrNull, const FocusCompletionOutcome.recorded(15));

      final second = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(),
          operationId: 'op-2',
          nextTimer: breakIdle(),
        ),
      );
      expect(
        second.valueOrNull,
        const FocusCompletionOutcome.alreadyRecorded(15),
      );

      expect(await db.select(db.focusSessions).get(), hasLength(1));
      expect(await db.select(db.xpAwards).get(), hasLength(1));
      final outbox = await db.select(db.pendingChanges).get();
      expect(outbox, hasLength(1));
      expect(outbox.single.operationId, 'op-1');
    },
  );

  test('owner mismatch fails with authorization and writes nothing', () async {
    final result = await unitOfWork.commit(
      FocusCompletionRequest(
        session: buildSession(),
        operationId: 'op-mismatch',
        nextTimer: breakIdle(owner: 'owner-b'),
      ),
    );
    expect(result.failureOrNull?.category, AppFailureCategory.authorization);
    expect(await db.select(db.focusSessions).get(), isEmpty);
    expect(await db.select(db.xpAwards).get(), isEmpty);
    expect(await db.select(db.pendingChanges).get(), isEmpty);
    expect((await timerStore.read()).valueOrNull, isNull);
  });

  test(
    'failure at each table rolls back everything and next commit succeeds',
    () async {
      final initialRunning = FocusTimerSnapshot(
        owner: 'owner-a',
        timer: FocusTimer.initial().start(
          DateTime.utc(2026, 11, 24, 10),
          'session-1',
        ),
      );
      await timerStore.save(initialRunning);

      final triggers = <(String table, String triggerSql)>[
        (
          'focus_sessions',
          'CREATE TRIGGER fail_focus_sessions BEFORE INSERT ON focus_sessions '
              "BEGIN SELECT RAISE(ABORT, 'fail sessions'); END",
        ),
        (
          'xp_awards',
          'CREATE TRIGGER fail_xp_awards BEFORE INSERT ON xp_awards '
              "BEGIN SELECT RAISE(ABORT, 'fail awards'); END",
        ),
        (
          'pending_changes',
          'CREATE TRIGGER fail_pending_changes BEFORE INSERT ON pending_changes '
              "BEGIN SELECT RAISE(ABORT, 'fail outbox'); END",
        ),
        (
          'foundation_preferences',
          'CREATE TRIGGER fail_preferences BEFORE UPDATE ON foundation_preferences '
              "BEGIN SELECT RAISE(ABORT, 'fail prefs'); END",
        ),
      ];

      for (final (table, sql) in triggers) {
        await db.customStatement(sql);
        final failed = await unitOfWork.commit(
          FocusCompletionRequest(
            session: buildSession(),
            operationId: 'op-1',
            nextTimer: breakIdle(),
          ),
        );
        expect(
          failed.failureOrNull?.category,
          AppFailureCategory.persistence,
          reason: 'trigger on $table should fail commit',
        );
        expect(await db.select(db.focusSessions).get(), isEmpty, reason: table);
        expect(await db.select(db.xpAwards).get(), isEmpty, reason: table);
        expect(
          await db.select(db.pendingChanges).get(),
          isEmpty,
          reason: table,
        );
        expect(
          (await timerStore.read()).valueOrNull,
          initialRunning,
          reason: table,
        );

        final triggerName = RegExp(r'TRIGGER (\w+)').firstMatch(sql)!.group(1)!;
        await db.customStatement('DROP TRIGGER $triggerName');
      }

      // Also prove failure on foundation_preferences INSERT when no prior row exists.
      await db.delete(db.foundationPreferences).go();
      await db.customStatement(
        'CREATE TRIGGER fail_preferences_insert BEFORE INSERT ON foundation_preferences '
        "BEGIN SELECT RAISE(ABORT, 'fail prefs insert'); END",
      );
      final failedInsert = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(),
          operationId: 'op-1',
          nextTimer: breakIdle(),
        ),
      );
      expect(
        failedInsert.failureOrNull?.category,
        AppFailureCategory.persistence,
      );
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);
      expect(await db.select(db.pendingChanges).get(), isEmpty);
      expect((await timerStore.read()).valueOrNull, isNull);
      await db.customStatement('DROP TRIGGER fail_preferences_insert');

      // Dropping the triggers lets the same commit record cleanly once.
      final recovered = await unitOfWork.commit(
        FocusCompletionRequest(
          session: buildSession(),
          operationId: 'op-1',
          nextTimer: breakIdle(),
        ),
      );
      expect(recovered.valueOrNull, const FocusCompletionOutcome.recorded(15));
      expect(await db.select(db.focusSessions).get(), hasLength(1));
      expect(await db.select(db.xpAwards).get(), hasLength(1));
      expect(await db.select(db.pendingChanges).get(), hasLength(1));
      expect((await timerStore.read()).valueOrNull, breakIdle());
    },
  );
}
