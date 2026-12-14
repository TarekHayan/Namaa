import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/l10n/projects_strings_adapter.dart';
import 'package:namma_project/app/l10n/tasks_strings_adapter.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_task_sessions.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/task_actions.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet_parts.dart';

/// «≈ N جلسات تركيز»: Tasks does not know Focus, so the app splits the
/// estimate by the user's current focus length.
int taskFocusSessionsFor(int minutes) {
  final getIt = GetIt.instance;
  return focusSessionsNeeded(
    estimatedMinutes: minutes,
    focusMinutes: getIt.isRegistered<FocusTimerService>()
        ? getIt<FocusTimerService>().current.timer.lengths.focusMinutes
        : FocusPreset.defaultPreset.lengths!.focusMinutes,
  );
}

/// «إعداد التركيز»: a task starts with the user's current Focus lengths and a
/// long break after every fourth session.
TaskFocusPlan taskFocusDefaults() {
  final getIt = GetIt.instance;
  final lengths = getIt.isRegistered<FocusTimerService>()
      ? getIt<FocusTimerService>().current.timer.lengths
      : FocusPreset.defaultPreset.lengths!;
  return TaskFocusPlan(
    focusMinutes: lengths.focusMinutes,
    shortBreakMinutes: lengths.shortBreakMinutes,
    longBreakMinutes: lengths.longBreakMinutes,
  );
}

const Key kMapTaskDateKey = Key('map_task_date');
const Key kMapTaskTimeKey = Key('map_task_time');
const Key kMapTaskDeadlineKey = Key('map_task_deadline');
const Key kMapTaskDurationKey = Key('map_task_duration');
const Key kMapTaskDescriptionKey = Key('map_task_description');

Stream<Task?> _watchTask(String accountId, String taskId) =>
    GetIt.instance<TaskRepository>().watchProjectTasks(accountId).map((tasks) {
      for (final task in tasks) {
        if (task.id == taskId) return task;
      }
      return null;
    });

/// The priority, dates, time, length and description of the task an idea of a project's map
/// stands for, as the idea's sheet shows them. The priority is set here; any row calls [onEdit]: the
/// values are changed in the Tasks sheet ([openMapTaskSheet]).
class MapTaskDetails extends StatefulWidget {
  const MapTaskDetails({
    super.key,
    required this.accountId,
    required this.taskId,
    required this.onEdit,
  });

  final String accountId;
  final String taskId;
  final VoidCallback onEdit;

  @override
  State<MapTaskDetails> createState() => _MapTaskDetailsState();
}

class _MapTaskDetailsState extends State<MapTaskDetails> {
  late final Stream<Task?> _task = _watchTask(widget.accountId, widget.taskId);

