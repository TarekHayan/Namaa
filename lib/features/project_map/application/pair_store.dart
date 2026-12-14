import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_stored_reader.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/project_map/application/project_side_planner.dart';
import 'package:namma_project/features/projects/application/project_records_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/tasks/application/project_task_records_port.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';

/// Runs [action] as one local transaction; a failure result rolls it back.
/// All three stores share one database, so the transaction of any of them
/// covers the others.
typedef PairTransaction =
    Future<AppResult<T>> Function<T>(Future<AppResult<T>> Function() action);

/// The inner (undecorated) stores the pair bridge reads and writes through.
/// The decorators and the converter go through this one object, so they can
/// never call each other and loop.
final class PairStore {
  PairStore({
    required this.maps,
    required this.mapReader,
    required this.projects,
    required this.projectRecords,
    required this.taskRecords,
    required this.completions,
    required this.session,
    required this.transaction,
  });

  final MapRepository maps;
  final MapStoredReaderPort mapReader;
  final ProjectRepository projects;
  final ProjectRecordsPort projectRecords;
  final ProjectTaskRecordsPort taskRecords;

  /// The completion unit of work built over the inner task store.
  final TaskCompletionUnitOfWork completions;
  final CloudSessionPort session;
  final PairTransaction transaction;

  /// [transaction], with a broken domain rule (an [ArgumentError] or a
  /// [StateError] thrown while planning or writing) turned into a validation
  /// failure, so nothing is left half written and nothing throws out of a
  /// commit.
  Future<AppResult<T>> guarded<T>(Future<AppResult<T>> Function() action) =>
      transaction<T>(() async {
        try {
          return await action();
        } on ArgumentError catch (error) {
          return AppResult<T>.failure(_invalid(error.name));
        } on StateError catch (error) {
          return AppResult<T>.failure(_invalid(error.message));
        }
      });

  static AppFailure _invalid(String? cause) => AppFailure.recoverable(
    category: AppFailureCategory.validation,
    messageKey: 'project_map.error.invalid',
    occurredAt: DateTime.now().toUtc(),
    technicalCause: cause,
  );

  Future<bool> stillOwner(String owner) async =>
      (await session.obtainSyncContext()).valueOrNull?.accountId == owner;

