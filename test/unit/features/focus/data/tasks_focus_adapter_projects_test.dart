import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/mind_maps_test_support.dart';
import '../../../../support/placement_names_fake.dart';

/// 011 T040: the Focus task list with project tasks.
void main() {
  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late MindMapsTestSession session;
  late DriftTaskRepository repository;
  late FakePlacementNames names;
  late TasksFocusAdapter adapter;

  const owner = kMindMapsTestAccountA;
  final created = DateTime.utc(2026, 12, 1, 8);

  Future<Task> save(
    String id, {
    DateTime? date,
    TaskPlacement? placement,
    bool done = false,
  }) async {
    var task = Task.create(
      id: id,
      accountId: owner,
      title: 'task $id',
      scheduledDate: date,
      createdAt: created,
      placement: placement,
    );
    if (done) task = task.complete(created.add(const Duration(hours: 1)));
    final res = await repository.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: 'op-$id',
        kind: ChangeKind.create,
        queuedAt: task.updatedAt,
      ),
    );
    expect(res.failureOrNull, isNull);
    return task;
  }

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 41),
    );
    session = MindMapsTestSession();
    repository = DriftTaskRepository(
      database: db,
      codec: const TaskPayloadCodec(),
    );
    names = FakePlacementNames(
      projects: {'p1': 'Alpha'},
      branches: {'b1': 'Design'},
    );
    adapter = TasksFocusAdapter(
      repository: repository,
      session: session,
      projectNames: names,
    );
  });

  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  test('lists standalone first, then open project tasks with names, '
      'dated or not, and never a done one', () async {
    await save('p-undated', placement: placementIn('p1', branchId: 'b1'));
    await save(
      'p-dated',
      date: DateTime(2026, 12, 20),
      placement: placementIn('p1', key: 2),
    );
    await save('p-done', placement: placementIn('p1', key: 3), done: true);
    await save('solo', date: DateTime(2026, 12, 14));

    final options = await adapter.watchOpenTasks(owner).first;

    expect(options.map((o) => o.id), ['solo', 'p-undated', 'p-dated']);
    expect(options.first.projectName, isNull);
    final undated = options[1];
    expect(undated.projectName, 'Alpha');
    expect(undated.branchName, 'Design');
    expect(undated.scheduledDate, isNull);
    expect(options[2].branchName, isNull);
  });

  test('a task of a project that is gone is not offered', () async {
    await save('orphan', placement: placementIn('gone'));
    final options = await adapter.watchOpenTasks(owner).first;
    expect(options, isEmpty);
  });

  test('a deleted project task leaves the list', () async {
    final task = await save('p-1', placement: placementIn('p1'));
    final stream = adapter.watchOpenTasks(owner).asBroadcastStream();
    expect((await stream.first).map((o) => o.id), ['p-1']);
    final next = stream.firstWhere((options) => options.isEmpty);
    final deleted = task.markDeleted(created.add(const Duration(hours: 2)));
    await repository.commitTask(
      TaskWriteRequest(
        task: deleted,
        operationId: 'op-del',
        kind: ChangeKind.delete,
        queuedAt: deleted.updatedAt,
      ),
    );
    expect(await next, isEmpty);
  });

  test('readTask carries the names of a project task', () async {
    await save('p-1', placement: placementIn('p1', branchId: 'b1'));
    final read = await adapter.readTask(owner, 'p-1');
    expect(read.valueOrNull?.projectName, 'Alpha');
    expect(read.valueOrNull?.branchName, 'Design');
  });
}
