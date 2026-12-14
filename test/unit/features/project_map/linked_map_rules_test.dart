import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/linked_map_rules.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/map_project_bridge.dart';

import '../../../support/project_map_support.dart';
import 'pair_fixture.dart';

void main() {
  late PairTestEnv env;
  late Pair p;
  late MapProjectBridge bridge;
  setUp(() async {
    env = await PairTestEnv.open();
    p = await Pair.make(env);
    bridge = MapProjectBridge(
      projects: env.projects,
      links: env.links,
      converter: env.converter,
      commands: env.projectCommands,
    );
  });
  tearDown(() => env.close());

  Future<LinkedMapRules> rules() async {
    final link = await bridge.watch(owner, p.mapId).first;
    final graph = (await env.innerMaps.readGraph(
      ownerId: owner,
      mapId: p.mapId,
    )).valueOrNull!;
    return LinkedMapRules(graph, link!);
  }

  test('the port answers for a linked map and for a free one', () async {
    final link = await bridge.watch(owner, p.mapId).first;
    expect(link!.projectId, p.projectId);
    expect(link.projectName, 'Launch');
    expect(link.tickable, {p.t1, p.t2});
    final free = (await env.mapCommands.createMap(title: 'Free')).valueOrNull!;
    expect(await bridge.watch(owner, free.id).first, isNull);
    expect(await bridge.watchLinkedMaps(owner).first, {p.mapId});
    expect((await bridge.projectOf(owner, p.mapId)).valueOrNull, p.projectId);
  });

  test('who can be ticked, who can hold ideas', () async {
    final r = await rules();
    expect(r.canTick(p.t1), isTrue);
    expect(r.canTick(p.t2), isTrue);
    expect(r.canTick(p.b1), isFalse);
    expect(r.canTick(p.n1), isFalse);
    expect(r.canTick(r.graph.map.centralNodeId), isFalse);
    expect(r.canHold(r.graph.map.centralNodeId), isTrue);
    expect(r.canHold(p.b1), isTrue);
    expect(r.canHold(p.t1), isFalse);
    expect(r.canHold(p.n1), isFalse);
    expect(r.tasksBelow(p.b1), 1);
    expect(r.below(p.b1), {p.t1, p.n1});
  });

  test('a branch state is worked out from its tasks', () async {
    expect((await rules()).branchStatus(p.b1), MindMapNodeStatus.notStarted);
    await env.graphCommands.editNode(
      mapId: p.mapId,
      nodeId: p.t1,
      status: MindMapNodeStatus.inProgress,
    );
    env.tick();
    expect((await rules()).branchStatus(p.b1), MindMapNodeStatus.inProgress);
    await env.completionService.completeTask(p.t1);
    env.tick();
    expect((await rules()).branchStatus(p.b1), MindMapNodeStatus.completed);
    // An empty branch under it keeps it unfinished (FR-005).
    await env.graphCommands.addNode(
      mapId: p.mapId,
      kind: MindMapNodeKind.branch,
      title: 'Empty',
      parentId: p.b1,
    );
    env.tick();
    expect((await rules()).branchStatus(p.b1), MindMapNodeStatus.inProgress);
    // Only branches have a worked-out state.
    expect((await rules()).branchStatus(p.t1), isNull);
  });

  test('deleting a branch of a linked map takes what is under it', () async {
    final done = await env.graphCommands.deleteNode(
      mapId: p.mapId,
      nodeId: p.b1,
      confirmed: true,
      cascade: true,
    );
    expect(done.failureOrNull, isNull);
    env.tick();
    for (final id in [p.b1, p.t1, p.n1]) {
      expect((await env.nodeOf(p.mapId, id))!.isDeleted, isTrue, reason: id);
    }
    expect((await env.nodeOf(p.mapId, p.t2))!.isDeleted, isFalse);
    expect(
      (await env.innerProjects.readItem(owner, p.b1)).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(
      (await env.innerProjects.readItem(owner, p.n1)).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: p.t1,
      )).valueOrNull!.isDeleted,
      isTrue,
    );
    expect(
      (await env.innerTasks.readTask(
        accountId: owner,
        taskId: p.t2,
      )).valueOrNull!.isDeleted,
      isFalse,
    );
  });

  test('without cascade a free map keeps the children loose', () async {
    final free = (await env.mapCommands.createMap(title: 'Free')).valueOrNull!;
    env.tick();
    final a = (await env.graphCommands.addNode(
      mapId: free.id,
      kind: MindMapNodeKind.mainIdea,
      title: 'A',
      parentId: free.centralNodeId,
    )).valueOrNull!.nodes.first.after.id;
    env.tick();
    final b = (await env.graphCommands.addNode(
      mapId: free.id,
      kind: MindMapNodeKind.branch,
      title: 'B',
      parentId: a,
    )).valueOrNull!.nodes.first.after.id;
    env.tick();
    await env.graphCommands.deleteNode(
      mapId: free.id,
      nodeId: a,
      confirmed: true,
    );
    expect((await env.nodeOf(free.id, a))!.isDeleted, isTrue);
    expect((await env.nodeOf(free.id, b))!.isDeleted, isFalse);
  });
}
