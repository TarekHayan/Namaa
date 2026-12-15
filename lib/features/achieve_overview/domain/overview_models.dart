/// Pure domain value types for the «إنجاز» overview v2 (read-only daily
/// secretary). They carry no Flutter types and no storage types from Tasks,
/// Projects, Habits, Focus or XP.
library;

/// The hour (local time) from which the brief greets with the evening.
const int kOverviewEveningHour = 17;

/// Maximum rows shown per group in «ما عليك اليوم» before «و N أخرى».
const int kOverviewGroupRowLimit = 5;

/// Maximum projects shown in «مشاريع قيد التنفيذ» before «كل المشاريع».
const int kOverviewProjectLimit = 3;

/// Maximum characters of a task title inside the brief's next-appointment line.
const int kOverviewAppointmentTitleMaxLength = 28;

/// Days of history required before the 14-day comparison is shown.
const int kOverviewComparisonDaysRequired = 14;

/// Number of days in the bar chart window.
const int kOverviewWeekDays = 7;

/// Maximum days ahead for «مواعيد قريبة» and task deadline hints.
const int kOverviewDeadlineWindowDays = 3;

/// Priority (Eisenhower quadrant) mapped from Tasks.
enum OverviewPriority { doFirst, schedule, delegate, eliminate }

/// One non-deleted task (standalone or project task) as the overview reads it.
final class OverviewTask {
  const OverviewTask({
    required this.id,
    required this.title,
    required this.isCompleted,
    this.scheduledDate,
    this.scheduledMinuteOfDay,
    this.priority = OverviewPriority.schedule,
    this.completedAtUtc,
    this.createdAtUtc,
    this.deadlineUtc,
    this.projectId,
    this.projectName,
  });

  final String id;
  final String title;
  final DateTime? scheduledDate;
  final int? scheduledMinuteOfDay;
  final bool isCompleted;
  final OverviewPriority priority;
  final DateTime? completedAtUtc;
  final DateTime? createdAtUtc;
  final DateTime? deadlineUtc;
  final String? projectId;
  final String? projectName;

  bool isScheduledOn(DateTime day) {
    final s = scheduledDate;
    return s != null &&
        s.year == day.year &&
        s.month == day.month &&
        s.day == day.day;
  }
}

/// One day's due/done projection for a habit.
final class OverviewHabitDayStatus {
  const OverviewHabitDayStatus({
    required this.date,
    required this.due,
    required this.done,
  });

  final DateTime date;
  final bool due;
  final bool done;
}

/// One non-deleted habit with today's status, current streak, and 14-day history.
final class OverviewHabit {
  const OverviewHabit({
    required this.id,
    required this.name,
    required this.target,
    required this.todayCount,
    required this.todayDone,
    required this.todayDue,
    this.streak = 0,
    this.earliestDate,
    this.recentDays = const [],
  });

  final String id;
  final String name;
  final int target;
  final int todayCount;
  final bool todayDone;
  final bool todayDue;
  final int streak;
  final DateTime? earliestDate;
  final List<OverviewHabitDayStatus> recentDays;
}

/// One live project with its computed progress, finish timestamp, next open task,
/// and candidate dates from open tasks/branches.
final class OverviewProject {
  const OverviewProject({
    required this.id,
    required this.name,
    required this.doneTasks,
    required this.totalTasks,
    required this.isFinished,
    this.createdAtUtc,
    this.finishedAtUtc,
    this.deadlineDay,
    this.nextOpenTaskTitle,
    this.openDates = const [],
  });

  final String id;
  final String name;
  final int doneTasks;
  final int totalTasks;
  final bool isFinished;
  final DateTime? createdAtUtc;
  final DateTime? finishedAtUtc;
  final DateTime? deadlineDay;
  final String? nextOpenTaskTitle;
  final List<DateTime> openDates;
}

/// One completed focus session as the overview reads it.
final class OverviewFocusSession {
  const OverviewFocusSession({
    required this.sessionId,
    required this.durationMinutes,
    required this.localDate,
    this.taskId,
    this.taskTitle,
  });

