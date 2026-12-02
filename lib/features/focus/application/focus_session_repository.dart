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
      other is FocusHistoryEntry && other.session == session && other.xp == xp;

  @override
  int get hashCode => Object.hash(session, xp);
}

/// Read-only repository for completed Focus sessions (FR-012).
abstract interface class FocusSessionRepository {
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  );
}
