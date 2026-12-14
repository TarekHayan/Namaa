/// The names of the project and branch a project task sits under, for the
/// line «المشروع › المهمة الفرعية» in its sheet. Tasks does not know Projects:
/// the app supplies them.
final class TaskProjectNames {
  const TaskProjectNames({required this.project, this.branch, this.projectId});

  final String project;

  /// The project's ID, so a tap on its name can open it.
  final String? projectId;

  /// Null when the task sits directly under the project.
  final String? branch;
}
