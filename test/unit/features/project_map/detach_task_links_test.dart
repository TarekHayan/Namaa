import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/detach_task_links.dart';
import 'package:namma_project/features/project_map/application/linked_pair_reconciler.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/legacy_task_step.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../support/project_map_support.dart';
import '../../../support/tasks_test_support.dart';
import 'pair_fixture.dart';

const _mapId = '0000000a-0000-4000-8000-000000000001';
const _central = '0000000a-0000-4000-8000-0000000000c0';
final _t0 = DateTime.utc(2026, 11, 1, 8);

String _id(int n) => '0000000a-0000-4000-8000-${n.toString().padLeft(12, '0')}';

/// The old data: a free map whose ideas are linked to tasks and steps, and the
/// tasks, all with fixed ids and times so two databases hold the same records.
final class _Old {
  _Old(this.env);
  final PairTestEnv env;

  final openTask = _id(1);
  final doneTask = _id(2);
  final deletedTask = _id(3);
  final stepTask = _id(4);
  final plainTask = _id(5);
  final projectTask = _id(6);
  final stepDone = _id(11);
  final stepOpen = _id(12);
  final stepOfProject = _id(13);

  final nOpen = _id(21);
  final nDone = _id(22);
  final nDeleted = _id(23);
  final nMissing = _id(24);
  final nStepDone = _id(25);
  final nStepOpen = _id(26);
  final nStepGone = _id(27);
  final nProgress = _id(28);
  final nFree = _id(29);

  Task _task(
    String id, {
    List<LegacyTaskStep> steps = const [],
    DateTime? done,
    DateTime? deleted,
    DateTime? changed,
  }) => Task.create(
    id: id,
    accountId: kTasksTestAccountA,
    title: 'Task $id',
    scheduledDate: DateTime(2026, 11),
    createdAt: _t0,
    legacySteps: steps,
    completedAt: done,
    completionChangedAt: changed ?? done,
    updatedAt: deleted ?? done ?? _t0,
    deletedAt: deleted,
  );

  Future<void> write(Task task, {ChangeKind kind = ChangeKind.create}) async {
    final saved = await env.innerTasks.commitTask(
      TaskWriteRequest(
        task: task,
        operationId: 'seed-${task.id}',
        kind: kind,
        queuedAt: task.updatedAt,
      ),
    );
    expect(saved.failureOrNull, isNull);
  }

  MindMapNode node(
    String id,
    String title, {
    String? taskId,
    String? stepId,
    MindMapNodeStatus status = MindMapNodeStatus.notStarted,
    DateTime? statusChangedAt,
  }) => MindMapNode(
    ownerId: kTasksTestAccountA,
    mapId: _mapId,
    id: id,
    kind: MindMapNodeKind.mainIdea,
    title: title,
    x: 0,
    y: 0,
    status: status,
    statusChangedAt: statusChangedAt,
    taskId: taskId,
    stepId: stepId,
    revisionId: _id(900 + int.parse(id.substring(id.length - 3))),
    createdAt: _t0,
    updatedAt: _t0,
  );

  Future<void> seed() async {
    final done = _t0.add(const Duration(hours: 1));
    await write(_task(openTask));
    await write(_task(doneTask, done: done));
    await write(_task(deletedTask, deleted: _t0.add(const Duration(hours: 2))));
    await write(
      _task(
        stepTask,
        steps: [
          LegacyTaskStep(id: stepDone, completed: true),
          LegacyTaskStep(id: stepOpen, completed: false),
        ],
        done: done,
      ),
    );
    await write(_task(plainTask));
    final project = await env.projectCommands.create(name: 'P');
    expect(project.failureOrNull, isNull);
    final inProject = await env.innerTasks.readTask(
      accountId: kTasksTestAccountA,
      taskId: (await env.projectCommands.addTask(
        projectId: project.valueOrNull!.id,
        title: 'In project',
      )).valueOrNull!.id,
    );
    final placed = inProject.valueOrNull!;
    await write(
      placed.copyWith(
        legacySteps: [LegacyTaskStep(id: stepOfProject, completed: false)],
        updatedAt: placed.updatedAt.add(const Duration(seconds: 1)),
      ),
      kind: ChangeKind.update,
    );
    projectTaskId = placed.id;

    final map = MindMap(
      ownerId: kTasksTestAccountA,
      id: _mapId,
      title: 'Old map',
      centralNodeId: _central,
      revisionId: _id(800),
      createdAt: _t0,
      updatedAt: _t0,
    );
    final nodes = [
      MindMapNode(
        ownerId: kTasksTestAccountA,
        mapId: _mapId,
        id: _central,
        kind: MindMapNodeKind.central,
        title: 'Old map',
        x: 0,
        y: 0,
        taskId: openTask,
        revisionId: _id(801),
        createdAt: _t0,
        updatedAt: _t0,
      ),
      node(nOpen, 'Open', taskId: openTask),
      node(nDone, 'Done', taskId: doneTask),
      node(nDeleted, 'Deleted', taskId: deletedTask),
      node(nMissing, 'Missing', taskId: _id(99)),
      node(nStepDone, 'Step done', stepId: stepDone),
      node(nStepOpen, 'Step open', stepId: stepOpen),
      node(nStepGone, 'Step gone', stepId: _id(98)),
      node(
        nProgress,
        'Progress',
        taskId: openTask,
        status: MindMapNodeStatus.inProgress,
        statusChangedAt: _t0.add(const Duration(minutes: 5)),
      ),
      node(nFree, 'Free'),
    ];
    final saved = await env.innerMaps.commit(
      MapWriteBatch(
        ownerId: kTasksTestAccountA,
        queuedAt: _t0,
        verifyOwner: () async => true,
        maps: [
          MapChange(
            value: map,
            operationId: 'seed-map',
            kind: ChangeKind.create,
          ),
        ],
        nodes: [
          for (final n in nodes)
            MapChange(
              value: n,
              operationId: 'seed-node-${n.id}',
              kind: ChangeKind.create,
            ),
        ],
      ),
    );
    expect(saved.failureOrNull, isNull);
  }

