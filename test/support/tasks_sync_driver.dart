/// A real [TaskSyncService] over controllable in-memory ports, so a widget or
/// cubit test can drive the sync snapshot stream (synchronizing, failed,
/// ready) the way the app does.
library;

import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_reconciliation.dart';
import 'package:namma_project/features/tasks/application/task_remote_reader.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import 'tasks_test_support.dart';
import 'tasks_widget_harness.dart';

final class TasksSyncDriver {
  TasksSyncDriver() {
    service = TaskSyncService(
      session: const FixedSession(kTasksTestAccountA),
      connectivity: _connectivity,
      outbound: _Outbound(this),
      remoteReader: _Reader(),
      reconciler: _Reconciler(),
      awardReader: _AwardReader(),
      awardLedger: FakeAwardLedger(),
    );
  }

  final TasksTestConnectivity _connectivity = TasksTestConnectivity(
    initialStatus: ConnectivityStatus.online,
  );
  late final TaskSyncService service;
  Completer<bool>? _gate;

  /// Starts a pass that stays «synchronizing» until [finish].
  void begin() {
    _gate = Completer<bool>();
    unawaited(service.synchronize());
  }

  /// Ends the pass started by [begin]; [fail] makes it a recoverable failure.
  Future<void> finish({bool fail = false}) async {
    final gate = _gate;
    _gate = null;
    gate?.complete(!fail);
    await service.synchronize();
  }

  /// One whole pass that fails.
  Future<void> fail() async {
    _gate = Completer<bool>()..complete(false);
    await service.synchronize();
    _gate = null;
  }

  Future<void> dispose() async {
    await service.dispose();
    await _connectivity.dispose();
  }
}

final class _Outbound implements PendingSynchronizationEngine {
  _Outbound(this._driver);

  final TasksSyncDriver _driver;

  @override
  Future<AppResult<SyncSummary>> synchronize() async {
    final gate = _driver._gate;
    final ok = gate == null ? true : await gate.future;
    if (ok) {
      return AppResult<SyncSummary>.success(
        const SyncSummary(
          acknowledged: 0,
          conflictsRecorded: 0,
          equalTimestampConflicts: 0,
          recoverableFailures: 0,
        ),
      );
    }
    return AppResult<SyncSummary>.failure(
      AppFailure.recoverable(
        category: AppFailureCategory.cloud,
        messageKey: 'foundation.sync.recoverable',
        occurredAt: DateTime.utc(2026, 10, 8),
      ),
    );
  }
}

final class _Reader implements TaskRemoteReaderPort {
  @override
  Future<AppResult<List<Task>>> readAllTasks(String accountId) async =>
      AppResult<List<Task>>.success(const <Task>[]);
}

final class _AwardReader implements TaskAwardRemoteReaderPort {
  @override
  Future<AppResult<List<TaskCompletionAward>>> readAllTaskAwards(
    String accountId,
  ) async => AppResult<List<TaskCompletionAward>>.success(
    const <TaskCompletionAward>[],
  );
}

final class _Reconciler implements TaskReconciliationPort {
  @override
  Future<AppResult<TaskReconciliationSummary>> reconcile({
    required String accountId,
    required List<Task> remoteTasks,
  }) async => AppResult<TaskReconciliationSummary>.success(
    const TaskReconciliationSummary(
      imported: 0,
      conflictsRecorded: 0,
      equalTimestampConflicts: 0,
    ),
  );
}
