import 'package:drift/drift.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_records_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Encrypted Drift store of projects, branches and notes. Task records of a
/// batch go through the injected [TaskRepository]; a batch and every outbox
/// row commit or roll back together.
final class DriftProjectRepository
    implements ProjectRepository, ProjectRecordsPort {
  DriftProjectRepository({
    required FoundationDatabase database,
    required TaskRepository tasks,
    ProjectPayloadCodec codec = const ProjectPayloadCodec(),
    this.beforeOutboxWrite,
  }) : _db = database,
       _tasks = tasks,
       _codec = codec;

  final FoundationDatabase _db;
  final TaskRepository _tasks;
  final ProjectPayloadCodec _codec;

  /// Test hook: runs before each project or item outbox row is written.
  final Future<void> Function()? beforeOutboxWrite;

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) async {
    try {
      return await _db.transaction(() async {
        final result = await action();
        if (result.failureOrNull case final failure?) {
          throw _BatchFailure(failure);
        }
        return result;
      });
    } on _BatchFailure catch (error) {
      return AppResult<T>.failure(error.failure);
    } catch (error) {
      return AppResult<T>.failure(_failure(error));
    }
  }

  // --- reads ---------------------------------------------------------------

  @override
  Stream<List<Project>> watchProjects(String ownerId) =>
      (_db.select(_db.projects)
            ..where((t) => t.accountId.equals(ownerId) & t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.projectId),
            ]))
          .watch()
          .map((rows) => List.unmodifiable(_projects(rows)));

  Stream<T> _watchAll<T>(Future<T> Function() read) => _db
      .customSelect(
        // Drift shares one stream per SQL text, whatever `readsFrom` says, so
        // each watcher of another table set needs its own text.
        'SELECT 1 /* project trees */',
        readsFrom: {_db.projects, _db.projectItems, _db.taskRecords},
      )
      .watch()
      .asyncMap((_) => read());

  @override
  Stream<ProjectTree?> watchTree(String ownerId, String projectId) =>
      _watchAll(() async {
        final trees = await _trees(ownerId, only: projectId);
        return trees.isEmpty ? null : trees.first;
      });

  @override
  Stream<List<ProjectTree>> watchTrees(String ownerId) =>
      _watchAll(() => _trees(ownerId));

  @override
  Stream<ProjectNameIndex> watchNameIndex(String ownerId) => _db
      .customSelect(
        'SELECT 1 /* project names */',
        readsFrom: {_db.projects, _db.projectItems},
      )
      .watch()
      .asyncMap((_) => _nameIndex(ownerId));

  @override
  Future<AppResult<ProjectNameIndex>> readNameIndex(String ownerId) =>
      _guard(() => _nameIndex(ownerId));

  Future<ProjectNameIndex> _nameIndex(String ownerId) async {
    final projectRows = await (_db.select(
      _db.projects,
    )..where((t) => t.accountId.equals(ownerId) & t.deletedAt.isNull())).get();
    final itemRows =
        await (_db.select(_db.projectItems)..where(
              (t) =>
                  t.accountId.equals(ownerId) &
                  t.deletedAt.isNull() &
                  t.kind.equals(ProjectItemKind.branch.name),
            ))
            .get();
    return ProjectNameIndex(
      projects: {for (final row in projectRows) row.projectId: row.name},
      branches: {for (final row in itemRows) row.itemId: row.title},
    );
  }

  @override
  Future<AppResult<ProjectTree?>> readTree(String ownerId, String projectId) =>
      _guard(() async {
        final trees = await _trees(ownerId, only: projectId);
        return trees.isEmpty ? null : trees.first;
      });

  /// Live trees of the owner, read in one local transaction so a stream never
  /// sees projects, items and tasks from different moments of one write.
  Future<List<ProjectTree>> _trees(String ownerId, {String? only}) =>
      _db.transaction(() async {
        final projectRows =
            await (_db.select(_db.projects)
                  ..where(
                    (t) =>
                        t.accountId.equals(ownerId) &
                        t.deletedAt.isNull() &
                        (only == null
                            ? const Constant(true)
                            : t.projectId.equals(only)),
                  )
                  ..orderBy([
                    (t) => OrderingTerm.asc(t.createdAt),
                    (t) => OrderingTerm.asc(t.projectId),
                  ]))
                .get();
        if (projectRows.isEmpty) return const <ProjectTree>[];
        final itemRows =
            await (_db.select(_db.projectItems)..where(
                  (t) =>
                      t.accountId.equals(ownerId) &
                      t.deletedAt.isNull() &
                      (only == null
                          ? const Constant(true)
                          : t.projectId.equals(only)),
                ))
                .get();
        final tasks = await _tasks.watchProjectTasks(ownerId).first;
        final itemsByProject = <String, List<ProjectItem>>{};
        for (final item in _items(itemRows)) {
          itemsByProject.putIfAbsent(item.projectId, () => []).add(item);
        }
        final tasksByProject = <String, List<Task>>{};
        for (final task in tasks) {
          final placement = task.placement;
          if (placement == null) continue;
          tasksByProject.putIfAbsent(placement.projectId, () => []).add(task);
        }
        return List.unmodifiable([
          for (final project in _projects(projectRows))
            ProjectTree.build(
              project: project,
              items: itemsByProject[project.id] ?? const <ProjectItem>[],
              tasks: tasksByProject[project.id] ?? const <Task>[],
            ),
        ]);
      });

  @override
  Future<AppResult<Project?>> readProject(String ownerId, String projectId) =>
      _guard(() async {
        final row =
            await (_db.select(_db.projects)..where(
                  (t) =>
                      t.accountId.equals(ownerId) &
                      t.projectId.equals(projectId),
                ))
                .getSingleOrNull();
        return row == null ? null : _projectOf(row);
      });

  @override
  Future<AppResult<ProjectItem?>> readItem(String ownerId, String itemId) =>
      _guard(() async {
        final row =
            await (_db.select(_db.projectItems)..where(
                  (t) => t.accountId.equals(ownerId) & t.itemId.equals(itemId),
                ))
                .getSingleOrNull();
        return row == null ? null : _itemOf(row);
      });

  @override
  Future<AppResult<List<ProjectItem>>> readItemsOf(
    String ownerId,
    String projectId,
  ) => _guard(() async {
    final rows =
        await (_db.select(_db.projectItems)..where(
              (t) =>
                  t.accountId.equals(ownerId) & t.projectId.equals(projectId),
            ))
            .get();
    return List<ProjectItem>.unmodifiable(_items(rows));
  });

  @override
  Future<AppResult<List<Project>>> readLiveProjectsLinkedTo(
    String ownerId,
    String mapId,
  ) => _guard(() async {
    final rows =
        await (_db.select(_db.projects)
              ..where(
                (t) =>
                    t.accountId.equals(ownerId) &
                    t.deletedAt.isNull() &
                    t.linkedMapId.equals(mapId),
              )
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.projectId),
              ]))
            .get();
    return List<Project>.unmodifiable(_projects(rows));
  });

  @override
  Future<AppResult<List<Project>>> readDeletedProjectsLinkedTo(
    String ownerId,
    String mapId,
  ) => _guard(() async {
    final rows =
        await (_db.select(_db.projects)
              ..where(
                (t) =>
                    t.accountId.equals(ownerId) &
                    t.deletedAt.isNotNull() &
                    t.linkedMapId.equals(mapId),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.deletedAt),
                (t) => OrderingTerm.asc(t.projectId),
              ]))
            .get();
    return List<Project>.unmodifiable(_projects(rows));
  });

  @override
  Future<AppResult<Task?>> readTask(String ownerId, String taskId) =>
      _tasks.readTask(accountId: ownerId, taskId: taskId);

  @override
  Future<AppResult<ProjectTree?>> treeOfTask(
    String ownerId,
    String taskId,
  ) async {
    final task = await _tasks.readTask(accountId: ownerId, taskId: taskId);
    if (task.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final placement = task.valueOrNull?.placement;
    if (placement == null) return const AppResult.success(null);
    return readTree(ownerId, placement.projectId);
  }

  // --- write ---------------------------------------------------------------

  @override
  Future<AppResult<void>> commit(ProjectWriteBatch batch) async {
    try {
      if (batch.ownerId.trim().isEmpty) {
        throw ArgumentError('Invalid project batch owner');
      }
      await _db.transaction(() async {
        if (!await batch.verifyOwner()) throw const _OwnerChanged();
        for (final request in batch.tasks) {
          if (request.task.accountId != batch.ownerId) {
            throw const _OwnerChanged();
          }
          final result = await _tasks.commitTask(request);
          if (result.failureOrNull case final failure?) {
            throw _BatchFailure(failure);
          }
        }
        for (final change in batch.items) {
          await _writeItem(batch.ownerId, change);
        }
        for (final change in batch.projects) {
          await _writeProject(batch.ownerId, change);
        }
      });
      return const AppResult.success(null);
    } on _OwnerChanged {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.authorization,
          messageKey: 'projects.error.account',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    } on _BatchFailure catch (error) {
      return AppResult.failure(error.failure);
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  /// True when [operationId] is already queued for exactly this write (a
  /// retry); throws when it names another write.
  Future<bool> _alreadyQueued({
    required String operationId,
    required String ownerId,
    required String entityType,
    required String entityId,
    required ChangeKind kind,
    required String payload,
    required DateTime version,
  }) async {
    final existing = await (_db.select(
      _db.pendingChanges,
    )..where((t) => t.operationId.equals(operationId))).getSingleOrNull();
    if (existing == null) return false;
    final same =
        existing.accountId == ownerId &&
        existing.entityType == entityType &&
        existing.entityId == entityId &&
        existing.kind == kind &&
        existing.serializedChange == payload &&
        existing.versionTimestamp == version;
    if (!same) {
      throw StateError('operation $operationId already identifies a write');
    }
    return true;
  }

  Future<void> _queue({
    required String operationId,
    required String ownerId,
    required String entityType,
    required String entityId,
    required ChangeKind kind,
    required String payload,
    required DateTime version,
    required DateTime? baseUpdatedAt,
    required DateTime queuedAt,
  }) async {
    await beforeOutboxWrite?.call();
    await _db
        .into(_db.pendingChanges)
        .insert(
          PendingChangesCompanion.insert(
            operationId: operationId,
            accountId: ownerId,
            entityType: entityType,
            entityId: entityId,
            kind: kind,
            state: PendingChangeState.pending,
            serializedChange: payload,
            createdAt: queuedAt,
            versionTimestamp: version,
            baseUpdatedAt: Value(baseUpdatedAt),
          ),
        );
  }

  Future<void> _writeItem(
    String ownerId,
    ProjectChange<ProjectItem> change,
  ) async {
    final item = change.value;
    if (item.accountId != ownerId) throw const _OwnerChanged();
    final payload = _codec.encodeItem(item);
    if (await _alreadyQueued(
      operationId: change.operationId,
      ownerId: ownerId,
      entityType: kProjectItemEntityType,
      entityId: item.id,
      kind: change.kind,
      payload: payload,
      version: item.updatedAt,
    )) {
      return;
    }
    final current =
        await (_db.select(_db.projectItems)..where(
              (t) => t.accountId.equals(ownerId) & t.itemId.equals(item.id),
            ))
            .getSingleOrNull();
    if (current != null &&
        (current.kind != item.kind.name ||
            current.projectId != item.projectId)) {
      throw StateError('An item never changes its kind or project');
    }
    await _db
        .into(_db.projectItems)
        .insertOnConflictUpdate(
          ProjectItemsCompanion.insert(
            accountId: ownerId,
            itemId: item.id,
            projectId: item.projectId,
            kind: item.kind.name,
            parentBranchId: Value(item.parentBranchId),
            title: item.title,
            startDate: Value(_day(item.startDate)),
            deadline: Value(item.deadline),
            deadlineUtcOffsetMinutes: Value(item.deadlineUtcOffsetMinutes),
            sortKey: item.sortKey,
            createdAt: item.createdAt,
            updatedAt: item.updatedAt,
            deletedAt: Value(item.deletedAt),
          ),
        );
    await _queue(
      operationId: change.operationId,
      ownerId: ownerId,
      entityType: kProjectItemEntityType,
      entityId: item.id,
      kind: change.kind,
      payload: payload,
      version: item.updatedAt,
      baseUpdatedAt: change.baseUpdatedAt ?? current?.updatedAt,
      queuedAt: change.queuedAt,
    );
  }

  Future<void> _writeProject(
    String ownerId,
    ProjectChange<Project> change,
  ) async {
    final project = change.value;
    if (project.accountId != ownerId) throw const _OwnerChanged();
    final payload = _codec.encodeProject(project);
    if (await _alreadyQueued(
      operationId: change.operationId,
      ownerId: ownerId,
      entityType: kProjectEntityType,
      entityId: project.id,
      kind: change.kind,
      payload: payload,
      version: project.updatedAt,
    )) {
      return;
    }
    final current =
        await (_db.select(_db.projects)..where(
              (t) =>
                  t.accountId.equals(ownerId) & t.projectId.equals(project.id),
            ))
            .getSingleOrNull();
    await _db
        .into(_db.projects)
        .insertOnConflictUpdate(
          ProjectsCompanion.insert(
            accountId: ownerId,
            projectId: project.id,
            name: project.name,
            description: Value(project.description),
            startDate: Value(_day(project.startDate)),
            deadline: Value(project.deadline),
            deadlineUtcOffsetMinutes: Value(project.deadlineUtcOffsetMinutes),
            linkedMapId: Value(project.linkedMapId),
            createdAt: project.createdAt,
            updatedAt: project.updatedAt,
            deletedAt: Value(project.deletedAt),
          ),
        );
    await _queue(
      operationId: change.operationId,
      ownerId: ownerId,
      entityType: kProjectEntityType,
      entityId: project.id,
      kind: change.kind,
      payload: payload,
      version: project.updatedAt,
      baseUpdatedAt: change.baseUpdatedAt ?? current?.updatedAt,
      queuedAt: change.queuedAt,
    );
  }

  // --- rows ----------------------------------------------------------------

  static String? _day(DateTime? value) =>
      value == null ? null : ProjectPayloadCodec.formatDay(value);

  Project _projectOf(ProjectRow row) => Project.restore(
    id: row.projectId,
    accountId: row.accountId,
    name: row.name,
    description: row.description,
    startDate: row.startDate == null
        ? null
        : ProjectPayloadCodec.parseDay(row.startDate!),
    deadline: row.deadline?.toUtc(),
    deadlineUtcOffsetMinutes: row.deadlineUtcOffsetMinutes,
    linkedMapId: row.linkedMapId,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    deletedAt: row.deletedAt?.toUtc(),
  );

  ProjectItem _itemOf(ProjectItemRow row) => ProjectItem.restore(
    id: row.itemId,
    accountId: row.accountId,
    projectId: row.projectId,
    kind: ProjectItemKind.values.byName(row.kind),
    parentBranchId: row.parentBranchId,
    title: row.title,
    startDate: row.startDate == null
        ? null
        : ProjectPayloadCodec.parseDay(row.startDate!),
    deadline: row.deadline?.toUtc(),
    deadlineUtcOffsetMinutes: row.deadlineUtcOffsetMinutes,
    sortKey: row.sortKey,
    createdAt: row.createdAt.toUtc(),
    updatedAt: row.updatedAt.toUtc(),
    deletedAt: row.deletedAt?.toUtc(),
  );

  /// A stored row that breaks a domain rule is skipped in lists, so one bad
  /// record cannot hide the others.
  Iterable<Project> _projects(Iterable<ProjectRow> rows) sync* {
    for (final row in rows) {
      try {
        yield _projectOf(row);
      } on Object {
        continue;
      }
    }
  }

  Iterable<ProjectItem> _items(Iterable<ProjectItemRow> rows) sync* {
    for (final row in rows) {
      try {
        yield _itemOf(row);
      } on Object {
        continue;
      }
    }
  }

  Future<AppResult<T>> _guard<T>(Future<T> Function() read) async {
    try {
      return AppResult<T>.success(await read());
    } catch (error) {
      return AppResult<T>.failure(_failure(error));
    }
  }

  AppFailure _failure(Object error) => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: kDatabaseUnreadableMessageKey,
    occurredAt: DateTime.now().toUtc(),
    technicalCause: error.runtimeType.toString(),
  );
}

final class _OwnerChanged implements Exception {
  const _OwnerChanged();
}

final class _BatchFailure implements Exception {
  const _BatchFailure(this.failure);
  final AppFailure failure;
}
