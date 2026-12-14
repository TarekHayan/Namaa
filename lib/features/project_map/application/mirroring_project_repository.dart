import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/project_map/application/branch_finished_states.dart';
import 'package:namma_project/features/project_map/application/map_side_planner.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Decorates the project store. A batch that touches a linked project is also
/// written to the map in the same transaction (add, rename, move, delete and
/// bring back of branches, tasks and notes, and the project's name against the
/// central idea). Deleting the whole project first writes its branches'
/// finished states into the ideas and leaves the map as it is. A batch for an
/// unlinked project passes straight through.
final class MirroringProjectRepository implements ProjectRepository {
  MirroringProjectRepository({
    required ProjectRepository inner,
    required PairStore store,
    required String Function() nextId,
    bool Function()? rtl,
  }) : _inner = inner,
       _store = store,
       _nextId = nextId,
       _rtl = rtl ?? (() => false);

  final ProjectRepository _inner;
  final PairStore _store;
  final String Function() _nextId;
  final bool Function() _rtl;

  @override
  Future<AppResult<void>> commit(ProjectWriteBatch batch) async {
    final owner = batch.ownerId;
    final changed = <String, Set<String>>{};
    for (final change in batch.projects) {
      changed
          .putIfAbsent(change.value.id, () => <String>{})
          .add(change.value.id);
    }
    for (final change in batch.items) {
      changed
          .putIfAbsent(change.value.projectId, () => <String>{})
          .add(change.value.id);
    }
    for (final request in batch.tasks) {
      final placement = request.task.placement;
      if (placement == null) continue;
      changed
          .putIfAbsent(placement.projectId, () => <String>{})
          .add(request.task.id);
    }
    final linked = <String>[];
    for (final projectId in changed.keys.toList()..sort()) {
      final inBatch = batch.projects
          .where((change) => change.value.id == projectId)
          .lastOrNull;
      final stored = await _inner.readProject(owner, projectId);
      if (stored.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final link = (inBatch?.value ?? stored.valueOrNull)?.linkedMapId;
      if (link != null) linked.add(projectId);
    }
    if (linked.isEmpty) return _inner.commit(batch);

    return _store.transaction<void>(() async {
      final before = <String, PairSnapshot?>{};
      for (final projectId in linked) {
        final pair = await _store.loadForProject(owner, projectId);
        if (pair.failureOrNull case final failure?) {
          return AppResult<void>.failure(failure);
        }
        before[projectId] = pair.valueOrNull;
      }
      final saved = await _inner.commit(batch);
      if (saved.failureOrNull != null) return saved;
      for (final projectId in linked) {
        final v = MirrorVersioning(_nextId);
        final change = batch.projects
            .where((c) => c.value.id == projectId)
            .lastOrNull;
        if (change != null && change.value.isDeleted) {
          final snapshot = before[projectId];
          if (snapshot == null) continue;
          final edit = branchFinishedStates(
            snapshot,
            v,
            change.value.updatedAt,
          );
          if (edit == null) continue;
          final written = await _store.applyMapEdit(edit, v, owner);
          if (written.failureOrNull != null) return written;
          continue;
        }
        final pair = await _store.loadForProject(owner, projectId);
        if (pair.failureOrNull case final failure?) {
          return AppResult<void>.failure(failure);
        }
        final snapshot = pair.valueOrNull;
        if (snapshot == null) continue;
        final edit = MapSidePlanner(
          snapshot,
          v,
          rtl: _rtl(),
        ).plan(changed[projectId]!);
        if (edit == null) continue;
        final written = await _store.applyMapEdit(edit, v, owner);
        if (written.failureOrNull != null) return written;
      }
      return const AppResult<void>.success(null);
    });
  }

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => _inner.runInTransaction(action);

  @override
  Stream<List<Project>> watchProjects(String ownerId) =>
      _inner.watchProjects(ownerId);

  @override
  Stream<ProjectTree?> watchTree(String ownerId, String projectId) =>
      _inner.watchTree(ownerId, projectId);

  @override
  Stream<List<ProjectTree>> watchTrees(String ownerId) =>
      _inner.watchTrees(ownerId);

  @override
  Stream<ProjectNameIndex> watchNameIndex(String ownerId) =>
      _inner.watchNameIndex(ownerId);

  @override
  Future<AppResult<ProjectNameIndex>> readNameIndex(String ownerId) =>
      _inner.readNameIndex(ownerId);

  @override
  Future<AppResult<ProjectTree?>> readTree(String ownerId, String projectId) =>
      _inner.readTree(ownerId, projectId);

  @override
  Future<AppResult<Project?>> readProject(String ownerId, String projectId) =>
      _inner.readProject(ownerId, projectId);

  @override
  Future<AppResult<ProjectItem?>> readItem(String ownerId, String itemId) =>
      _inner.readItem(ownerId, itemId);

  @override
  Future<AppResult<Task?>> readTask(String ownerId, String taskId) =>
      _inner.readTask(ownerId, taskId);

  @override
  Future<AppResult<ProjectTree?>> treeOfTask(String ownerId, String taskId) =>
      _inner.treeOfTask(ownerId, taskId);
}
