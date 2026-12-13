/// Shared test doubles for Focus tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';

/// Read-only [FocusTasksPort] double returning no open tasks and no task details.
final class EmptyFocusTasksPort implements FocusTasksPort {
  const EmptyFocusTasksPort();

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      Stream<List<FocusTaskOption>>.value(const []);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async => const AppResult.success(null);
}

/// Read-only [FocusSessionRepository] double returning empty history and zero
/// totals.
final class EmptyFocusSessionRepository implements FocusSessionRepository {
  const EmptyFocusSessionRepository({this.taskCounts});

  /// Live per-task session counts; none when null.
  final Stream<Map<String, int>>? taskCounts;

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) => Stream<List<FocusHistoryEntry>>.value(const []);

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async => const AppResult.success([]);

  @override
  Stream<FocusTotals> watchTotals(String accountId) =>
      Stream<FocusTotals>.value(FocusTotals.zero);

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      Stream<Map<String, FocusTaskStats>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      taskCounts ?? Stream<Map<String, int>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);
}

/// Finds the Focus countdown showing [text] (for example `25:00`). The digits
/// are drawn in fixed-width cells, so no single `Text` holds the whole string.
Finder findCountdown(String text) => find.byWidgetPredicate(
  (widget) => widget is FocusCountdownText && widget.text == text,
  description: 'FocusCountdownText showing $text',
);
