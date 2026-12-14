import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/features/mind_maps/application/map_remote_reader.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/data/map_reconciler.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/drift_project_sync_store.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/data/project_reconciler.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/data/task_reconciler.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import '../test/support/project_map_support.dart';
import '../test/support/tasks_test_support.dart';

const _owner = kTasksTestAccountA;

/// Projects US3, SC-006: two local sessions (two encrypted databases, one
/// account) exchange a linked project and map through an in-memory cloud. Ten
/// times both go offline, make random edits on both sides of the pair, then
/// reconnect. Every trial must end with both devices equal, nothing
/// duplicated or lost, and one XP award per finished task.
///
/// No staging and no hosted access: the cloud is a fake that keeps the newest
/// version of every record, as the server does.
///
/// Run locally on Windows:
/// `flutter test integration_test/projects_offline_sync_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ten offline trials with random edits on both sides of a pair '
      'end equal, nothing lost, XP once', (tester) async {
    final cloud = _Cloud();
    final a = await _Device.open(1, cloud);
    final b = await _Device.open(2, cloud);
    addTearDown(a.close);
    addTearDown(b.close);

    // Device A makes the pair: a project of two branches, tasks and a note,
    // converted to a map. Then both devices are the same.
    final base = DateTime.utc(2026, 12, 14, 8);
    a.env.clock.setUtc(base);
    b.env.clock.setUtc(base);
    final c = a.env.projectCommands;
    final project = (await c.create(name: 'إطلاق المنتج')).valueOrNull!;
    final projectId = project.id;
    final design = await _tick(a, () async {
      return (await c.addBranch(
        projectId: projectId,
        title: 'التصميم',
      )).valueOrNull!.id;
    });
    final build = await _tick(a, () async {
      return (await c.addBranch(
        projectId: projectId,
        title: 'التنفيذ',
      )).valueOrNull!.id;
    });
    for (final (title, branch) in [
      ('رسم الشعار', design),
      ('اختيار الألوان', design),
      ('بناء الشاشة الأولى', build),
      ('كتابة الاختبارات', build),
    ]) {
      await _tick(a, () async {
        expect(
          (await c.addTask(
            projectId: projectId,
            branchId: branch,
            title: title,
          )).failureOrNull,
          isNull,
        );
      });
    }
    await _tick(a, () async {
      expect(
        (await c.addNote(
          projectId: projectId,
          parentBranchId: design,
          text: 'نسأل سارة عن الألوان',
        )).failureOrNull,
        isNull,
      );
    });
    final made = await _tick(a, () async {
      return (await a.env.converter.mapFromProject(
        projectId,
        rtl: true,
      )).valueOrNull!;
    });
    final mapId = made;
    await _converge([a, b]);
    expect(await a.env.links.readLinks(_owner), {projectId: mapId});
    expect(await b.env.links.readLinks(_owner), {projectId: mapId});
    expect(
      await a.env.picture(projectId, mapId),
      await b.env.picture(projectId, mapId),
    );

    final everFinished = <String>{};
    for (var trial = 0; trial < 10; trial++) {
      final random = Random(7000 + trial);
      final start = base.add(Duration(hours: 2 + trial * 3));
      // Offline: each device edits its own copy, on either side of the pair.
      // The two clocks interleave, so the newest version is never a tie.
      var second = 0;
      for (var round = 0; round < 4; round++) {
        for (final device in [a, b]) {
          device.env.clock.setUtc(
            start.add(
              Duration(seconds: (second++) * 2 + (device == a ? 0 : 1)),
            ),
          );
          final done = await _randomEdit(
            device,
            projectId,
            mapId,
            random,
            'T$trial-${device.number}-$round',
          );
          everFinished.addAll(done);
        }
      }
      expect(await a.pendingCount(), greaterThan(0));
      expect(await b.pendingCount(), greaterThan(0));

      // Reconnect.
      await _converge([a, b]);
      final pa = await a.env.picture(projectId, mapId);
      final pb = await b.env.picture(projectId, mapId);
      expect(pb, pa, reason: 'trial $trial: the devices differ');
      expect(await a.pendingCount(), 0, reason: 'trial $trial');
      expect(await b.pendingCount(), 0, reason: 'trial $trial');
      await _expectPairWhole(a, projectId, mapId, 'trial $trial A');
      await _expectPairWhole(b, projectId, mapId, 'trial $trial B');
      // XP: one award per task that was ever finished, the same on both
      // devices and in the cloud.
      final awardsA = await _awardIds(a);
      final awardsB = await _awardIds(b);
      expect(awardsA, awardsB, reason: 'trial $trial: awards differ');
      expect(awardsA, cloud.awardIds, reason: 'trial $trial: cloud awards');
      expect(
        awardsA.length,
        everFinished.length,
        reason: 'trial $trial: one award per finished task',
      );
      expect(
        (await a.env.awards.watchAwards(_owner).first).fold<int>(
          0,
          (sum, award) => sum + award.amount,
        ),
        everFinished.length * kTaskCompletionXp,
      );
    }
    expect(everFinished.length, greaterThan(3));
    // The receipts prove the cloud saw real, distinct operations.
    expect(cloud.receiptCount, greaterThan(50));
  });
}