  final String sessionId;
  final int durationMinutes;
  final DateTime localDate;
  final String? taskId;
  final String? taskTitle;
}

/// One immutable XP award record from the shared award ledger.
final class OverviewXpAward {
  const OverviewXpAward({required this.amount, required this.awardedAtUtc});

  final int amount;
  final DateTime awardedAtUtc;
}

/// All plain inputs needed to compute the overview snapshot for [now].
final class OverviewInput {
  const OverviewInput({
    required this.now,
    this.tasks = const [],
    this.habits = const [],
    this.projects = const [],
    this.focusEntries = const [],
    this.pointAwards = const [],
  });

  final DateTime now;
  final List<OverviewTask> tasks;
  final List<OverviewHabit> habits;
  final List<OverviewProject> projects;
  final List<OverviewFocusSession> focusEntries;
  final List<OverviewXpAward> pointAwards;
}

/// Overall state mode of the overview page.
enum OverviewPageMode { newUser, quiet, allDone, normal }

/// Which fixed rule generates the brief sentence(s).
enum OverviewBriefKind {
  newUser,
  nothingToday,
  allDone,
  deadlinesOnly,
  remaining,
}

/// The top brief card data (Direction A: greeting, date, rules text, ring).
final class OverviewBrief {
  const OverviewBrief({
    required this.today,
    required this.isEvening,
    required this.kind,
    required this.openTasksCount,
    required this.openHabitsCount,
    required this.lateTasksCount,
    required this.allLateAreYesterday,
    required this.doneToday,
    required this.totalDueToday,
    required this.progressPercent,
    this.nextAppointmentTitle,
    this.nextAppointmentMinuteOfDay,
  });

  final DateTime today;
  final bool isEvening;
  final OverviewBriefKind kind;
  final int openTasksCount;
  final int openHabitsCount;
  final int lateTasksCount;
  final bool allLateAreYesterday;
  final int doneToday;
  final int totalDueToday;
  final int progressPercent;
  final String? nextAppointmentTitle;
  final int? nextAppointmentMinuteOfDay;

  bool get hasProgress => totalDueToday > 0;
}

/// Groups under «ما عليك اليوم».
enum OverviewTodayGroupKind { late, todayTasks, habitsLeft, comingDeadlines }

/// One row inside «ما عليك اليوم».
sealed class OverviewTodayRow {
  const OverviewTodayRow({required this.id, required this.title});

  final String id;
  final String title;
}

final class OverviewTaskRow extends OverviewTodayRow {
  const OverviewTaskRow({
    required super.id,
    required super.title,
    required this.priority,
    this.scheduledMinuteOfDay,
    this.daysLate,
    this.deadlineLocal,
    this.daysUntilDeadline,
    this.projectId,
    this.projectName,
    this.isDeadlineOnly = false,
  });

  final OverviewPriority priority;
  final int? scheduledMinuteOfDay;
  final int? daysLate;
  final DateTime? deadlineLocal;
  final int? daysUntilDeadline;
  final String? projectId;
  final String? projectName;
  final bool isDeadlineOnly;
}

final class OverviewHabitRow extends OverviewTodayRow {
  const OverviewHabitRow({
    required super.id,
    required super.title,
    required this.count,
    required this.target,
  });

  final int count;
  final int target;
}

/// One non-empty group in «ما عليك اليوم», capped at 5 rows.
final class OverviewTodayGroup {
  const OverviewTodayGroup({
    required this.kind,
    required this.totalCount,
    required this.rows,
    required this.overflowCount,
  });

  final OverviewTodayGroupKind kind;
  final int totalCount;
  final List<OverviewTodayRow> rows;
  final int overflowCount;

  bool get hasMore => overflowCount > 0;
}

/// The four metric cards in «أرقامك».
enum OverviewNumberCardKind { tasks, focus, habits, xp }

/// One bar column in a 7-day chart (`value == null` means before first data).
final class OverviewBarPoint {
  const OverviewBarPoint({
    required this.date,
    required this.value,
    required this.isToday,
  });