  late String projectTaskId;

  Future<MindMapNode> read(String id) async => (await env.nodeOf(_mapId, id))!;

  Future<Task> task(String id) async => (await env.innerTasks.readTask(
    accountId: kTasksTestAccountA,
    taskId: id,
  )).valueOrNull!;
}

Future<DetachSummary> _run(PairTestEnv env) async {
  final result = await DetachTaskLinks(
    store: env.store,
    tasks: env.innerTasks,
    steps: env.innerTasks,
  ).run(kTasksTestAccountA);
  expect(result.failureOrNull, isNull);
  return result.valueOrNull!;
}

Future<String> _fingerprint(PairTestEnv env, _Old old) async {
  final lines = <String>[];
  for (final id in [
    _central,
    old.nOpen,
    old.nDone,
    old.nDeleted,
    old.nMissing,
    old.nStepDone,
    old.nStepOpen,
    old.nStepGone,
    old.nProgress,
    old.nFree,
  ]) {
    final n = await old.read(id);
    lines.add(
      'node $id ${n.title} ${n.status.name} ${n.taskId} ${n.stepId} '
      '${n.revisionId} ${n.updatedAt.microsecondsSinceEpoch}',
    );
  }
  for (final id in [
    old.openTask,
    old.doneTask,
    old.stepTask,
    old.plainTask,
    old.projectTaskId,
  ]) {
    final t = await old.task(id);
    lines.add(
      'task $id ${t.legacySteps.length} ${t.isCompleted} '
      '${t.updatedAt.microsecondsSinceEpoch}',
    );
  }
  final ops = await env.database.rawScalar(
    "SELECT group_concat(operation_id, ',') FROM "
    '(SELECT operation_id FROM pending_changes '
    "WHERE operation_id NOT LIKE 'seed-%' ORDER BY operation_id)",
  );
  lines.add('ops $ops');
  return lines.join('\n');
}

