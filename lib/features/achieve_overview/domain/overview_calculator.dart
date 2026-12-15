/// Pure calculation of the «إنجاز» overview v2 snapshot from plain inputs.
library;

import 'dart:math' as math;

import 'overview_models.dart';

/// Builds the complete read-only overview [OverviewSnapshot] for [input].
OverviewSnapshot computeOverview(OverviewInput input) {
  final now = input.now;
  final today = overviewDateOnly(now);
  final isEvening = now.hour >= kOverviewEveningHour;

  final isNewUser =
      input.tasks.isEmpty &&
      input.habits.isEmpty &&
      input.projects.isEmpty &&
      input.focusEntries.isEmpty &&
      input.pointAwards.isEmpty;

  final projectNamesById = <String, String>{
    for (final project in input.projects) project.id: project.name,
  };
  final taskTitlesById = <String, String>{
    for (final task in input.tasks) task.id: task.title,
  };

  final firstDataDay = _computeFirstDataDay(input, today);
  final hasComparison =
      firstDataDay != null &&
      today.difference(firstDataDay).inDays >= kOverviewComparisonDaysRequired;

  // --- Today's due & done counts ---
  var tasksTotalToday = 0;
  var tasksDoneToday = 0;
  final lateTasks = <_IndexedTask>[];
  final openTodayTasks = <_IndexedTask>[];

  for (var i = 0; i < input.tasks.length; i++) {
    final task = input.tasks[i];
    final scheduled = task.scheduledDate == null
        ? null
        : overviewDateOnly(task.scheduledDate!);
    if (scheduled == today) {
      tasksTotalToday += 1;
      if (task.isCompleted) tasksDoneToday += 1;
    }
    if (task.isCompleted || scheduled == null) continue;
    if (scheduled.isBefore(today)) {
      lateTasks.add(_IndexedTask(i, task, scheduled));
    } else if (scheduled == today) {
      openTodayTasks.add(_IndexedTask(i, task, scheduled));
    }
  }

  // Late: oldest scheduled day first, preserving repository order on ties.
  lateTasks.sort((a, b) {
    final byDate = a.scheduledDay.compareTo(b.scheduledDay);
    return byDate != 0 ? byDate : a.index.compareTo(b.index);
  });

  // Today: timed tasks first by time, then priority, then repository order.
  openTodayTasks.sort((a, b) {
    final xt = a.task.scheduledMinuteOfDay;
    final yt = b.task.scheduledMinuteOfDay;
    if (xt != null && yt != null && xt != yt) return xt.compareTo(yt);
    if ((xt == null) != (yt == null)) return xt == null ? 1 : -1;
    final byPriority = a.task.priority.index.compareTo(b.task.priority.index);
    if (byPriority != 0) return byPriority;
    return a.index.compareTo(b.index);
  });

  // Habits today.
  var habitsTotalToday = 0;
  var habitsDoneToday = 0;
  final openHabits = <OverviewHabit>[];
  for (final habit in input.habits) {
    if (!habit.todayDue) continue;
    habitsTotalToday += 1;
    if (habit.todayDone) {
      habitsDoneToday += 1;
    } else {
      openHabits.add(habit);
    }
  }

  // Coming deadlines: open tasks with a deadline in the next 3 days (0..3)
  // that are not already in Late or Today.
  final listedIds = <String>{
    for (final entry in lateTasks) entry.task.id,
    for (final entry in openTodayTasks) entry.task.id,
  };
  final comingDeadlines = <_DeadlineTask>[];
  for (var i = 0; i < input.tasks.length; i++) {
    final task = input.tasks[i];
    if (task.isCompleted || listedIds.contains(task.id)) continue;
    final deadline = task.deadlineUtc;
    if (deadline == null) continue;
    final localDeadline = deadline.toLocal();
    final deadlineDay = overviewDateOnly(localDeadline);
    final diff = deadlineDay.difference(today).inDays;
    if (diff >= 0 && diff <= kOverviewDeadlineWindowDays) {
      comingDeadlines.add(
        _DeadlineTask(i, task, localDeadline, deadlineDay, diff),
      );
    }
  }
  comingDeadlines.sort((a, b) {
    final byDeadline = a.localDeadline.compareTo(b.localDeadline);
    if (byDeadline != 0) return byDeadline;
    final byPriority = a.task.priority.index.compareTo(b.task.priority.index);
    if (byPriority != 0) return byPriority;
    return a.index.compareTo(b.index);
  });

  // Build «ما عليك اليوم» groups (only non-empty groups, max 5 rows each).
  final todayGroups = <OverviewTodayGroup>[];
  if (lateTasks.isNotEmpty) {
    todayGroups.add(
      _buildGroup(OverviewTodayGroupKind.late, [
        for (final entry in lateTasks)
          OverviewTaskRow(
            id: entry.task.id,
            title: entry.task.title,
            priority: entry.task.priority,
            daysLate: today.difference(entry.scheduledDay).inDays,
            projectId: entry.task.projectId,
            projectName:
                entry.task.projectName ??
                projectNamesById[entry.task.projectId],
          ),
      ]),
    );
  }
  if (openTodayTasks.isNotEmpty) {
    todayGroups.add(
      _buildGroup(OverviewTodayGroupKind.todayTasks, [
        for (final entry in openTodayTasks)
          _todayTaskRow(entry.task, today, projectNamesById),
      ]),
    );
  }
  if (openHabits.isNotEmpty) {
    todayGroups.add(
      _buildGroup(OverviewTodayGroupKind.habitsLeft, [
        for (final habit in openHabits)
          OverviewHabitRow(
            id: habit.id,
            title: habit.name,
            count: habit.todayCount,
            target: habit.target,
          ),
      ]),
    );
  }
  if (comingDeadlines.isNotEmpty) {
    todayGroups.add(
      _buildGroup(OverviewTodayGroupKind.comingDeadlines, [
        for (final entry in comingDeadlines)
          OverviewTaskRow(
            id: entry.task.id,
            title: entry.task.title,
            priority: entry.task.priority,
            deadlineLocal: entry.localDeadline,
            daysUntilDeadline: entry.daysUntil,
            projectId: entry.task.projectId,
            projectName:
                entry.task.projectName ??
                projectNamesById[entry.task.projectId],
            isDeadlineOnly: true,
          ),
      ]),
    );
  }

  final openTaskIds = <String>{
    ...listedIds,
    for (final entry in comingDeadlines) entry.task.id,
  };

  // --- Brief ---
  final totalDueToday = tasksTotalToday + habitsTotalToday;
  final doneToday = tasksDoneToday + habitsDoneToday;
  final progressPercent = totalDueToday == 0
      ? 0
      : ((doneToday * 100) / totalDueToday).round();

  final OverviewBriefKind briefKind;
  if (isNewUser) {
    briefKind = OverviewBriefKind.newUser;
  } else if (totalDueToday == 0 &&
      lateTasks.isEmpty &&
      openTodayTasks.isEmpty &&
      comingDeadlines.isEmpty) {
    briefKind = OverviewBriefKind.nothingToday;
  } else if (openTodayTasks.isEmpty &&
      openHabits.isEmpty &&
      lateTasks.isEmpty &&
      comingDeadlines.isEmpty) {
    briefKind = OverviewBriefKind.allDone;
  } else if (openTodayTasks.isEmpty &&
      openHabits.isEmpty &&
      lateTasks.isEmpty &&
      comingDeadlines.isNotEmpty) {
    briefKind = OverviewBriefKind.deadlinesOnly;
  } else {
    briefKind = OverviewBriefKind.remaining;
  }

  OverviewTask? nextTimed;
  for (final entry in openTodayTasks) {
    if (entry.task.scheduledMinuteOfDay != null) {
      nextTimed = entry.task;
      break;
    }
  }

  final brief = OverviewBrief(
    today: today,
    isEvening: isEvening,
    kind: briefKind,
    openTasksCount: openTodayTasks.length,
    openHabitsCount: openHabits.length,
    lateTasksCount: lateTasks.length,
    allLateAreYesterday:
        lateTasks.isNotEmpty &&
        lateTasks.every(
          (entry) => today.difference(entry.scheduledDay).inDays == 1,
        ),
    doneToday: doneToday,
    totalDueToday: totalDueToday,
    progressPercent: progressPercent,
    nextAppointmentTitle: nextTimed == null
        ? null
        : _truncateAppointmentTitle(nextTimed.title),
    nextAppointmentMinuteOfDay: nextTimed?.scheduledMinuteOfDay,
  );

  // Page mode.
  final OverviewPageMode mode;
  if (isNewUser) {
    mode = OverviewPageMode.newUser;
  } else if (todayGroups.isEmpty && totalDueToday > 0) {
    mode = OverviewPageMode.allDone;
  } else if (todayGroups.isEmpty) {
    mode = OverviewPageMode.quiet;
  } else {
    mode = OverviewPageMode.normal;
  }

  // --- 14-day windows ---
  final weekDays = [
    for (var i = kOverviewWeekDays - 1; i >= 0; i--) overviewAddDays(today, -i),
  ];
  final prevWeekDays = [
    for (var i = kOverviewWeekDays * 2 - 1; i >= kOverviewWeekDays; i--)
      overviewAddDays(today, -i),
  ];

  // Tasks completed per day by completedAt.
  final tasksCompletedByDay = <DateTime, int>{};
  for (final task in input.tasks) {
    final completedAt = task.completedAtUtc;
    if (!task.isCompleted || completedAt == null) continue;
    final day = overviewDateOnly(completedAt.toLocal());
    tasksCompletedByDay[day] = (tasksCompletedByDay[day] ?? 0) + 1;
  }

  // Focus sessions per day & per task this week.
  final focusMinutesByDay = <DateTime, int>{};
  var todayFocusSessions = 0;
  var todayFocusMinutes = 0;
  final weekStart = weekDays.first;
  final weekTaskFocus = <String, _TaskFocusAcc>{};
  for (final session in input.focusEntries) {
    final day = overviewDateOnly(session.localDate);
    focusMinutesByDay[day] =
        (focusMinutesByDay[day] ?? 0) + session.durationMinutes;
    if (day == today) {
      todayFocusSessions += 1;
      todayFocusMinutes += session.durationMinutes;
    }
    if (!day.isBefore(weekStart) && !day.isAfter(today)) {
      final taskId = session.taskId;
      if (taskId != null && session.durationMinutes > 0) {
        final existing = weekTaskFocus[taskId];
        final title = taskTitlesById[taskId] ?? session.taskTitle ?? '';
        if (existing == null) {
          weekTaskFocus[taskId] = _TaskFocusAcc(
            taskId: taskId,
            title: title,
            minutes: session.durationMinutes,
          );
        } else {
          existing.minutes += session.durationMinutes;
          if (existing.title.isEmpty && title.isNotEmpty) {
            existing.title = title;
          }
        }
      }
    }
  }

  // Habits per-day commitment % and longest current streak.
  final habitDueByDay = <DateTime, int>{};
  final habitDoneByDay = <DateTime, int>{};
  var longestStreak = 0;
  String? longestStreakHabitName;
  for (final habit in input.habits) {
    if (habit.streak > longestStreak) {
      longestStreak = habit.streak;
      longestStreakHabitName = habit.name;
    }
    for (final status in habit.recentDays) {
      final day = overviewDateOnly(status.date);
      if (status.due) {
        habitDueByDay[day] = (habitDueByDay[day] ?? 0) + 1;
        if (status.done) {
          habitDoneByDay[day] = (habitDoneByDay[day] ?? 0) + 1;
        }
      }
    }
  }
  final habitPercentByDay = <DateTime, int>{};
  for (final day in [...prevWeekDays, ...weekDays]) {
    final due = habitDueByDay[day] ?? 0;
    final done = habitDoneByDay[day] ?? 0;
    habitPercentByDay[day] = due == 0 ? 0 : ((done * 100) / due).round();
  }
  final todayHabitPercent = habitsTotalToday == 0
      ? 0
      : ((habitsDoneToday * 100) / habitsTotalToday).round();

  // XP awards per day.
  final xpByDay = <DateTime, int>{};
  for (final award in input.pointAwards) {
    final day = overviewDateOnly(award.awardedAtUtc.toLocal());
    xpByDay[day] = (xpByDay[day] ?? 0) + award.amount;
  }

  // --- Number cards (hide unused sections) ---
  final numberCards = <OverviewNumberCard>[];
  if (!isNewUser) {
    if (input.tasks.isNotEmpty) {
      numberCards.add(
        _buildSumCard(
          kind: OverviewNumberCardKind.tasks,
          todayValue: tasksDoneToday,
          todayTotal: tasksTotalToday,
          today: today,
          firstDataDay: firstDataDay,
          hasComparison: hasComparison,
          weekDays: weekDays,
          prevWeekDays: prevWeekDays,
          valuesByDay: tasksCompletedByDay,
        ),
      );
    }
    if (input.focusEntries.isNotEmpty) {
      numberCards.add(
        _buildSumCard(
          kind: OverviewNumberCardKind.focus,
          todayValue: todayFocusMinutes,
          todayTotal: todayFocusSessions,
          today: today,
          firstDataDay: firstDataDay,
          hasComparison: hasComparison,
          weekDays: weekDays,
          prevWeekDays: prevWeekDays,
          valuesByDay: focusMinutesByDay,
        ),
      );
    }
    if (input.habits.isNotEmpty) {
      numberCards.add(
        _buildHabitsCard(
          todayDone: habitsDoneToday,
          todayTotal: habitsTotalToday,
          todayCommitmentPercent: todayHabitPercent,
          longestStreak: longestStreak,
          today: today,
          firstDataDay: firstDataDay,
          hasComparison: hasComparison,
          weekDays: weekDays,
          prevWeekDays: prevWeekDays,
          percentByDay: habitPercentByDay,
        ),
      );
    }
    if (input.pointAwards.isNotEmpty) {
      numberCards.add(
        _buildSumCard(
          kind: OverviewNumberCardKind.xp,
          todayValue: xpByDay[today] ?? 0,
          todayTotal: 0,
          today: today,
          firstDataDay: firstDataDay,
          hasComparison: hasComparison,
          weekDays: weekDays,
          prevWeekDays: prevWeekDays,
          valuesByDay: xpByDay,
        ),
      );
    }
  }

  // --- Achievements this week (only lines that are true) ---
  final achievements = <OverviewAchievement>[];
  if (!isNewUser) {
    // 1. Best day (most tasks done this week, > 0).
    DateTime? bestDay;
    var bestDayCount = 0;
    for (final day in weekDays) {
      if (firstDataDay != null && day.isBefore(firstDataDay)) continue;
      final count = tasksCompletedByDay[day] ?? 0;
      if (count > bestDayCount) {
        bestDayCount = count;
        bestDay = day;
      }
    }
    if (bestDay != null && bestDayCount > 0) {
      achievements.add(
        OverviewBestDayAchievement(date: bestDay, tasksDone: bestDayCount),
      );
    }

    // 2. Longest current habit streak (> 0).
    if (longestStreak > 0 && longestStreakHabitName != null) {
      achievements.add(
        OverviewStreakAchievement(
          habitName: longestStreakHabitName,
          days: longestStreak,
        ),
      );
    }

    // 3. A project finished this week.
    OverviewProject? finishedProject;
    DateTime? finishedAt;
    for (final project in input.projects) {
      final at = project.finishedAtUtc;
      if (!project.isFinished || at == null) continue;
      final day = overviewDateOnly(at.toLocal());
      if (!day.isBefore(weekStart) && !day.isAfter(today)) {
        if (finishedAt == null || at.isAfter(finishedAt)) {
          finishedAt = at;
          finishedProject = project;
        }
      }
    }
    if (finishedProject != null) {
      achievements.add(
        OverviewFinishedProjectAchievement(
          projectId: finishedProject.id,
          projectName: finishedProject.name,
        ),
      );
    }

    // 4. Task with the most focus time this week (> 0).
    _TaskFocusAcc? topFocus;
    for (final acc in weekTaskFocus.values) {
      if (acc.title.isEmpty) continue;
      if (topFocus == null || acc.minutes > topFocus.minutes) {
        topFocus = acc;
      }
    }
    if (topFocus != null && topFocus.minutes > 0) {
      achievements.add(
        OverviewTopFocusAchievement(
          taskId: topFocus.taskId,
          taskTitle: topFocus.title,
          minutes: topFocus.minutes,
        ),
      );
    }
  }

  // --- Projects in progress (open projects, up to 3) ---
  final openProjectItems = <_IndexedProjectItem>[];
  for (var i = 0; i < input.projects.length; i++) {
    final project = input.projects[i];
    if (project.isFinished) continue;
    final nearest = _nearestProjectDate(project, today);
    openProjectItems.add(
      _IndexedProjectItem(
        i,
        OverviewProjectItem(
          id: project.id,
          name: project.name,
          doneTasks: project.doneTasks,
          totalTasks: project.totalTasks,
          nextOpenTaskTitle: project.nextOpenTaskTitle,
          nearestDate: nearest,
          daysUntilNearestDate: nearest?.difference(today).inDays,
        ),
      ),
    );
  }
  openProjectItems.sort((a, b) {
    final ad = a.item.nearestDate;
    final bd = b.item.nearestDate;
    if (ad != null && bd != null) {
      final cmp = ad.compareTo(bd);
      if (cmp != 0) return cmp;
    } else if (ad != null || bd != null) {
      return ad != null ? -1 : 1;
    }
    return a.index.compareTo(b.index);
  });

  return OverviewSnapshot(
    today: today,
    isEvening: isEvening,
    mode: mode,
    firstDataDay: firstDataDay,
    hasComparison: hasComparison,
    tasksDoneToday: tasksDoneToday,
    tasksTotalToday: tasksTotalToday,
    habitsDoneToday: habitsDoneToday,
    habitsTotalToday: habitsTotalToday,
    brief: brief,
    todayGroups: List.unmodifiable(todayGroups),
    openTaskIds: Set.unmodifiable(openTaskIds),
    numberCards: List.unmodifiable(numberCards),
    achievements: List.unmodifiable(achievements),
    projectsInProgress: List.unmodifiable([
      for (final entry in openProjectItems.take(kOverviewProjectLimit))
        entry.item,
    ]),
  );
}