  final DateTime date;
  final int? value;
  final bool isToday;

  bool get isGhost => value == null;
}

/// Data for one card in «أرقامك».
final class OverviewNumberCard {
  const OverviewNumberCard({
    required this.kind,
    required this.todayValue,
    required this.todayTotal,
    required this.todayCommitmentPercent,
    required this.longestStreak,
    required this.bars,
    required this.weekSummaryValue,
    required this.hasComparison,
    this.previousWeekSummaryValue,
    this.delta,
  });

  final OverviewNumberCardKind kind;
  final int todayValue;
  final int todayTotal;
  final int todayCommitmentPercent;
  final int longestStreak;
  final List<OverviewBarPoint> bars;
  final int weekSummaryValue;
  final bool hasComparison;
  final int? previousWeekSummaryValue;
  final int? delta;
}

/// One true achievement line in «إنجازاتك هذا الأسبوع».
sealed class OverviewAchievement {
  const OverviewAchievement();
}

final class OverviewBestDayAchievement extends OverviewAchievement {
  const OverviewBestDayAchievement({
    required this.date,
    required this.tasksDone,
  });

  final DateTime date;
  final int tasksDone;
}

final class OverviewStreakAchievement extends OverviewAchievement {
  const OverviewStreakAchievement({
    required this.habitName,
    required this.days,
  });

  final String habitName;
  final int days;
}

final class OverviewFinishedProjectAchievement extends OverviewAchievement {
  const OverviewFinishedProjectAchievement({
    required this.projectId,
    required this.projectName,
  });

  final String projectId;
  final String projectName;
}

final class OverviewTopFocusAchievement extends OverviewAchievement {
  const OverviewTopFocusAchievement({
    required this.taskId,
    required this.taskTitle,
    required this.minutes,
  });

  final String taskId;
  final String taskTitle;
  final int minutes;
}

/// One project row in «مشاريع قيد التنفيذ».
final class OverviewProjectItem {
  const OverviewProjectItem({
    required this.id,
    required this.name,
    required this.doneTasks,
    required this.totalTasks,
    this.nextOpenTaskTitle,
    this.nearestDate,
    this.daysUntilNearestDate,
  });

  final String id;
  final String name;
  final int doneTasks;
  final int totalTasks;
  final String? nextOpenTaskTitle;
  final DateTime? nearestDate;
  final int? daysUntilNearestDate;

  double get fraction => totalTasks == 0 ? 0 : doneTasks / totalTasks;
}

/// The complete read-only value model for one overview frame.
final class OverviewSnapshot {
  const OverviewSnapshot({
    required this.today,
    required this.isEvening,
    required this.mode,
    required this.firstDataDay,
    required this.hasComparison,
    required this.tasksDoneToday,
    required this.tasksTotalToday,
    required this.habitsDoneToday,
    required this.habitsTotalToday,
    required this.brief,
    required this.todayGroups,
    required this.openTaskIds,
    required this.numberCards,
    required this.achievements,
    required this.projectsInProgress,
  });

  final DateTime today;
  final bool isEvening;
  final OverviewPageMode mode;
  final DateTime? firstDataDay;
  final bool hasComparison;
  final int tasksDoneToday;
  final int tasksTotalToday;
  final int habitsDoneToday;
  final int habitsTotalToday;
  final OverviewBrief brief;
  final List<OverviewTodayGroup> todayGroups;

  /// All open task IDs currently in Late, Today's tasks, or Coming deadlines.
  final Set<String> openTaskIds;
  final List<OverviewNumberCard> numberCards;
  final List<OverviewAchievement> achievements;
  final List<OverviewProjectItem> projectsInProgress;

  bool get isNewUser => mode == OverviewPageMode.newUser;
}

/// Calendar day helper (year, month, day only).
DateTime overviewDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Adds [days] calendar days without DST hour-shift drift.
DateTime overviewAddDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// A day as the Habits and Focus records key it: `yyyy-MM-dd`.
String overviewDateKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
