import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';

/// Pure projections over canonical Task aggregate instances.
abstract final class TaskRules {
  static List<Task> all(Iterable<Task> source) =>
      List<Task>.unmodifiable(source.where((task) => !task.isDeleted));

  /// Every task scheduled on [localDate], open or completed.
  static List<Task> scheduledOn(Iterable<Task> source, DateTime localDate) =>
      List<Task>.unmodifiable(
        source.where(
          (task) =>
              !task.isDeleted &&
              task.scheduledDate != null &&
              _sameDate(task.scheduledDate!, localDate),
        ),
      );

  /// Open tasks scheduled on a day before [localDate].
  static List<Task> openBefore(Iterable<Task> source, DateTime localDate) {
    final today = DateTime(localDate.year, localDate.month, localDate.day);
    return List<Task>.unmodifiable(
      source.where(
        (task) =>
            _isOpen(task) && (task.scheduledDate?.isBefore(today) ?? false),
      ),
    );
  }

  static List<Task> completed(Iterable<Task> source) => List<Task>.unmodifiable(
    source.where((task) => !task.isDeleted && task.isCompleted),
  );

  static List<Task> byCategory(Iterable<Task> source, TaskCategory category) =>
      List<Task>.unmodifiable(
        source.where((task) => !task.isDeleted && task.category == category),
      );

  static Map<EisenhowerQuadrant, List<Task>> matrix(Iterable<Task> source) {
    final result = <EisenhowerQuadrant, List<Task>>{
      for (final quadrant in EisenhowerQuadrant.values) quadrant: <Task>[],
    };
    for (final task in source) {
      if (_isOpen(task)) {
        result[task.quadrant]!.add(task);
      }
    }
    return Map<EisenhowerQuadrant, List<Task>>.unmodifiable({
      for (final entry in result.entries)
        entry.key: List<Task>.unmodifiable(entry.value),
    });
  }

  /// The start moment of a task: its day plus the time of day when it has
  /// one, else the start of the day.
  static DateTime startOf(DateTime scheduledDate, DateTime? scheduledTime) =>
      DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledTime?.hour ?? 0,
        scheduledTime?.minute ?? 0,
      );

  /// Whether [deadline] may follow a start of [scheduledDate] and
  /// [scheduledTime] (2026-12-13): it must be after the start. When the start
  /// has no time, any time on the start day is fine. No deadline is always
  /// allowed. Applies to new writes only; stored tasks are not checked.
  static bool isDeadlineAfterStart({
    required DateTime scheduledDate,
    required DateTime? scheduledTime,
    required DateTime? deadline,
  }) {
    if (deadline == null) return true;
    final local = deadline.toLocal();
    if (scheduledTime == null) {
      final day = DateTime(local.year, local.month, local.day);
      return !day.isBefore(
        DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day),
      );
    }
    return local.isAfter(startOf(scheduledDate, scheduledTime));
  }

  /// Whether [plan] fits a task estimated at [durationMinutes] (2026-12-13):
  /// a plan needs a duration, and its focus length may not exceed it (equal
  /// is one session with no break). No plan is always valid.
  static bool isFocusPlanValid({
    required TaskFocusPlan? plan,
    required int? durationMinutes,
  }) {
    if (plan == null) return true;
    if (durationMinutes == null || durationMinutes < 1) return false;
    return plan.focusMinutes <= durationMinutes;
  }

  /// What an existing [plan] becomes when the estimate changes to
  /// [durationMinutes]: cleared duration removes the plan; a duration lower
  /// than the focus length lowers the focus length to it ([clamped], so the
  /// UI can say so); otherwise the plan stays as it was.
  static TaskFocusPlanOutcome reconcileFocusPlan({
    required TaskFocusPlan? plan,
    required int? durationMinutes,
  }) {
    if (plan == null) return const TaskFocusPlanOutcome(plan: null);
    if (durationMinutes == null || durationMinutes < 1) {
      return const TaskFocusPlanOutcome(plan: null, removed: true);
    }
    if (plan.focusMinutes > durationMinutes) {
      return TaskFocusPlanOutcome(
        plan: plan.copyWith(focusMinutes: durationMinutes),
        clamped: true,
      );
    }
    return TaskFocusPlanOutcome(plan: plan);
  }

  static bool _isOpen(Task task) => !task.isDeleted && !task.isCompleted;

  static bool _sameDate(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}