DateTime? _computeFirstDataDay(OverviewInput input, DateTime today) {
  DateTime? earliest;
  void consider(DateTime? candidate) {
    if (candidate == null) return;
    final day = overviewDateOnly(candidate);
    if (day.isAfter(today)) return;
    if (earliest == null || day.isBefore(earliest!)) {
      earliest = day;
    }
  }

  for (final task in input.tasks) {
    consider(task.createdAtUtc?.toLocal());
    consider(task.completedAtUtc?.toLocal());
    consider(task.scheduledDate);
  }
  for (final habit in input.habits) {
    consider(habit.earliestDate);
    for (final day in habit.recentDays) {
      if (day.done) consider(day.date);
    }
  }
  for (final project in input.projects) {
    consider(project.createdAtUtc?.toLocal());
  }
  for (final session in input.focusEntries) {
    consider(session.localDate);
  }
  for (final award in input.pointAwards) {
    consider(award.awardedAtUtc.toLocal());
  }
  return earliest;
}

OverviewTodayGroup _buildGroup(
  OverviewTodayGroupKind kind,
  List<OverviewTodayRow> allRows,
) => OverviewTodayGroup(
  kind: kind,
  totalCount: allRows.length,
  rows: List.unmodifiable(allRows.take(kOverviewGroupRowLimit)),
  overflowCount: math.max(0, allRows.length - kOverviewGroupRowLimit),
);

