import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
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

  Future<Task> task(String id) async => (await env.innerTasks.readTask(
    accountId: owner,
    taskId: id,
  )).valueOrNull!;
  Future<int> awardCount() async =>
      (await env.awards.watchAwards(owner).first).length;

  group('from the project side', () {
    test(
      'tick and reopen show on the idea, once for XP, same updatedAt',
      () async {
        expect(
          (await env.completionService.completeTask(p.t1)).failureOrNull,
          isNull,
        );
        final done = await task(p.t1);
        final node = await p.node(p.t1);
        expect(node.status, MindMapNodeStatus.completed);
        expect(node.updatedAt, done.updatedAt);
        expect(await awardCount(), 1);

        env.tick();
        await env.completionService.reopenTask(p.t1);
        expect((await p.node(p.t1)).status, MindMapNodeStatus.notStarted);
        env.tick();
        await env.completionService.completeTask(p.t1);
        expect((await p.node(p.t1)).status, MindMapNodeStatus.completed);
        expect(await awardCount(), 1);
      },
    );

    test('add: a branch, a task and a note appear with their lines', () async {
      final b2 = (await env.projectCommands.addBranch(
        projectId: p.projectId,
        title: 'Ops',
      )).valueOrNull!.id;
      env.tick();
      final sub = (await env.projectCommands.addBranch(
        projectId: p.projectId,
        parentBranchId: b2,
        title: 'Sub',
      )).valueOrNull!.id;
      env.tick();
      final t3 = (await env.projectCommands.addTask(
        projectId: p.projectId,
        branchId: sub,
        title: 'Deep',
      )).valueOrNull!.id;
      env.tick();
      final n2 = (await env.projectCommands.addNote(
        projectId: p.projectId,
        text: 'Top note',
      )).valueOrNull!.id;
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      final central = graph.map.centralNodeId;
      MindMapNode n(String id) => graph.nodes.firstWhere((x) => x.id == id);
      expect(n(b2).kind, MindMapNodeKind.mainIdea);
      expect(n(sub).kind, MindMapNodeKind.branch);
      expect(n(t3).kind, MindMapNodeKind.task);
      expect(n(n2).kind, MindMapNodeKind.note);
      String? parent(String id) => graph.parentSlots
          .where((s) => s.childNodeId == id && !s.isDeleted)
          .map((s) => s.parentNodeId)
          .firstOrNull;
      expect(parent(b2), central);
      expect(parent(sub), b2);
      expect(parent(t3), sub);
      expect(parent(n2), central);
      expect(n(t3).appearance.colorChosen, isFalse);
    });

    test('rename: task, branch, note and the project name', () async {
      await env.taskCommands.editTask(
        EditTaskInput(taskId: p.t1, title: 'Logo v2'),
      );
      env.tick();
      await env.projectCommands.editBranch(branchId: p.b1, title: 'Design!');
      env.tick();
      await env.projectCommands.editNote(noteId: p.n1, text: 'Ask Sarah');
      env.tick();
      await env.projectCommands.edit(projectId: p.projectId, name: 'Launch 2');
      expect((await p.node(p.t1)).title, 'Logo v2');
      expect((await p.node(p.b1)).title, 'Design!');
      expect((await p.node(p.n1)).title, 'Ask Sarah');
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      expect(
        graph.nodes.firstWhere((x) => x.id == graph.map.centralNodeId).title,
        'Launch 2',
      );
      expect(graph.map.title, 'Launch 2');
    });

    test('move to another parent moves the line', () async {
      final r = await env.projectCommands.move(p.t2, newParentBranchId: p.b1);
      expect(r.failureOrNull, isNull);
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      final slot = graph.parentSlots.firstWhere(
        (s) => s.childNodeId == p.t2 && !s.isDeleted,
      );
      expect(slot.parentNodeId, p.b1);
      env.tick();
      await env.projectCommands.move(p.t2);
      final after = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      expect(
        after.parentSlots
            .firstWhere((s) => s.childNodeId == p.t2 && !s.isDeleted)
            .parentNodeId,
        after.map.centralNodeId,
      );
    });

    test(
      'delete a branch deletes its ideas; undo of one task brings it back',
      () async {
        final deleted = await env.projectCommands.deleteTask(p.t1);
        env.tick();
        expect((await p.node(p.t1)).isDeleted, isTrue);
        expect(
          (await env.projectCommands.restore(
            deleted.valueOrNull!,
          )).failureOrNull,
          isNull,
        );
        expect((await p.node(p.t1)).isDeleted, isFalse);
        env.tick();
        await env.projectCommands.deleteBranch(p.b1);
        for (final id in [p.b1, p.t1, p.n1]) {
          expect((await p.node(id)).isDeleted, isTrue, reason: id);
        }
        expect((await p.node(p.t2)).isDeleted, isFalse);
      },
    );

    test(
      'deleting the project writes branch states, leaves the map free',
      () async {
        await env.completionService.completeTask(p.t1);
        env.tick();
        await env.projectCommands.delete(p.projectId);
        final b1 = await p.node(p.b1);
        expect(b1.isDeleted, isFalse);
        expect(b1.status, MindMapNodeStatus.completed);
        expect((await p.node(p.t1)).isDeleted, isFalse);
        expect((await p.node(p.t2)).isDeleted, isFalse);
        final links = await env.links.readLinks(owner);
        expect(links, isEmpty);
      },
    );
  });

  group('from the map side', () {
    Future<void> setStatus(String id, MindMapNodeStatus status) async {
      final r = await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: id,
        status: status,
      );
      expect(r.failureOrNull, isNull);
    }

    test(
      'tick and reopen an idea complete and reopen the task, XP once',
      () async {
        await setStatus(p.t1, MindMapNodeStatus.completed);
        env.tick();
        final done = await task(p.t1);
        expect(done.isCompleted, isTrue);
        expect(done.updatedAt, (await p.node(p.t1)).updatedAt);
        expect(await awardCount(), 1);
        await setStatus(p.t1, MindMapNodeStatus.notStarted);
        env.tick();
        expect((await task(p.t1)).isCompleted, isFalse);
        await setStatus(p.t1, MindMapNodeStatus.completed);
        expect(await awardCount(), 1);
      },
    );

    test(
      'in progress stays on the map: the project sees not finished',
      () async {
        await setStatus(p.t1, MindMapNodeStatus.inProgress);
        expect((await task(p.t1)).isCompleted, isFalse);
        expect((await p.node(p.t1)).status, MindMapNodeStatus.inProgress);
        // A project tick, then reopen: "in progress" is not overwritten when the
        // task was not finished, and finishing shows completed.
        env.tick();
        await env.completionService.completeTask(p.t1);
        expect((await p.node(p.t1)).status, MindMapNodeStatus.completed);
      },
    );

    test('add: ideas of every kind become project records', () async {
      final main = (await env.graphCommands.addNode(
        mapId: p.mapId,
        kind: MindMapNodeKind.mainIdea,
        title: 'Ops',
        parentId: (await env.innerMaps.readStoredGraph(
          ownerId: owner,
          mapId: p.mapId,
        )).valueOrNull!.map.centralNodeId,
      )).valueOrNull!.nodes.first.after.id;
      env.tick();
      final t = (await env.graphCommands.addNode(
        mapId: p.mapId,
        kind: MindMapNodeKind.task,
        title: 'Hire',
        parentId: main,
      )).valueOrNull!.nodes.first.after.id;
      env.tick();
      final note = (await env.graphCommands.addNode(
        mapId: p.mapId,
        kind: MindMapNodeKind.note,
        title: 'Remember',
        parentId: t,
      )).valueOrNull!.nodes.first.after.id;
      final branch = (await env.innerProjects.readItem(
        owner,
        main,
      )).valueOrNull!;
      expect(branch.isBranch, isTrue);
      expect(branch.parentBranchId, isNull);
      final hire = await task(t);
      expect(hire.placement!.projectId, p.projectId);
      expect(hire.placement!.branchId, main);
      expect(hire.scheduledDate, isNull);
      expect(
        (await env.innerProjects.readItem(owner, note)).valueOrNull!.isNote,
        isTrue,
      );
    });

    test('rename and move', () async {
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.t1,
        title: 'Logo v3',
      );
      env.tick();
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.b1,
        title: 'Design 3',
      );
      env.tick();
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: graph.map.centralNodeId,
        title: 'Launch 3',
      );
      env.tick();
      await env.graphCommands.setParent(
        mapId: p.mapId,
        childId: p.t2,
        parentId: p.b1,
      );
      expect((await task(p.t1)).title, 'Logo v3');
      expect(
        (await env.innerProjects.readItem(owner, p.b1)).valueOrNull!.title,
        'Design 3',
      );
      expect(
        (await env.innerProjects.readProject(
          owner,
          p.projectId,
        )).valueOrNull!.name,
        'Launch 3',
      );
      expect((await task(p.t2)).placement!.branchId, p.b1);
      env.tick();
      await env.graphCommands.setParent(
        mapId: p.mapId,
        childId: p.t2,
        parentId: null,
      );
      expect((await task(p.t2)).placement!.branchId, isNull);
    });

    test(
      'deleting a branch alone moves its tasks up, on the map and the project',
      () async {
        final deleted = await env.graphCommands.deleteNode(
          mapId: p.mapId,
          nodeId: p.b1,
          confirmed: true,
          lift: true,
        );
        expect(deleted.failureOrNull, isNull);
        final graph = (await env.innerMaps.readStoredGraph(
          ownerId: owner,
          mapId: p.mapId,
        )).valueOrNull!;
        expect(
          graph.parentSlots
              .singleWhere((s) => s.childNodeId == p.t1 && !s.isDeleted)
              .parentNodeId,
          graph.map.centralNodeId,
        );
        expect((await p.node(p.b1)).isDeleted, isTrue);
        final kept = await task(p.t1);
        expect(kept.isDeleted, isFalse);
        expect(kept.placement!.projectId, p.projectId);
        expect(kept.placement!.branchId, isNull);
      },
    );

    test('a note added to a task keeps the task a task', () async {
      final added = (await env.graphCommands.addNode(
        mapId: p.mapId,
        kind: MindMapNodeKind.note,
        title: 'Blue only',
        parentId: p.t1,
      )).valueOrNull!;
      expect(added.nodes.single.after.kind, MindMapNodeKind.note);
      final kept = await task(p.t1);
      expect(kept.isDeleted, isFalse);
      expect(kept.placement!.branchId, p.b1);
      final refused = await env.graphCommands.addNode(
        mapId: p.mapId,
        kind: MindMapNodeKind.task,
        title: 'Under a task',
        parentId: p.t1,
      );
      expect(refused.failureOrNull, isNotNull);
    });

    test(
      'delete an idea deletes the record; bringing it back restores it',
      () async {
        final deleted = (await env.graphCommands.deleteNode(
          mapId: p.mapId,
          nodeId: p.t2,
          confirmed: true,
        )).valueOrNull!;
        env.tick();
        expect((await task(p.t2)).isDeleted, isTrue);
        final before = deleted.nodes.single;
        final revived = copyMapNode(
          before.after,
          revisionId: env.fresh(),
          updatedAt: env.clock.utcNow(),
          restore: true,
        );
        final r = await env.maps.commit(
          MapWriteBatch(
            ownerId: owner,
            queuedAt: env.clock.utcNow(),
            verifyOwner: () async => true,
            nodes: [
              MapChange(
                value: revived,
                operationId: env.fresh(),
                kind: ChangeKind.update,
                expectedRevisionId: before.after.revisionId,
              ),
            ],
          ),
        );
        expect(r.failureOrNull, isNull);
        expect((await task(p.t2)).isDeleted, isFalse);
      },
    );

    test('dragging and colors write the map only', () async {
      final before = await env.pendingCount();
      final projectBefore = await env.innerProjects.readItemsOf(
        owner,
        p.projectId,
      );
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.t1,
        x: 400,
        y: 300,
      );
      env.tick();
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.t1,
        appearance: const MapNodeAppearance(argb: 0xffff0000, icon: 'star'),
      );
      env.tick();
      await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.b1,
        priority: MindMapNodePriority.high,
      );
      expect(await env.pendingCount(), before + 3);
      expect(
        (await env.innerProjects.readItemsOf(
          owner,
          p.projectId,
        )).valueOrNull!.map((i) => i.updatedAt).toList(),
        projectBefore.valueOrNull!.map((i) => i.updatedAt).toList(),
      );
    });

    test('deleting the map writes nothing on the project', () async {
      final before = await env.pendingCount();
      final graph = (await env.innerMaps.readStoredGraph(
        ownerId: owner,
        mapId: p.mapId,
      )).valueOrNull!;
      final r = await env.mapCommands.deleteMap(
        mapId: p.mapId,
        confirmed: true,
      );
      expect(r.failureOrNull, isNull);
      expect(await env.pendingCount(), before + 1);
      expect((await task(p.t1)).isDeleted, isFalse);
      expect(
        (await env.innerProjects.readProject(
          owner,
          p.projectId,
        )).valueOrNull!.isDeleted,
        isFalse,
      );
      expect(graph.map.id, p.mapId);
      expect(await env.links.readLinks(owner), isEmpty);
    });

    test('a stale map undo after a project-side change is refused', () async {
      final seen = await p.node(p.t1);
      await env.taskCommands.editTask(
        EditTaskInput(taskId: p.t1, title: 'Renamed in project'),
      );
      env.tick();
      final stale = copyMapNode(
        seen,
        revisionId: env.fresh(),
        updatedAt: env.clock.utcNow(),
        title: 'Logo',
      );
      final r = await env.maps.commit(
        MapWriteBatch(
          ownerId: owner,
          queuedAt: env.clock.utcNow(),
          verifyOwner: () async => true,
          nodes: [
            MapChange(
              value: stale,
              operationId: env.fresh(),
              kind: ChangeKind.update,
              expectedRevisionId: seen.revisionId,
            ),
          ],
        ),
      );
      expect(r.failureOrNull, isNotNull);
      expect((await task(p.t1)).title, 'Renamed in project');
      expect((await p.node(p.t1)).title, 'Renamed in project');
    });
  });

  group('all or nothing', () {
    test(
      'a failed mirror write rolls both sides back (project side)',
      () async {
        final before = await env.picture(p.projectId, p.mapId);
        final pending = await env.pendingCount();
        env.hook.failAfter = 0; // the first project/item/map outbox write
        final r = await env.taskCommands.editTask(
          EditTaskInput(taskId: p.t1, title: 'X'),
        );
        // Task writes use the task store (no hook), so the failing write is the
        // mirrored map node: nothing may stay.
        expect(r.failureOrNull, isNotNull);
        env.hook.failAfter = null;
        expect(await env.picture(p.projectId, p.mapId), before);
        expect(await env.pendingCount(), pending);
      },
    );

    test('a failed mirror write rolls both sides back (map side)', () async {
      final before = await env.picture(p.projectId, p.mapId);
      final pending = await env.pendingCount();
      env.hook.failAfter = 1; // the map node write passes, the item write fails
      final r = await env.graphCommands.editNode(
        mapId: p.mapId,
        nodeId: p.b1,
        title: 'X',
      );
      expect(r.failureOrNull, isNotNull);
      env.hook.failAfter = null;
      expect(await env.picture(p.projectId, p.mapId), before);
      expect(await env.pendingCount(), pending);
    });
  });

  group('unlinked', () {
    test(
      'standalone tasks, free maps and unlinked projects write only themselves',
      () async {
        final free = await env.mapCommands.createMap(title: 'Free');
        env.tick();
        final unlinked = await Pair.make(env, linked: false);
        env.tick();
        final before = await env.pendingCount();
        final standalone = (await env.taskCommands.createTask(
          CreateTaskInput(title: 'Solo', scheduledDate: env.clock.localDate()),
        )).valueOrNull!;
        expect(await env.pendingCount(), before + 1);
        env.tick();
        await env.completionService.completeTask(standalone.id);
        expect(await env.pendingCount(), before + 2);
        env.tick();
        await env.graphCommands.addNode(
          mapId: free.valueOrNull!.id,
          kind: MindMapNodeKind.mainIdea,
          title: 'Idea',
          parentId: free.valueOrNull!.centralNodeId,
        );
        // The free map's own arrangement may move its ideas: map rows only.
        Future<int> nonMap() async =>
            (await env.database.rawScalar(
                  "SELECT count(*) FROM pending_changes WHERE entity_type NOT LIKE 'mind_map%'",
                ))
                as int;
        final rows = await nonMap();
        env.tick();
        await env.completionService.completeTask(unlinked.t1);
        expect(await nonMap(), rows + 1);
      },
    );
  });
}
