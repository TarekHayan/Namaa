import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/core/domain/values/version_source.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/data/task_reconciler.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../../support/tasks_test_support.dart';

void main() {
  final baseTime = DateTime.utc(2026, 10, 8, 9);
  const codec = TaskPayloadCodec();
  late _MemoryTaskRepository repository;
  late _ConflictStore localStore;
  late TaskReconciler reconciler;

  setUp(() {
    repository = _MemoryTaskRepository();
    localStore = _ConflictStore();
    reconciler = TaskReconciler(
      repository: repository,
      localStore: localStore,
      codec: codec,
      detectedAt: () => baseTime.add(const Duration(hours: 1)),
    );
  });

  test('initial inbound pull imports a missing account Task', () async {
    final remote = _task(title: 'Remote first copy', updatedAt: baseTime);

    final result = await reconciler.reconcile(
      accountId: kTasksTestAccountA,
      remoteTasks: <Task>[remote],
    );

    expect(result.valueOrNull?.imported, 1);
    expect(repository.current?.title, 'Remote first copy');
    expect(localStore.conflicts, isEmpty);
  });

  test(
    'remote update without a pending local edit is not a conflict',
    () async {
      repository.current = _task(title: 'Old', updatedAt: baseTime);
      final remote = _task(
        title: 'From another device',
        updatedAt: baseTime.add(const Duration(minutes: 1)),
      );

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: [remote],
      );

      expect(result.valueOrNull?.conflictsRecorded, 0);
      expect(repository.current?.title, 'From another device');
      expect(localStore.conflicts, isEmpty);
    },
  );

  test(
    'pending local change is never silently discarded by inbound state',
    () async {
      final local = _task(title: 'Pending local', updatedAt: baseTime);
      final remote = _task(
        title: 'Newer remote',
        updatedAt: baseTime.add(const Duration(minutes: 2)),
      );
      repository
        ..current = local
        ..pending = true;

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[remote],
      );

      expect(result.valueOrNull?.conflictsRecorded, 1);
      expect(repository.current?.title, 'Newer remote');
      expect(
        localStore.conflicts.single.activeVersion.source,
        VersionSource.remote,
      );
      expect(
        localStore.conflicts.single.retainedVersion.source,
        VersionSource.local,
      );
      expect(
        localStore.conflicts.single.retainedVersion.payload,
        contains('Pending local'),
      );
    },
  );

  test(
    'a queued edit made on top of the remote version is not a conflict',
    () async {
      // Edit made while a sync pass was between its upload and its download:
      // the snapshot still holds the version this edit started from.
      final remote = _task(title: 'Synced', updatedAt: baseTime);
      final edited = baseTime.add(const Duration(minutes: 2));
      repository
        ..current = _task(title: 'Edited during sync', updatedAt: edited)
        ..pending = true;
      localStore.pendingChanges = [
        _queued('op-edit', version: edited, base: baseTime),
      ];

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[remote],
      );

      expect(result.valueOrNull?.conflictsRecorded, 0);
      expect(localStore.conflicts, isEmpty);
      expect(repository.current?.title, 'Edited during sync');
    },
  );

  test(
    'a remote echo of a queued upload whose ack was lost is not a conflict',
    () async {
      final firstUpload = baseTime.add(const Duration(minutes: 1));
      final secondEdit = baseTime.add(const Duration(minutes: 2));
      repository
        ..current = _task(title: 'Second', updatedAt: secondEdit)
        ..pending = true;
      localStore.pendingChanges = [
        _queued('op-1', version: firstUpload, base: baseTime),
        _queued('op-2', version: secondEdit, base: firstUpload),
      ];

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[_task(title: 'First', updatedAt: firstUpload)],
      );

      expect(result.valueOrNull?.conflictsRecorded, 0);
      expect(repository.current?.title, 'Second');
    },
  );

  test(
    'a remote version the queued edit never saw is still a conflict',
    () async {
      final edited = baseTime.add(const Duration(minutes: 2));
      repository
        ..current = _task(title: 'Local edit', updatedAt: edited)
        ..pending = true;
      localStore.pendingChanges = [
        _queued('op-edit', version: edited, base: baseTime),
      ];
      final otherDevice = _task(
        title: 'Other device',
        updatedAt: baseTime.add(const Duration(minutes: 1)),
      );

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[otherDevice],
      );

      expect(result.valueOrNull?.conflictsRecorded, 1);
      expect(repository.current?.title, 'Local edit');
      expect(
        localStore.conflicts.single.retainedVersion.payload,
        contains('Other device'),
      );
    },
  );

  test(
    'newest UTC Task becomes active and older remote remains visible',
    () async {
      final local = _task(
        title: 'Newer local',
        updatedAt: baseTime.add(const Duration(minutes: 5)),
      );
      final remote = _task(title: 'Older remote', updatedAt: baseTime);
      repository
        ..current = local
        ..pending = true;

      final result = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[remote],
      );

      expect(result.valueOrNull?.conflictsRecorded, 1);
      expect(repository.current?.title, 'Newer local');
      expect(
        localStore.conflicts.single.activeVersion.source,
        VersionSource.local,
      );
      expect(
        localStore.conflicts.single.retainedVersion.source,
        VersionSource.remote,
      );
      expect(
        localStore.conflicts.single.retainedVersion.payload,
        contains('Older remote'),
      );
    },
  );

  test(
    'newest UTC remote becomes active and older local remains visible',
    () async {
      final local = _task(title: 'Older local', updatedAt: baseTime);
      final remote = _task(
        title: 'Newer remote',
        updatedAt: baseTime.add(const Duration(minutes: 5)),
      );
      repository
        ..current = local
        ..pending = true;

      await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[remote],
      );

      expect(repository.current?.title, 'Newer remote');
      expect(
        localStore.conflicts.single.activeVersion.source,
        VersionSource.remote,
      );
      expect(
        localStore.conflicts.single.retainedVersion.source,
        VersionSource.local,
      );
    },
  );

  test('equal timestamps with a queued edit retain both versions', () async {
    final local = _task(title: 'Local equal', updatedAt: baseTime);
    final remote = _task(title: 'Remote equal', updatedAt: baseTime);
    repository
      ..current = local
      ..pending = true;
    localStore.pendingChanges = [_queued('equal-edit', version: baseTime)];

    final result = await reconciler.reconcile(
      accountId: kTasksTestAccountA,
      remoteTasks: <Task>[remote],
    );

    expect(result.valueOrNull?.equalTimestampConflicts, 1);
    expect(repository.current?.title, 'Local equal');
    expect(localStore.conflicts, hasLength(1));
    expect(
      localStore.conflicts.single.activeVersion.payload,
      contains('Local equal'),
    );
    expect(
      localStore.conflicts.single.retainedVersion.payload,
      contains('Remote equal'),
    );
  });

  test(
    'newer delete competes with edit and retains the edited loser',
    () async {
      final localEdit = _task(title: 'Unsynced edit', updatedAt: baseTime);
      final remoteDelete = _task(
        title: 'Prior remote value',
        updatedAt: baseTime.add(const Duration(minutes: 2)),
      ).markDeleted(baseTime.add(const Duration(minutes: 2)));
      repository
        ..current = localEdit
        ..pending = true;

      await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: <Task>[remoteDelete],
      );

      expect(repository.current?.isDeleted, isTrue);
      expect(
        localStore.conflicts.single.activeVersion.source,
        VersionSource.remote,
      );
      expect(
        localStore.conflicts.single.retainedVersion.payload,
        contains('Unsynced edit'),
      );
    },
  );

  test('different-account inbound Task fails without local mutation', () async {
    final foreign = _task(
      accountId: kTasksTestAccountB,
      title: 'Foreign Task',
      updatedAt: baseTime,
    );

    final result = await reconciler.reconcile(
      accountId: kTasksTestAccountA,
      remoteTasks: <Task>[foreign],
    );

    expect(result.failureOrNull, isNotNull);
    expect(repository.current, isNull);
    expect(localStore.conflicts, isEmpty);
  });
}