OverviewTaskRow _todayTaskRow(
  OverviewTask task,
  DateTime today,
  Map<String, String> projectNamesById,
) {
  final deadlineLocal = task.deadlineUtc?.toLocal();
  int? daysUntil;
  if (deadlineLocal != null) {
    final diff = overviewDateOnly(deadlineLocal).difference(today).inDays;
    if (diff >= 0 && diff <= kOverviewDeadlineWindowDays) {
      daysUntil = diff;
    }
  }
  return OverviewTaskRow(
    id: task.id,
    title: task.title,
    priority: task.priority,
    scheduledMinuteOfDay: task.scheduledMinuteOfDay,
    deadlineLocal: daysUntil != null ? deadlineLocal : null,
    daysUntilDeadline: daysUntil,
    projectId: task.projectId,
    projectName: task.projectName ?? projectNamesById[task.projectId],
  );
}

OverviewNumberCard _buildSumCard({
  required OverviewNumberCardKind kind,
  required int todayValue,
  required int todayTotal,
  required DateTime today,
  required DateTime? firstDataDay,
  required bool hasComparison,
  required List<DateTime> weekDays,
  required List<DateTime> prevWeekDays,
  required Map<DateTime, int> valuesByDay,
}) {
  final bars = <OverviewBarPoint>[];
  var weekSum = 0;
  for (final day in weekDays) {
    final ghost = firstDataDay == null || day.isBefore(firstDataDay);
    final val = ghost ? null : (valuesByDay[day] ?? 0);
    if (val != null) weekSum += val;
    bars.add(OverviewBarPoint(date: day, value: val, isToday: day == today));
  }
  int? prevSum;
  int? delta;
  if (hasComparison) {
    var sum = 0;
    for (final day in prevWeekDays) {
      sum += valuesByDay[day] ?? 0;
    }
    prevSum = sum;
    delta = weekSum - prevSum;
  }
  return OverviewNumberCard(
    kind: kind,
    todayValue: todayValue,
    todayTotal: todayTotal,
    todayCommitmentPercent: 0,
    longestStreak: 0,
    bars: List.unmodifiable(bars),
    weekSummaryValue: weekSum,
    hasComparison: hasComparison,
    previousWeekSummaryValue: prevSum,
    delta: delta,
  );
}

