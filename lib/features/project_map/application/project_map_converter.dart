import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/map_side_planner.dart';
import 'package:namma_project/features/project_map/application/pair_identity.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_order.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Turns a map into a project and a project into a map (FR-022, User Story 3),
/// all or nothing. Both return the live counterpart when there already is one.
///
/// The records of the two sides share ids (research R6), the new project or
/// map has an id every device computes the same way (research R8), and one
/// local transaction writes everything, so a failure leaves nothing behind.
/// The converter writes through the inner stores, so the mirroring decorators
/// never see a conversion.
final class ProjectMapConverter {
  ProjectMapConverter({
    required PairStore store,
    InstantProvider? nowUtc,
    IdProvider? nextId,
  }) : _store = store,
       _nowUtc = nowUtc ?? systemUtcNow,
       _nextId = nextId ?? newUuidV4;

  final PairStore _store;
  final InstantProvider _nowUtc;
  final IdProvider _nextId;

  static const String conflictKey = 'project_map.error.conversion_conflict';

  /// The project made from [mapId]: the live linked project when there is
  /// one, otherwise a new project linked to the map.
  Future<AppResult<String>> projectFromMap(
    String mapId, {
    String? expectedOwnerId,
  }) async {
    final owner = await _owner(expectedOwnerId);
    if (owner.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final ownerId = owner.valueOrNull!;
    return _store.transaction<String>(() async {
      try {
        return await _projectFromMap(ownerId, mapId);
      } on ArgumentError catch (error) {
        return AppResult<String>.failure(
          _failure(
            AppFailureCategory.validation,
            'project_map.error.invalid',
            cause: error.name,
          ),
        );
      } on StateError catch (error) {
        return AppResult<String>.failure(
          _failure(
            AppFailureCategory.validation,
            'project_map.error.invalid',
            cause: error.message,
          ),
        );
      }
    });
  }

  Future<AppResult<String>> _projectFromMap(String owner, String mapId) async {
    final read = await _store.mapReader.readStoredGraph(
      ownerId: owner,
      mapId: mapId,
    );
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final graph = read.valueOrNull;
    if (graph == null || graph.map.isDeleted) {
      return AppResult.failure(
        _failure(AppFailureCategory.notFound, 'project_map.error.not_found'),
      );
    }
    final holders = await _store.projectRecords.readLiveProjectsLinkedTo(
      owner,
      mapId,
    );
    if (holders.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (holders.valueOrNull!.isNotEmpty) {
      return AppResult.success(holders.valueOrNull!.first.id);
    }
    // A project deleted earlier comes back (research R8): the newest deletion
    // wins. Otherwise the first id of the sequence no record uses.
    final gone = await _store.projectRecords.readDeletedProjectsLinkedTo(
      owner,
      mapId,
    );
    if (gone.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final revived = gone.valueOrNull!.firstOrNull;
    final String projectId;
    if (revived != null) {
      projectId = revived.id;
    } else {
      var n = 0;
      while (true) {
        final stored = await _store.projects.readProject(
          owner,
          projectIdForMap(mapId, n),
        );
        if (stored.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        if (stored.valueOrNull == null) break;
        n++;
      }
      projectId = projectIdForMap(mapId, n);
    }

    // --- classify the ideas ------------------------------------------------
    final central = graph.nodes.firstWhere(
      (node) => node.id == graph.map.centralNodeId,
    );
    final live = <String, MindMapNode>{
      for (final node in graph.nodes)
        if (!node.isDeleted && node.kind != MindMapNodeKind.central)
          node.id: node,
    };
    final parentOf = <String, String>{
      for (final slot in graph.parentSlots)
        if (!slot.isDeleted &&
            live.containsKey(slot.childNodeId) &&
            (slot.parentNodeId == central.id ||
                live.containsKey(slot.parentNodeId)))
          slot.childNodeId: slot.parentNodeId,
    };
    final childrenOf = <String, List<String>>{};
    for (final entry in parentOf.entries) {
      childrenOf.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
    }
    bool holdsWork(String id) => (childrenOf[id] ?? const <String>[]).any(
      (child) => switch (live[child]!.kind) {
        MindMapNodeKind.task ||
        MindMapNodeKind.branch ||
        MindMapNodeKind.mainIdea => true,
        _ => false,
      },
    );
    // The three exceptions of data-model.md, "Pair matching".
    final records = <String, _Record>{};
    for (final node in live.values) {
      records[node.id] = switch (node.kind) {
        MindMapNodeKind.note => _Record.note,
        MindMapNodeKind.task =>
          holdsWork(node.id) ? _Record.branch : _Record.task,
        _ =>
          node.status == MindMapNodeStatus.completed && !holdsWork(node.id)
              ? _Record.task
              : _Record.branch,
      };
    }
    // Where each record hangs: the nearest branch above it, else the top
    // level. A task or a note holds nothing, so what sits under one goes next
    // to it, and a loose idea sits at the top level.
    final parentBranch = <String, String?>{};
    for (final id in live.keys) {
      final seen = <String>{id};
      String? found;
      var cursor = id;
      while (true) {
        final up = parentOf[cursor];
        if (up == null || up == central.id || !seen.add(up)) break;
        if (records[up] == _Record.branch) {
          found = up;
          break;
        }
        cursor = up;
      }
      parentBranch[id] = found;
    }
    // Order: siblings by creation time (the map's own order), then id.
    int byCreation(String a, String b) {
      final byTime = live[a]!.createdAt.compareTo(live[b]!.createdAt);
      return byTime != 0 ? byTime : a.compareTo(b);
    }

    final keys = <String, double>{};
    final groups = <String?, List<String>>{};
    final displaced = <String>[];
    for (final id in live.keys) {
      final direct = parentOf[id];
      final isDisplaced =
          direct != null &&
          direct != central.id &&
          records[direct] != _Record.branch;
      if (isDisplaced) {
        displaced.add(id);
      } else {
        groups.putIfAbsent(parentBranch[id], () => <String>[]).add(id);
      }
    }
    for (final list in groups.values) {
      list.sort(byCreation);
      for (final (index, id) in list.indexed) {
        keys[id] = ProjectOrder.step * (index + 1);
      }
    }
    int depth(String id) {
      var count = 0;
      var cursor = id;
      final seen = <String>{};
      while (parentOf[cursor] != null && seen.add(cursor)) {
        cursor = parentOf[cursor]!;
        count++;
      }
      return count;
    }

    displaced.sort((a, b) {
      final byDepth = depth(a).compareTo(depth(b));
      return byDepth != 0 ? byDepth : byCreation(a, b);
    });
    final beside = <String, List<String>>{};
    for (final id in displaced) {
      beside.putIfAbsent(parentOf[id]!, () => <String>[]).add(id);
    }
    for (final id in displaced) {
      final anchor = parentOf[id]!;
      final siblings = beside[anchor]!;
      final base = keys[anchor] ?? ProjectOrder.step;
      keys[id] =
          base +
          ProjectOrder.step /
              (siblings.length + 1) *
              (siblings.indexOf(id) + 1);
    }

    // --- build the records -------------------------------------------------
    final now = _nowUtc();
    final project = revived == null
        ? Project.create(
            id: projectId,
            accountId: owner,
            name: central.title,
            description: graph.map.description,
            linkedMapId: mapId,
            createdAt: now,
          )
        : revived.copyWith(
            name: central.title,
            description: graph.map.description,
            linkedMapId: mapId,
            updatedAt: advancedVersionInstant(now, revived.updatedAt),
            deletedAt: null,
          );
    final items = <ProjectChange<ProjectItem>>[];
    final taskRequests = <TaskWriteRequest>[];
    final completions = <Task>[];
    final ordered = live.keys.toList()..sort();
    for (final id in ordered) {
      final node = live[id]!;
      final record = records[id]!;
      final parent = parentBranch[id];
      final key = keys[id]!;
      if (record == _Record.task) {
        final stored = await _store.projects.readTask(owner, id);
        if (stored.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        final old = stored.valueOrNull;
        final wantsDone = node.status == MindMapNodeStatus.completed;
        final Task version;
        if (old == null) {
          version = Task.create(
            id: id,
            accountId: owner,
            title: node.title,
            description: node.description,
            scheduledDate: null,
            createdAt: now,
            placement: TaskPlacement(
              projectId: projectId,
              branchId: parent,
              sortKey: key,
            ),
          );
          taskRequests.add(
            TaskWriteRequest(
              task: version,
              operationId: _nextId(),
              kind: ChangeKind.create,
              queuedAt: now,
            ),
          );
        } else if (!old.isDeleted && old.placement?.projectId != projectId) {
          // A live task of another project with this id: it cannot move.
          return AppResult.failure(
            _failure(AppFailureCategory.validation, conflictKey),
          );
        } else {
          // A deleted task comes back as a newer version, under the project:
          // the one move a task may make (research R8). A live task of this
          // same project (a project that came back) takes the map's facts.
          final at = advancedVersionInstant(now, old.updatedAt);
          version = Task.restore(
            id: old.id,
            accountId: owner,
            title: node.title,
            description: node.description,
            scheduledDate: old.scheduledDate,
            scheduledTime: old.scheduledTime,
            targetDeadline: old.targetDeadline,
            targetDeadlineUtcOffsetMinutes: old.targetDeadlineUtcOffsetMinutes,
            category: old.category,
            quadrant: old.quadrant,
            estimatedDurationMinutes: old.estimatedDurationMinutes,
            focusPlan: old.focusPlan,
            placement: TaskPlacement(
              projectId: projectId,
              branchId: parent,
              sortKey: key,
            ),
            completedAt: old.completedAt,
            completionChangedAt: old.completionChangedAt,
            createdAt: old.createdAt,
            updatedAt: at,
          );
          taskRequests.add(
            TaskWriteRequest(
              task: version,
              operationId: _nextId(),
              kind: ChangeKind.update,
              queuedAt: at,
            ),
          );
        }
        if (wantsDone != version.isCompleted) {
          final at = version.updatedAt.add(const Duration(microseconds: 1));
          completions.add(
            wantsDone ? version.complete(at) : version.reopen(at),
          );
        }
      } else {
        final stored = await _store.projects.readItem(owner, id);
        if (stored.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        final old = stored.valueOrNull;
        final kind = record == _Record.note
            ? ProjectItemKind.note
            : ProjectItemKind.branch;
        if (old != null) {
          // An item never changes its project or its kind, so one of another
          // project, or a deleted branch that is now a note (or the reverse),
          // cannot be brought back under this id.
          if (old.projectId != projectId || old.kind != kind) {
            return AppResult.failure(
              _failure(AppFailureCategory.validation, conflictKey),
            );
          }
          final at = advancedVersionInstant(now, old.updatedAt);
          items.add(
            ProjectChange(
              value: old.copyWith(
                title: node.title,
                parentBranchId: parent,
                sortKey: key,
                updatedAt: at,
                deletedAt: null,
              ),
              operationId: _nextId(),
              kind: ChangeKind.update,
              queuedAt: at,
            ),
          );
        } else {
          items.add(
            ProjectChange(
              value: ProjectItem.create(
                id: id,
                accountId: owner,
                projectId: projectId,
                kind: kind,
                title: node.title,
                parentBranchId: parent,
                sortKey: key,
                createdAt: now,
              ),
              operationId: _nextId(),
              kind: ChangeKind.create,
              queuedAt: now,
            ),
          );
        }
      }
    }
    if (revived != null) {
      // What the map no longer has stays deleted.
      final itemsRead = await _store.projectRecords.readItemsOf(
        owner,
        projectId,
      );
      if (itemsRead.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final tasksRead = await _store.taskRecords.readProjectTasks(
        accountId: owner,
        projectId: projectId,
      );
      if (tasksRead.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      for (final item in itemsRead.valueOrNull!) {
        if (item.isDeleted || live.containsKey(item.id)) continue;
        final at = advancedVersionInstant(now, item.updatedAt);
        items.add(
          ProjectChange(
            value: item.markDeleted(at),
            operationId: _nextId(),
            kind: ChangeKind.delete,
            queuedAt: at,
          ),
        );
      }
      for (final task in tasksRead.valueOrNull!) {
        if (task.isDeleted || live.containsKey(task.id)) continue;
        final at = advancedVersionInstant(now, task.updatedAt);
        taskRequests.add(
          TaskWriteRequest(
            task: task.markDeleted(at),
            operationId: _nextId(),
            kind: ChangeKind.delete,
            queuedAt: at,
          ),
        );
      }
    }
    // One batch: tasks, items, then the project row (contracts/projects-sync.md).
    final saved = await _store.projects.commit(
      ProjectWriteBatch(
        ownerId: owner,
        verifyOwner: () => _store.stillOwner(owner),
        projects: [
          ProjectChange(
            value: project,
            operationId: _nextId(),
            kind: revived == null ? ChangeKind.create : ChangeKind.update,
            queuedAt: project.updatedAt,
          ),
        ],
        items: items,
        tasks: taskRequests,
      ),
    );
    if (saved.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    for (final task in completions) {
      final done = await _store.completions.commit(
        TaskCompletionCommit.of(task, operationId: _nextId()),
      );
      if (done.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
    }
    return AppResult.success(projectId);
  }

  /// The map made from [projectId], arranged for the text direction [rtl]:
  /// the live linked map when there is one, otherwise a new map.
  Future<AppResult<String>> mapFromProject(
    String projectId, {
    required bool rtl,
    String? expectedOwnerId,
  }) async {
    final owner = await _owner(expectedOwnerId);
    if (owner.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final ownerId = owner.valueOrNull!;
    return _store.transaction<String>(() async {
      try {
        return await _mapFromProject(ownerId, projectId, rtl);
      } on ArgumentError catch (error) {
        return AppResult<String>.failure(
          _failure(
            AppFailureCategory.validation,
            'project_map.error.invalid',
            cause: error.name,
          ),
        );
      } on StateError catch (error) {
        return AppResult<String>.failure(
          _failure(
            AppFailureCategory.validation,
            'project_map.error.invalid',
            cause: error.message,
          ),
        );
      }
    });
  }

  Future<AppResult<String>> _mapFromProject(
    String owner,
    String projectId,
    bool rtl,
  ) async {
    final read = await _store.projects.readProject(owner, projectId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final project = read.valueOrNull;
    if (project == null || project.isDeleted) {
      return AppResult.failure(
        _failure(AppFailureCategory.notFound, 'project_map.error.not_found'),
      );
    }
    final linked = project.linkedMapId;
    if (linked != null) {
      final stored = await _store.mapReader.readStoredGraph(
        ownerId: owner,
        mapId: linked,
      );
      if (stored.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final graph = stored.valueOrNull;
      if (graph != null && !graph.map.isDeleted) {
        final holders = await _store.projectRecords.readLiveProjectsLinkedTo(
          owner,
          linked,
        );
        if (holders.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        if (holders.valueOrNull!.isEmpty ||
            holders.valueOrNull!.first.id == projectId) {
          return AppResult.success(linked);
        }
      }
    }
    var n = 0;
    String? adopt;
    while (true) {
      final id = mapIdForProject(projectId, n);
      final stored = await _store.mapReader.readStoredGraph(
        ownerId: owner,
        mapId: id,
      );
      if (stored.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final graph = stored.valueOrNull;
      if (graph == null) break;
      if (!graph.map.isDeleted) {
        // Made from this project on another device; link to it.
        adopt = id;
        break;
      }
      n++;
    }
    if (adopt != null) {
      final linkedNow = await _link(project, adopt, owner);
      return linkedNow.failureOrNull == null
          ? AppResult.success(adopt)
          : AppResult.failure(linkedNow.failureOrNull!);
    }
    final mapId = mapIdForProject(projectId, n);
    final itemsRead = await _store.projectRecords.readItemsOf(owner, projectId);
    if (itemsRead.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final tasksRead = await _store.taskRecords.readProjectTasks(
      accountId: owner,
      projectId: projectId,
    );
    if (tasksRead.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final tree = ProjectTree.build(
      project: project,
      items: itemsRead.valueOrNull!,
      tasks: tasksRead.valueOrNull!,
    );
    final now = _nowUtc();
    final centralId = centralIdForMap(mapId);
    final map = MindMap(
      ownerId: owner,
      id: mapId,
      title: project.name,
      description: project.description,
      centralNodeId: centralId,
      revisionId: _nextId(),
      createdAt: now,
      updatedAt: now,
    );
    final settings = map.settings;
    final nodes = <MindMapNode>[
      MindMapNode(
        ownerId: owner,
        mapId: mapId,
        id: centralId,
        kind: MindMapNodeKind.central,
        title: project.name,
        x: 0,
        y: 0,
        appearance: settings.defaultNode,
        revisionId: _nextId(),
        createdAt: now,
        updatedAt: now,
      ),
    ];
    final slots = <ParentSlot>[];
    var tick = 0;
    void visit(String? branchId, String parentNodeId) {
      for (final row in tree.nodesIn(branchId)) {
        tick++;
        final at = now.add(Duration(microseconds: tick));
        final task = row.task;
        final done = task?.isCompleted ?? false;
        nodes.add(
          MindMapNode(
            ownerId: owner,
            mapId: mapId,
            id: row.id,
            kind: switch (row.kind) {
              ProjectNodeKind.task => MindMapNodeKind.task,
              ProjectNodeKind.note => MindMapNodeKind.note,
              ProjectNodeKind.branch =>
                branchId == null
                    ? MindMapNodeKind.mainIdea
                    : MindMapNodeKind.branch,
            },
            title: row.item?.title ?? task!.title,
            description: task?.description,
            x: 0,
            y: 0,
            status: done
                ? MindMapNodeStatus.completed
                : MindMapNodeStatus.notStarted,
            statusChangedAt: done ? at : null,
            appearance: MapSidePlanner.unchosenAppearance(settings.defaultNode),
            revisionId: _nextId(),
            createdAt: at,
            updatedAt: at,
          ),
        );
        slots.add(
          ParentSlot(
            ownerId: owner,
            mapId: mapId,
            childNodeId: row.id,
            parentNodeId: parentNodeId,
            appearance: settings.defaultConnection,
            revisionId: _nextId(),
            updatedAt: at,
          ),
        );
        if (row.kind == ProjectNodeKind.branch) visit(row.id, row.id);
      }
    }

    visit(null, centralId);
    final positions = MapLayoutEngine.place(
      MapGraph(map: map, nodes: nodes, parentSlots: slots, sideLinks: const []),
      layout: settings.layout,
      spacing: settings.spacing,
      rtl: rtl,
    );
    final placed = [
      for (final node in nodes)
        positions[node.id] == null
            ? node
            : copyMapNode(
                node,
                revisionId: node.revisionId,
                updatedAt: node.updatedAt,
                x: positions[node.id]!.x,
                y: positions[node.id]!.y,
              ),
    ];
    final saved = await _store.maps.commit(
      MapWriteBatch(
        ownerId: owner,
        queuedAt: now,
        verifyOwner: () => _store.stillOwner(owner),
        maps: [
          MapChange(
            value: map,
            operationId: _nextId(),
            kind: ChangeKind.create,
          ),
        ],
        nodes: [
          for (final node in placed)
            MapChange(
              value: node,
              operationId: _nextId(),
              kind: ChangeKind.create,
            ),
        ],
        parentSlots: [
          for (final slot in slots)
            MapChange(
              value: slot,
              operationId: _nextId(),
              kind: ChangeKind.create,
            ),
        ],
      ),
    );
    if (saved.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final linkedNow = await _link(project, mapId, owner);
    return linkedNow.failureOrNull == null
        ? AppResult.success(mapId)
        : AppResult.failure(linkedNow.failureOrNull!);
  }

  Future<AppResult<void>> _link(
    Project project,
    String mapId,
    String owner,
  ) async {
    if (project.linkedMapId == mapId) return const AppResult.success(null);
    final at = advancedVersionInstant(_nowUtc(), project.updatedAt);
    return _store.projects.commit(
      ProjectWriteBatch(
        ownerId: owner,
        verifyOwner: () => _store.stillOwner(owner),
        projects: [
          ProjectChange(
            value: project.copyWith(linkedMapId: mapId, updatedAt: at),
            operationId: _nextId(),
            kind: ChangeKind.update,
            queuedAt: at,
          ),
        ],
      ),
    );
  }

  Future<AppResult<String>> _owner(String? expected) async {
    final context = await _store.session.obtainSyncContext();
    final owner = context.valueOrNull?.accountId;
    if (owner == null || (expected != null && expected != owner)) {
      return AppResult.failure(
        _failure(AppFailureCategory.authorization, 'project_map.error.account'),
      );
    }
    return AppResult.success(owner);
  }

  AppFailure _failure(
    AppFailureCategory category,
    String key, {
    String? cause,
  }) => AppFailure.recoverable(
    category: category,
    messageKey: key,
    occurredAt: _nowUtc(),
    technicalCause: cause,
  );
}

enum _Record { branch, task, note }
