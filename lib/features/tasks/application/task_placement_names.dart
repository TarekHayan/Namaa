import 'package:namma_project/features/tasks/domain/task_placement.dart';

/// The names a project task shows beside its title (011): its project's name
/// and, when it hangs under one, its branch's name.
final class TaskPlacementNames {
  const TaskPlacementNames({
    required this.projectId,
    required this.project,
    this.branch,
  });

  final String projectId;
  final String project;

  /// Null when the task sits directly under the project.
  final String? branch;

  @override
  bool operator ==(Object other) =>
      other is TaskPlacementNames &&
      projectId == other.projectId &&
      project == other.project &&
      branch == other.branch;

  @override
  int get hashCode => Object.hash(projectId, project, branch);
}

/// A snapshot of the live project and branch names of one owner.
final class TaskPlacementNameIndex {
  const TaskPlacementNameIndex(this._lookup);

  /// No project is known: every project task is treated as orphaned.
  static const TaskPlacementNameIndex empty = TaskPlacementNameIndex(_none);

  final TaskPlacementNames? Function(TaskPlacement placement) _lookup;

  static TaskPlacementNames? _none(TaskPlacement _) => null;

  /// The names for [placement]; null when its project is not live.
  TaskPlacementNames? forPlacement(TaskPlacement placement) =>
      _lookup(placement);
}

/// Where Today, Focus and the Tasks tab get the names of project tasks. The
/// app wires it to Projects, so none of them imports that feature.
abstract interface class TaskPlacementNamesSource {
  /// Emits the current names, then again whenever one changes.
  Stream<TaskPlacementNameIndex> watch(String ownerId);
}
