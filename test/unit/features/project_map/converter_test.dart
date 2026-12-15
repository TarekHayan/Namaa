import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';

import '../../../support/project_map_support.dart';
import 'pair_fixture.dart';

void main() {
  late PairTestEnv env;
  setUp(() async => env = await PairTestEnv.open());
  tearDown(() => env.close());

  Future<({String map, String central})> freeMap([
    String title = 'Plan',
  ]) async {
    final map = (await env.mapCommands.createMap(title: title)).valueOrNull!;
    env.tick();
    return (map: map.id, central: map.centralNodeId);
  }

  Future<String> add(
    String map,
    MindMapNodeKind kind,
    String title,
    String? parent, {
    MindMapNodeStatus? status,
  }) async {
    final r = await env.graphCommands.addNode(
      mapId: map,
      kind: kind,
      title: title,
      parentId: parent,
      status: status ?? MindMapNodeStatus.notStarted,
    );
    expect(r.failureOrNull, isNull);
    env.tick();
    return r.valueOrNull!.nodes.first.after.id;
  }

  Future<int> awards() async =>
      (await env.awards.watchAwards(owner).first).length;

  group('map to project', () {
    test(
      'the three exceptions, order, loose ideas, XP once, map untouched',
      () async {
        final m = await freeMap();
        final a = await add(m.map, MindMapNodeKind.mainIdea, 'A', m.central);
        final a1 = await add(
          m.map,
          MindMapNodeKind.task,
          'a1',
          a,
          status: MindMapNodeStatus.completed,
        );
        final a2 = await add(m.map, MindMapNodeKind.branch, 'a2', a);
        final a2t = await add(m.map, MindMapNodeKind.task, 'a2t', a2);
        final b = await add(
          m.map,
          MindMapNodeKind.mainIdea,
          'B',
          m.central,
          status: MindMapNodeStatus.completed,
        ); // finished, nothing under
        final c = await add(
          m.map,
          MindMapNodeKind.mainIdea,
          'C',
          m.central,
        ); // empty branch
        final t = await add(
          m.map,
          MindMapNodeKind.task,
          'T',
          m.central,
        ); // has a task under
        // Seed a legacy task-under-task edge below the command layer.
        final now = env.clock.utcNow();
        final tUnder = env.fresh();
        final seeded = await env.innerMaps.commit(
          MapWriteBatch(
            ownerId: owner,
            queuedAt: now,
            verifyOwner: () async => true,
            nodes: [
              MapChange(
                value: MindMapNode(
                  ownerId: owner,
                  mapId: m.map,
                  id: tUnder,
                  kind: MindMapNodeKind.task,
                  title: 'tUnder',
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
                  mapId: m.map,
                  childNodeId: tUnder,
                  parentNodeId: t,
                  revisionId: env.fresh(),
                  updatedAt: now,
                ),
                operationId: env.fresh(),
                kind: ChangeKind.create,
              ),
            ],
          ),
        );
        expect(seeded.failureOrNull, isNull);
        env.tick();
        final u = await add(
          m.map,
          MindMapNodeKind.task,
          'U',
          m.central,
        ); // note under
        final note = await add(m.map, MindMapNodeKind.note, 'noteU', u);
        final loose = await add(m.map, MindMapNodeKind.task, 'loose', null);
        final before = await env.innerMaps.readStoredGraph(
          ownerId: owner,
          mapId: m.map,
        );
        final mapPending = await env.pendingCount();

        final r = await env.converter.projectFromMap(m.map);
        expect(r.failureOrNull, isNull);
        final pid = r.valueOrNull!;
        final tree = (await env.innerProjects.readTree(
          owner,
          pid,
        )).valueOrNull!;
        expect(tree.project.name, 'Plan');
        expect(tree.project.linkedMapId, m.map);
        expect(tree.branchById(a), isNotNull);
        expect(tree.branchById(a2), isNotNull);
        expect(tree.branchById(c), isNotNull);
        expect(
          tree.branchById(t),
          isNotNull,
          reason: 'task with work under it',
        );
        expect(
          tree.taskById(b)!.isCompleted,
          isTrue,
          reason: 'finished branch',
        );
        expect(tree.taskById(a1)!.isCompleted, isTrue);
        expect(tree.taskById(a2t)!.placement!.branchId, a2);
        expect(tree.taskById(tUnder)!.placement!.branchId, t);
        expect(tree.taskById(u), isNotNull);
        expect(tree.parentOf(note), isNull, reason: 'next to the task');
        expect(tree.taskById(loose)!.placement!.branchId, isNull);
        final top = tree.nodesIn(null).map((n) => n.id).toList();
        expect(top.indexOf(a) < top.indexOf(b), isTrue);
        expect(top.indexOf(u) < top.indexOf(note), isTrue);
        expect(top.indexOf(note), top.indexOf(u) + 1);
        expect(tree.nodesIn(a).map((n) => n.id).toList(), [a1, a2]);
        // XP once per finished task, none for the unfinished.
        expect(await awards(), 2);
        // The map is unchanged to look at.
        final after = await env.innerMaps.readStoredGraph(
          ownerId: owner,
          mapId: m.map,
        );
        expect(
          after.valueOrNull!.nodes.length,
          before.valueOrNull!.nodes.length,
        );
        expect((await env.pendingCount()) - mapPending, greaterThan(0));
        // A second call returns the same live project and writes nothing.
        final pending = await env.pendingCount();
        final again = await env.converter.projectFromMap(m.map);
        expect(again.valueOrNull, pid);
        expect(await env.pendingCount(), pending);
      },
    );

    test('100 ideas keep structure and order', () async {
      final m = await freeMap();
      final ids = <String>[];
      for (var i = 0; i < 100; i++) {
        ids.add(await add(m.map, MindMapNodeKind.task, 't$i', m.central));
      }
      final pid = (await env.converter.projectFromMap(m.map)).valueOrNull!;
      final tree = (await env.innerProjects.readTree(owner, pid)).valueOrNull!;
      expect(tree.nodesIn(null).map((n) => n.id).toList(), ids);
    });

    test('a failure in the middle leaves nothing', () async {
      final m = await freeMap();
      await add(m.map, MindMapNodeKind.mainIdea, 'A', m.central);
      await add(m.map, MindMapNodeKind.mainIdea, 'B', m.central);
      final pending = await env.pendingCount();
      env.hook.failAfter = 1;
      final r = await env.converter.projectFromMap(m.map);
      env.hook.failAfter = null;
      expect(r.failureOrNull, isNotNull);
      expect(await env.pendingCount(), pending);
      expect(
        (await env.innerProjects.readProject(
          owner,
          (await env.converter.projectFromMap(m.map)).valueOrNull!,
        )).valueOrNull,
        isNotNull,
      );
    });

    test('the same map on two devices makes the same project', () async {
      final other = await PairTestEnv.open();
      addTearDown(other.close);
      Future<String> build(PairTestEnv e) async {
        final map = (await e.mapCommands.createMap(title: 'Plan')).valueOrNull!;
        e.tick();
        await e.graphCommands.addNode(
          mapId: map.id,
          kind: MindMapNodeKind.task,
          title: 'x',
          parentId: map.centralNodeId,
        );
        return (await e.converter.projectFromMap(map.id)).valueOrNull!;
      }

      expect(await build(env), await build(other));
    });

    test(
      'a task finished before earns no second award when converted again',
      () async {
        final m = await freeMap();
        final t = await add(m.map, MindMapNodeKind.task, 'T', m.central);
        final p0 = (await env.converter.projectFromMap(m.map)).valueOrNull!;
        await env.completionService.completeTask(t);
        env.tick();
        expect(await awards(), 1);
        await env.projectCommands.delete(p0);
        env.tick();
        final p1 = (await env.converter.projectFromMap(m.map)).valueOrNull!;
        expect(p1, p0);
        final task = (await env.innerTasks.readTask(
          accountId: owner,
          taskId: t,
        )).valueOrNull!;
        expect(task.isDeleted, isFalse);
        expect(task.placement!.projectId, p0);
        expect(task.isCompleted, isTrue);
        expect(await awards(), 1);
      },
    );

    test('a finished idea with no earlier award earns once', () async {
      final m = await freeMap();
      await add(
        m.map,
        MindMapNodeKind.task,
        'T',
        m.central,
        status: MindMapNodeStatus.completed,
      );
      await env.converter.projectFromMap(m.map);
      expect(await awards(), 1);
    });
  });

  group('project to map', () {
    test(
      'structure, finished, order, default colors, arranged, existing',
      () async {
        final p = await Pair.make(env, linked: false);
        await env.completionService.completeTask(p.t1);
        env.tick();
        final r = await env.converter.mapFromProject(p.projectId, rtl: true);
        expect(r.failureOrNull, isNull);
        final graph = (await env.innerMaps.readStoredGraph(
          ownerId: owner,
          mapId: r.valueOrNull!,
        )).valueOrNull!;
        MindMapNode n(String id) => graph.nodes.firstWhere((x) => x.id == id);
        expect(graph.map.title, 'Launch');
        expect(n(p.b1).kind, MindMapNodeKind.mainIdea);
        expect(n(p.t1).kind, MindMapNodeKind.task);
        expect(n(p.t1).status, MindMapNodeStatus.completed);
        expect(n(p.n1).kind, MindMapNodeKind.note);
        expect(n(p.t2).appearance.colorChosen, isFalse);
        expect(
          graph.nodes.map((x) => '${x.x},${x.y}').toSet().length,
          greaterThan(2),
        );
        expect(n(p.b1).createdAt.isBefore(n(p.t2).createdAt), isTrue);
        final project = (await env.innerProjects.readProject(
          owner,
          p.projectId,
        )).valueOrNull!;
        expect(project.linkedMapId, r.valueOrNull);
        final pending = await env.pendingCount();
        expect(
          (await env.converter.mapFromProject(
            p.projectId,
            rtl: true,
          )).valueOrNull,
          r.valueOrNull,
        );
        expect(await env.pendingCount(), pending);
        expect(ProjectNodeKind.values, isNotEmpty);
      },
    );

    test('a failure leaves nothing, and two devices agree on ids', () async {
      final p = await Pair.make(env, linked: false);
      final pending = await env.pendingCount();
      env.hook.failAfter = 2;
      final r = await env.converter.mapFromProject(p.projectId, rtl: false);
      env.hook.failAfter = null;
      expect(r.failureOrNull, isNotNull);
      expect(await env.pendingCount(), pending);
      expect(
        (await env.innerProjects.readProject(
          owner,
          p.projectId,
        )).valueOrNull!.linkedMapId,
        isNull,
      );

      final other = await PairTestEnv.open();
      addTearDown(other.close);
      final q = await Pair.make(other, linked: false);
      expect(q.projectId, p.projectId);
      expect(
        (await env.converter.mapFromProject(
          p.projectId,
          rtl: false,
        )).valueOrNull,
        (await other.converter.mapFromProject(
          q.projectId,
          rtl: false,
        )).valueOrNull,
      );
    });
  });

  group('links', () {
    test('live pairs only; the older project keeps a shared map', () async {
      final p = await Pair.make(env);
      expect(await env.links.readLinks(owner), {p.projectId: p.mapId});
      // A second project naming the same map is an ordinary project.
      env.tick();
      final second = (await env.projectCommands.create(
        name: 'Copy',
      )).valueOrNull!;
      final linked = second.copyWith(
        linkedMapId: p.mapId,
        updatedAt: env.clock.utcNow().add(const Duration(seconds: 5)),
      );
      await env.innerProjects.commit(_batch(env, linked));
      expect(await env.links.readLinks(owner), {p.projectId: p.mapId});
      await env.projectCommands.delete(p.projectId);
      expect(await env.links.readLinks(owner), {second.id: p.mapId});
    });
  });
}

ProjectWriteBatch _batch(PairTestEnv env, Project project) => ProjectWriteBatch(
  ownerId: owner,
  verifyOwner: () async => true,
  projects: [
    ProjectChange(
      value: project,
      operationId: env.fresh(),
      kind: ChangeKind.update,
      queuedAt: project.updatedAt,
    ),
  ],
);
