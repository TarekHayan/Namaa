library;

import 'package:namma_project/features/focus/application/focus_session_repository.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads completed Focus sessions for the read-only overview without storing a
/// copy of Focus state.
final class FocusOverviewAdapter implements OverviewFocusPort {
  const FocusOverviewAdapter(this._sessions);

  static const int _historyWatchLimit = 1000;

  final FocusSessionRepository _sessions;

  @override
  Stream<List<OverviewFocusSession>> watchSessions(String ownerId) =>
      _sessions.watchHistory(ownerId, limit: _historyWatchLimit).map((entries) {
        return List.unmodifiable([
          for (final entry in entries)
            if (entry.session.accountId == ownerId)
              OverviewFocusSession(
                sessionId: entry.session.sessionId,
                durationMinutes: entry.session.durationMinutes,
                localDate: _parseLocalDate(entry.session.localDate),
                taskId: entry.session.taskId,
                taskTitle: entry.session.taskTitle,
              ),
        ]);
      });

  static DateTime _parseLocalDate(String value) {
    final parts = value.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }
}
