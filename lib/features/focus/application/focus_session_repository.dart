import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

/// A completed focus session paired with its stored `focus_done` award
/// amount (0 when no award row exists yet).
final class FocusHistoryEntry {
  const FocusHistoryEntry({required this.session, required this.xp});

  final FocusSession session;
  final int xp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusHistoryEntry && other.session == session && other.xp == xp;

  @override
  int get hashCode => Object.hash(session, xp);
}

/// Keyset position of the last entry on a history page, ordered newest first
/// by `(completedAtUtc, sessionId)`.
final class FocusHistoryCursor {
  const FocusHistoryCursor({
    required this.completedAtUtc,
    required this.sessionId,
  });

  factory FocusHistoryCursor.fromEntry(FocusHistoryEntry entry) =>
      FocusHistoryCursor(
        completedAtUtc: entry.session.completedAtUtc,
        sessionId: entry.session.sessionId,
      );

  final DateTime completedAtUtc;
  final String sessionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusHistoryCursor &&
          other.completedAtUtc == completedAtUtc &&
          other.sessionId == sessionId;

  @override
  int get hashCode => Object.hash(completedAtUtc, sessionId);
}

/// Aggregate Focus totals for one owner across all completed sessions
/// (FR-018).
final class FocusTotals {
  const FocusTotals({
    required this.sessions,
    required this.minutes,
    required this.xp,
  });

  static const FocusTotals zero = FocusTotals(sessions: 0, minutes: 0, xp: 0);

  final int sessions;
  final int minutes;
  final int xp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusTotals &&
          other.sessions == sessions &&
          other.minutes == minutes &&
          other.xp == xp;

  @override
  int get hashCode => Object.hash(sessions, minutes, xp);
}

/// Aggregate Focus session count and total minutes for one owner on a single
/// local date (`YYYY-MM-DD`).
final class FocusDay {
  const FocusDay({required this.sessions, required this.minutes});

  static const FocusDay zero = FocusDay(sessions: 0, minutes: 0);

  final int sessions;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusDay &&
          other.sessions == sessions &&
          other.minutes == minutes;

  @override
  int get hashCode => Object.hash(sessions, minutes);
}

/// Read-only repository for completed Focus sessions (FR-012).
abstract interface class FocusSessionRepository {
  /// Watches the newest [limit] completed sessions for [accountId], ordered
  /// by `completed_at DESC, session_id DESC`.
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  });

  /// Reads the next keyset page strictly after [before] in
  /// `(completed_at DESC, session_id DESC)` order.
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  });

  /// Watches the owner's aggregate session count, total minutes, and total
  /// `focus_done` XP.
  Stream<FocusTotals> watchTotals(String accountId);

  /// Watches the owner's completed session count and total minutes for
  /// [localDate] (`YYYY-MM-DD`).
  Stream<FocusDay> watchDay(String accountId, String localDate);

  /// Watches how many completed focus sessions are linked to each task of
  /// [accountId], by task ID. Tasks with none are absent.
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId);

  /// Watches the minutes focused on each task of [accountId], by task ID: the
  /// sum of its completed focus sessions. Breaks never count. Tasks with none
  /// are absent. Read only; no schema of its own (010, 2026-12-13).
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId);

  /// Watches, by task ID, how many completed focus sessions are linked to
  /// each task of [accountId], their total minutes and when the last one
  /// ended. Tasks with none are absent. Read only; no schema of its own
  /// (010, 2026-12-13).
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId);

  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  );
}

/// What a task has had in focus: its completed sessions, their minutes and
/// when the last one ended (UTC).
final class FocusTaskStats {
  const FocusTaskStats({
    required this.sessions,
    required this.minutes,
    required this.lastCompletedAtUtc,
  });

  final int sessions;
  final int minutes;
  final DateTime lastCompletedAtUtc;
}
