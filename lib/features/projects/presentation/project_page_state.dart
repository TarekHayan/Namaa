import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';

/// What the add-in-place field creates.
enum ProjectAddKind { task, branch, note }

/// Where the open add field sits: under [branchId], or at the project's own
/// level when null.
final class ProjectAddTarget {
  const ProjectAddTarget({this.branchId, this.kind = ProjectAddKind.task});

  final String? branchId;
  final ProjectAddKind kind;

  ProjectAddTarget withKind(ProjectAddKind next) =>
      ProjectAddTarget(branchId: branchId, kind: next);

  @override
  bool operator ==(Object other) =>
      other is ProjectAddTarget &&
      other.branchId == branchId &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(branchId, kind);
}

/// A branch or the project just became finished; the page announces it once
/// ([serial] tells one event from the next).
final class ProjectFinish {
  const ProjectFinish({
    required this.isProject,
    required this.name,
    required this.serial,
  });

  final bool isProject;
  final String name;
  final int serial;
}

sealed class ProjectPageState {
  const ProjectPageState();
}

final class ProjectPageInitial extends ProjectPageState {
  const ProjectPageInitial();
}

final class ProjectPageLoading extends ProjectPageState {
  const ProjectPageLoading();
}

final class ProjectPageFailure extends ProjectPageState {
  const ProjectPageFailure(this.failure);

  final AppFailure failure;
}

/// The project is gone: deleted on another device, or not this account's.
final class ProjectPageGone extends ProjectPageState {
  const ProjectPageGone();
}

final class ProjectPageReady extends ProjectPageState {
  const ProjectPageReady({
    required this.tree,
    required this.progress,
    required this.openBranchIds,
    this.adding,
    this.finish,
  });

  final ProjectTree tree;
  final ProjectProgress progress;
  final Set<String> openBranchIds;

  /// The one open add field, or null.
  final ProjectAddTarget? adding;
  final ProjectFinish? finish;

  bool isOpen(String branchId) => openBranchIds.contains(branchId);

  ProjectPageReady copyWith({
    ProjectTree? tree,
    ProjectProgress? progress,
    Set<String>? openBranchIds,
    Object? adding = _keep,
    Object? finish = _keep,
  }) => ProjectPageReady(
    tree: tree ?? this.tree,
    progress: progress ?? this.progress,
    openBranchIds: openBranchIds ?? this.openBranchIds,
    adding: identical(adding, _keep)
        ? this.adding
        : adding as ProjectAddTarget?,
    finish: identical(finish, _keep) ? this.finish : finish as ProjectFinish?,
  );

  static const Object _keep = Object();
}
