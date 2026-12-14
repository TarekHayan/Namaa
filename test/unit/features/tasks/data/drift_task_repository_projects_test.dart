import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/data/task_reconciler.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/tasks_test_support.dart';

/// 011 T008/T009: project tasks are stored with their place and kept out of
/// the standalone lists, while read-by-id and sync still see every task.
void main() {
  final key = List<int>.generate(32, (index) => 0x90 + index);
  const codec = TaskPayloadCodec();
  late TemporaryDatabasePath temp;
  late FoundationDatabase database;
  late DriftTaskRepository repository;

  setUp(() async {
    temp = TemporaryDatabasePath();
    database = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: key,
    );
    repository = DriftTaskRepository(database: database, codec: codec);
  });

  tearDown(() async {
    await database.close();
    temp.dispose();
  });

  final created = DateTime.utc(2026, 12, 14, 9);

  Task standalone(String id) => Task.create(
    id: id,
    accountId: kTasksTestAccountA,
    title: 'Standalone $id',
    scheduledDate: DateTime(2026, 12, 14),
    createdAt: created,
  );

  Task placed(
    String id, {
    DateTime? date,
    String project = 'p1',
    String? branch,
    double sortKey = 1,
    String account = kTasksTestAccountA,
  }) => Task.create(
    id: id,
    accountId: account,
    title: 'Placed $id',
    scheduledDate: date,
    placement: TaskPlacement(
      projectId: project,
      branchId: branch,
      sortKey: sortKey,
    ),
    createdAt: created,
  );

  Future<void> commit(Task task, String op) async {
    final result = await repository.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: op,
        kind: ChangeKind.create,
        queuedAt: task.updatedAt,
      ),
    );
    expect(result.failureOrNull, isNull);
  }

  test('stores the placement and reads it back, dated or undated', () async {
    final undated = placed('u1', branch: 'b1', sortKey: 2.5);
    final dated = placed('d1', date: DateTime(2026, 12, 20));
    await commit(undated, 'op-1');
    await commit(dated, 'op-2');

    for (final task in [undated, dated]) {
      final read = await repository.readTask(
        accountId: kTasksTestAccountA,
        taskId: task.id,
      );
      expect(read.valueOrNull, task);
    }
    expect(
      await database.rawScalar(
        "SELECT project_id FROM task_records WHERE task_id = 'u1'",
      ),
      'p1',
    );
    expect(
      await database.rawScalar(
        "SELECT scheduled_date FROM task_records WHERE task_id = 'u1'",
      ),
      isNull,
    );
  });

  test(
    'watchTasks returns standalone only, watchProjectTasks the rest',
    () async {
      await commit(standalone('s1'), 'op-s1');
      await commit(placed('p-b', sortKey: 2), 'op-pb');
      await commit(placed('p-a'), 'op-pa');
      await commit(placed('other', account: kTasksTestAccountB), 'op-o');
      await commit(
        placed('gone').markDeleted(DateTime.utc(2026, 12, 14, 10)),
        'op-g',
      );

      final plain = await repository.watchTasks(kTasksTestAccountA).first;
      expect(plain.map((t) => t.id), ['s1']);
      final project = await repository
          .watchProjectTasks(kTasksTestAccountA)
          .first;
      expect(project.map((t) => t.id), ['p-a', 'p-b']);
    },
  );

  test(
    'inbound placed tasks are stored and reconciled with every task',
    () async {
      final remotePlaced = placed('r1', sortKey: 3);
      final reconciler = TaskReconciler(
        repository: repository,
        localStore: DriftLocalStore(database),
        codec: codec,
        detectedAt: () => DateTime.utc(2026, 12, 14, 11),
      );
      final first = await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: [remotePlaced, standalone('r2')],
      );
      expect(first.failureOrNull, isNull);
      expect(
        (await repository.readTask(
          accountId: kTasksTestAccountA,
          taskId: 'r1',
        )).valueOrNull,
        remotePlaced,
      );
      // A newer remote version of the placed task is applied, not skipped.
      final newer = remotePlaced.copyWith(
        title: 'Newer',
        placement: remotePlaced.placement!.moved(sortKey: 9),
        updatedAt: DateTime.utc(2026, 12, 14, 12),
      );
      await reconciler.reconcile(
        accountId: kTasksTestAccountA,
        remoteTasks: [newer],
      );
      final read = (await repository.readTask(
        accountId: kTasksTestAccountA,
        taskId: 'r1',
      )).valueOrNull!;
      expect(read.title, 'Newer');
      expect(read.placement!.sortKey, 9);
      expect(
        (await repository.watchTasks(kTasksTestAccountA).first).map(
          (t) => t.id,
        ),
        ['r2'],
      );
    },
  );

  test('completing an undated project task awards its XP once', () async {
    final task = placed('u9');
    await commit(task, 'op-u9');
    final service = TaskCompletionService(
      repository: repository,
      unitOfWork: DriftTaskCompletionUnitOfWork(
        database: database,
        tasks: repository,
        awardLedger: DriftAwardLedger(database),
      ),
      session: _Session(),
      nowUtc: () => DateTime.utc(2026, 12, 14, 12),
      currentLocalDate: () => DateTime(2026, 12, 14),
    );

    final done = await service.completeTask('u9');
    expect(done.failureOrNull, isNull);
    expect(done.valueOrNull!.isCompleted, isTrue);
    expect(done.valueOrNull!.placement, task.placement);
    expect(await database.rawScalar('SELECT count(*) FROM xp_awards'), 1);

    final reopened = await service.reopenTask('u9');
    expect(reopened.valueOrNull!.isCompleted, isFalse);
    final again = await service.completeTask('u9');
    expect(again.failureOrNull, isNull);
    expect(await database.rawScalar('SELECT count(*) FROM xp_awards'), 1);
  });
}

final class _Session implements CloudSessionPort {
  @override
  Future<AppResult<void>> initialize() async => AppResult<void>.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult<CloudSyncContext>.success(
        const CloudSyncContext(accountId: kTasksTestAccountA),
      );

  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();
}