Task _task({
  String accountId = kTasksTestAccountA,
  String title = 'Task',
  required DateTime updatedAt,
}) => Task.create(
  id: kTasksTestTaskId,
  accountId: accountId,
  title: title,
  scheduledDate: DateTime(2026, 10, 8),
  createdAt: updatedAt,
);

final class _MemoryTaskRepository implements TaskRepository {
  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      Stream<List<TaskConflictRecord>>.value(const []);
  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();
  Task? current;
  bool pending = false;

  @override
  Future<AppResult<void>> applyInboundTask(Task task) async {
    current = task;
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async {
    current = request.task;
    pending = true;
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) async => AppResult<bool>.success(pending);

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) async => AppResult<Task?>.success(
    current?.accountId == accountId && current?.id == taskId ? current : null,
  );

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream<List<Task>>.value(const <Task>[]);

  @override
  Stream<List<Task>> watchTasks(String accountId) => Stream<List<Task>>.value(
    current?.accountId == accountId ? <Task>[current!] : const <Task>[],
  );
}

PendingChangeRecord _queued(
  String operationId, {
  required DateTime version,
  DateTime? base,
}) => PendingChangeRecord(
  operationId: operationId,
  accountId: kTasksTestAccountA,
  entityType: 'task',
  entityId: kTasksTestTaskId,
  kind: ChangeKind.update,
  state: PendingChangeState.pending,
  attemptCount: 0,
  serializedChange: '{}',
  createdAt: version,
  versionTimestamp: version,
  baseUpdatedAt: base,
);

final class _ConflictStore implements LocalStorePort {
  final List<ConflictRecordInput> conflicts = <ConflictRecordInput>[];
  List<PendingChangeRecord> pendingChanges = const <PendingChangeRecord>[];

  @override
  Future<AppResult<void>> recordConflict(ConflictRecordInput conflict) async {
    conflicts.add(conflict);
    return AppResult<void>.success(null);
  }

  @override
  Future<AppResult<void>> recordConflictAndFinalize({
    required ConflictRecordInput conflict,
    required String operationId,
  }) => recordConflict(conflict);

  @override
  Future<AppResult<void>> acknowledgeChange(
    String operationId,
    String acknowledgementId,
    DateTime acknowledgedVersion,
  ) async => AppResult<void>.success(null);

  @override
  Future<AppResult<void>> commitLocalChange(
    LocalRecordChange change,
    PendingChangeRequest pending,
  ) async => AppResult<void>.success(null);

  @override
  Future<AppResult<void>> markChangeConflicted(String operationId) async =>
      AppResult<void>.success(null);

  @override
  Future<AppResult<void>> recordRecoverableFailure(
    String operationId,
    String summary,
  ) async => AppResult<void>.success(null);

  @override
  Future<AppResult<List<PendingChangeRecord>>> readPendingChanges(
    String accountId,
  ) async => AppResult<List<PendingChangeRecord>>.success(pendingChanges);

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult<String?>.success(null);

  @override
  Future<AppResult<MigrationOutcome>> runMigration(
    int targetSchemaVersion,
  ) async => AppResult<MigrationOutcome>.success(
    MigrationOutcome(completedVersion: targetSchemaVersion, recovered: false),
  );

  @override
  Future<AppResult<void>> savePreference(String key, String value) async =>
      AppResult<void>.success(null);
}
