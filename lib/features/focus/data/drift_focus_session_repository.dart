import 'package:drift/drift.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_remote_models.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart'
    show kFocusDoneAwardSource;

/// Drift repository for completed Focus sessions (FR-012): exposes read
/// queries plus idempotent settlement of server-acknowledged sessions.
final class DriftFocusSessionRepository implements FocusSessionRepository {
  DriftFocusSessionRepository(
    this._database, {
    required SharedAwardLedgerPort awards,
  }) : _awards = awards;

  final FoundationDatabase _database;
  final SharedAwardLedgerPort _awards;

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'must be at least 1');
    }
    final query = _joinedHistoryQuery()
      ..where(_database.focusSessions.accountId.equals(accountId))
      ..orderBy([
        OrderingTerm.desc(_database.focusSessions.completedAt),
        OrderingTerm.desc(_database.focusSessions.sessionId),
      ])
      ..limit(limit);
    return query.watch().map(
      (rows) => List<FocusHistoryEntry>.unmodifiable(rows.map(_decodeEntry)),
    );
  }

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async {
    if (limit < 1) {
      throw ArgumentError.value(limit, 'limit', 'must be at least 1');
    }
    try {
      final cursorTime = focusUtcText(before.completedAtUtc);
      // Including `completedAt <= cursorTime` lets SQLite seek the
      // `(account_id, completed_at, session_id)` index before evaluating the
      // tie-breaker OR condition.
      final query = _joinedHistoryQuery()
        ..where(
          _database.focusSessions.accountId.equals(accountId) &
              _database.focusSessions.completedAt.isSmallerOrEqualValue(
                cursorTime,
              ) &
              (_database.focusSessions.completedAt.isSmallerThanValue(
                    cursorTime,
                  ) |
                  (_database.focusSessions.completedAt.equals(cursorTime) &
                      _database.focusSessions.sessionId.isSmallerThanValue(
                        before.sessionId,
                      ))),
        )
        ..orderBy([
          OrderingTerm.desc(_database.focusSessions.completedAt),
          OrderingTerm.desc(_database.focusSessions.sessionId),
        ])
        ..limit(limit);
      final rows = await query.get();
      return AppResult.success(
        List<FocusHistoryEntry>.unmodifiable(rows.map(_decodeEntry)),
      );
    } catch (error) {
      return AppResult.failure(_persistenceFailure(error));
    }
  }

  @override
  Stream<FocusTotals> watchTotals(String accountId) => _database
      .customSelect(
        'SELECT '
        '  COUNT(*) AS sessions, '
        '  COALESCE(SUM(duration_minutes), 0) AS minutes, '
        '  ( '
        '    SELECT COALESCE(SUM(a.amount), 0) '
        '    FROM xp_awards a '
        '    WHERE a.account_id = ? AND a.source = ? '
        '  ) AS xp '
        'FROM focus_sessions '
        'WHERE account_id = ?',
        variables: [
          Variable.withString(accountId),
          Variable.withString(kFocusDoneAwardSource),
          Variable.withString(accountId),
        ],
        readsFrom: {_database.focusSessions, _database.xpAwards},
      )
      .watchSingle()
      .map(
        (row) => FocusTotals(
          sessions: row.read<int>('sessions'),
          minutes: row.read<int>('minutes'),
          xp: row.read<int>('xp'),
        ),
      );

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) => _database
      .customSelect(
        'SELECT '
        '  COUNT(*) AS sessions, '
        '  COALESCE(SUM(duration_minutes), 0) AS minutes '
        'FROM focus_sessions '
        'WHERE account_id = ? AND local_date = ?',
        variables: [
          Variable.withString(accountId),
          Variable.withString(localDate),
        ],
        readsFrom: {_database.focusSessions},
      )
      .watchSingle()
      .map(
        (row) => FocusDay(
          sessions: row.read<int>('sessions'),
          minutes: row.read<int>('minutes'),
        ),
      );

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) => _database
      .customSelect(
        'SELECT task_id AS task_id, COUNT(*) AS sessions '
        'FROM focus_sessions '
        'WHERE account_id = ? AND task_id IS NOT NULL '
        'GROUP BY task_id',
        variables: [Variable.withString(accountId)],
        readsFrom: {_database.focusSessions},
      )
      .watch()
      .map(
        (rows) => Map<String, int>.unmodifiable({
          for (final row in rows)
            row.read<String>('task_id'): row.read<int>('sessions'),
        }),
      );

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      _database
          .customSelect(
            'SELECT task_id AS task_id, SUM(duration_minutes) AS minutes '
            'FROM focus_sessions '
            'WHERE account_id = ? AND task_id IS NOT NULL '
            'GROUP BY task_id',
            variables: [Variable.withString(accountId)],
            readsFrom: {_database.focusSessions},
          )
          .watch()
          .map(
            (rows) => Map<String, int>.unmodifiable({
              for (final row in rows)
                row.read<String>('task_id'): row.read<int>('minutes'),
            }),
          );

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      _database
          .customSelect(
            'SELECT task_id AS task_id, COUNT(*) AS sessions, '
            'COALESCE(SUM(duration_minutes), 0) AS minutes, '
            'MAX(completed_at) AS last_at '
            'FROM focus_sessions '
            'WHERE account_id = ? AND task_id IS NOT NULL '
            'GROUP BY task_id',
            variables: [Variable.withString(accountId)],
            readsFrom: {_database.focusSessions},
          )
          .watch()
          .map(
            (rows) => Map<String, FocusTaskStats>.unmodifiable({
              for (final row in rows)
                row.read<String>('task_id'): FocusTaskStats(
                  sessions: row.read<int>('sessions'),
                  minutes: row.read<int>('minutes'),
                  lastCompletedAtUtc: DateTime.parse(
                    row.read<String>('last_at'),
                  ).toUtc(),
                ),
            }),
          );

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async {
    try {
      final query = _joinedHistoryQuery()
        ..where(
          _database.focusSessions.accountId.equals(accountId) &
              _database.focusSessions.sessionId.equals(sessionId),
        );
      final row = await query.getSingleOrNull();
      return AppResult.success(row == null ? null : _decodeEntry(row));
    } catch (error) {
      return AppResult.failure(_persistenceFailure(error));
    }
  }

  /// Local outbound settlement (contracts/focus-sync.md) in ONE transaction
  /// before the outbox coordinator acknowledges: replace any provisional award
  /// with [receipt.canonicalAward] via [SharedAwardLedgerPort], then
  /// `INSERT OR IGNORE` the returned session (a no-op on the creating device).
  Future<AppResult<void>> finalizeReceipt({
    required String accountId,
    required FocusDispatchReceipt receipt,
  }) async {
    try {
      final session = receipt.session;
      final award = receipt.canonicalAward;
      if (session.accountId != accountId ||
          award.accountId != accountId ||
          award.source != kFocusDoneAwardSource ||
          award.sourceId != session.sessionId) {
        throw const FormatException('Foreign or mismatched Focus receipt');
      }
      await _database.transaction(() async {
        final awardResult = await _awards.applyRemoteSharedAward(award);
        if (awardResult.failureOrNull case final failure?) {
          throw _TransactionFailure(failure);
        }
        await _database
            .into(_database.focusSessions)
            .insert(
              FocusSessionsCompanion.insert(
                accountId: session.accountId,
                sessionId: session.sessionId,
                durationMinutes: session.durationMinutes,
                taskId: Value(session.taskId),
                taskTitle: Value(session.taskTitle),
                completedAt: focusUtcText(session.completedAtUtc),
                localDate: session.localDate,
                localOffsetMinutes: session.localOffsetMinutes,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      });
      return const AppResult.success(null);
    } on _TransactionFailure catch (error) {
      return AppResult.failure(error.failure);
    } catch (error) {
      return AppResult.failure(_persistenceFailure(error));
    }
  }

  JoinedSelectStatement<HasResultSet, dynamic> _joinedHistoryQuery() =>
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
      ]);

  FocusHistoryEntry _decodeEntry(TypedResult row) {
    final sessionRow = row.readTable(_database.focusSessions);
    return FocusHistoryEntry(
      session: _decodeSession(sessionRow),
      xp: row.readTableOrNull(_database.xpAwards)?.amount ?? 0,
    );
  }

  static AppFailure _persistenceFailure(Object error) => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: kDatabaseUnreadableMessageKey,
    occurredAt: DateTime.now().toUtc(),
    technicalCause: error.runtimeType.toString(),
  );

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

final class _TransactionFailure implements Exception {
  const _TransactionFailure(this.failure);
  final AppFailure failure;
}