  /// The live pair of [projectId], or null when the project is missing,
  /// deleted, unlinked, its map is missing or deleted, or an older project
  /// holds the map (research R8).
  Future<AppResult<PairSnapshot?>> loadForProject(
    String owner,
    String projectId,
  ) async {
    final read = await projects.readProject(owner, projectId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final project = read.valueOrNull;
    if (project == null || project.isDeleted || project.linkedMapId == null) {
      return const AppResult.success(null);
    }
    final graph = await mapReader.readStoredGraph(
      ownerId: owner,
      mapId: project.linkedMapId!,
    );
    if (graph.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final stored = graph.valueOrNull;
    if (stored == null || stored.map.isDeleted) {
      return const AppResult.success(null);
    }
    final holders = await projectRecords.readLiveProjectsLinkedTo(
      owner,
      stored.map.id,
    );
    if (holders.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (holders.valueOrNull!.isNotEmpty &&
        holders.valueOrNull!.first.id != project.id) {
      return const AppResult.success(null);
    }
    final items = await projectRecords.readItemsOf(owner, projectId);
    if (items.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final tasks = await taskRecords.readProjectTasks(
      accountId: owner,
      projectId: projectId,
    );
    if (tasks.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    return AppResult.success(
      PairSnapshot(
        project: project,
        items: items.valueOrNull!,
        tasks: tasks.valueOrNull!,
        graph: stored,
      ),
    );
  }

  /// The live pair that holds [mapId], or null.
  Future<AppResult<PairSnapshot?>> loadForMap(
    String owner,
    String mapId,
  ) async {
    final holders = await projectRecords.readLiveProjectsLinkedTo(owner, mapId);
    if (holders.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    if (holders.valueOrNull!.isEmpty) return const AppResult.success(null);
    return loadForProject(owner, holders.valueOrNull!.first.id);
  }

  /// Writes a map edit through the inner map store: same version times as the
  /// edit, own outbox rows.
  Future<AppResult<void>> applyMapEdit(
    GraphEdit edit,
    PairVersioning v,
    String owner,
  ) async {
    ChangeKind kindOf<T>(T? before, bool deleted) => before == null
        ? ChangeKind.create
        : deleted
        ? ChangeKind.delete
        : ChangeKind.update;
    var queuedAt = DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true);
    void seen(DateTime value) {
      if (value.isAfter(queuedAt)) queuedAt = value;
    }

    for (final d in edit.maps) {
      seen(d.after.updatedAt);
    }
    for (final d in edit.nodes) {
      seen(d.after.updatedAt);
    }
    for (final d in edit.parentSlots) {
      seen(d.after.updatedAt);
    }
    for (final d in edit.sideLinks) {
      seen(d.after.updatedAt);
    }
    return maps.commit(
      MapWriteBatch(
        ownerId: owner,
        queuedAt: queuedAt,
        verifyOwner: () => stillOwner(owner),
        maps: [
          for (final d in edit.maps)
            MapChange(
              value: d.after,
              operationId: v.operationId('map', d.after.id, d.after.updatedAt),
              kind: kindOf(d.before, d.after.isDeleted),
              expectedRevisionId: d.before?.revisionId,
            ),
        ],
        nodes: [
          for (final d in edit.nodes)
            MapChange(
              value: d.after,
              operationId: v.operationId(
                'map_node',
                '${d.after.mapId}:${d.after.id}',
                d.after.updatedAt,
              ),
              kind: kindOf(d.before, d.after.isDeleted),
              expectedRevisionId: d.before?.revisionId,
            ),
        ],
        parentSlots: [
          for (final d in edit.parentSlots)
            MapChange(
              value: d.after,
              operationId: v.operationId(
                'map_slot',
                '${d.after.mapId}:${d.after.id}',
                d.after.updatedAt,
              ),
              kind: kindOf(d.before, d.after.isDeleted),
              expectedRevisionId: d.before?.revisionId,
            ),
        ],
        sideLinks: [
          for (final d in edit.sideLinks)
            MapChange(
              value: d.after,
              operationId: v.operationId(
                'map_side',
                '${d.after.mapId}:${d.after.id}',
                d.after.updatedAt,
              ),
              kind: kindOf(d.before, d.after.isDeleted),
              expectedRevisionId: d.before?.revisionId,
            ),
        ],
      ),
    );
  }

  /// Writes a project-side plan: the batch through the inner project store
  /// (tasks, items, project), then each finishing or reopening through the
  /// completion unit of work.
  Future<AppResult<void>> applyProjectPlan(
    ProjectSidePlan plan,
    PairVersioning v,
    String owner,
  ) async {
    if (plan.isEmpty) return const AppResult.success(null);
    if (plan.projects.isNotEmpty ||
        plan.items.isNotEmpty ||
        plan.tasks.isNotEmpty) {
      final saved = await projects.commit(
        ProjectWriteBatch(
          ownerId: owner,
          verifyOwner: () => stillOwner(owner),
          projects: plan.projects,
          items: plan.items,
          tasks: plan.tasks,
        ),
      );
      if (saved.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
    }
    for (final task in plan.completions) {
      final saved = await completions.commit(
        TaskCompletionCommit.of(
          task,
          operationId: v.operationId('task', task.id, task.updatedAt),
        ),
      );
      if (saved.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
    }
    return const AppResult.success(null);
  }

  static AppFailure failure(String key, {AppFailureCategory? category}) =>
      AppFailure.recoverable(
        category: category ?? AppFailureCategory.persistence,
        messageKey: key,
        occurredAt: DateTime.now().toUtc(),
      );
}
