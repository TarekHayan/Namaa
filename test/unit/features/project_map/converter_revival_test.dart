import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';

import '../../../support/project_map_support.dart';
import 'pair_fixture.dart';

/// A map converted again after its project was deleted brings that same
/// project back (research R8).
void main() {
  late PairTestEnv env;
  setUp(() async => env = await PairTestEnv.open());
  tearDown(() => env.close());

  Future<String> add(
    PairTestEnv e,
    String map,
    MindMapNodeKind kind,
    String title,
    String? parent, {
    MindMapNodeStatus? status,
  }) async {
    final r = await e.graphCommands.addNode(
      mapId: map,
      kind: kind,
      title: title,
      parentId: parent,
      status: status ?? MindMapNodeStatus.notStarted,
    );
    expect(r.failureOrNull, isNull);
    e.tick();
    return r.valueOrNull!.nodes.first.after.id;
  }

  Future<int> awards() async =>
      (await env.awards.watchAwards(owner).first).length;

  Future<String> convert(PairTestEnv e, String map) async {
    final r = await e.converter.projectFromMap(map);
    expect(r.failureOrNull, isNull);
    e.tick();
    return r.valueOrNull!;
  }

  test('map origin: the same project returns with the map\'s facts', () async {
    final m = (await env.mapCommands.createMap(title: 'Plan')).valueOrNull!;
    env.tick();
    final a = await add(
      env,
      m.id,
      MindMapNodeKind.mainIdea,
      'A',
      m.centralNodeId,
    );
    final t = await add(env, m.id, MindMapNodeKind.task, 't', a);
    final n = await add(env, m.id, MindMapNodeKind.note, 'n', t);
    final p0 = await convert(env, m.id);
    await env.completionService.completeTask(t);
    env.tick();
    expect(await awards(), 1);
    await env.projectCommands.delete(p0);
    env.tick();
    // The map is free again: rename, drop a note, add an idea.
    await env.graphCommands.editNode(mapId: m.id, nodeId: t, title: 'renamed');
    env.tick();
    await env.graphCommands.deleteNode(mapId: m.id, nodeId: n, confirmed: true);
    env.tick();
    final u = await add(env, m.id, MindMapNodeKind.task, 'u', a);

    final p1 = await convert(env, m.id);
    expect(p1, p0);
    final project = (await env.innerProjects.readProject(
      owner,
      p0,
    )).valueOrNull!;
    expect(project.isDeleted, isFalse);
    expect(project.linkedMapId, m.id);
    final task = (await env.innerTasks.readTask(
      accountId: owner,
      taskId: t,
    )).valueOrNull!;
    expect(task.isDeleted, isFalse);
    expect(task.title, 'renamed');
    expect(task.placement!.projectId, p0);
    expect(task.placement!.branchId, a);
    expect(task.isCompleted, isTrue);
    expect(
      (await env.innerProjects.readItem(owner, n)).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: u,
      )).valueOrNull!.isDeleted,
      isFalse,
    );
    expect(await awards(), 1);
    expect(await env.links.readLinks(owner), {p0: m.id});
    // Both sides agree afterwards: nothing for the repair to do.
    await env.reconciler.run(owner);
    final summary = (await env.reconciler.run(owner)).valueOrNull!;
    expect(summary.repairedOnMap + summary.repairedOnProject, 0);
  });

  test('project origin: converting back after deleting the project', () async {
    final p = await Pair.make(env);
    final before = await env.converter.projectFromMap(p.mapId);
    expect(before.valueOrNull, p.projectId);
    await env.projectCommands.delete(p.projectId);
    env.tick();
    final again = await convert(env, p.mapId);
    expect(again, p.projectId);
    final project = (await env.innerProjects.readProject(
      owner,
      p.projectId,
    )).valueOrNull!;
    expect(project.isDeleted, isFalse);
    for (final id in [p.t1, p.t2]) {
      final task = (await env.innerTasks.readTask(
        accountId: owner,
        taskId: id,
      )).valueOrNull!;
      expect(task.isDeleted, isFalse, reason: id);
    }
    for (final id in [p.b1, p.n1]) {
      expect(
        (await env.innerProjects.readItem(owner, id)).valueOrNull!.isDeleted,
        isFalse,
        reason: id,
      );
    }
    // And a project turned into a map after its map was deleted gets a new one.
    await env.mapCommands.deleteMap(mapId: p.mapId, confirmed: true);
    env.tick();
    final remade = await env.converter.mapFromProject(p.projectId, rtl: true);
    expect(remade.failureOrNull, isNull);
    expect(remade.valueOrNull, isNot(p.mapId));
  });

  test('an idea that turned from branch to task and back', () async {
    final m = (await env.mapCommands.createMap(title: 'Plan')).valueOrNull!;
    env.tick();
    final a = await add(
      env,
      m.id,
      MindMapNodeKind.mainIdea,
      'A',
      m.centralNodeId,
    );
    final b = await add(env, m.id, MindMapNodeKind.task, 'b', m.centralNodeId);
    final p0 = await convert(env, m.id);
    expect(
      (await env.innerProjects.readItem(owner, a)).valueOrNull!.isBranch,
      isTrue,
    );
    await env.projectCommands.delete(p0);
    env.tick();
    // A finished idea with nothing under it is a task; a task with work under
    // it is a branch.
    await env.graphCommands.editNode(
      mapId: m.id,
      nodeId: a,
      status: MindMapNodeStatus.completed,
    );
    env.tick();
    // Seed a legacy task-under-task graph below the command layer.
    final now = env.clock.utcNow();
    final childId = env.fresh();
    final commit = await env.innerMaps.commit(
      MapWriteBatch(
        ownerId: owner,
        queuedAt: now,
        verifyOwner: () async => true,
        nodes: [
          MapChange(
            value: MindMapNode(
              ownerId: owner,
              mapId: m.id,
              id: childId,
              kind: MindMapNodeKind.task,
              title: 'c',
              x: 0,
              y: 0,
              revisionId: env.fresh(),
              createdAt: now,
              updatedAt: now,
            ),
            operationId: env.fresh(),
            kind: ChangeKind.create,
          ),
        ],
        parentSlots: [
          MapChange(
            value: ParentSlot(
              ownerId: owner,
              mapId: m.id,
              childNodeId: childId,
              parentNodeId: b,
              revisionId: env.fresh(),
              updatedAt: now,
            ),
            operationId: env.fresh(),
            kind: ChangeKind.create,
          ),
        ],
      ),
    );
    expect(commit.failureOrNull, isNull);
    env.tick();
    final p1 = await convert(env, m.id);
    expect(p1, p0);
    final aTask = (await env.innerTasks.readTask(
      accountId: owner,
      taskId: a,
    )).valueOrNull!;
    expect(aTask.isDeleted, isFalse);
    expect(aTask.isCompleted, isTrue);
    expect(
      (await env.innerProjects.readItem(owner, a)).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(
      (await env.innerProjects.readItem(owner, b)).valueOrNull!.isDeleted,
      isFalse,
    );
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: b,
      )).valueOrNull!.isDeleted,
      isTrue,
    );
    // And back: the branch item is brought back, the task goes again.
    await env.projectCommands.delete(p1);
    env.tick();
    await env.graphCommands.editNode(
      mapId: m.id,
      nodeId: a,
      status: MindMapNodeStatus.notStarted,
    );
    env.tick();
    expect(await convert(env, m.id), p0);
    expect(
      (await env.innerProjects.readItem(owner, a)).valueOrNull!.isDeleted,
      isFalse,
    );
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: a,
      )).valueOrNull!.isDeleted,
      isTrue,
    );
  });

  test('deleted on purpose a second time, then converted again', () async {
    final m = (await env.mapCommands.createMap(title: 'Plan')).valueOrNull!;
    env.tick();
    final t = await add(env, m.id, MindMapNodeKind.task, 't', m.centralNodeId);
    final p0 = await convert(env, m.id);
    await env.projectCommands.delete(p0);
    env.tick();
    expect(await convert(env, m.id), p0);
    await env.projectCommands.delete(p0);
    env.tick();
    expect(
      (await env.innerProjects.readProject(owner, p0)).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(await convert(env, m.id), p0);
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: t,
      )).valueOrNull!.isDeleted,
      isFalse,
    );
    expect(await env.links.readLinks(owner), {p0: m.id});
  });

  test('two devices bring back the same project', () async {
    final other = await PairTestEnv.open();
    addTearDown(other.close);
    Future<String> run(PairTestEnv e) async {
      final m = (await e.mapCommands.createMap(title: 'Plan')).valueOrNull!;
      e.tick();
      await add(e, m.id, MindMapNodeKind.task, 't', m.centralNodeId);
      final p0 = await convert(e, m.id);
      await e.projectCommands.delete(p0);
      e.tick();
      final p1 = await convert(e, m.id);
      expect(p1, p0);
      return p1;
    }

    expect(await run(env), await run(other));
  });

  test('a failure while bringing it back leaves the project deleted', () async {
    final m = (await env.mapCommands.createMap(title: 'Plan')).valueOrNull!;
    env.tick();
    await add(env, m.id, MindMapNodeKind.task, 't', m.centralNodeId);
    final p0 = await convert(env, m.id);
    await env.projectCommands.delete(p0);
    env.tick();
    final pending = await env.pendingCount();
    env.hook.failAfter = 0;
    final r = await env.converter.projectFromMap(m.id);
    env.hook.failAfter = null;
    expect(r.failureOrNull, isNotNull);
    expect(await env.pendingCount(), pending);
    expect(
      (await env.innerProjects.readProject(owner, p0)).valueOrNull!.isDeleted,
      isTrue,
    );
  });

  test('a thrown rule becomes a failure, never an exception', () async {
    final p = await Pair.make(env);
    final pending = await env.pendingCount();
    env.hook.throwArgument = true;
    final edit = await env.projectCommands.editBranch(
      branchId: p.b1,
      title: 'Renamed',
    );
    env.hook.throwArgument = false;
    expect(edit.failureOrNull, isNotNull);
    expect(await env.pendingCount(), pending);
    expect(ProjectMapConverter.conflictKey, isNotEmpty);
  });
}
