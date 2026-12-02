import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';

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
    repository = DriftFocusSessionRepository(db);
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
}