  /// The task's box in the matrix, saved at once like a tick.
  Future<void> _setQuadrant(Task task, EisenhowerQuadrant quadrant) async {
    if (task.quadrant == quadrant) return;
    final toast = AppToast.of(context);
    final failed = resolveTasksStrings(context).taskSaveFailed;
    final getIt = GetIt.instance;
    final result = await getIt<TaskCommands>().editTask(
      EditTaskInput(taskId: task.id, quadrant: quadrant),
      expectedAccountId: task.accountId,
    );
    if (result.failureOrNull != null) {
      toast.show(failed, icon: AppIcons.alert);
    } else if (getIt.isRegistered<TaskSyncService>()) {
      unawaited(getIt<TaskSyncService>().synchronize());
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<Task?>(
    stream: _task,
    builder: (context, snapshot) {
      final task = snapshot.data;
      final l10n = resolveTasksStrings(context);
      final maps = resolveMindMapsStrings(context);
      final description = task?.description;
      final date = task?.scheduledDate;
      final time = task?.scheduledTime;
      final deadline = task?.targetDeadline?.toLocal();
      final minutes = task?.estimatedDurationMinutes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(l10n.taskQuadrantLabel),
          const SizedBox(height: AppSpacing.s2),
          if (task != null)
            TaskPriorityOptions(
              l10n: l10n,
              value: task.quadrant,
              onChanged: (value) => unawaited(_setQuadrant(task, value)),
            ),
          const SizedBox(height: AppSpacing.s3),
          AppValueGroup(
            children: [
              AppValueRow(
                key: kMapTaskDateKey,
                icon: AppIcons.calendar,
                label: maps.taskStart,
                value: date == null ? l10n.taskNoDate : l10n.formatDay(date),
                muted: date == null,
                onTap: widget.onEdit,
              ),
              AppValueRow(
                key: kMapTaskTimeKey,
                icon: AppIcons.time,
                label: l10n.taskScheduledTimeLabel,
                value: time == null ? l10n.taskNoTime : l10n.formatTime(time),
                muted: time == null,
                onTap: widget.onEdit,
              ),
              AppValueRow(
                key: kMapTaskDeadlineKey,
                icon: AppIcons.deadline,
                label: maps.taskEnd,
                value: deadline == null
                    ? l10n.taskNoDeadline
                    : l10n.formatDay(deadline),
                muted: deadline == null,
                onTap: widget.onEdit,
              ),
              AppValueRow(
                key: kMapTaskDurationKey,
                icon: AppIcons.duration,
                label: l10n.taskDurationLabel,
                value: minutes == null
                    ? l10n.taskDurationNone
                    : l10n.taskMinutesShort(minutes),
                muted: minutes == null,
                onTap: widget.onEdit,
              ),
              AppValueRow(
                key: kMapTaskDescriptionKey,
                icon: AppIcons.edit,
                label: l10n.taskDescriptionLabel,
                value: description ?? l10n.taskDescriptionHint,
                muted: description == null,
                onTap: widget.onEdit,
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// Opens the Tasks sheet, the one a project's page opens, for a task reached
/// from its project's map.
Future<void> openMapTaskSheet(
  BuildContext context,
  String accountId,
  String taskId,
) async {
  final getIt = GetIt.instance;
  final task = await _watchTask(accountId, taskId).first;
  if (task == null || !context.mounted) return;
  final cubit = getIt<TasksCubit>();
  try {
    final ready = cubit.stream.firstWhere(
      (state) => state is TasksReady || state is TasksFailure,
    );
    unawaited(cubit.load(accountId));
    await ready;
    final placement = task.placement;
    final names = placement == null
        ? null
        : (await getIt<ProjectRepository>().readNameIndex(
            accountId,
          )).valueOrNull?.forPlacement(placement);
    if (!context.mounted) return;
    final actions = _MapTaskActions(context, cubit);
    await showAppSheetHost(
      context,
      (placement, close) => TaskSheet(
        cubit: cubit,
        stringsResolver: resolveTasksStrings,
        accountId: accountId,
        session: getIt<CloudSessionPort>(),
        actions: actions,
        projectNames: names == null
            ? null
            : TaskProjectNames(
                project: names.projectName,
                branch: names.branchName,
              ),
        focusSessionsFor: taskFocusSessionsFor,
        focusDefaults: taskFocusDefaults,
        placement: placement,
        onClose: close,
        task: task,
      ),
    );
  } finally {
    await cubit.close();
  }
}

/// The sheet's immediate actions when it is open over a map.
final class _MapTaskActions implements TaskActions {
  _MapTaskActions(BuildContext context, this._cubit)
    : _toast = AppToast.of(context),
      _tasks = resolveTasksStrings(context),
      _projects = resolveProjectsStrings(context);

  final TasksCubit _cubit;
  final AppToast _toast;
  final TasksStrings _tasks;
  final ProjectsStrings _projects;

  void _failed() => _toast.show(_tasks.taskSaveFailed, icon: AppIcons.alert);

  @override
  Future<Task?> complete(Task task) async {
    final result = await _cubit.completeTask(task.id);
    if (result.failureOrNull != null) {
      _failed();
      return null;
    }
    final getIt = GetIt.instance;
    if (getIt.isRegistered<CompletionSoundService>()) {
      unawaited(getIt<CompletionSoundService>().onUserFinished(task.id));
    }
    _toast.show(_tasks.taskToastCompleted);
    return result.valueOrNull;
  }

  @override
  Future<Task?> reopen(Task task) async {
    final result = await _cubit.reopenTask(task.id);
    if (result.failureOrNull != null) {
      _failed();
      return null;
    }
    return result.valueOrNull;
  }

  @override
  Future<bool> delete(Task task) async {
    final commands = GetIt.instance<ProjectCommands>();
    final result = await commands.deleteTask(
      task.id,
      expectedAccountId: task.accountId,
    );
    final records = result.valueOrNull;
    if (records == null) {
      _failed();
      return false;
    }
    _toast.show(
      _projects.taskDeletedToast,
      icon: AppIcons.delete,
      actionLabel: _projects.undo,
      duration: AppMotion.undoToast,
      onAction: () => unawaited(
        commands.restore(records, expectedAccountId: task.accountId),
      ),
    );
    return true;
  }
}
