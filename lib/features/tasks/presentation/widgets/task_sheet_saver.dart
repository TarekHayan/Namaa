import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';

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
  });

  final String title;
  final String? description;

  /// Null only for a project task whose date was cleared.
  final DateTime? scheduledDate;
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
/// writes the task's fields as a single local write, so a failure saves
/// nothing and the sheet can simply retry. The task's checklist is never
/// touched by the sheet.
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
  final AppResult<Task> result;
  if (task == null) {
    result = await cubit.createTask(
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
    );
  } else {
    result = await cubit.editTask(
      EditTaskInput(
        taskId: task.id,
        title: draft.title,
        description: draft.description,
        clearDescription: draft.description == null && task.description != null,
        scheduledDate: draft.scheduledDate,
        clearScheduledDate: draft.scheduledDate == null,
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
    );
  }
  final saved = result.valueOrNull;
  if (saved == null) return const TaskSaveFailed(null);
  return TaskSaved(saved);
}
