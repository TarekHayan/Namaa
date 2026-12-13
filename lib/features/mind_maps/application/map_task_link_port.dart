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
       stepTaskId = null,
       stepKind = MapLinkedStepKind.step,
       stepParentId = null;

  /// One checklist step of a Task, as an idea linked to the step sees it: [id]
  /// is the step's id, [title] its text, and [stepTaskId] its Task.
  const MapLinkedTask.step({
    required this.id,
    required String text,
    required this.completed,
    required String taskId,
    this.stepKind = MapLinkedStepKind.step,
    this.stepParentId,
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
      stepTaskId = null,
      stepKind = MapLinkedStepKind.step,
      stepParentId = null;

  final String id;
  final bool available;
  final String? title;
  final bool completed;
  final DateTime? completionChangedAt;

  /// The Task's checklist steps, in order (empty for a step entry).
  final List<MapLinkedStep> steps;

  /// Set only on a step entry: the Task the step belongs to.
  final String? stepTaskId;

  /// On a step entry: what the step is, and the group (or step) it sits
  /// under (null: the top level of the Task).
  final MapLinkedStepKind stepKind;
  final String? stepParentId;

  bool get isStep => stepTaskId != null;

  /// A group is done when its steps are, so it is never ticked by hand.
  bool get isGroup => isStep && stepKind == MapLinkedStepKind.group;
}

/// What a Task's checklist entry is (010, 2026-12-13).
enum MapLinkedStepKind { step, group, note }

/// One step of a linked Task. A group's [completed] is derived from the steps
/// under it. The steps of a Task come in tree order: a parent before the
/// entries under it.
final class MapLinkedStep {
  const MapLinkedStep({
    required this.id,
    required this.text,
    required this.completed,
    this.kind = MapLinkedStepKind.step,
    this.parentId,
  });

  final String id;
  final String text;
  final bool completed;
  final MapLinkedStepKind kind;
  final String? parentId;
}

/// One entry to put in a Task made from a Map, or added to one: the id is
/// shared with the idea it stands for.
final class MapStepDraft {
  const MapStepDraft({
    required this.id,
    required this.text,
    required this.kind,
    this.parentId,
  });

  final String id;
  final String text;
  final MapLinkedStepKind kind;
  final String? parentId;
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
        stepKind: step.kind,
        stepParentId: step.parentId,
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

  /// Creates a Task from a Map: [title] and its whole tree of [steps] (a
  /// parent before the entries under it) in one write. Returns the Task's id.
  Future<AppResult<String>> createTaskFromMap(
    String expectedOwner,
    String title,
    List<MapStepDraft> steps,
  );

  /// Adds one entry (a step, a group or a note) to a Task.
  Future<AppResult<void>> addStep(
    String expectedOwner,
    String taskId,
    MapStepDraft step,
  );

  /// Removes one entry from a Task, with everything under it.
  Future<AppResult<void>> removeStep(
    String expectedOwner,
    String taskId,
    String stepId,
  );

  /// Moves one entry under another group ([parentId], or the top level).
  Future<AppResult<void>> moveStep(
    String expectedOwner,
    String taskId,
    String stepId,
    String? parentId,
  );
}
