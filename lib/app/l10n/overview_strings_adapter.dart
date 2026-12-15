import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_strings.dart';

OverviewStrings resolveOverviewStrings(BuildContext context) =>
    _AppOverviewStrings(FoundationLocalizations.of(context));

final class _AppOverviewStrings implements OverviewStrings {
  const _AppOverviewStrings(this._l10n);

  final FoundationLocalizations _l10n;

  static const String _lri = '\u2066';
  static const String _pdi = '\u2069';

  @override
  String get greetingMorning => _l10n.overviewGreetingMorning;

  @override
  String get greetingEvening => _l10n.overviewGreetingEvening;

  @override
  String dateLine(DateTime day) =>
      DateFormat(_l10n.overviewDatePattern, _l10n.localeName).format(day);

  @override
  String briefText(OverviewBrief brief) {
    switch (brief.kind) {
      case OverviewBriefKind.newUser:
        return _l10n.overviewBriefNewUser;
      case OverviewBriefKind.nothingToday:
        return _l10n.overviewBriefNothingToday;
      case OverviewBriefKind.allDone:
        return _l10n.overviewBriefAllDone;
      case OverviewBriefKind.deadlinesOnly:
        return _l10n.overviewBriefDeadlinesOnly;
      case OverviewBriefKind.remaining:
        final sentences = <String>[];
        if (brief.openTasksCount > 0 || brief.openHabitsCount > 0) {
          final tasksText = _l10n.overviewPluralTasks(brief.openTasksCount);
          final habitsText = _l10n.overviewPluralHabits(brief.openHabitsCount);
          var first = switch ((
            brief.openTasksCount > 0,
            brief.openHabitsCount > 0,
          )) {
            (true, true) => _l10n.overviewBriefTasksAndHabits(
              tasksText,
              habitsText,
            ),
            (true, false) => _l10n.overviewBriefTasksOnly(tasksText),
            (false, true) => _l10n.overviewBriefHabitsOnly(habitsText),
            (false, false) => '',
          };
          if (brief.nextAppointmentTitle != null &&
              brief.nextAppointmentMinuteOfDay != null) {
            final t = '$_lri${time(brief.nextAppointmentMinuteOfDay!)}$_pdi';
            first +=
                ' ${_l10n.overviewBriefNextAppointment(brief.nextAppointmentTitle!, t)}';
          }
          sentences.add(first);
        }
        if (brief.lateTasksCount > 0) {
          sentences.add(
            brief.allLateAreYesterday
                ? _l10n.overviewBriefLateYesterday(brief.lateTasksCount)
                : _l10n.overviewBriefLate(brief.lateTasksCount),
          );
        }
        return sentences.join(' ');
    }
  }

  @override
  String progressFraction(int done, int total) =>
      _l10n.overviewProgressFraction(done, total);

  @override
  String progressSemantics(int done, int total, int percent) =>
      _l10n.overviewProgressSemantics(done, total, percent);

  @override
  String get onYouTodayTitle => _l10n.overviewOnYouToday;

  @override
  String groupTitle(OverviewTodayGroupKind kind) => switch (kind) {
    OverviewTodayGroupKind.late => _l10n.overviewGroupLate,
    OverviewTodayGroupKind.todayTasks => _l10n.overviewTodayTitle,
    OverviewTodayGroupKind.habitsLeft => _l10n.overviewGroupHabitsLeft,
    OverviewTodayGroupKind.comingDeadlines => _l10n.overviewGroupDeadlines,
  };

  @override
  String moreRows(int count) => _l10n.overviewMoreRows(count);

  @override
  String moreRowsSemantics(int count) => _l10n.overviewMoreRowsSemantics(count);

  @override
  String priorityName(OverviewPriority priority) => switch (priority) {
    OverviewPriority.doFirst => _l10n.quadrantDo,
    OverviewPriority.schedule => _l10n.quadrantSchedule,
    OverviewPriority.delegate => _l10n.quadrantDelegate,
    OverviewPriority.eliminate => _l10n.quadrantEliminate,
  };

