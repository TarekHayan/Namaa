import 'package:drift/drift.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/supabase_focus_reader.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

/// Downloads a complete owner-scoped Focus snapshot and applies it in one
/// local transaction: sessions via `INSERT OR IGNORE` (counting mismatched
/// local rows as integrity warnings without overwriting) and `focus_done`
/// awards via [SharedAwardLedgerPort.applyRemoteSharedAward].
final class FocusInboundSynchronizer implements FocusInboundSyncPort {
  const FocusInboundSynchronizer({
    required FocusRemoteReader reader,
    required FoundationDatabase database,
    required SharedAwardLedgerPort awards,
  }) : _reader = reader,
       _database = database,
       _awards = awards;

  final FocusRemoteReader _reader;
  final FoundationDatabase _database;
  final SharedAwardLedgerPort _awards;

  @override
  Future<AppResult<FocusInboundSummary>> receive({
    required String accountId,
    required bool Function() isCurrentScope,
  }) async {
    if (accountId.trim().isEmpty || !isCurrentScope()) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }
    late final FocusRemoteSnapshot remote;
    try {
      remote = await _reader.readAll(accountId);
    } catch (error) {
      return AppResult.failure(_failure(AppFailureCategory.cloud, error));
    }
    if (!isCurrentScope()) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }
    if (remote.sessions.any((row) => row.accountId != accountId) ||
        remote.awards.any(
          (row) =>
              row.accountId != accountId || row.source != kFocusDoneAwardSource,
        )) {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    }

    try {
      final summary = await _database.transaction(() async {
        if (!isCurrentScope()) {
          throw const _ScopeLostFailure();
        }
        var importedSessions = 0;
        var importedAwards = 0;
        var integrityWarnings = 0;

        for (final session in remote.sessions) {
          if (!isCurrentScope()) {
            throw const _ScopeLostFailure();
          }
          final inserted = await _database
              .into(_database.focusSessions)
              .insertReturningOrNull(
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
          if (inserted != null) {
            importedSessions++;
            continue;
          }
          // A local row with the same ID and different content cannot happen
          // through the RPC; keep the local row untouched and record a warning.
          final existing =
              await (_database.select(_database.focusSessions)..where(
                    (table) =>
                        table.accountId.equals(accountId) &
                        table.sessionId.equals(session.sessionId),
                  ))
                  .getSingleOrNull();
          if (existing != null && !_matches(existing, session)) {
            integrityWarnings++;
          }
        }

        for (final award in remote.awards) {
          if (!isCurrentScope()) {
            throw const _ScopeLostFailure();
          }
          final applied = await _awards.applyRemoteSharedAward(award);
          if (applied.failureOrNull case final failure?) {
            throw _TransactionFailure(failure);
          }
          importedAwards++;
        }

        if (!isCurrentScope()) {
          throw const _ScopeLostFailure();
        }
        return FocusInboundSummary(
          importedSessions: importedSessions,
          importedAwards: importedAwards,
          integrityWarnings: integrityWarnings,
        );
      });
      return AppResult.success(summary);
    } on _ScopeLostFailure {
      return AppResult.failure(_failure(AppFailureCategory.authorization));
    } on _TransactionFailure catch (error) {
      return AppResult.failure(error.failure);
    } catch (error) {
      return AppResult.failure(_failure(AppFailureCategory.persistence, error));
    }
  }

  static bool _matches(FocusSessionRow local, FocusSession remote) =>
      local.accountId == remote.accountId &&
      local.sessionId == remote.sessionId &&
      local.durationMinutes == remote.durationMinutes &&
      local.taskId == remote.taskId &&
      local.taskTitle == remote.taskTitle &&
      DateTime.parse(local.completedAt).toUtc() == remote.completedAtUtc &&
      local.localDate == remote.localDate &&
      local.localOffsetMinutes == remote.localOffsetMinutes;

  static AppFailure _failure(AppFailureCategory category, [Object? error]) =>
      AppFailure.recoverable(
        category: category,
        messageKey: 'focus.sync.failed',
        occurredAt: DateTime.now().toUtc(),
        technicalCause: error?.runtimeType.toString(),
      );
}

final class _ScopeLostFailure implements Exception {
  const _ScopeLostFailure();
}

final class _TransactionFailure implements Exception {
  const _TransactionFailure(this.failure);

  final AppFailure failure;
}
