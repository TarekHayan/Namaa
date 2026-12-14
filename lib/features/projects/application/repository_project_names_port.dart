import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';

/// [ProjectNamesPort] answered by the Projects repository.
final class RepositoryProjectNamesPort implements ProjectNamesPort {
  const RepositoryProjectNamesPort(this._repository);

  final ProjectRepository _repository;

  @override
  Stream<ProjectNameIndex> watch(String ownerId) =>
      _repository.watchNameIndex(ownerId).distinct();

  @override
  Future<AppResult<ProjectNameIndex>> read(String ownerId) =>
      _repository.readNameIndex(ownerId);

  @override
  Future<AppResult<ProjectTaskNames?>> lookupTask(
    String ownerId,
    String taskId,
  ) async {
    final task = await _repository.readTask(ownerId, taskId);
    if (task.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = task.valueOrNull;
    final placement = value?.placement;
    if (value == null || value.isDeleted || placement == null) {
      return const AppResult.success(null);
    }
    final index = await _repository.readNameIndex(ownerId);
    if (index.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    return AppResult.success(index.valueOrNull!.forPlacement(placement));
  }
}
