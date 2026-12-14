import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

/// The translated names Tasks views share, and the sentences built from a
/// task's dates. Pure functions over [TasksStrings], so every view says the
/// same thing.
abstract final class TaskLabels {
  static String category(TaskCategory category, TasksStrings l10n) =>
      switch (category) {
        TaskCategory.work => l10n.taskCategoryWork,
        TaskCategory.study => l10n.taskCategoryStudy,
        TaskCategory.personal => l10n.taskCategoryPersonal,
        TaskCategory.health => l10n.taskCategoryHealth,
        TaskCategory.spiritual => l10n.taskCategorySpiritual,
        TaskCategory.finance => l10n.taskCategoryFinance,
        TaskCategory.other => l10n.taskCategoryOther,
      };

  /// The short name of a priority: «افعل أولاً», «خطط له», «فوّض», «تجاهل».
  static String quadrant(EisenhowerQuadrant quadrant, TasksStrings l10n) =>
      switch (quadrant) {
        EisenhowerQuadrant.urgentImportant => l10n.quadrantDo,
        EisenhowerQuadrant.notUrgentImportant => l10n.quadrantSchedule,
        EisenhowerQuadrant.urgentNotImportant => l10n.quadrantDelegate,
        EisenhowerQuadrant.notUrgentNotImportant => l10n.quadrantEliminate,
      };

  /// What a priority means: «عاجل ومهم» and the others.
  static String quadrantMeaning(
    EisenhowerQuadrant quadrant,
    TasksStrings l10n,
  ) => switch (quadrant) {
    EisenhowerQuadrant.urgentImportant => l10n.quadrantUrgentImportant,
    EisenhowerQuadrant.notUrgentImportant => l10n.quadrantNotUrgentImportant,
    EisenhowerQuadrant.urgentNotImportant => l10n.quadrantUrgentNotImportant,
    EisenhowerQuadrant.notUrgentNotImportant =>
      l10n.quadrantNotUrgentNotImportant,
  };

  /// Why an open task is overdue, said calmly: «من يوم الثلاثاء» for a
  /// scheduled day that passed (the weekday for the last six days, the date
  /// before that) or «انتهى الموعد 12:00» for a deadline that passed. Null
  /// when the task is not overdue.
  static String? overdueReason(
    Task task, {
    required DateTime today,
    required DateTime nowUtc,
    required TasksStrings l10n,
  }) {
    if (task.isCompleted || task.isDeleted) return null;
    final scheduledDate = task.scheduledDate;
    final scheduled = scheduledDate == null ? null : day(scheduledDate);
    if (scheduled != null && scheduled.isBefore(today)) {
      final daysAgo = today.difference(scheduled).inDays;
      return daysAgo <= 6
          ? l10n.taskOverdueWeekday(l10n.formatWeekday(scheduled))
          : l10n.taskOverdueDate(l10n.formatDay(scheduled));
    }
    final deadline = task.targetDeadline;
    if (deadline != null && deadline.toUtc().isBefore(nowUtc)) {
      return l10n.taskOverdueDeadline(l10n.formatTime(deadline.toLocal()));
    }
    return null;
  }

  /// «الموعد النهائي 20:00»: the time alone when the deadline is today, the
  /// day and time otherwise.
  static String? deadlineMeta(
    Task task, {
    required DateTime today,
    required TasksStrings l10n,
  }) {
    final deadline = task.targetDeadline?.toLocal();
    if (deadline == null) return null;
    final when = day(deadline) == today
        ? l10n.formatTime(deadline)
        : l10n.formatDayTime(deadline);
    return l10n.taskDeadlineMeta(when);
  }

  /// «اكتملت في الخميس 19 نوفمبر، 10:15».
  static String completedAt(DateTime at, TasksStrings l10n) =>
      l10n.taskCompletedAt(l10n.formatDayTime(at.toLocal()));

  /// The calendar day of [value] with no time.
  static DateTime day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