Future<T> _tick<T>(_Device device, Future<T> Function() action) async {
  device.env.tick();
  return action();
}

/// Runs the rounds a reconnect needs: upload both outboxes, pull on both,
/// then the repair passes (two complete passes), until nothing is pending.
Future<void> _converge(List<_Device> devices) async {
  for (var round = 0; round < 4; round++) {
    for (final device in devices) {
      await device.send();
    }
    for (final device in devices) {
      await device.receive();
    }
    var pending = 0;
    for (final device in devices) {
      pending += await device.pendingCount();
    }
    if (pending == 0 && round >= 1) return;
  }
}

/// One random edit on the project side or the map side; returns the ids of
/// the tasks it finished.
Future<Set<String>> _randomEdit(
  _Device d,
  String projectId,
  String mapId,
  Random random,
  String tag,
) async {
  final env = d.env;
  final finished = <String>{};
  final tasks = [
    for (final t in (await env.innerTasks.readProjectTasks(
      accountId: _owner,
      projectId: projectId,
    )).valueOrNull!)
      if (!t.isDeleted) t,
  ]..sort((x, y) => x.id.compareTo(y.id));
  final branches = [
    for (final i in (await env.innerProjects.readItemsOf(
      _owner,
      projectId,
    )).valueOrNull!)
      if (!i.isDeleted && i.isBranch) i,
  ]..sort((x, y) => x.id.compareTo(y.id));
  final graph = (await env.innerMaps.readStoredGraph(
    ownerId: _owner,
    mapId: mapId,
  )).valueOrNull!;
  final taskNodes = [
    for (final n in graph.nodes)
      if (!n.isDeleted && n.kind == MindMapNodeKind.task) n,
  ]..sort((x, y) => x.id.compareTo(y.id));
  final parents = [
    for (final n in graph.nodes)
      if (!n.isDeleted &&
          (n.kind == MindMapNodeKind.mainIdea ||
              n.kind == MindMapNodeKind.branch))
        n.id,
    graph.map.centralNodeId,
  ]..sort();

  T pick<T>(List<T> list) => list[random.nextInt(list.length)];
  final choice = random.nextInt(9);
  switch (choice) {
    case 0 when tasks.isNotEmpty:
      final r = await env.taskCommands.editTask(
        EditTaskInput(taskId: pick(tasks).id, title: 'مهمة $tag'),
      );
      expect(r.failureOrNull, isNull, reason: 'rename task $tag');
    case 1 when tasks.isNotEmpty:
      final task = pick(tasks);
      final r = task.isCompleted
          ? await env.completionService.reopenTask(task.id)
          : await env.completionService.completeTask(task.id);
      expect(r.failureOrNull, isNull, reason: 'tick task $tag');
      if (!task.isCompleted) finished.add(task.id);
    case 2:
      final r = await env.projectCommands.addTask(
        projectId: projectId,
        branchId: branches.isEmpty || random.nextBool()
            ? null
            : pick(branches).id,
        title: 'جديدة $tag',
      );
      expect(r.failureOrNull, isNull, reason: 'add task $tag');
    case 3:
      final r = await env.projectCommands.addBranch(
        projectId: projectId,
        title: 'فرع $tag',
      );
      expect(r.failureOrNull, isNull, reason: 'add branch $tag');
    case 4 when tasks.length > 3:
      final r = await env.projectCommands.deleteTask(pick(tasks).id);
      expect(r.failureOrNull, isNull, reason: 'delete task $tag');
    case 5 when taskNodes.isNotEmpty:
      final r = await env.graphCommands.editNode(
        mapId: mapId,
        nodeId: pick(taskNodes).id,
        title: 'فكرة $tag',
      );
      expect(r.failureOrNull, isNull, reason: 'rename idea $tag');
    case 6 when taskNodes.isNotEmpty:
      final node = pick(taskNodes);
      final completing = node.status != MindMapNodeStatus.completed;
      final r = await env.graphCommands.editNode(
        mapId: mapId,
        nodeId: node.id,
        status: completing
            ? MindMapNodeStatus.completed
            : MindMapNodeStatus.notStarted,
      );
      expect(r.failureOrNull, isNull, reason: 'tick idea $tag');
      if (completing) finished.add(node.id);
    case 7:
      final r = await env.graphCommands.addNode(
        mapId: mapId,
        kind: MindMapNodeKind.task,
        title: 'فكرة جديدة $tag',
        parentId: pick(parents),
      );
      expect(r.failureOrNull, isNull, reason: 'add idea $tag');
    case 8 when taskNodes.length > 3:
      final r = await env.graphCommands.deleteNode(
        mapId: mapId,
        nodeId: pick(taskNodes).id,
        confirmed: true,
      );
      expect(r.failureOrNull, isNull, reason: 'delete idea $tag');
    default:
      final r = await env.projectCommands.addTask(
        projectId: projectId,
        title: 'احتياطية $tag',
      );
      expect(r.failureOrNull, isNull, reason: 'fallback task $tag');
  }
  return finished;
}

