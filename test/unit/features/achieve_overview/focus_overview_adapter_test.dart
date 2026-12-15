import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/achieve_overview/data/focus_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';

final class _FakeSessionRepository implements FocusSessionRepository {
  final StreamController<List<FocusHistoryEntry>> _history =
      StreamController<List<FocusHistoryEntry>>.broadcast(sync: true);
  final List<({String accountId, int limit})> watched = [];

  void emitHistory(List<FocusHistoryEntry> entries) => _history.add(entries);
  void emitError(Object error) => _history.addError(error);

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) {
    watched.add((accountId: accountId, limit: limit));
    return _history.stream;
  }

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async => const AppResult.success([]);

  @override
  Stream<FocusTotals> watchTotals(String accountId) => const Stream.empty();

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      const Stream.empty();

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      const Stream.empty();

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      const Stream.empty();

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      const Stream.empty();

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() => _history.close();
}

void main() {
  test(
    'adapter imports only Focus application/domain and exposes only watchSessions',
    () {
      final source = File(
        'lib/features/achieve_overview/data/focus_overview_adapter.dart',
      ).readAsStringSync();
      expect(source, isNot(contains('features/focus/data/')));
      expect(source, isNot(contains('features/focus/presentation/')));
      expect(source, contains('features/focus/application/'));
      expect(source, contains('watchHistory'));

      final portSource = File(
        'lib/features/achieve_overview/application/overview_ports.dart',
      ).readAsStringSync();
      final match = RegExp(
        r'abstract interface class OverviewFocusPort\s*\{([\s\S]*?)\}',
      ).firstMatch(portSource);
      expect(match, isNotNull);
      expect(match!.group(1), contains('watchSessions'));
    },
  );

  test(
    'maps FocusHistoryEntry list to OverviewFocusSession and forwards errors',
    () async {
      final repo = _FakeSessionRepository();
      addTearDown(repo.close);

      final adapter = FocusOverviewAdapter(repo);
      final emissions = <List<OverviewFocusSession>>[];
      final errors = <Object>[];
      final sub = adapter
          .watchSessions('owner-a')
          .listen(emissions.add, onError: errors.add);
      addTearDown(sub.cancel);

      expect(repo.watched.single.accountId, 'owner-a');
      expect(repo.watched.single.limit, greaterThanOrEqualTo(500));

      repo.emitHistory([
        FocusHistoryEntry(
          session: FocusSession(
            accountId: 'owner-a',
            sessionId: 's1',
            durationMinutes: 25,
            taskId: 't1',
            taskTitle: 'Design',
            completedAtUtc: DateTime.utc(2026, 12, 15, 10),
            localDate: '2026-12-15',
            localOffsetMinutes: 0,
          ),
          xp: 15,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(emissions.single.single.sessionId, 's1');
      expect(emissions.single.single.durationMinutes, 25);
      expect(emissions.single.single.localDate, DateTime(2026, 12, 15));
      expect(emissions.single.single.taskId, 't1');

      repo.emitError(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'db.failed',
          occurredAt: DateTime.utc(2026, 12, 15),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(errors, hasLength(1));
    },
  );
}