  @override
  String time(int minuteOfDay) => DateFormat.Hm(
    _l10n.localeName,
  ).format(DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60));

  @override
  String lateDaysMeta(int days) =>
      _l10n.overviewLateDays(_l10n.overviewPluralDaysGenitive(days));

  @override
  String deadlineInDaysMeta(int days) => switch (days) {
    0 => _l10n.overviewDueToday,
    1 => _l10n.overviewDueTomorrow,
    2 => _l10n.overviewDueInTwoDays,
    _ => _l10n.overviewDueInDays(_l10n.overviewPluralDaysGenitive(days)),
  };

  @override
  String taskDeadlineMeta(DateTime deadlineLocal, DateTime today) {
    final day = overviewDateOnly(deadlineLocal);
    final diff = day.difference(today).inDays;
    final String when;
    if (diff == 0) {
      final t =
          '$_lri${DateFormat.Hm(_l10n.localeName).format(deadlineLocal)}$_pdi';
      when = _l10n.overviewTaskDeadlineToday(t);
    } else {
      when = deadlineInDaysMeta(diff);
    }
    return _l10n.overviewTaskDeadline(when);
  }

  @override
  String get habitNotLoggedYet => _l10n.overviewHabitNotLogged;

  @override
  String habitCounterMeta(int count, int target) =>
      _l10n.overviewProgressFraction(count, target);

  @override
  String allDoneMessage(int tasksDone, int habitsDone) {
    final tasks = _l10n.overviewPluralTasks(tasksDone);
    final habits = _l10n.overviewPluralHabits(habitsDone);
    if (tasksDone > 0 && habitsDone > 0) {
      return _l10n.overviewAllDoneBoth(tasks, habits);
    }
    if (tasksDone > 0) return _l10n.overviewAllDoneTasksOnly(tasks);
    return _l10n.overviewAllDoneHabitsOnly(habits);
  }

  @override
  String get quietDayMessage => _l10n.overviewQuietDay;

  @override
  String get newTodayTitle => _l10n.overviewOnYouToday;

  @override
  String get newTodayBody => _l10n.overviewNewTodayBody;

  @override
  String get numbersTitle => _l10n.overviewNumbersTitle;

  @override
  String get newNumbersTitle => _l10n.overviewNumbersTitle;

  @override
  String get newNumbersBody => _l10n.overviewNewNumbersBody;

  @override
  String cardTitle(OverviewNumberCardKind kind) => switch (kind) {
    OverviewNumberCardKind.tasks => _l10n.overviewCardTasksTitle,
    OverviewNumberCardKind.focus => _l10n.overviewCardFocusTitle,
    OverviewNumberCardKind.habits => _l10n.overviewCardHabitsTitle,
    OverviewNumberCardKind.xp => _l10n.overviewCardXpTitle,
  };

  @override
  String ofTotalUnit(int total) => _l10n.overviewUnitOfTotal(total);

  @override
  String get tasksTodaySub => _l10n.overviewCardTasksSub;

  @override
  String get tasksNoneTodaySub => _l10n.overviewCardTasksNone;

  @override
  String get hoursShort => _l10n.overviewHoursShort;

  @override
  String get minutesShort => _l10n.overviewMinutesShort;

  @override
  String focusSessionsSub(int sessions) =>
      _l10n.overviewPluralSessions(sessions);

  @override
  String get focusNoneTodaySub => _l10n.overviewCardFocusNone;

  @override
  String habitsCommitmentSub(int percent) =>
      _l10n.overviewCardHabitsCommitment(percent);

  @override
  String get habitsNoneTodaySub => _l10n.overviewCardHabitsNone;

  @override
  String longestStreakLabel(int days) =>
      _l10n.overviewCardHabitsStreak(_l10n.overviewPluralDays(days));

  @override
  String habitsWeekAverage(int percent) => _l10n.overviewCardHabitsAvg(percent);

  @override
  String get xpUnit => _l10n.overviewCardXpUnit;

  @override
  String get xpTodaySub => _l10n.overviewCardXpToday;

  @override
  String get xpNoneTodaySub => _l10n.overviewCardXpNone;

  String _formatMetricValue(OverviewNumberCardKind kind, int value) =>
      switch (kind) {
        OverviewNumberCardKind.tasks => _l10n.overviewPluralTasks(value),
        OverviewNumberCardKind.focus => formatDuration(value),
        OverviewNumberCardKind.habits => '$value%',
        OverviewNumberCardKind.xp => _l10n.overviewPluralPoints(value),
      };

  @override
  String weekReadout(OverviewNumberCardKind kind, int value) {
    if (kind == OverviewNumberCardKind.habits) {
      return _l10n.overviewCardHabitsAvg(value);
    }
    return _l10n.overviewWeekReadout(_formatMetricValue(kind, value));
  }

  @override
  String dayReadout(OverviewNumberCardKind kind, DateTime date, int value) =>
      _l10n.overviewDayReadout(
        _fullWeekday(date),
        _formatMetricValue(kind, value),
      );

  @override
  String barSemantics({
    required OverviewNumberCardKind kind,
    required DateTime date,
    required bool isToday,
    required int? value,
  }) {
    final full = _fullWeekday(date);
    final label = isToday ? _l10n.overviewBarTodayMarker(full) : full;
    final valText = value == null
        ? _l10n.overviewBarNoData
        : _formatMetricValue(kind, value);
    return _l10n.overviewDayReadout(label, valText);
  }

  @override
  String cardDelta(OverviewNumberCard card) {
    if (!card.hasComparison || card.delta == null) {
      return _l10n.overviewDeltaFirstTwoWeeks;
    }
    final diff = card.delta!;
    if (diff == 0) return _l10n.overviewDeltaSame;
    final absDiff = diff.abs();
    if (card.kind == OverviewNumberCardKind.habits) {
      return diff > 0
          ? _l10n.overviewDeltaHigherPercent(absDiff)
          : _l10n.overviewDeltaLowerPercent(absDiff);
    }
    final formatted = _formatMetricValue(card.kind, absDiff);
    return diff > 0
        ? _l10n.overviewDeltaMore(formatted)
        : _l10n.overviewDeltaLess(formatted);
  }

  @override
  String get firstTwoWeeksNote => _l10n.overviewDeltaFirstTwoWeeks;

  @override
  String shortWeekday(int weekday) => switch (weekday) {
    DateTime.monday => _l10n.overviewWeekdayShortMon,
    DateTime.tuesday => _l10n.overviewWeekdayShortTue,
    DateTime.wednesday => _l10n.overviewWeekdayShortWed,
    DateTime.thursday => _l10n.overviewWeekdayShortThu,
    DateTime.friday => _l10n.overviewWeekdayShortFri,
    DateTime.saturday => _l10n.overviewWeekdayShortSat,
    DateTime.sunday => _l10n.overviewWeekdayShortSun,
    _ => _l10n.overviewWeekdayShortMon,
  };

  String _fullWeekday(DateTime date) =>
      DateFormat.EEEE(_l10n.localeName).format(date);

  @override
  String formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0 && m == 0) return _l10n.overviewPluralMinutes(0);
    if (h > 0 && m > 0) {
      return _l10n.overviewDurationPair(
        _l10n.overviewPluralHours(h),
        _l10n.overviewPluralMinutes(m),
      );
    }
    if (h > 0) return _l10n.overviewPluralHours(h);
    return _l10n.overviewPluralMinutes(m);
  }

  @override
  String get achievementsTitle => _l10n.overviewAchievementsTitle;

  @override
  String get newAchievementsTitle => _l10n.overviewNewAchievementsTitle;

  @override
  String get newAchievementsBody => _l10n.overviewNewAchievementsBody;

  @override
  String achievementText(OverviewAchievement achievement) =>
      switch (achievement) {
        OverviewBestDayAchievement(:final date, :final tasksDone) =>
          _l10n.overviewAchBestDay(
            _fullWeekday(date),
            _l10n.overviewPluralTasks(tasksDone),
          ),
        OverviewStreakAchievement(:final habitName, :final days) =>
          _l10n.overviewAchStreak(habitName, _l10n.overviewPluralDays(days)),
        OverviewFinishedProjectAchievement(:final projectName) =>
          _l10n.overviewAchProject(projectName),
        OverviewTopFocusAchievement(:final taskTitle, :final minutes) =>
          _l10n.overviewAchFocus(taskTitle, formatDuration(minutes)),
      };

  @override
  String get projectsTitle => _l10n.overviewProjectsTitle;

  @override
  String projectNextTask(String title) => _l10n.overviewProjectNext(title);

  @override
  String projectNearestDate(DateTime date, int daysUntil) {
    if (daysUntil >= 0 && daysUntil <= 3) {
      return deadlineInDaysMeta(daysUntil);
    }
    if (daysUntil >= 4 && daysUntil <= 6) {
      return _fullWeekday(date);
    }
    return DateFormat('d MMMM', _l10n.localeName).format(date);
  }

  @override
  String get allProjects => _l10n.overviewProjectsAll;

  @override
  String get loading => _l10n.overviewLoading;

  @override
  String get loadFailed => _l10n.overviewLoadFailed;

  @override
  String get loadFailedBody => _l10n.overviewLoadFailedBody;

  @override
  String get retry => _l10n.overviewRetry;
}
