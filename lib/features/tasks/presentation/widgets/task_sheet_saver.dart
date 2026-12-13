import 'package:flutter/widgets.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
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
    this.kind = ChecklistItemKind.step,
    this.parentId,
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
    kind: item.kind,
    parentId: item.parentId,
  );

  String? id;
  String? savedText;
  bool? savedCompleted;
  bool completed;

  /// A stable name for keys: the item's id, or a counter for a new step.
  final String uid;

  /// What the item is, and the group (or step) it sits under. Only a step is
  /// edited or ticked here; a group or a note comes from a map and is shown
  /// as it is (010, 2026-12-13).
  final ChecklistItemKind kind;
  final String? parentId;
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
    this.focusPlan,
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

  /// The task's own focus setup; null leaves it off.
  final TaskFocusPlan? focusPlan;
  final TaskCategory category;
  final EisenhowerQuadrant quadrant;
  final List<DraftStep> steps;
}

/// The result of saving a draft. The save is atomic, so a failure carries no
/// task: nothing was written.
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

/// Saves a [TaskDraft] through the cubit, as the sheet's «حفظ»: one command
/// writes the task's fields and its whole checklist (steps removed, added,
/// retexted, checked) as a single local write, so a failure saves nothing and
/// the sheet can simply retry.
Future<TaskSaveOutcome> saveTaskDraft({
  required TasksCubit cubit,
  required Task? existing,
  required TaskDraft draft,
}) async {
  final task = existing;
  final deadlineOffset = draft.deadline == null
      ? null
      : draft.deadlineChanged
      ? draft.deadline!.timeZoneOffset.inMinutes
      : task?.targetDeadlineUtcOffsetMinutes;
  final steps = [
    for (final step in draft.steps)
      ChecklistStepInput(
        id: step.id,
        text: step.text,
        completed: step.completed,
      ),
  ];

  final AppResult<Task> result;
  if (task == null) {
    result = await cubit.createTaskWithChecklist(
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
        focusPlan: draft.focusPlan,
      ),
      steps,
    );
  } else {
    result = await cubit.editTaskWithChecklist(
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
        focusPlan: draft.focusPlan,
        clearFocusPlan: draft.focusPlan == null && task.focusPlan != null,
      ),
      steps,
    );
  }
  final saved = result.valueOrNull;
  if (saved == null) return const TaskSaveFailed(null);
  return TaskSaved(saved);
}
