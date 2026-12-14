import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/sync_versions.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/core/domain/values/version_source.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Research R9: a live task or item under a deleted project is deleted too,
/// through the ordinary repository writes, and its live version is kept as a
/// visible conflict record.
///
/// Deterministic: the deleting version's time is the later of the project's
/// `deletedAt` and one microsecond after the live version, and its operation
/// ID is a hash of the version's content. Two devices write the same record
/// and the server sees one operation; a second run finds nothing live.
final class DeletedProjectCleanup implements DeletedProjectCleanupPort {
  DeletedProjectCleanup({
    required ProjectRepository projects,
    required ProjectCleanupStorePort store,
    required TaskRepository tasks,
    required LocalStorePort localStore,
    required String Function(Task task) encodeTask,
    ProjectPayloadCodec codec = const ProjectPayloadCodec(),
    DateTime Function()? nowUtc,
  }) : _projects = projects,
       _store = store,
       _tasks = tasks,
       _localStore = localStore,
       _encodeTask = encodeTask,
       _codec = codec,
       _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final ProjectRepository _projects;
  final ProjectCleanupStorePort _store;
  final TaskRepository _tasks;
  final LocalStorePort _localStore;
  final String Function(Task task) _encodeTask;
  final ProjectPayloadCodec _codec;
  final DateTime Function() _nowUtc;

  @override
  Future<AppResult<DeletedProjectCleanupSummary>> run({
    required String ownerId,
    required Future<bool> Function() verifyOwner,
  }) async {
    final deleted = await _store.readDeletedProjects(ownerId);
    if (deleted.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final deletedAt = deleted.valueOrNull!;
    if (deletedAt.isEmpty) {
      return const AppResult.success(DeletedProjectCleanupSummary.none);
    }
    final liveItems = await _store.readLiveItemsOfDeletedProjects(ownerId);
    if (liveItems.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final liveTasks =
        (await _tasks.watchProjectTasks(ownerId).first)
            .where((t) => deletedAt.containsKey(t.placement?.projectId))
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    if (liveItems.valueOrNull!.isEmpty && liveTasks.isEmpty) {
      return const AppResult.success(DeletedProjectCleanupSummary.none);
    }
    final queuedAt = _nowUtc();
    final conflicts = <ConflictRecordInput>[];
    final taskWrites = <TaskWriteRequest>[];
    final itemWrites = <ProjectChange<ProjectItem>>[];

    for (final task in liveTasks) {
      final at = _instant(
        deletedAt[task.placement!.projectId]!,
        task.updatedAt,
      );
      final gone = task.markDeleted(at);
      final payload = _encodeTask(gone);
      taskWrites.add(
        TaskWriteRequest(
          task: gone,
          operationId: _operationId(kTaskEntityType, task.id, payload),
          kind: ChangeKind.delete,
          queuedAt: queuedAt,
        ),
      );
      conflicts.add(
        _conflict(
          ownerId,
          kTaskEntityType,
          task.id,
          activeAt: at,
          activePayload: payload,
          retainedAt: task.updatedAt,
          retainedPayload: _encodeTask(task),
          detectedAt: queuedAt,
        ),
      );
    }
    for (final item in liveItems.valueOrNull!) {
      final at = _instant(deletedAt[item.projectId]!, item.updatedAt);
      final gone = item.markDeleted(at);
      final payload = _codec.encodeItem(gone);
      itemWrites.add(
        ProjectChange<ProjectItem>(
          value: gone,
          operationId: _operationId(kProjectItemEntityType, item.id, payload),
          kind: ChangeKind.delete,
          queuedAt: queuedAt,
        ),
      );
      conflicts.add(
        _conflict(
          ownerId,
          kProjectItemEntityType,
          item.id,
          activeAt: at,
          activePayload: payload,
          retainedAt: item.updatedAt,
          retainedPayload: _codec.encodeItem(item),
          detectedAt: queuedAt,
        ),
      );
    }

    final result = await _projects
        .runInTransaction<DeletedProjectCleanupSummary>(() async {
          final written = await _projects.commit(
            ProjectWriteBatch(
              ownerId: ownerId,
              verifyOwner: verifyOwner,
              items: itemWrites,
              tasks: taskWrites,
            ),
          );
          if (written.failureOrNull case final failure?) {
            return AppResult.failure(failure);
          }
          for (final conflict in conflicts) {
            final recorded = await _localStore.recordConflict(conflict);
            if (recorded.failureOrNull case final failure?) {
              return AppResult.failure(failure);
            }
          }
          return AppResult.success(
            DeletedProjectCleanupSummary(
              deletedTasks: taskWrites.length,
              deletedItems: itemWrites.length,
            ),
          );
        });
    return result;
  }

  static DateTime _instant(DateTime projectDeletedAt, DateTime liveAt) {
    final after = liveAt.toUtc().add(const Duration(microseconds: 1));
    return projectDeletedAt.toUtc().isAfter(after)
        ? projectDeletedAt.toUtc()
        : after;
  }

  ConflictRecordInput _conflict(
    String ownerId,
    String type,
    String id, {
    required DateTime activeAt,
    required String activePayload,
    required DateTime retainedAt,
    required String retainedPayload,
    required DateTime detectedAt,
  }) => ConflictRecordInput(
    conflictId: syncConflictId(
      accountId: ownerId,
      entityType: type,
      entityId: id,
      activeAt: activeAt,
      retainedAt: retainedAt,
      activePayload: activePayload,
      retainedPayload: retainedPayload,
    ),
    accountId: ownerId,
    entityType: type,
    entityId: id,
    activeVersion: RecordVersionInput(
      source: VersionSource.local,
      versionTimestamp: activeAt,
      payload: activePayload,
    ),
    retainedVersion: RecordVersionInput(
      source: VersionSource.local,
      versionTimestamp: retainedAt,
      payload: retainedPayload,
    ),
    detectedAt: detectedAt,
  );

  static String _operationId(String type, String id, String payload) {
    var hash = 0xcbf29ce484222325;
    for (final byte in utf8.encode('$type|$id|$payload')) {
      hash = ((hash ^ byte) * 0x100000001b3) & 0xffffffffffffffff;
    }
    return 'project-cleanup-$type-$id-${hash.toRadixString(16)}';
  }
}
