import 'package:drift/drift.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

/// Raw access to the project tables for inbound sync: reads deleted records,
/// writes remote versions without queueing, and finds records left under a
/// deleted project.
final class DriftProjectSyncStore
    implements ProjectReconciliationStorePort, ProjectCleanupStorePort {
  DriftProjectSyncStore({
    required FoundationDatabase database,
    ProjectPayloadCodec codec = const ProjectPayloadCodec(),
  }) : _db = database,
       _codec = codec;

  final FoundationDatabase _db;
  final ProjectPayloadCodec _codec;

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) async {
    try {
      return await _db.transaction(() async {
        final result = await action();
        if (result.failureOrNull case final failure?) {
          throw _Failed(failure);
        }
        return result;
      });
    } on _Failed catch (error) {
      return AppResult<T>.failure(error.failure);
    } catch (error) {
      return AppResult<T>.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String ownerId,
    required String entityType,
    required String entityId,
  }) async {
    try {
      final rows =
          await (_db.select(_db.pendingChanges)..where(
                (t) =>
                    t.accountId.equals(ownerId) &
                    t.entityType.equals(entityType) &
                    t.entityId.equals(entityId) &
                    t.state.equals(PendingChangeState.pending.index),
              ))
              .get();
      return AppResult.success(rows.isNotEmpty);
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<String?>> readPayload({
    required String ownerId,
    required String entityType,
    required String entityId,
  }) async {
    try {
      switch (entityType) {
        case kProjectEntityType:
          final row =
              await (_db.select(_db.projects)..where(
                    (t) =>
                        t.accountId.equals(ownerId) &
                        t.projectId.equals(entityId),
                  ))
                  .getSingleOrNull();
          return AppResult.success(
            row == null ? null : _codec.encodeProject(_project(row)),
          );
        case kProjectItemEntityType:
          final row =
              await (_db.select(_db.projectItems)..where(
                    (t) =>
                        t.accountId.equals(ownerId) & t.itemId.equals(entityId),
                  ))
                  .getSingleOrNull();
          return AppResult.success(
            row == null ? null : _codec.encodeItem(_item(row)),
          );
        default:
          throw const FormatException('Unsupported Project entity type');
      }
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<void>> applyInbound({
    required String entityType,
    required String payload,
  }) async {
    try {
      switch (entityType) {
        case kProjectEntityType:
          final project = _codec.decodeProject(payload);
          await _db
              .into(_db.projects)
              .insertOnConflictUpdate(
                ProjectsCompanion.insert(
                  accountId: project.accountId,
                  projectId: project.id,
                  name: project.name,
                  description: Value(project.description),
                  startDate: Value(_day(project.startDate)),
                  deadline: Value(project.deadline),
                  deadlineUtcOffsetMinutes: Value(
                    project.deadlineUtcOffsetMinutes,
                  ),
                  linkedMapId: Value(project.linkedMapId),
                  createdAt: project.createdAt,
                  updatedAt: project.updatedAt,
                  deletedAt: Value(project.deletedAt),
                ),
              );
        case kProjectItemEntityType:
          final item = _codec.decodeItem(payload);
          final current =
              await (_db.select(_db.projectItems)..where(
                    (t) =>
                        t.accountId.equals(item.accountId) &
                        t.itemId.equals(item.id),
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
                  accountId: item.accountId,
                  itemId: item.id,
                  projectId: item.projectId,
                  kind: item.kind.name,
                  parentBranchId: Value(item.parentBranchId),
                  title: item.title,
                  startDate: Value(_day(item.startDate)),
                  deadline: Value(item.deadline),
                  deadlineUtcOffsetMinutes: Value(
                    item.deadlineUtcOffsetMinutes,
                  ),
                  sortKey: item.sortKey,
                  createdAt: item.createdAt,
                  updatedAt: item.updatedAt,
                  deletedAt: Value(item.deletedAt),
                ),
              );
        default:
          throw const FormatException('Unsupported Project entity type');
      }
      return const AppResult.success(null);
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<Map<String, DateTime>>> readDeletedProjects(
    String ownerId,
  ) async {
    try {
      final rows =
          await (_db.select(_db.projects)..where(
                (t) => t.accountId.equals(ownerId) & t.deletedAt.isNotNull(),
              ))
              .get();
      return AppResult.success({
        for (final row in rows) row.projectId: row.deletedAt!.toUtc(),
      });
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<List<ProjectItem>>> readLiveItemsOfDeletedProjects(
    String ownerId,
  ) async {
    try {
      final deleted = _db.selectOnly(_db.projects)
        ..addColumns([_db.projects.projectId])
        ..where(
          _db.projects.accountId.equals(ownerId) &
              _db.projects.deletedAt.isNotNull(),
        );
      final rows =
          await (_db.select(_db.projectItems)
                ..where(
                  (t) =>
                      t.accountId.equals(ownerId) &
                      t.deletedAt.isNull() &
                      t.projectId.isInQuery(deleted),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.itemId)]))
              .get();
      return AppResult.success([for (final row in rows) _item(row)]);
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  static String? _day(DateTime? value) =>
      value == null ? null : ProjectPayloadCodec.formatDay(value);

  Project _project(ProjectRow row) => Project.restore(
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

  ProjectItem _item(ProjectItemRow row) => ProjectItem.restore(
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

  AppFailure _failure(Object error) => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: kDatabaseUnreadableMessageKey,
    occurredAt: DateTime.now().toUtc(),
    technicalCause: error.runtimeType.toString(),
  );
}

final class _Failed implements Exception {
  const _Failed(this.failure);
  final AppFailure failure;
}