OverviewNumberCard _buildHabitsCard({
  required int todayDone,
  required int todayTotal,
  required int todayCommitmentPercent,
  required int longestStreak,
  required DateTime today,
  required DateTime? firstDataDay,
  required bool hasComparison,
  required List<DateTime> weekDays,
  required List<DateTime> prevWeekDays,
  required Map<DateTime, int> percentByDay,
}) {
  final bars = <OverviewBarPoint>[];
  var sum = 0;
  var count = 0;
  for (final day in weekDays) {
    final ghost = firstDataDay == null || day.isBefore(firstDataDay);
    final val = ghost ? null : (percentByDay[day] ?? 0);
    if (val != null) {
      sum += val;
      count += 1;
    }
    bars.add(OverviewBarPoint(date: day, value: val, isToday: day == today));
  }
  final avg = count == 0 ? 0 : (sum / count).round();
  int? prevAvg;
  int? delta;
  if (hasComparison) {
    var prevSum = 0;
    for (final day in prevWeekDays) {
      prevSum += percentByDay[day] ?? 0;
    }
    prevAvg = (prevSum / prevWeekDays.length).round();
    delta = avg - prevAvg;
  }
  return OverviewNumberCard(
    kind: OverviewNumberCardKind.habits,
    todayValue: todayDone,
    todayTotal: todayTotal,
    todayCommitmentPercent: todayCommitmentPercent,
    longestStreak: longestStreak,
    bars: List.unmodifiable(bars),
    weekSummaryValue: avg,
    hasComparison: hasComparison,
    previousWeekSummaryValue: prevAvg,
    delta: delta,
  );
}