/// Every live task has exactly one live idea and the other way round, and the
/// live branches have their ideas: nothing duplicated, nothing lost.
Future<void> _expectPairWhole(
  _Device d,
  String projectId,
  String mapId,
  String reason,
) async {
  final tasks = {
    for (final t in (await d.env.innerTasks.readProjectTasks(
      accountId: _owner,
      projectId: projectId,
    )).valueOrNull!)
      if (!t.isDeleted) t.id,
  };
  final items = (await d.env.innerProjects.readItemsOf(
    _owner,
    projectId,
  )).valueOrNull!;
  final branches = {
    for (final i in items)
      if (!i.isDeleted && i.isBranch) i.id,
  };
  final notes = {
    for (final i in items)
      if (!i.isDeleted && i.isNote) i.id,
  };
  final graph = (await d.env.innerMaps.readStoredGraph(
    ownerId: _owner,
    mapId: mapId,
  )).valueOrNull!;
  final live = graph.nodes.where((n) => !n.isDeleted).toList();
  final ids = live.map((n) => n.id).toList();
  expect(ids.toSet().length, ids.length, reason: '$reason: a repeated idea');
  Set<String> idsOf(bool Function(MindMapNode) test) => {
    for (final n in live)
      if (test(n)) n.id,
  };
  expect(
    idsOf((n) => n.kind == MindMapNodeKind.task),
    tasks,
    reason: '$reason: tasks and task ideas differ',
  );
  expect(
    idsOf(
      (n) =>
          n.kind == MindMapNodeKind.mainIdea ||
          n.kind == MindMapNodeKind.branch,
    ),
    branches,
    reason: '$reason: branches and branch ideas differ',
  );
  expect(
    idsOf((n) => n.kind == MindMapNodeKind.note),
    notes,
    reason: '$reason: notes and note ideas differ',
  );
}

Future<Set<String>> _awardIds(_Device d) async => {
  for (final award in await d.env.awards.watchAwards(_owner).first)
    award.sourceId,
};

/// One local session: its own encrypted database, ids and clock.
final class _Device {
  _Device._(this.number, this.env, this.cloud);

  final int number;
  final PairTestEnv env;
  final _Cloud cloud;

  static Future<_Device> open(int number, _Cloud cloud) async =>
      _Device._(number, await PairTestEnv.open(device: number), cloud);

  late final DriftLocalStore _outbox = DriftLocalStore(env.database);

  Future<void> close() => env.close();

  Future<int> pendingCount() async =>
      (await _outbox.readPendingChanges(_owner)).valueOrNull!.length;

  /// Uploads the outbox. A duplicate delivery must change nothing.
  Future<void> send() async {
    final pending = (await _outbox.readPendingChanges(_owner)).valueOrNull!;
    for (final change in pending) {
      cloud.apply(change);
      cloud.apply(change);
      expect(
        (await _outbox.acknowledgeChange(
          change.operationId,
          change.operationId,
          change.versionTimestamp,
        )).failureOrNull,
        isNull,
      );
    }
    for (final award in await env.awards.watchAwards(_owner).first) {
      cloud.addAward(award);
    }
  }

