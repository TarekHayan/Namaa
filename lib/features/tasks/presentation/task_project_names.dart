/// The names of the project and branch a project task sits under, for the
/// line «المشروع › المهمة الفرعية» in its sheet. Tasks does not know Projects:
/// the app supplies them.
final class TaskProjectNames {
  const TaskProjectNames({required this.project, this.branch});

  final String project;

  /// Null when the task sits directly under the project.
  final String? branch;
}
