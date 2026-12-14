import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';

/// One project of the list with its counted work.
final class ProjectSummary {
  const ProjectSummary({
    required this.project,
    required this.count,
    required this.finished,
  });

  final Project project;

  /// Finished and total tasks of the whole project.
  final ProjectCount count;
  final bool finished;
}

sealed class ProjectsState {
  const ProjectsState();
}

final class ProjectsInitial extends ProjectsState {
  const ProjectsInitial();
}

final class ProjectsLoading extends ProjectsState {
  const ProjectsLoading();
}

final class ProjectsFailure extends ProjectsState {
  const ProjectsFailure(this.failure);

  final AppFailure failure;
}

/// The list: [active] projects first, then the [finished] ones. Both empty is
/// the empty state.
final class ProjectsReady extends ProjectsState {
  const ProjectsReady({required this.active, required this.finished});

  final List<ProjectSummary> active;
  final List<ProjectSummary> finished;

  bool get isEmpty => active.isEmpty && finished.isEmpty;
}
