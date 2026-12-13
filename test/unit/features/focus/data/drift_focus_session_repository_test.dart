import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_remote_models.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart' as xp_domain;

import '../../../../support/foundation_test_support.dart';

/// T025: `DriftFocusSessionRepository.read(owner, sessionId)`.
void main() {
  final key = List<int>.generate(32, (i) => 0x60 + i);
  late TemporaryDatabasePath path;
  late FoundationDatabase db;
  late DriftFocusUnitOfWork unitOfWork;
  late DriftFocusSessionRepository repository;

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
    repository = DriftFocusSessionRepository(db, awards: DriftAwardLedger(db));
  });

  tearDown(() async {
    await db.close();
    path.dispose();
  });

  FocusTimerSnapshot breakIdle(String owner) => FocusTimerSnapshot(
    owner: owner,
    timer: FocusTimer(
      mode: FocusMode.shortBreak,
      preset: FocusPreset.p25x5,
      lengths: FocusPreset.p25x5.lengths!,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: const Duration(minutes: 5),
      sessionId: null,
    ),
  );

  test('reads a recorded session with its focus_done award amount', () async {
    final task = FocusTaskLink(taskId: 'task-1', titleSnapshot: 'Ship Focus');
    final session = FocusSession(
      accountId: 'owner-a',
      sessionId: 'session-1',
      durationMinutes: 25,
      taskId: task.taskId,
      taskTitle: task.titleSnapshot,
      completedAtUtc: DateTime.utc(2026, 11, 24, 10, 25),
      localDate: '2026-11-24',
      localOffsetMinutes: 120,
    );
    await unitOfWork.commit(
      FocusCompletionRequest(
        session: session,
        operationId: 'op-1',
        nextTimer: breakIdle('owner-a'),
      ),
    );

    final result = await repository.read('owner-a', 'session-1');
    expect(result.valueOrNull, FocusHistoryEntry(session: session, xp: 15));
  });

  test(
    'returns 0 xp when no focus_done award exists for the session',
    () async {
      final completedAt = DateTime.utc(2026, 11, 24, 10, 25);
      final session = FocusSession(
        accountId: 'owner-a',
        sessionId: 'session-no-award',
        durationMinutes: 25,
        taskId: null,
        taskTitle: null,
        completedAtUtc: completedAt,
        localDate: '2026-11-24',
        localOffsetMinutes: 120,
      );
      await db
          .into(db.focusSessions)
          .insert(
            FocusSessionsCompanion.insert(
              accountId: session.accountId,
              sessionId: session.sessionId,
              durationMinutes: session.durationMinutes,
              completedAt: focusUtcText(completedAt),
              localDate: session.localDate,
              localOffsetMinutes: session.localOffsetMinutes,
            ),
          );
      // An unrelated award with the same sourceId must not be joined.
      await db
          .into(db.xpAwards)
          .insert(
            XpAwardsCompanion.insert(
              accountId: 'owner-a',
              source: 'task_done',
              sourceId: 'session-no-award',
              amount: 20,
              awardedAt: completedAt,
            ),
          );

      final result = await repository.read('owner-a', 'session-no-award');
      expect(result.valueOrNull, FocusHistoryEntry(session: session, xp: 0));
    },
  );

  test('enforces owner isolation and returns null for unknown IDs', () async {
    final session = FocusSession(
      accountId: 'owner-a',
      sessionId: 'session-1',
      durationMinutes: 25,
      taskId: null,
      taskTitle: null,
      completedAtUtc: DateTime.utc(2026, 11, 24, 10, 25),
      localDate: '2026-11-24',
      localOffsetMinutes: 120,
    );
    await unitOfWork.commit(
      FocusCompletionRequest(
        session: session,
        operationId: 'op-1',
        nextTimer: breakIdle('owner-a'),
      ),
    );

    expect((await repository.read('owner-b', 'session-1')).valueOrNull, isNull);
    expect((await repository.read('owner-a', 'missing')).valueOrNull, isNull);
  });

  test(
    'reports a persistence failure cleanly when the database is closed',
    () async {
      await db.close();
      final result = await repository.read('owner-a', 'session-1');
      expect(result.failureOrNull?.category, AppFailureCategory.persistence);
    },
  );

  group('T059: history and totals', () {
    Future<void> insertSessionRow({
      required String accountId,
      required String sessionId,
      required int durationMinutes,
      required DateTime completedAtUtc,
      String? taskId,
      String? taskTitle,
      int localOffsetMinutes = 120,
      int? focusDoneXp,
    }) async {
      final localDate = FocusSession.localDateFor(
        completedAtUtc,
        localOffsetMinutes,
      );
      await db
          .into(db.focusSessions)
          .insert(
            FocusSessionsCompanion.insert(
              accountId: accountId,
              sessionId: sessionId,
              durationMinutes: durationMinutes,
              taskId: Value(taskId),
              taskTitle: Value(taskTitle),
              completedAt: focusUtcText(completedAtUtc),
              localDate: localDate,
              localOffsetMinutes: localOffsetMinutes,
            ),
          );
      if (focusDoneXp != null) {
        await db
            .into(db.xpAwards)
            .insert(
              XpAwardsCompanion.insert(
                accountId: accountId,
                source: xp_domain.kFocusDoneAwardSource,
                sourceId: sessionId,
                amount: focusDoneXp,
                awardedAt: completedAtUtc,
              ),
            );
      }
    }

    test('FocusTotals and FocusHistoryCursor value equality', () {
      expect(
        FocusTotals.zero,
        const FocusTotals(sessions: 0, minutes: 0, xp: 0),
      );
      expect(
        const FocusTotals(sessions: 2, minutes: 50, xp: 30),
        equals(const FocusTotals(sessions: 2, minutes: 50, xp: 30)),
      );
      expect(
        const FocusTotals(sessions: 2, minutes: 50, xp: 30).hashCode,
        equals(const FocusTotals(sessions: 2, minutes: 50, xp: 30).hashCode),
      );
      expect(
        const FocusTotals(sessions: 2, minutes: 50, xp: 30),
        isNot(equals(FocusTotals.zero)),
      );

      final t = DateTime.utc(2026, 12, 1, 10);
      expect(
        FocusHistoryCursor(completedAtUtc: t, sessionId: 's-1'),
        equals(FocusHistoryCursor(completedAtUtc: t, sessionId: 's-1')),
      );
      expect(
        FocusHistoryCursor(completedAtUtc: t, sessionId: 's-1').hashCode,
        equals(
          FocusHistoryCursor(completedAtUtc: t, sessionId: 's-1').hashCode,
        ),
      );
      expect(
        FocusHistoryCursor(completedAtUtc: t, sessionId: 's-1'),
        isNot(equals(FocusHistoryCursor(completedAtUtc: t, sessionId: 's-2'))),
      );
    });

    test(
      'watchHistory orders newest first by completed_at then session_id, left-joins focus_done XP, and reacts to session and award updates',
      () async {
        final t1 = DateTime.utc(2026, 12, 1, 9, 0, 0, 10);
        final t2 = DateTime.utc(2026, 12, 1, 10, 0, 0, 500);
        final t3 = DateTime.utc(2026, 12, 1, 10, 0, 0, 501);

        // Insert out of chronological order, including a timestamp tie at t2.
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-old',
          durationMinutes: 25,
          completedAtUtc: t1,
          focusDoneXp: 15,
        );
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-tie-a',
          durationMinutes: 30,
          completedAtUtc: t2,
          // No award row yet -> should left-join as 0.
        );
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-tie-b',
          durationMinutes: 50,
          completedAtUtc: t2,
          taskId: 'task-1',
          taskTitle: 'Deep work',
          focusDoneXp: 30,
        );
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-newest',
          durationMinutes: 15,
          completedAtUtc: t3,
          focusDoneXp: 9,
        );
        // Unrelated award source with matching sourceId must be ignored.
        await db
            .into(db.xpAwards)
            .insert(
              XpAwardsCompanion.insert(
                accountId: 'owner-a',
                source: 'task_done',
                sourceId: 's-tie-a',
                amount: 20,
                awardedAt: t2,
              ),
            );
        // Foreign owner session must not appear.
        await insertSessionRow(
          accountId: 'owner-b',
          sessionId: 's-foreign',
          durationMinutes: 60,
          completedAtUtc: t3.add(const Duration(hours: 1)),
          focusDoneXp: 36,
        );

        final emissions = <List<FocusHistoryEntry>>[];
        final sub = repository.watchHistory('owner-a').listen(emissions.add);
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions, isNotEmpty);
        expect(
          emissions.last.map((e) => (e.session.sessionId, e.xp)).toList(),
          const [
            ('s-newest', 9),
            ('s-tie-b', 30),
            ('s-tie-a', 0),
            ('s-old', 15),
          ],
        );
        expect(emissions.last[1].session.taskTitle, 'Deep work');

        // Remote canonical award settlement updates the joined XP live.
        final ledger = DriftAwardLedger(db);
        await ledger.applyRemoteSharedAward(
          xp_domain.XpAward(
            accountId: 'owner-a',
            source: xp_domain.kFocusDoneAwardSource,
            sourceId: 's-newest',
            amount: 0,
            awardedAt: t3,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(
          emissions.last.map((e) => (e.session.sessionId, e.xp)).toList(),
          const [
            ('s-newest', 0),
            ('s-tie-b', 30),
            ('s-tie-a', 0),
            ('s-old', 15),
          ],
        );
      },
    );

    test(
      'watchHistory enforces limit and historyPage keyset pages have no gaps or duplicates across ties',
      () async {
        final base = DateTime.utc(2026, 12, 1, 8);
        // 7 sessions: 3 share the exact same timestamp in the middle, crossing
        // a page boundary of limit = 3.
        final specs = <(String id, DateTime at, int xp)>[
          ('id-07', base.add(const Duration(minutes: 5)), 15),
          ('id-06', base.add(const Duration(minutes: 4)), 15),
          ('id-05-c', base.add(const Duration(minutes: 3)), 15),
          ('id-05-b', base.add(const Duration(minutes: 3)), 15),
          ('id-05-a', base.add(const Duration(minutes: 3)), 0),
          ('id-02', base.add(const Duration(minutes: 2)), 15),
          ('id-01', base.add(const Duration(minutes: 1)), 15),
        ];
        for (final (id, at, xp) in specs) {
          await insertSessionRow(
            accountId: 'owner-a',
            sessionId: id,
            durationMinutes: 25,
            completedAtUtc: at,
            focusDoneXp: xp,
          );
        }
        await insertSessionRow(
          accountId: 'owner-b',
          sessionId: 'foreign-1',
          durationMinutes: 25,
          completedAtUtc: base.add(const Duration(minutes: 3)),
          focusDoneXp: 15,
        );

        final firstPage = await repository
            .watchHistory('owner-a', limit: 3)
            .first;
        expect(firstPage.map((e) => e.session.sessionId).toList(), [
          'id-07',
          'id-06',
          'id-05-c',
        ]);

        final page2Result = await repository.historyPage(
          'owner-a',
          before: FocusHistoryCursor(
            completedAtUtc: firstPage.last.session.completedAtUtc,
            sessionId: firstPage.last.session.sessionId,
          ),
          limit: 3,
        );
        final page2 = page2Result.valueOrNull!;
        expect(page2.map((e) => (e.session.sessionId, e.xp)).toList(), const [
          ('id-05-b', 15),
          ('id-05-a', 0),
          ('id-02', 15),
        ]);

        final page3Result = await repository.historyPage(
          'owner-a',
          before: FocusHistoryCursor(
            completedAtUtc: page2.last.session.completedAtUtc,
            sessionId: page2.last.session.sessionId,
          ),
          limit: 3,
        );
        final page3 = page3Result.valueOrNull!;
        expect(page3.map((e) => e.session.sessionId).toList(), ['id-01']);

        final page4Result = await repository.historyPage(
          'owner-a',
          before: FocusHistoryCursor(
            completedAtUtc: page3.last.session.completedAtUtc,
            sessionId: page3.last.session.sessionId,
          ),
          limit: 3,
        );
        expect(page4Result.valueOrNull, isEmpty);
      },
    );

    test(
      'watchTaskSessionCounts counts completed sessions per linked task, per owner, live (T142)',
      () async {
        final emissions = <Map<String, int>>[];
        final sub = repository
            .watchTaskSessionCounts('owner-a')
            .listen(emissions.add);
        addTearDown(sub.cancel);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, isEmpty);

        final base = DateTime.utc(2026, 12, 1, 9);
        var n = 0;
        Future<void> add(String owner, String? taskId) => insertSessionRow(
          accountId: owner,
          sessionId: 's-${n++}',
          durationMinutes: 25,
          completedAtUtc: base.add(Duration(minutes: 30 * n)),
          taskId: taskId,
          taskTitle: taskId == null ? null : 'Task $taskId',
        );
        await add('owner-a', 'task-1');
        await add('owner-a', 'task-1');
        await add('owner-a', 'task-2');
        await add('owner-a', null);
        await add('owner-b', 'task-1');
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(emissions.last, {'task-1': 2, 'task-2': 1});
      },
    );

    test(
      'watchTaskFocusedMinutes sums completed session minutes per linked task, per owner, live (T147)',
      () async {
        final emissions = <Map<String, int>>[];
        final sub = repository
            .watchTaskFocusedMinutes('owner-a')
            .listen(emissions.add);
        addTearDown(sub.cancel);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, isEmpty);

        final base = DateTime.utc(2026, 12, 1, 9);
        var n = 0;
        Future<void> add(String owner, String? taskId, int minutes) =>
            insertSessionRow(
              accountId: owner,
              sessionId: 'm-${n++}',
              durationMinutes: minutes,
              completedAtUtc: base.add(Duration(minutes: 30 * n)),
              taskId: taskId,
              taskTitle: taskId == null ? null : 'Task $taskId',
            );
        await add('owner-a', 'task-1', 25);
        await add('owner-a', 'task-1', 20);
        await add('owner-a', 'task-2', 50);
        await add('owner-a', null, 25);
        await add('owner-b', 'task-1', 60);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(emissions.last, {'task-1': 45, 'task-2': 50});
      },
    );

    test(
      'watchTotals aggregates count, minutes, and focus_done XP per owner and updates live',
      () async {
        final emissions = <FocusTotals>[];
        final sub = repository.watchTotals('owner-a').listen(emissions.add);
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, FocusTotals.zero);

        final t1 = DateTime.utc(2026, 12, 1, 9);
        final t2 = DateTime.utc(2026, 12, 1, 10);
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-1',
          durationMinutes: 25,
          completedAtUtc: t1,
          focusDoneXp: 15,
        );
        // Session with no award yet still counts in sessions & minutes.
        await insertSessionRow(
          accountId: 'owner-a',
          sessionId: 's-2',
          durationMinutes: 50,
          completedAtUtc: t2,
        );
        // Non-focus award and foreign owner sessions must not affect owner-a.
        await db
            .into(db.xpAwards)
            .insert(
              XpAwardsCompanion.insert(
                accountId: 'owner-a',
                source: 'task_done',
                sourceId: 't-1',
                amount: 20,
                awardedAt: t2,
              ),
            );
        await insertSessionRow(
          accountId: 'owner-b',
          sessionId: 's-foreign',
          durationMinutes: 45,
          completedAtUtc: t2,
          focusDoneXp: 27,
        );

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          emissions.last,
          const FocusTotals(sessions: 2, minutes: 75, xp: 15),
        );

        // Award arrives / updates via ledger.
        await DriftAwardLedger(db).applyRemoteSharedAward(
          xp_domain.XpAward(
            accountId: 'owner-a',
            source: xp_domain.kFocusDoneAwardSource,
            sourceId: 's-2',
            amount: 30,
            awardedAt: t2,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          emissions.last,
          const FocusTotals(sessions: 2, minutes: 75, xp: 45),
        );
      },
    );

    test(
      'historyPage returns recoverable persistence failure and streams emit errors when database is closed',
      () async {
        await db.close();

        final pageResult = await repository.historyPage(
          'owner-a',
          before: FocusHistoryCursor(
            completedAtUtc: DateTime.utc(2026, 12),
            sessionId: 's-1',
          ),
        );
        expect(
          pageResult.failureOrNull?.category,
          AppFailureCategory.persistence,
        );

        await expectLater(
          repository.watchHistory('owner-a'),
          emitsError(anything),
        );
        await expectLater(
          repository.watchTotals('owner-a'),
          emitsError(anything),
        );
      },
    );

    test(
      'timing check: 3,000 sessions of one owner (+50 foreign) serve a history page and totals in <= 100 ms',
      () async {
        const ownerSessions = 3000;
        const foreignSessions = 50;
        final base = DateTime.utc(2026);

        await db.batch((batch) {
          final sessionRows = <FocusSessionsCompanion>[];
          final awardRows = <XpAwardsCompanion>[];
          for (var i = 0; i < ownerSessions; i++) {
            final at = base.add(Duration(minutes: i));
            final id = 's-${i.toString().padLeft(4, '0')}';
            final xp = i % 9 == 8 ? 0 : 15;
            sessionRows.add(
              FocusSessionsCompanion.insert(
                accountId: 'owner-a',
                sessionId: id,
                durationMinutes: 25,
                completedAt: focusUtcText(at),
                localDate: FocusSession.localDateFor(at, 120),
                localOffsetMinutes: 120,
              ),
            );
            awardRows.add(
              XpAwardsCompanion.insert(
                accountId: 'owner-a',
                source: xp_domain.kFocusDoneAwardSource,
                sourceId: id,
                amount: xp,
                awardedAt: at,
              ),
            );
          }
          for (var i = 0; i < foreignSessions; i++) {
            final at = base.add(Duration(minutes: i));
            final id = 'f-${i.toString().padLeft(4, '0')}';
            sessionRows.add(
              FocusSessionsCompanion.insert(
                accountId: 'owner-b',
                sessionId: id,
                durationMinutes: 50,
                completedAt: focusUtcText(at),
                localDate: FocusSession.localDateFor(at, 120),
                localOffsetMinutes: 120,
              ),
            );
            awardRows.add(
              XpAwardsCompanion.insert(
                accountId: 'owner-b',
                source: xp_domain.kFocusDoneAwardSource,
                sourceId: id,
                amount: 30,
                awardedAt: at,
              ),
            );
          }
          batch.insertAll(db.focusSessions, sessionRows);
          batch.insertAll(db.xpAwards, awardRows);
        });

        final firstPage = await repository.watchHistory('owner-a').first;
        expect(firstPage, hasLength(50));
        final cursor = FocusHistoryCursor(
          completedAtUtc: firstPage.last.session.completedAtUtc,
          sessionId: firstPage.last.session.sessionId,
        );

        final pageWatch = Stopwatch()..start();
        final page2Result = await repository.historyPage(
          'owner-a',
          before: cursor,
        );
        pageWatch.stop();

        final totalsWatch = Stopwatch()..start();
        final totals = await repository.watchTotals('owner-a').first;
        totalsWatch.stop();

        // ignore: avoid_print
        print(
          '[Focus timing 3,000 sessions] '
          'historyPage=${pageWatch.elapsedMilliseconds}ms '
          '(${pageWatch.elapsedMicroseconds}us), '
          'watchTotals=${totalsWatch.elapsedMilliseconds}ms '
          '(${totalsWatch.elapsedMicroseconds}us)',
        );

        final page2 = page2Result.valueOrNull!;
        expect(page2, hasLength(50));
        expect(page2.first.session.sessionId, 's-2949');
        expect(page2.last.session.sessionId, 's-2900');

        // 3000 sessions; i % 9 == 8 gives 333 capped (0 XP) and 2667 * 15 = 40005.
        expect(
          totals,
          const FocusTotals(sessions: 3000, minutes: 75000, xp: 40005),
        );
        expect(pageWatch.elapsedMilliseconds, lessThanOrEqualTo(100));
        expect(totalsWatch.elapsedMilliseconds, lessThanOrEqualTo(100));
      },
    );
  });

  group('T066: finalizeReceipt settlement', () {
    test(
      'replaces provisional award once with canonical award and INSERT OR IGNOREs session',
      () async {
        final completedAt = DateTime.utc(2026, 11, 24, 10, 25);
        final session = FocusSession(
          accountId: 'owner-a',
          sessionId: 'session-settle-1',
          durationMinutes: 50,
          taskId: 'task-1',
          taskTitle: 'Local title',
          completedAtUtc: completedAt,
          localDate: '2026-11-24',
          localOffsetMinutes: 120,
        );
        await unitOfWork.commit(
          FocusCompletionRequest(
            session: session,
            operationId: 'op-settle-1',
            nextTimer: breakIdle('owner-a'),
          ),
        );
        expect(
          (await repository.read(
            'owner-a',
            'session-settle-1',
          )).valueOrNull!.xp,
          30,
        );

        final canonicalAt = completedAt.add(const Duration(seconds: 2));
        final receipt = FocusDispatchReceipt(
          operationId: 'op-settle-1',
          session: FocusSession(
            accountId: 'owner-a',
            sessionId: 'session-settle-1',
            durationMinutes: 50,
            taskId: 'task-1',
            taskTitle: 'Server title should be ignored',
            completedAtUtc: completedAt,
            localDate: '2026-11-24',
            localOffsetMinutes: 120,
          ),
          canonicalAward: xp_domain.XpAward(
            accountId: 'owner-a',
            source: xp_domain.kFocusDoneAwardSource,
            sourceId: 'session-settle-1',
            amount: 10,
            awardedAt: canonicalAt,
          ),
          replayed: false,
        );

        final settled = await repository.finalizeReceipt(
          accountId: 'owner-a',
          receipt: receipt,
        );
        expect(settled.failureOrNull, isNull);

        // Repeat settlement is idempotent.
        final replayed = await repository.finalizeReceipt(
          accountId: 'owner-a',
          receipt: receipt,
        );
        expect(replayed.failureOrNull, isNull);

        final entry = (await repository.read(
          'owner-a',
          'session-settle-1',
        )).valueOrNull!;
        expect(entry.xp, 10);
        expect(
          entry.session.taskTitle,
          'Local title',
          reason: 'INSERT OR IGNORE leaves existing session row untouched',
        );
        expect(await db.select(db.focusSessions).get(), hasLength(1));
        final awards = await db.select(db.xpAwards).get();
        expect(awards, hasLength(1));
        expect(awards.single.awardedAt.toUtc(), canonicalAt);
      },
    );

    test(
      'inserts session if missing and rolls back transaction atomically on failure',
      () async {
        final completedAt = DateTime.utc(2026, 11, 24, 11);
        final session = FocusSession(
          accountId: 'owner-a',
          sessionId: 'session-missing-1',
          durationMinutes: 25,
          taskId: null,
          taskTitle: null,
          completedAtUtc: completedAt,
          localDate: '2026-11-24',
          localOffsetMinutes: 120,
        );
        final receipt = FocusDispatchReceipt(
          operationId: 'op-missing-1',
          session: session,
          canonicalAward: xp_domain.XpAward(
            accountId: 'owner-a',
            source: xp_domain.kFocusDoneAwardSource,
            sourceId: 'session-missing-1',
            amount: 15,
            awardedAt: completedAt,
          ),
          replayed: false,
        );

        await db.customStatement(
          'CREATE TRIGGER fail_focus_insert BEFORE INSERT ON focus_sessions '
          "BEGIN SELECT RAISE(ABORT, 'fail session insert'); END",
        );

        final failed = await repository.finalizeReceipt(
          accountId: 'owner-a',
          receipt: receipt,
        );
        expect(failed.failureOrNull?.recoverable, isTrue);
        expect(
          await db.select(db.xpAwards).get(),
          isEmpty,
          reason: 'award insert rolled back when session insert failed',
        );
        expect(await db.select(db.focusSessions).get(), isEmpty);

        await db.customStatement('DROP TRIGGER fail_focus_insert');

        final succeeded = await repository.finalizeReceipt(
          accountId: 'owner-a',
          receipt: receipt,
        );
        expect(succeeded.failureOrNull, isNull);
        expect(
          (await repository.read('owner-a', 'session-missing-1')).valueOrNull,
          FocusHistoryEntry(session: session, xp: 15),
        );
      },
    );

    test('rejects foreign receipt without modifying local tables', () async {
      final completedAt = DateTime.utc(2026, 11, 24, 12);
      final receipt = FocusDispatchReceipt(
        operationId: 'op-foreign',
        session: FocusSession(
          accountId: 'owner-b',
          sessionId: 'session-foreign',
          durationMinutes: 25,
          taskId: null,
          taskTitle: null,
          completedAtUtc: completedAt,
          localDate: '2026-11-24',
          localOffsetMinutes: 120,
        ),
        canonicalAward: xp_domain.XpAward(
          accountId: 'owner-b',
          source: xp_domain.kFocusDoneAwardSource,
          sourceId: 'session-foreign',
          amount: 15,
          awardedAt: completedAt,
        ),
        replayed: false,
      );

      final result = await repository.finalizeReceipt(
        accountId: 'owner-a',
        receipt: receipt,
      );
      expect(result.failureOrNull?.recoverable, isTrue);
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);
    });
  });

  group('T075: watchDay', () {
    Future<void> insertDaySession({
      required String accountId,
      required String sessionId,
      required int durationMinutes,
      required DateTime completedAtUtc,
      int localOffsetMinutes = 120,
      int? focusDoneXp,
    }) async {
      final localDate = FocusSession.localDateFor(
        completedAtUtc,
        localOffsetMinutes,
      );
      await db
          .into(db.focusSessions)
          .insert(
            FocusSessionsCompanion.insert(
              accountId: accountId,
              sessionId: sessionId,
              durationMinutes: durationMinutes,
              completedAt: focusUtcText(completedAtUtc),
              localDate: localDate,
              localOffsetMinutes: localOffsetMinutes,
            ),
          );
      if (focusDoneXp != null) {
        await db
            .into(db.xpAwards)
            .insert(
              XpAwardsCompanion.insert(
                accountId: accountId,
                source: xp_domain.kFocusDoneAwardSource,
                sourceId: sessionId,
                amount: focusDoneXp,
                awardedAt: completedAtUtc,
              ),
            );
      }
    }

    test('FocusDay value equality and zero constant', () {
      expect(FocusDay.zero, const FocusDay(sessions: 0, minutes: 0));
      expect(
        const FocusDay(sessions: 3, minutes: 75),
        equals(const FocusDay(sessions: 3, minutes: 75)),
      );
      expect(
        const FocusDay(sessions: 3, minutes: 75).hashCode,
        equals(const FocusDay(sessions: 3, minutes: 75).hashCode),
      );
      expect(
        const FocusDay(sessions: 3, minutes: 75),
        isNot(equals(FocusDay.zero)),
      );
    });

    test(
      'watchDay sums sessions and minutes for the given owner and localDate and reacts live',
      () async {
        final emissions = <FocusDay>[];
        final sub = repository
            .watchDay('owner-a', '2026-12-03')
            .listen(emissions.add);
        addTearDown(sub.cancel);

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, FocusDay.zero);

        await insertDaySession(
          accountId: 'owner-a',
          sessionId: 'd-1',
          durationMinutes: 25,
          completedAtUtc: DateTime.utc(2026, 12, 3, 8),
          focusDoneXp: 15,
        );
        // Session on the same day with 0 XP / no award row still counts.
        await insertDaySession(
          accountId: 'owner-a',
          sessionId: 'd-2',
          durationMinutes: 50,
          completedAtUtc: DateTime.utc(2026, 12, 3, 12),
        );
        // Another localDate for the same owner must be excluded.
        await insertDaySession(
          accountId: 'owner-a',
          sessionId: 'd-yesterday',
          durationMinutes: 45,
          completedAtUtc: DateTime.utc(2026, 12, 2, 20),
          focusDoneXp: 27,
        );
        // Same localDate for a foreign owner must be excluded.
        await insertDaySession(
          accountId: 'owner-b',
          sessionId: 'd-foreign',
          durationMinutes: 60,
          completedAtUtc: DateTime.utc(2026, 12, 3, 9),
          focusDoneXp: 36,
        );

        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, const FocusDay(sessions: 2, minutes: 75));

        await insertDaySession(
          accountId: 'owner-a',
          sessionId: 'd-3',
          durationMinutes: 15,
          completedAtUtc: DateTime.utc(2026, 12, 3, 18),
          focusDoneXp: 0,
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(emissions.last, const FocusDay(sessions: 3, minutes: 90));
      },
    );

    test('watchDay emits an error when the database is closed', () async {
      await db.close();
      await expectLater(
        repository.watchDay('owner-a', '2026-12-03'),
        emitsError(anything),
      );
    });
  });
}
