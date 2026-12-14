import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../test/support/project_map_support.dart';
import '../test/unit/features/project_map/pair_fixture.dart';

/// Projects US3 on a real encrypted database (the user path, through the three
/// mirroring stores): a project and a map converted both ways, edits from
/// either side that the other side shows at once, one side deleted while the
/// other stays whole, and the same map or project converted again.
///
/// Run locally on Windows:
/// `flutter test integration_test/projects_map_pair_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a pair: convert, edit from both sides, delete one side and '
      'convert again', (tester) async {
    final env = await PairTestEnv.open();
    addTearDown(env.close);
    final p = await Pair.make(env);

    Future<Task> task(String id) async => (await env.innerTasks.readTask(
      accountId: owner,
      taskId: id,
    )).valueOrNull!;
    Future<int> awards() async =>
        (await env.awards.watchAwards(owner).first).length;

    // Converted from the project: every record has its idea, same ids.
    expect(await env.links.readLinks(owner), {p.projectId: p.mapId});
    for (final id in [p.b1, p.t1, p.t2, p.n1]) {
      expect((await p.node(id)).isDeleted, isFalse, reason: id);
    }
    expect((await p.node(p.t1)).kind, MindMapNodeKind.task);
    expect((await p.node(p.b1)).kind, MindMapNodeKind.mainIdea);

    // Converting again is the same pair, not a second map.
    final again = await env.converter.mapFromProject(p.projectId, rtl: true);
    expect(again.valueOrNull, p.mapId);
    expect(
      (await env.converter.projectFromMap(p.mapId)).valueOrNull,
      p.projectId,
    );
    expect(await env.links.readLinks(owner), {p.projectId: p.mapId});

    // Edits on the project side show on the map.
    env.tick();
    expect(
      (await env.completionService.completeTask(p.t1)).failureOrNull,
      isNull,
    );
    expect((await p.node(p.t1)).status, MindMapNodeStatus.completed);
    expect(await awards(), 1);
    env.tick();
    await env.taskCommands.editTask(
      EditTaskInput(taskId: p.t2, title: 'Budget v2'),
    );
    expect((await p.node(p.t2)).title, 'Budget v2');
    env.tick();
    final b2 = (await env.projectCommands.addBranch(
      projectId: p.projectId,
      title: 'Marketing',
    )).valueOrNull!.id;
    env.tick();
    final t3 = (await env.projectCommands.addTask(
      projectId: p.projectId,
      branchId: b2,
      title: 'Poster',
    )).valueOrNull!.id;
    expect((await p.node(b2)).kind, MindMapNodeKind.mainIdea);
    expect((await p.node(t3)).kind, MindMapNodeKind.task);
    env.tick();
    expect(
      (await env.projectCommands.move(
        p.t2,
        newParentBranchId: b2,
      )).failureOrNull,
      isNull,
    );
    env.tick();
    await env.projectCommands.deleteNote(p.n1);
    expect((await p.node(p.n1)).isDeleted, isTrue);

    // Edits on the map side show on the project.
    env.tick();
    expect(
      (await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.t1,
        status: MindMapNodeStatus.notStarted,
      )).failureOrNull,
      isNull,
    );
    expect((await task(p.t1)).isCompleted, isFalse);
    env.tick();
    await env.graphCommands.editNode(
      mapId: p.mapId,
      nodeId: t3,
      title: 'Poster final',
    );
    expect((await task(t3)).title, 'Poster final');
    env.tick();
    final idea = (await env.graphCommands.addNode(
      mapId: p.mapId,
      kind: MindMapNodeKind.task,
      title: 'Print',
      parentId: b2,
    )).valueOrNull!.nodes.first.after.id;
    expect((await task(idea)).placement!.branchId, b2);
    env.tick();
    await env.graphCommands.editNode(
      mapId: p.mapId,
      nodeId: idea,
      status: MindMapNodeStatus.completed,
    );
    expect((await task(idea)).isCompleted, isTrue);
    expect(await awards(), 2);
    env.tick();
    await env.graphCommands.deleteNode(
      mapId: p.mapId,
      nodeId: t3,
      confirmed: true,
    );
    expect((await task(t3)).isDeleted, isTrue);
    // Reopening on one side and finishing on the other earns nothing twice.
    env.tick();
    await env.completionService.reopenTask(idea);
    env.tick();
    await env.graphCommands.editNode(
      mapId: p.mapId,
      nodeId: idea,
      status: MindMapNodeStatus.completed,
    );
    expect(await awards(), 2);

    // Delete the project: the map stays whole and free.
    env.tick();
    final before = (await env.innerMaps.readStoredGraph(
      ownerId: owner,
      mapId: p.mapId,
    )).valueOrNull!;
    final liveBefore = before.nodes.where((n) => !n.isDeleted).length;
    expect(
      (await env.projectCommands.delete(p.projectId)).failureOrNull,
      isNull,
    );
    expect(await env.links.readLinks(owner), isEmpty);
    final after = (await env.innerMaps.readStoredGraph(
      ownerId: owner,
      mapId: p.mapId,
    )).valueOrNull!;
    expect(after.nodes.where((n) => !n.isDeleted).length, liveBefore);
    expect(after.map.isDeleted, isFalse);

    // Convert the map again: the same project comes back, with its records.
    env.tick();
    final revived = await env.converter.projectFromMap(p.mapId);
    expect(revived.failureOrNull, isNull);
    expect(revived.valueOrNull, p.projectId);
    expect(await env.links.readLinks(owner), {p.projectId: p.mapId});
    expect(
      (await env.innerProjects.readProject(
        owner,
        p.projectId,
      )).valueOrNull!.isDeleted,
      isFalse,
    );
    expect((await task(p.t2)).isDeleted, isFalse);
    expect((await task(idea)).isDeleted, isFalse);
    expect((await task(t3)).isDeleted, isTrue);
    expect(await awards(), 2);

    // Delete the map: the project stays whole, a new map is a new map.
    env.tick();
    expect(
      (await env.mapCommands.deleteMap(
        mapId: p.mapId,
        confirmed: true,
      )).failureOrNull,
      isNull,
    );
    expect(await env.links.readLinks(owner), isEmpty);
    expect(
      (await env.innerProjects.readProject(
        owner,
        p.projectId,
      )).valueOrNull!.isDeleted,
      isFalse,
    );
    expect((await task(p.t2)).isDeleted, isFalse);
    env.tick();
    final remade = await env.converter.mapFromProject(p.projectId, rtl: true);
    expect(remade.failureOrNull, isNull);
    expect(remade.valueOrNull, isNot(p.mapId));
    final graph = (await env.innerMaps.readStoredGraph(
      ownerId: owner,
      mapId: remade.valueOrNull!,
    )).valueOrNull!;
    final titles = graph.nodes
        .where((n) => !n.isDeleted)
        .map((n) => n.title)
        .toSet();
    expect(titles, containsAll(['Budget v2', 'Marketing', 'Print']));
    expect(await env.links.readLinks(owner), {p.projectId: remade.valueOrNull});
  });
}
