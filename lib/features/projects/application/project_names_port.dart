import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/domain/task_placement.dart';

/// The names a reader of project tasks shows next to a task (Today, Focus).
final class ProjectTaskNames {
  const ProjectTaskNames({
    required this.projectId,
    required this.projectName,
    this.branchName,
  });

  final String projectId;
  final String projectName;

  /// Null when the task sits directly under the project, or its branch is
  /// gone.
  final String? branchName;

  @override
  bool operator ==(Object other) =>
      other is ProjectTaskNames &&
      projectId == other.projectId &&
      projectName == other.projectName &&
      branchName == other.branchName;

  @override
  int get hashCode => Object.hash(projectId, projectName, branchName);
}

/// Live project and branch names of one owner.
final class ProjectNameIndex {
  ProjectNameIndex({
    required Map<String, String> projects,
    required Map<String, String> branches,
  }) : _projects = Map.unmodifiable(projects),
       _branches = Map.unmodifiable(branches);

  static final ProjectNameIndex empty = ProjectNameIndex(
    projects: const {},
    branches: const {},
  );

  final Map<String, String> _projects;
  final Map<String, String> _branches;

  String? projectName(String projectId) => _projects[projectId];
  String? branchName(String branchId) => _branches[branchId];

  /// The names for a task placement; null when its project is not live.
  ProjectTaskNames? forPlacement(TaskPlacement placement) {
    final name = _projects[placement.projectId];
    if (name == null) return null;
    final branchId = placement.branchId;
    return ProjectTaskNames(
      projectId: placement.projectId,
      projectName: name,
      branchName: branchId == null ? null : _branches[branchId],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ProjectNameIndex &&
      _same(_projects, other._projects) &&
      _same(_branches, other._branches);

  @override
  int get hashCode => Object.hash(_projects.length, _branches.length);

  static bool _same(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}

/// Task to project/branch names, for Today and Focus (011). Implemented from
/// the Projects repository; Tasks' readers depend on this port only.
abstract interface class ProjectNamesPort {
  Stream<ProjectNameIndex> watch(String ownerId);
  Future<AppResult<ProjectNameIndex>> read(String ownerId);

  /// The names of one project task; null for a standalone, unknown or
  /// deleted task, or when its project is gone.
  Future<AppResult<ProjectTaskNames?>> lookupTask(
    String ownerId,
    String taskId,
  );
}