DateTime? _nearestProjectDate(OverviewProject project, DateTime today) {
  final candidates = <DateTime>[
    for (final d in project.openDates) overviewDateOnly(d),
    if (project.deadlineDay != null) overviewDateOnly(project.deadlineDay!),
  ];
  if (candidates.isEmpty) return null;
  DateTime? upcoming;
  DateTime? overdue;
  for (final day in candidates) {
    if (!day.isBefore(today)) {
      if (upcoming == null || day.isBefore(upcoming)) upcoming = day;
    } else {
      if (overdue == null || day.isBefore(overdue)) overdue = day;
    }
  }
  return upcoming ?? overdue;
}

String _truncateAppointmentTitle(String title) {
  if (title.length <= kOverviewAppointmentTitleMaxLength) return title;
  return '${title.substring(0, kOverviewAppointmentTitleMaxLength - 1).trimRight()}…';
}

final class _IndexedTask {
  const _IndexedTask(this.index, this.task, this.scheduledDay);

  final int index;
  final OverviewTask task;
  final DateTime scheduledDay;
}

final class _DeadlineTask {
  const _DeadlineTask(
    this.index,
    this.task,
    this.localDeadline,
    this.deadlineDay,
    this.daysUntil,
  );

  final int index;
  final OverviewTask task;
  final DateTime localDeadline;
  final DateTime deadlineDay;
  final int daysUntil;
}

final class _TaskFocusAcc {
  _TaskFocusAcc({
    required this.taskId,
    required this.title,
    required this.minutes,
  });

  final String taskId;
  String title;
  int minutes;
}

final class _IndexedProjectItem {
  const _IndexedProjectItem(this.index, this.item);

  final int index;
  final OverviewProjectItem item;
}
