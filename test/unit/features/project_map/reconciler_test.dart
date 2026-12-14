import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/linked_pair_reconciler.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../../../support/project_map_support.dart';
import 'pair_fixture.dart';

void main() {
  late PairTestEnv env;
  late Pair p;
  setUp(() async {
    env = await PairTestEnv.open();
    p = await Pair.make(env);
  });
  tearDown(() => env.close());

  /// Writes to the project side only, as a half-arrived pull would.
  Future<void> renameTaskOnProject(
    PairTestEnv e,
    String id,
    String title,
  ) async {
    final t = (await e.innerTasks.readTask(
      accountId: owner,
      taskId: id,
    )).valueOrNull!;
    await e.innerTasks.commitTask(
      TaskWriteRequest(
        task: t.copyWith(
          title: title,
          updatedAt: t.updatedAt.add(const Duration(seconds: 3)),
        ),
        operationId: e.fresh(),
        kind: ChangeKind.update,
        queuedAt: t.updatedAt.add(const Duration(seconds: 3)),
      ),
    );
  }

  Future<PairRepairSummary> run([PairTestEnv? e]) async =>
      (await (e ?? env).reconciler.run(owner)).valueOrNull!;

  test('a gap is repaired only when two passes in a row see it', () async {
    await renameTaskOnProject(env, p.t1, 'Logo B');
    final first = await run();
    expect(first.waiting, 1);
    expect(first.repairedOnMap, 0);
    expect((await p.node(p.t1)).title, 'Logo');
    final second = await run();
    expect(second.repairedOnMap, 1);
    expect((await p.node(p.t1)).title, 'Logo B');
    final third = await run();
    expect(third.repairedOnMap, 0);
    expect(third.waiting, 0);
  });

  test('a gap that changes between passes starts over', () async {
    await renameTaskOnProject(env, p.t1, 'Logo B');
    await run();
    await renameTaskOnProject(env, p.t1, 'Logo C');
    final second = await run();
    expect(second.repairedOnMap, 0);
    expect((await run()).repairedOnMap, 1);
    expect((await p.node(p.t1)).title, 'Logo C');
  });

  test(
    'finished, deletion, a new record and a move are all repaired',
    () async {
      final t2 = (await env.innerTasks.readTask(
        accountId: owner,
        taskId: p.t2,
      )).valueOrNull!;
      final at = t2.updatedAt.add(const Duration(seconds: 5));
      await env.innerTasks.commitTask(
        TaskWriteRequest(
          task: t2.complete(at),
          operationId: env.fresh(),
          kind: ChangeKind.update,
          queuedAt: at,
        ),
      );
      final t1 = (await env.innerTasks.readTask(
        accountId: owner,
        taskId: p.t1,
      )).valueOrNull!;
      await env.innerTasks.commitTask(
        TaskWriteRequest(
          task: t1.markDeleted(at),
          operationId: env.fresh(),
          kind: ChangeKind.delete,
          queuedAt: at,
        ),
      );
      final n1 = (await env.innerProjects.readItem(owner, p.n1)).valueOrNull!;
      final fresh = ProjectItem.create(
        id: 'bbbbbbbb-0000-4000-8000-000000000001',
        accountId: owner,
        projectId: p.projectId,
        kind: ProjectItemKind.branch,
        title: 'Late',
        sortKey: 9000,
        createdAt: at,
      );
      final moved = n1.copyWith(parentBranchId: null, updatedAt: at);
      await env.innerProjects.commit(
        ProjectWriteBatch(
          ownerId: owner,
          verifyOwner: () async => true,
          items: [
            ProjectChange(
              value: fresh,
              operationId: env.fresh(),
              kind: ChangeKind.create,
              queuedAt: at,
            ),
            ProjectChange(
              value: moved,
              operationId: env.fresh(),
              kind: ChangeKind.update,
              queuedAt: at,
            ),
          ],
        ),
      );
      await run();
      expect((await run()).repairedOnMap, 4);
      expect((await p.node(p.t2)).status, MindMapNodeStatus.completed);
      expect((await p.node(p.t1)).isDeleted, isTrue);
      expect((await p.node(fresh.id)).title, 'Late');
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      expect(
        graph.parentSlots
            .firstWhere((s) => s.childNodeId == p.n1 && !s.isDeleted)
            .parentNodeId,
        graph.map.centralNodeId,
      );
      expect((await run()).repairedOnMap, 0);
      expect(
        await env.awards.watchAwards(owner).first,
        isEmpty,
        reason: 'repairing the map awards nothing',
      );
    },
  );

  test(
    'an idea with no project record at all is added to the project',
    () async {
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      final at = env.clock.utcNow().add(const Duration(minutes: 1));
      final node = MindMapNode(
        ownerId: owner,
        mapId: p.mapId,
        id: 'cccccccc-0000-4000-8000-000000000001',
        kind: MindMapNodeKind.task,
        title: 'Orphan',
        x: 10,
        y: 10,
        status: MindMapNodeStatus.completed,
        revisionId: env.fresh(),
        createdAt: at,
        updatedAt: at,
      );
      await env.innerMaps.commit(
        MapWriteBatch(
          ownerId: owner,
          queuedAt: at,
          verifyOwner: () async => true,
          nodes: [
            MapChange(
              value: node,
              operationId: env.fresh(),
              kind: ChangeKind.create,
            ),
          ],
        ),
      );
      expect(graph.map.id, p.mapId);
      expect((await run()).waiting, 1);
      final second = await run();
      expect(second.repairedOnProject, 1);
      final task = (await env.innerTasks.readTask(
        accountId: owner,
        taskId: node.id,
      )).valueOrNull!;
      expect(task.title, 'Orphan');
      expect(task.isCompleted, isTrue);
      expect(task.placement!.projectId, p.projectId);
      expect((await run()).repairedOnProject, 0);
    },
  );

  test('two devices repairing the same gap write the same records', () async {
    final other = await PairTestEnv.open();
    addTearDown(other.close);
    final q = await Pair.make(other);
    expect(q.mapId, p.mapId);
    for (final e in [env, other]) {
      await renameTaskOnProject(e, p.t1, 'Logo B');
      await e.reconciler.run(owner);
      await e.reconciler.run(owner);
    }
    expect(
      await env.picture(p.projectId, p.mapId),
      await other.picture(p.projectId, p.mapId),
    );
    final a = await p.node(p.t1);
    final b = await other.nodeOf(p.mapId, p.t1);
    expect(a.revisionId, b!.revisionId);
    expect(a.updatedAt, b.updatedAt);
  });

  test(
    'the gate runs the repair only after all three sources completed',
    () async {
      final gate = LinkedPairPassGate(env.reconciler);
      await renameTaskOnProject(env, p.t1, 'Logo B');
      for (var round = 0; round < 2; round++) {
        await gate.complete(PairPassSource.projects, owner);
        await gate.complete(PairPassSource.maps, owner);
        expect((await p.node(p.t1)).title, 'Logo');
        await gate.complete(PairPassSource.tasks, owner);
      }
      expect((await p.node(p.t1)).title, 'Logo B');
      expect(Task, isNotNull);
    },
  );

  test('a throw inside the repair does not break later passes', () async {
    var calls = 0;
    final gate = LinkedPairPassGate(
      env.reconciler,
      run: (owner) async {
        calls++;
        if (calls == 1) throw StateError('boom');
        return env.reconciler.run(owner);
      },
    );
    Future<AppResult<void>> pass() async {
      await gate.complete(PairPassSource.projects, owner);
      await gate.complete(PairPassSource.maps, owner);
      return gate.complete(PairPassSource.tasks, owner);
    }

    expect((await pass()).failureOrNull, isNotNull);
    expect((await pass()).failureOrNull, isNull);
    expect(calls, 2);
  });
}