void main() {
  late PairTestEnv env;
  late _Old old;
  setUp(() async {
    env = await PairTestEnv.open();
    old = _Old(env);
    await old.seed();
  });
  tearDown(() => env.close());

  test('an idea takes the state it showed and loses its link', () async {
    final summary = await _run(env);
    expect(summary.ideas, 9);

    for (final id in [
      _central,
      old.nOpen,
      old.nDone,
      old.nDeleted,
      old.nMissing,
      old.nStepDone,
      old.nStepOpen,
      old.nStepGone,
      old.nProgress,
    ]) {
      final n = await old.read(id);
      expect(n.taskId, isNull, reason: id);
      expect(n.stepId, isNull, reason: id);
      expect(n.isDeleted, isFalse, reason: id);
    }
    // Its own name stays.
    expect((await old.read(old.nOpen)).title, 'Open');
    expect((await old.read(_central)).title, 'Old map');
    // An open task, a finished task.
    expect((await old.read(old.nOpen)).status, MindMapNodeStatus.notStarted);
    expect((await old.read(old.nDone)).status, MindMapNodeStatus.completed);
    // A deleted or missing task showed nothing: the idea keeps what it holds.
    expect((await old.read(old.nDeleted)).status, MindMapNodeStatus.notStarted);
    expect((await old.read(old.nMissing)).status, MindMapNodeStatus.notStarted);
    // Steps: the idea takes its step's state before the steps go.
    expect((await old.read(old.nStepDone)).status, MindMapNodeStatus.completed);
    expect(
      (await old.read(old.nStepOpen)).status,
      MindMapNodeStatus.notStarted,
    );
    // "In progress" set after the task's last change is still shown.
    expect(
      (await old.read(old.nProgress)).status,
      MindMapNodeStatus.inProgress,
    );
    // A free idea is not touched.
    final free = await old.read(old.nFree);
    expect(free.updatedAt, _t0);
    expect(free.revisionId, _id(929));
  });

  test('a task loses its steps and nothing else', () async {
    final before = await old.task(old.stepTask);
    final project = await old.task(old.projectTaskId);
    final ledger = await env.database.rawScalar(
      'SELECT count(*) FROM xp_awards',
    );
    final summary = await _run(env);
    expect(summary.tasks, 2);

    final after = await old.task(old.stepTask);
    expect(after.legacySteps, isEmpty);
    expect(after.isCompleted, isTrue);
    expect(after.completedAt, before.completedAt);
    expect(after.completionChangedAt, before.completionChangedAt);
    expect(after.title, before.title);
    expect(after.scheduledDate, before.scheduledDate);
    expect(after.deletedAt, isNull);
    expect(
      after.updatedAt,
      before.updatedAt.add(const Duration(microseconds: 1)),
    );
    final afterProject = await old.task(old.projectTaskId);
    expect(afterProject.legacySteps, isEmpty);
    expect(afterProject.placement, project.placement);
    expect(afterProject.title, project.title);
    expect(
      await env.database.rawScalar('SELECT count(*) FROM xp_awards'),
      ledger,
    );
    // The tasks without steps and the deleted one were not written.
    expect((await old.task(old.plainTask)).updatedAt, _t0);
    expect((await old.task(old.deletedTask)).isDeleted, isTrue);
  });

  test('nothing is deleted: every task and map stays', () async {
    final tasksBefore = await env.database.rawScalar(
      'SELECT count(*) FROM task_records',
    );
    await _run(env);
    expect(
      await env.database.rawScalar('SELECT count(*) FROM task_records'),
      tasksBefore,
    );
    expect(
      await env.database.rawScalar(
        'SELECT count(*) FROM mind_map_node_records WHERE deleted_at IS NOT NULL',
      ),
      0,
    );
    final map = await env.innerMaps.readGraph(
      ownerId: kTasksTestAccountA,
      mapId: _mapId,
    );
    expect(map.valueOrNull!.map.isDeleted, isFalse);
  });

  test('a second run finds nothing and writes nothing', () async {
    await _run(env);
    final first = await _fingerprint(env, old);
    final pending = await env.pendingCount();
    final again = await _run(env);
    expect(again.isEmpty, isTrue);
    expect(await env.pendingCount(), pending);
    expect(await _fingerprint(env, old), first);
  });

  test('two devices write the same records', () async {
    final other = await PairTestEnv.open();
    addTearDown(other.close);
    // The seed of the second database is the same, record for record. The
    // project task takes its id from the test ids, which start the same.
    final oldOther = _Old(other);
    await oldOther.seed();
    await _run(env);
    await _run(other);
    expect(await _fingerprint(other, oldOther), await _fingerprint(env, old));
  });

  test('a write from an older device with steps is cleaned again', () async {
    await _run(env);
    final t = await old.task(old.plainTask);
    final stale = t.copyWith(
      legacySteps: [LegacyTaskStep(id: _id(40), completed: true)],
      updatedAt: t.updatedAt.add(const Duration(minutes: 3)),
    );
    expect(
      (await env.innerTasks.applyInboundTask(stale)).failureOrNull,
      isNull,
    );
    final summary = await _run(env);
    expect(summary.tasks, 1);
    final cleaned = await old.task(old.plainTask);
    expect(cleaned.legacySteps, isEmpty);
    expect(
      cleaned.updatedAt,
      stale.updatedAt.add(const Duration(microseconds: 1)),
    );
    expect((await _run(env)).isEmpty, isTrue);
  });

  test('a linked pair is left as it is', () async {
    final pairEnv = await PairTestEnv.open();
    addTearDown(pairEnv.close);
    final p = await Pair.make(pairEnv);
    final before = await pairEnv.picture(p.projectId, p.mapId);
    final summary = await _run(pairEnv);
    expect(summary.isEmpty, isTrue);
    expect(await pairEnv.picture(p.projectId, p.mapId), before);
    final repaired = await pairEnv.reconciler.run(kTasksTestAccountA);
    expect(repaired.valueOrNull!.waiting, 0);
  });

  test('the pass gate runs it after the repair of a complete pass', () async {
    final gate = LinkedPairPassGate(
      env.reconciler,
      detach: DetachTaskLinks(
        store: env.store,
        tasks: env.innerTasks,
        steps: env.innerTasks,
      ),
    );
    await gate.complete(PairPassSource.projects, kTasksTestAccountA);
    await gate.complete(PairPassSource.maps, kTasksTestAccountA);
    expect((await old.task(old.stepTask)).legacySteps, isNotEmpty);
    final result = await gate.complete(
      PairPassSource.tasks,
      kTasksTestAccountA,
    );
    expect(result, isA<AppResult<void>>());
    expect(result.failureOrNull, isNull);
    expect((await old.task(old.stepTask)).legacySteps, isEmpty);
    expect((await old.read(old.nOpen)).taskId, isNull);
  });
}
