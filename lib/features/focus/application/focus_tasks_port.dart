import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';

/// Read-only projection of an owner's Task shown in the Focus task picker.
final class FocusTaskOption {
  const FocusTaskOption({
    required this.id,
    required this.title,
    required this.scheduledDate,
    this.scheduledTime,
    required this.doFirst,
    this.estimatedMinutes,
    this.focusPlan,
    this.projectName,
    this.branchName,
  });

  final String id;
  final String title;

  /// The local calendar day the task is scheduled for, as Tasks stores it;
  /// null for a project task with no date (011).
  final DateTime? scheduledDate;

  /// Optional scheduled time of day, as Tasks stores it.
  final DateTime? scheduledTime;

  /// True only for tasks in the «افعل أولاً» (`urgentImportant`) quadrant.
  final bool doFirst;

  /// The task's estimated duration in minutes, when it has one.
  final int? estimatedMinutes;

  /// The task's own focus settings, when it has them (010, 2026-12-13).
  final FocusTaskPlan? focusPlan;

  /// The project this task belongs to and the branch under which it hangs
  /// (011); both null for a standalone task.
  final String? projectName;
  final String? branchName;

  bool get isProjectTask => projectName != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusTaskOption &&
          other.id == id &&
          other.title == title &&
          other.scheduledDate == scheduledDate &&
          other.scheduledTime == scheduledTime &&
          other.doFirst == doFirst &&
          other.estimatedMinutes == estimatedMinutes &&
          other.focusPlan == focusPlan &&
          other.projectName == projectName &&
          other.branchName == branchName;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    scheduledDate,
    scheduledTime,
    doFirst,
    estimatedMinutes,
    focusPlan,
    projectName,
    branchName,
  );
}

/// Read-only port through which Focus lists open tasks and refreshes a linked
/// task's title at completion (FR-013, FR-014).
abstract interface class FocusTasksPort {
  /// Open (not completed, not deleted) tasks belonging to [owner]: standalone
  /// tasks in the canonical Tasks order, then open project tasks (dated or
  /// not) of live projects. Emits an empty list when [owner] is not current.
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner);

  /// Reads one task of [owner] (including completed ones for title refresh at
  /// completion), or `null` when missing, deleted, or foreign.
  Future<AppResult<FocusTaskOption?>> readTask(String owner, String taskId);
}