  /// A complete pull of projects, maps and tasks, the awards, then the
  /// repair of the pair after two complete passes in a row.
  Future<void> receive() async {
    final now = env.clock.utcNow;
    expect(
      (await ProjectReconciler(
            store: DriftProjectSyncStore(database: env.database),
            localStore: _outbox,
            detectedAt: now,
          ).reconcile(ownerId: _owner, remote: cloud.projectSnapshot()))
          .failureOrNull,
      isNull,
    );
    expect(
      (await MapReconciler(
        store: env.innerMaps,
        localStore: _outbox,
        detectedAt: now,
      ).reconcile(ownerId: _owner, remote: cloud.mapSnapshot())).failureOrNull,
      isNull,
    );
    expect(
      (await TaskReconciler(
            repository: env.innerTasks,
            localStore: _outbox,
            codec: const TaskPayloadCodec(),
            detectedAt: now,
          ).reconcile(
            accountId: _owner,
            remoteTasks: cloud.tasks.values.toList(),
          ))
          .failureOrNull,
      isNull,
    );
    for (final award in cloud.awards.values) {
      expect((await env.awards.applyRemoteAward(award)).failureOrNull, isNull);
    }
    expect((await env.reconciler.run(_owner)).failureOrNull, isNull);
    expect((await env.reconciler.run(_owner)).failureOrNull, isNull);
  }
}

/// Keeps the newest version of every record, like the server; operations are
/// idempotent per (account, operation id).
final class _Cloud {
  static const _maps = MapPayloadCodec();
  static const _projects = ProjectPayloadCodec();
  static const _tasks = TaskPayloadCodec();

  final Map<String, Task> tasks = {};
  final Map<String, Project> projects = {};
  final Map<String, ProjectItem> items = {};
  final Map<String, MindMap> mapRows = {};
  final Map<String, MindMapNode> nodes = {};
  final Map<String, ParentSlot> slots = {};
  final Map<String, SideLink> links = {};
  final Map<String, TaskCompletionAward> awards = {};
  final Map<String, String> _receipts = {};

  int get receiptCount => _receipts.length;
  Set<String> get awardIds => {for (final a in awards.values) a.sourceId};

  void addAward(TaskCompletionAward award) =>
      awards.putIfAbsent('${award.source}:${award.sourceId}', () => award);

  void apply(PendingChangeRecord change) {
    final receipt = '${change.accountId}:${change.operationId}';
    final old = _receipts[receipt];
    if (old != null) {
      if (old != change.serializedChange) {
        throw StateError(
          'operation identity collision: $receipt ${change.entityType} ${change.entityId}\n$old\n${change.serializedChange}',
        );
      }
      return;
    }
    _receipts[receipt] = change.serializedChange;
    final payload = change.serializedChange;
    switch (change.entityType) {
      case kTaskEntityType:
        final value = _tasks.decode(payload);
        _put(tasks, value.id, value, value.updatedAt, (e) => e.updatedAt);
      case kProjectEntityType:
        final value = _projects.decodeProject(payload);
        _put(projects, value.id, value, value.updatedAt, (e) => e.updatedAt);
      case kProjectItemEntityType:
        final value = _projects.decodeItem(payload);
        _put(items, value.id, value, value.updatedAt, (e) => e.updatedAt);
      case kMindMapEntityType:
        final value = _maps.decodeMap(payload);
        _put(mapRows, value.id, value, value.updatedAt, (e) => e.updatedAt);
      case kMindMapNodeEntityType:
        final value = _maps.decodeNode(payload);
        _put(
          nodes,
          '${value.mapId}:${value.id}',
          value,
          value.updatedAt,
          (e) => e.updatedAt,
        );
      case kMindMapParentSlotEntityType:
        final value = _maps.decodeParentSlot(payload);
        _put(
          slots,
          '${value.mapId}:${value.childNodeId}',
          value,
          value.updatedAt,
          (e) => e.updatedAt,
        );
      case kMindMapSideLinkEntityType:
        final value = _maps.decodeSideLink(payload);
        _put(
          links,
          '${value.mapId}:${value.id}',
          value,
          value.updatedAt,
          (e) => e.updatedAt,
        );
      default:
        throw StateError('unexpected entity ${change.entityType}');
    }
    // The change must be well formed JSON for the account that sent it.
    final decoded = jsonDecode(payload);
    if (decoded is Map && decoded['ownerId'] != null) {
      expect(decoded['ownerId'], change.accountId);
    }
  }

  static void _put<T>(
    Map<String, T> rows,
    String key,
    T incoming,
    DateTime at,
    DateTime Function(T) version,
  ) {
    final old = rows[key];
    if (old == null || at.isAfter(version(old))) rows[key] = incoming;
  }

  ProjectRemoteSnapshot projectSnapshot() =>
      ProjectRemoteSnapshot(projects: projects.values, items: items.values);

  MapRemoteSnapshot mapSnapshot() => MapRemoteSnapshot(
    maps: mapRows.values,
    nodes: nodes.values,
    parentSlots: slots.values,
    sideLinks: links.values,
    conflicts: const [],
  );
}
