import 'package:namma_project/core/domain/results/app_result.dart';

/// A privacy-safe view of a Task owned by the active account.
final class MapLinkedTask {
  const MapLinkedTask.available({
    required this.id,
    required this.title,
    required this.completed,
    required this.completionChangedAt,
    this.steps = const [],
  }) : available = true,
       stepTaskId = null;

  /// One checklist step of a Task, as an idea linked to the step sees it: [id]
  /// is the step's id, [title] its text, and [stepTaskId] its Task.
  const MapLinkedTask.step({
    required this.id,
    required String text,
    required this.completed,
    required String taskId,
  }) : available = true,
       title = text,
       completionChangedAt = null,
       steps = const [],
       stepTaskId = taskId;

  const MapLinkedTask.unavailable(this.id)
    : available = false,
      title = null,
      completed = false,
      completionChangedAt = null,
      steps = const [],
      stepTaskId = null;

  final String id;
  final bool available;
  final String? title;
  final bool completed;
  final DateTime? completionChangedAt;

  /// The Task's checklist steps, in order (empty for a step entry).
  final List<MapLinkedStep> steps;

  /// Set only on a step entry: the Task the step belongs to.
  final String? stepTaskId;

  bool get isStep => stepTaskId != null;
}

/// One step of a linked Task.
final class MapLinkedStep {
  const MapLinkedStep({
    required this.id,
    required this.text,
    required this.completed,
  });

  final String id;
  final String text;
  final bool completed;
}

/// The Tasks the user can link plus one entry for each of their steps, by id.
/// An idea linked to a step finds it here under the step's id.
Map<String, MapLinkedTask> indexMapLinkedTasks(Iterable<MapLinkedTask> tasks) {
  final index = <String, MapLinkedTask>{};
  for (final task in tasks) {
    index[task.id] = task;
    for (final step in task.steps) {
      index[step.id] = MapLinkedTask.step(
        id: step.id,
        text: step.text,
        completed: step.completed,
        taskId: task.id,
      );
    }
  }
  return index;
}

abstract interface class MapTaskLinkPort {
  /// An authenticated chooser is complete only after initial Task sync.
  Future<AppResult<void>> ensurePickerReady(String expectedOwner);
  Stream<List<MapLinkedTask>> watchAccessibleTasks(String expectedOwner);
  Future<AppResult<MapLinkedTask>> readLinkedTask(
    String expectedOwner,
    String taskId,
  );
  Future<AppResult<void>> complete(String expectedOwner, String taskId);
  Future<AppResult<void>> reopen(String expectedOwner, String taskId);

  /// Ticks or unticks one checklist step of a Task.
  Future<AppResult<void>> setStepCompleted(
    String expectedOwner,
    String taskId,
    String stepId, {
    required bool completed,
  });

  /// Changes the text of one checklist step of a Task.
  Future<AppResult<void>> renameStep(
    String expectedOwner,
    String taskId,
    String stepId,
    String text,
  );
}
