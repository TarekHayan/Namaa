import 'package:flutter/widgets.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';

/// One step in the sheet's draft. [id] is null until the step exists in the
/// saved task; [savedText] and [savedCompleted] are what the task holds, so a
/// save only writes the difference.
final class DraftStep {
  DraftStep({
    this.id,
    required String text,
    this.completed = false,
    required this.uid,
  }) : savedText = id == null ? null : text,
       savedCompleted = id == null ? null : completed,
       controller = TextEditingController(text: text),
       focus = FocusNode();

  /// A step the task already holds.
  factory DraftStep.saved(ChecklistItem item) => DraftStep(
    id: item.id,
    text: item.text,
    completed: item.completed,
    uid: item.id,
  );

  String? id;
  String? savedText;
  bool? savedCompleted;
  bool completed;

  /// A stable name for keys: the item's id, or a counter for a new step.
  final String uid;
  final TextEditingController controller;
  final FocusNode focus;

  String get text => controller.text.trim();

  void dispose() {
    controller.dispose();
    focus.dispose();
  }
}

/// Everything the sheet lets the person set, ready to save.
final class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.description,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.deadline,
    required this.deadlineChanged,
    required this.durationMinutes,
    required this.category,
    required this.quadrant,
    required this.steps,
  });

  final String title;
  final String? description;
  final DateTime scheduledDate;
  final DateTime? scheduledTime;
  final DateTime? deadline;

  /// The deadline was picked or cleared in the sheet, so its UTC offset is
  /// the device's now rather than the one the task stored.
  final bool deadlineChanged;
  final int? durationMinutes;
  final TaskCategory category;
  final EisenhowerQuadrant quadrant;
  final List<DraftStep> steps;
}

/// The result of saving a draft. [task] is the latest version the writes
/// reached: null when nothing was written, the created or edited task when a
/// later write failed (the sheet then keeps working on that task).
sealed class TaskSaveOutcome {
  const TaskSaveOutcome();
}

final class TaskSaved extends TaskSaveOutcome {
  const TaskSaved(this.task);

  final Task task;
}

final class TaskSaveFailed extends TaskSaveOutcome {
  const TaskSaveFailed(this.task);

  final Task? task;
}

/// Saves a [TaskDraft] through the cubit, as the sheet's «حفظ»:
///
/// * a new task is created, then its steps are added one by one (and the
///   checked ones marked);
/// * an existing task is edited, then its steps are brought in line: removed
///   steps removed, new ones added, changed text edited, changed checks set.
///
/// After every successful step write the draft step remembers what is saved,
/// so retrying after a failure never adds a step twice.
Future<TaskSaveOutcome> saveTaskDraft({
  required TasksCubit cubit,
  required Task? existing,
  required TaskDraft draft,
}) async {
  Task? task = existing;
  final deadlineOffset = draft.deadline == null
      ? null
      : draft.deadlineChanged
      ? draft.deadline!.timeZoneOffset.inMinutes
      : task?.targetDeadlineUtcOffsetMinutes;

  if (task == null) {
    final created = await cubit.createTask(
      CreateTaskInput(
        title: draft.title,
        description: draft.description,
        scheduledDate: draft.scheduledDate,
        scheduledTime: draft.scheduledTime,
        targetDeadline: draft.deadline,
        targetDeadlineUtcOffsetMinutes: deadlineOffset,
        category: draft.category,
        quadrant: draft.quadrant,
        estimatedDurationMinutes: draft.durationMinutes,
      ),
    );
    task = created.valueOrNull;
    if (task == null) return const TaskSaveFailed(null);
  } else {
    final edited = await cubit.editTask(
      EditTaskInput(
        taskId: task.id,
        title: draft.title,
        description: draft.description,
        clearDescription: draft.description == null && task.description != null,
        scheduledDate: draft.scheduledDate,
        scheduledTime: draft.scheduledTime,
        clearScheduledTime:
            draft.scheduledTime == null && task.scheduledTime != null,
        targetDeadline: draft.deadline,
        targetDeadlineUtcOffsetMinutes: deadlineOffset,
        clearTargetDeadline:
            draft.deadline == null && task.targetDeadline != null,
        category: draft.category,
        quadrant: draft.quadrant,
        estimatedDurationMinutes: draft.durationMinutes,
        clearEstimatedDuration:
            draft.durationMinutes == null &&
            task.estimatedDurationMinutes != null,
      ),
    );
    final latest = edited.valueOrNull;
    if (latest == null) return TaskSaveFailed(task);
    task = latest;
  }

  final keptIds = {
    for (final step in draft.steps)
      if (step.id != null) step.id!,
  };
  for (final item in task.checklistItems) {
    if (keptIds.contains(item.id)) continue;
    final removed = await cubit.removeChecklistItem(
      taskId: task!.id,
      itemId: item.id,
    );
    final latest = removed.valueOrNull;
    if (latest == null) return TaskSaveFailed(task);
    task = latest;
  }

  for (final step in draft.steps) {
    if (step.id == null) {
      final added = await cubit.addChecklistItem(
        taskId: task!.id,
        text: step.text,
      );
      final latest = added.valueOrNull;
      if (latest == null) return TaskSaveFailed(task);
      task = latest;
      final item = latest.checklistItems.reduce(
        (left, right) => left.order > right.order ? left : right,
      );
      step
        ..id = item.id
        ..savedText = item.text
        ..savedCompleted = false;
    } else if (step.text != step.savedText) {
      final edited = await cubit.editChecklistItem(
        taskId: task!.id,
        itemId: step.id!,
        text: step.text,
      );
      final latest = edited.valueOrNull;
      if (latest == null) return TaskSaveFailed(task);
      task = latest;
      step.savedText = step.text;
    }
    if (step.completed != step.savedCompleted) {
      final marked = await cubit.setChecklistItemCompleted(
        taskId: task!.id,
        itemId: step.id!,
        completed: step.completed,
      );
      final latest = marked.valueOrNull;
      if (latest == null) return TaskSaveFailed(task);
      task = latest;
      step.savedCompleted = step.completed;
    }
  }
  return TaskSaved(task!);
}
