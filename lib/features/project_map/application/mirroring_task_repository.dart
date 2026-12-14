import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/project_map/application/map_side_planner.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Decorates the task store. A write of a project task whose project is
/// linked to a live map is also written to its idea in the same local
/// transaction, with the same version time and its own outbox row: finishing,
/// reopening, renaming, moving, deleting and bringing back (FR-025). Anything
/// else (a standalone task, an unlinked project) passes straight through with
/// no extra read of the map and no extra write.
///
/// The map side is written through the inner stores only, never through the
/// other decorators.
final class MirroringTaskRepository implements TaskRepository {
  MirroringTaskRepository({
    required TaskRepository inner,
    required PairStore store,
    required String Function() nextId,
    bool Function()? rtl,
  }) : _inner = inner,
       _store = store,
       _nextId = nextId,
       _rtl = rtl ?? (() => false);

  final TaskRepository _inner;
  final PairStore _store;
  final String Function() _nextId;
  final bool Function() _rtl;

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async {
    final placement = request.task.placement;
    if (placement == null) return _inner.commitTask(request);
    final owner = request.task.accountId;
    final project = await _store.projects.readProject(
      owner,
      placement.projectId,
    );
    final linked = project.valueOrNull;
    if (project.failureOrNull == null &&
        (linked == null || linked.isDeleted || linked.linkedMapId == null)) {
      return _inner.commitTask(request);
    }
    return _store.transaction<void>(() async {
      final saved = await _inner.commitTask(request);
      if (saved.failureOrNull != null) return saved;
      final pair = await _store.loadForProject(owner, placement.projectId);
      if (pair.failureOrNull case final failure?) {
        return AppResult<void>.failure(failure);
      }
      final snapshot = pair.valueOrNull;
      if (snapshot == null) return const AppResult<void>.success(null);
      final v = MirrorVersioning(_nextId);
      final edit = MapSidePlanner(
        snapshot,
        v,
        rtl: _rtl(),
      ).plan({request.task.id});
      if (edit == null) return const AppResult<void>.success(null);
      return _store.applyMapEdit(edit, v, owner);
    });
  }

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => _inner.runInTransaction(action);

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) => _inner.readTask(accountId: accountId, taskId: taskId);

  @override
  Stream<List<Task>> watchTasks(String accountId) =>
      _inner.watchTasks(accountId);

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      _inner.watchProjectTasks(accountId);

  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      _inner.watchConflicts(accountId);

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) => _inner.hasPendingChange(accountId: accountId, taskId: taskId);

  @override
  Future<AppResult<void>> applyInboundTask(Task task) =>
      _inner.applyInboundTask(task);
}
