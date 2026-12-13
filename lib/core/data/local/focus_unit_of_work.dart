import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_xp.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

/// Transactional Focus completion commit (data-model.md, research R4/R5):
/// `INSERT OR IGNORE` the session, insert the capped provisional `focus_done`
/// award and one `pending_changes` row when the session is new, and write the
/// next timer state to `foundation_preferences`.
final class DriftFocusUnitOfWork implements FocusCompletionCommitPort {
  DriftFocusUnitOfWork({
    required FoundationDatabase database,
    required SharedAwardLedgerPort awards,
  }) : _database = database,
       _awards = awards;

  final FoundationDatabase _database;
  final SharedAwardLedgerPort _awards;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    try {
      final outcome = await _database.transaction(() async {
        final session = request.session;
        if (session.accountId != request.nextTimer.owner) {
          throw _FocusCommitFailure(
            AppFailure.blocking(
              category: AppFailureCategory.authorization,
              messageKey: 'focus.complete.stale_owner',
              occurredAt: DateTime.now().toUtc(),
            ),
          );
        }

        final completedAtText = focusUtcText(session.completedAtUtc);
        final inserted = await _database
            .into(_database.focusSessions)
            .insertReturningOrNull(
              FocusSessionsCompanion.insert(
                accountId: session.accountId,
                sessionId: session.sessionId,
                durationMinutes: session.durationMinutes,
                taskId: Value(session.taskId),
                taskTitle: Value(session.taskTitle),
                completedAt: completedAtText,
                localDate: session.localDate,
                localOffsetMinutes: session.localOffsetMinutes,
              ),
              mode: InsertMode.insertOrIgnore,
            );

        if (inserted != null) {
          final alreadyAwardedToday = await _readDayFocusXp(
            accountId: session.accountId,
            localDate: session.localDate,
            excludeSessionId: session.sessionId,
          );
          final provisionalXp = cappedFocusXp(
            session.durationMinutes,
            alreadyAwardedToday,
          );
          final awardInsert = await _awards.insertSharedOnce(
            XpAward(
              accountId: session.accountId,
              source: kFocusDoneAwardSource,
              sourceId: session.sessionId,
              amount: provisionalXp,
              awardedAt: session.completedAtUtc,
            ),
          );
          if (awardInsert.failureOrNull case final failure?) {
            throw _FocusCommitFailure(failure);
          }

          await _database
              .into(_database.pendingChanges)
              .insert(
                PendingChangesCompanion.insert(
                  operationId: request.operationId,
                  accountId: session.accountId,
                  entityType: kFocusSessionEntityType,
                  entityId: session.sessionId,
                  kind: ChangeKind.create,
                  state: PendingChangeState.pending,
                  serializedChange: _encodeOutboxPayload(
                    session,
                    completedAtText,
                  ),
                  createdAt: session.completedAtUtc,
                  versionTimestamp: session.completedAtUtc,
                ),
              );
        }

        await _database
            .into(_database.foundationPreferences)
            .insertOnConflictUpdate(
              FoundationPreferencesCompanion.insert(
                key: PreferenceFocusTimerStore.timerKey,
                value: PreferenceFocusTimerStore.encodeSnapshot(
                  request.nextTimer,
                ),
                updatedAt: session.completedAtUtc,
              ),
            );

        final storedAward = await _awards.readSharedAward(
          accountId: session.accountId,
          source: kFocusDoneAwardSource,
          sourceId: session.sessionId,
        );
        if (storedAward.failureOrNull case final failure?) {
          throw _FocusCommitFailure(failure);
        }
        final xp = storedAward.valueOrNull?.amount ?? 0;
        return inserted == null
            ? FocusCompletionOutcome.alreadyRecorded(xp)
            : FocusCompletionOutcome.recorded(xp);
      });
      return AppResult.success(outcome);
    } on _FocusCommitFailure catch (error) {
      return AppResult.failure(error.failure);
    } catch (error) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: kDatabaseUnreadableMessageKey,
          occurredAt: DateTime.now().toUtc(),
          technicalCause: error.runtimeType.toString(),
        ),
      );
    }
  }

  Future<int> _readDayFocusXp({
    required String accountId,
    required String localDate,
    required String excludeSessionId,
  }) async {
    final row = await _database
        .customSelect(
          'SELECT COALESCE(SUM(a.amount), 0) AS total '
          'FROM xp_awards a '
          'INNER JOIN focus_sessions s '
          '  ON s.account_id = a.account_id AND s.session_id = a.source_id '
          'WHERE a.account_id = ? '
          '  AND a.source = ? '
          '  AND s.local_date = ? '
          '  AND s.session_id <> ?',
          variables: [
            Variable.withString(accountId),
            Variable.withString(kFocusDoneAwardSource),
            Variable.withString(localDate),
            Variable.withString(excludeSessionId),
          ],
        )
        .getSingle();
    return row.read<int>('total');
  }

  static String _encodeOutboxPayload(
    FocusSession session,
    String completedAtText,
  ) => jsonEncode(<String, Object?>{
    'session_id': session.sessionId,
    'local_date': session.localDate,
    'duration_minutes': session.durationMinutes,
    'task_id': session.taskId,
    'task_title': session.taskTitle,
    'completed_at': completedAtText,
    'local_offset_minutes': session.localOffsetMinutes,
  });
}

final class _FocusCommitFailure implements Exception {
  const _FocusCommitFailure(this.failure);
  final AppFailure failure;
}
