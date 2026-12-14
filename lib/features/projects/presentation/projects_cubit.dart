import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/projects_state.dart';

/// Runs after a write that succeeded, for example to start a sync.
typedef ProjectsAfterWrite = void Function();

/// The projects list: one stream of every project with its counts.
final class ProjectsCubit extends Cubit<ProjectsState> {
  ProjectsCubit({
    required ProjectRepository repository,
    required ProjectCommands commands,
    ProjectsAfterWrite? afterWrite,
  }) : _repository = repository,
       _commands = commands,
       _afterWrite = afterWrite,
       super(const ProjectsInitial());

  final ProjectRepository _repository;
  final ProjectCommands _commands;
  final ProjectsAfterWrite? _afterWrite;

  StreamSubscription<List<ProjectTree>>? _subscription;
  String? _accountId;

  String? get accountId => _accountId;

  /// Starts watching [accountId]'s projects. A second call for the same
  /// account is a no-op unless the list failed; a different account starts
  /// over from the loading state.
  Future<void> load(String accountId) async {
    if (_accountId == accountId &&
        _subscription != null &&
        state is! ProjectsFailure) {
      return;
    }
    _accountId = accountId;
    _drop();
    emit(const ProjectsLoading());
    _subscription = _repository
        .watchTrees(accountId)
        .listen(_onTrees, onError: _onError);
  }

  void _onTrees(List<ProjectTree> trees) {
    if (isClosed) return;
    final active = <ProjectSummary>[];
    final finished = <ProjectSummary>[];
    for (final tree in trees) {
      final progress = ProjectProgress.of(tree);
      final summary = ProjectSummary(
        project: tree.project,
        count: progress.progress,
        finished: progress.isProjectFinished,
      );
      (summary.finished ? finished : active).add(summary);
    }
    emit(ProjectsReady(active: active, finished: finished));
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    emit(
      ProjectsFailure(
        error is AppFailure
            ? error
            : AppFailure.recoverable(
                category: AppFailureCategory.persistence,
                messageKey: 'projects.error.unreadable',
                occurredAt: DateTime.now().toUtc(),
              ),
      ),
    );
  }

  /// Reads the list again after a failure.
  Future<void> retry() async {
    final id = _accountId;
    if (id == null) return;
    _drop();
    await load(id);
  }

  Future<AppResult<Project>> createProject({
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
  }) async {
    final result = await _commands.create(
      name: name,
      description: description,
      startDate: startDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      expectedAccountId: _accountId,
    );
    if (result.failureOrNull == null) _afterWrite?.call();
    return result;
  }

  /// Lets go of the running subscription without waiting for it.
  void _drop() {
    final old = _subscription;
    _subscription = null;
    if (old != null) unawaited(old.cancel());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
