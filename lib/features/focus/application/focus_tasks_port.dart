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
  });

  final String id;
  final String title;

  /// The local calendar day the task is scheduled for, as Tasks stores it.
  final DateTime? scheduledDate;

  /// Optional scheduled time of day, as Tasks stores it.
  final DateTime? scheduledTime;

  /// True only for tasks in the «افعل أولاً» (`urgentImportant`) quadrant.
  final bool doFirst;

  /// The task's estimated duration in minutes, when it has one.
  final int? estimatedMinutes;

  /// The task's own focus settings, when it has them (010, 2026-12-13).
  final FocusTaskPlan? focusPlan;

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
          other.focusPlan == focusPlan;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    scheduledDate,
    scheduledTime,
    doFirst,
    estimatedMinutes,
    focusPlan,
  );
}

/// Read-only port through which Focus lists open tasks and refreshes a linked
/// task's title at completion (FR-013, FR-014).
abstract interface class FocusTasksPort {
  /// Open (not completed, not deleted) tasks belonging to [owner] in the
  /// canonical Tasks order. Emits an empty list when [owner] is not current.
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner);

  /// Reads one task of [owner] (including completed ones for title refresh at
  /// completion), or `null` when missing, deleted, or foreign.
  Future<AppResult<FocusTaskOption?>> readTask(String owner, String taskId);
}
