/// A real encrypted database with the three Drift stores, the three mirroring
/// decorators, the converter, the links and the repair, for the 011 pair
/// tests. The decorators are the user path; the inner stores are what a
/// reader of the raw rows sees.
library;

import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/linked_pair_reconciler.dart';
import 'package:namma_project/features/project_map/application/mirroring_map_repository.dart';
import 'package:namma_project/features/project_map/application/mirroring_project_repository.dart';
import 'package:namma_project/features/project_map/application/mirroring_task_repository.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/data/drift_project_repository.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';

import 'foundation_test_support.dart';
import 'projects_store_support.dart';
import 'tasks_test_support.dart';

final class PairTestEnv {
  PairTestEnv._(this.path, this.database, this.hook, this.device);

  final TemporaryDatabasePath path;
  final FoundationDatabase database;

  /// Makes outbox writes of the project, item and map stores throw.
  final OutboxFailureHook hook;

  /// 0 for the ordinary single-device tests; another number gives a second
  /// device its own ids and operation ids, so two devices never collide.
  final int device;

  final TasksTestClock clock = TasksTestClock();
  final TasksTestIds ids = TasksTestIds();
  final ProjectsTestSession session = ProjectsTestSession(kTasksTestAccountA);
  int _fresh = 0;

  /// Fresh unique ids (revisions, operations, converter ids).
  String fresh() =>
      '0000000$device-0000-4000-9000-${(++_fresh).toRadixString(16).padLeft(12, '0')}';

  int _ops = 0;
  late final String Function() _taskId = device == 0 ? ids.nextTaskId : fresh;
  late final String Function() _operationId = device == 0
      ? ids.nextOperationId
      : () => 'device$device-op-${++_ops}';

  late final DriftTaskRepository innerTasks = DriftTaskRepository(
    database: database,
    codec: const TaskPayloadCodec(),
  );
  late final DriftProjectRepository innerProjects = DriftProjectRepository(
    database: database,
    tasks: innerTasks,
    beforeOutboxWrite: hook.call,
  );
  late final DriftMapRepository innerMaps = DriftMapRepository(
    database: database,
    codec: const MapPayloadCodec(),
    beforeOutboxWrite: hook.call,
  );
  late final DriftAwardLedger awards = DriftAwardLedger(database);
  late final DriftTaskCompletionUnitOfWork innerCompletions =
      DriftTaskCompletionUnitOfWork(
        database: database,
        tasks: innerTasks,
        awardLedger: awards,
      );
  late final PairStore store = PairStore(
    maps: innerMaps,
    mapReader: innerMaps,
    projects: innerProjects,
    projectRecords: innerProjects,
    taskRecords: innerTasks,
    completions: innerCompletions,
    session: session,
    transaction: innerTasks.runInTransaction,
  );
  late final MirroringTaskRepository tasks = MirroringTaskRepository(
    inner: innerTasks,
    store: store,
    nextId: fresh,
  );
  late final MirroringProjectRepository projects = MirroringProjectRepository(
    inner: innerProjects,
    store: store,
    nextId: fresh,
  );
  late final MirroringMapRepository maps = MirroringMapRepository(
    inner: innerMaps,
    store: store,
    nextId: fresh,
  );
  late final DriftTaskCompletionUnitOfWork completions =
      DriftTaskCompletionUnitOfWork(
        database: database,
        tasks: tasks,
        awardLedger: awards,
      );
  late final TaskCompletionService completionService = TaskCompletionService(
    repository: tasks,
    unitOfWork: completions,
    session: session,
    nowUtc: clock.utcNow,
    currentLocalDate: clock.localDate,
    nextOperationId: _operationId,
  );
  late final ProjectCommands projectCommands = ProjectCommands(
    repository: projects,
    session: session,
    nowUtc: clock.utcNow,
    nextId: _taskId,
    nextOperationId: _operationId,
  );
  late final TaskCommands taskCommands = TaskCommands(
    repository: tasks,
    session: session,
    nowUtc: clock.utcNow,
    nextTaskId: _taskId,
    nextOperationId: _operationId,
  );
  late final MapCommands mapCommands = MapCommands(
    repository: maps,
    session: session,
    nowUtc: clock.utcNow,
    nextId: fresh,
  );
  late final MapGraphCommands graphCommands = MapGraphCommands(
    repository: maps,
    session: session,
    nowUtc: clock.utcNow,
    nextId: fresh,
  );
  late final ProjectMapConverter converter = ProjectMapConverter(
    store: store,
    nowUtc: clock.utcNow,
    nextId: fresh,
  );
  late final ProjectMapLinks links = ProjectMapLinks(
    projects: innerProjects,
    maps: innerMaps,
  );
  late final LinkedPairReconciler reconciler = LinkedPairReconciler(
    store: store,
    links: links,
  );

  static Future<PairTestEnv> open({int device = 0}) async {
    final path = TemporaryDatabasePath();
    final database = await FoundationDatabase.openEncrypted(
      path: path.allocate(),
      key: List<int>.generate(32, (index) => 0x50 + index),
    );
    return PairTestEnv._(path, database, OutboxFailureHook(), device);
  }

  Future<void> close() async {
    await database.close();
    path.dispose();
  }

  void tick([Duration by = const Duration(seconds: 1)]) => clock.advance(by);

  Future<int> pendingCount() async =>
      (await database.rawScalar('SELECT count(*) FROM pending_changes')) as int;

  /// A compact picture of both sides, for before/after comparisons.
  Future<String> picture(String projectId, String mapId) async {
    const owner = kTasksTestAccountA;
    final items = (await innerProjects.readItemsOf(
      owner,
      projectId,
    )).valueOrNull!;
    final tasksOf = (await innerTasks.readProjectTasks(
      accountId: owner,
      projectId: projectId,
    )).valueOrNull!;
    final graph = (await innerMaps.readStoredGraph(
      ownerId: owner,
      mapId: mapId,
    )).valueOrNull!;
    final lines = <String>[
      for (final item in items)
        'item ${item.id} ${item.kind.name} ${item.title} ${item.parentBranchId} ${item.updatedAt.microsecondsSinceEpoch} ${item.deletedAt != null}',
      for (final task in tasksOf)
        'task ${task.id} ${task.title} ${task.placement?.branchId} ${task.isCompleted} ${task.updatedAt.microsecondsSinceEpoch} ${task.isDeleted}',
      for (final node in graph.nodes)
        'node ${node.id} ${node.kind.name} ${node.title} ${node.status.name} ${node.updatedAt.microsecondsSinceEpoch} ${node.isDeleted}',
      for (final slot in graph.parentSlots)
        'slot ${slot.childNodeId} ${slot.parentNodeId} ${slot.isDeleted}',
    ]..sort();
    return lines.join('\n');
  }

  Future<MindMapNode?> nodeOf(String mapId, String id) async {
    final graph = (await innerMaps.readStoredGraph(
      ownerId: kTasksTestAccountA,
      mapId: mapId,
    )).valueOrNull!;
    for (final node in graph.nodes) {
      if (node.id == id) return node;
    }
    return null;
  }
}
