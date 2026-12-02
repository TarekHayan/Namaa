import 'package:drift/drift.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart'
    show kFocusDoneAwardSource;

/// Read-only Drift repository for completed Focus sessions (FR-012).
final class DriftFocusSessionRepository implements FocusSessionRepository {
  DriftFocusSessionRepository(this._database);

  final FoundationDatabase _database;

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async {
    try {
      final query =
          _database.select(_database.focusSessions).join([
            leftOuterJoin(
              _database.xpAwards,
              _database.xpAwards.accountId.equalsExp(
                    _database.focusSessions.accountId,
                  ) &
                  _database.xpAwards.sourceId.equalsExp(
                    _database.focusSessions.sessionId,
                  ) &
                  _database.xpAwards.source.equals(kFocusDoneAwardSource),
            ),
          ])..where(
            _database.focusSessions.accountId.equals(accountId) &
                _database.focusSessions.sessionId.equals(sessionId),
          );
      final row = await query.getSingleOrNull();
      if (row == null) return const AppResult.success(null);

      final sessionRow = row.readTable(_database.focusSessions);
      final awardRow = row.readTableOrNull(_database.xpAwards);
      return AppResult.success(
        FocusHistoryEntry(
          session: _decodeSession(sessionRow),
          xp: awardRow?.amount ?? 0,
        ),
      );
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

  static FocusSession _decodeSession(FocusSessionRow row) => FocusSession(
    accountId: row.accountId,
    sessionId: row.sessionId,
    durationMinutes: row.durationMinutes,
    taskId: row.taskId,
    taskTitle: row.taskTitle,
    completedAtUtc: DateTime.parse(row.completedAt).toUtc(),
    localDate: row.localDate,
    localOffsetMinutes: row.localOffsetMinutes,
  );
}
