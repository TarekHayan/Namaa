/// Shared test doubles for Focus tests.
library;

import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';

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
  const EmptyFocusSessionRepository();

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
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);
}
