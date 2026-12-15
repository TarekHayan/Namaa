import 'package:flutter/widgets.dart';

import '../domain/overview_models.dart';

/// Every localized string and formatter the «إنجاز» overview v2 shows.
abstract interface class OverviewStrings {
  // Brief.
  String get greetingMorning;
  String get greetingEvening;
  String dateLine(DateTime day);
  String briefText(OverviewBrief brief);
  String progressFraction(int done, int total);
  String progressSemantics(int done, int total, int percent);

  // «ما عليك اليوم».
  String get onYouTodayTitle;
  String groupTitle(OverviewTodayGroupKind kind);
  String moreRows(int count);
  String moreRowsSemantics(int count);
  String priorityName(OverviewPriority priority);
  String time(int minuteOfDay);
  String lateDaysMeta(int days);
  String deadlineInDaysMeta(int days);
  String taskDeadlineMeta(DateTime deadlineLocal, DateTime today);
  String get habitNotLoggedYet;
  String habitCounterMeta(int count, int target);
  String allDoneMessage(int tasksDone, int habitsDone);
  String get quietDayMessage;
  String get newTodayTitle;
  String get newTodayBody;

  // «أرقامك».
  String get numbersTitle;
  String get newNumbersTitle;
  String get newNumbersBody;
  String cardTitle(OverviewNumberCardKind kind);
  String ofTotalUnit(int total);
  String get tasksTodaySub;
  String get tasksNoneTodaySub;
  String get hoursShort;
  String get minutesShort;
  String focusSessionsSub(int sessions);
  String get focusNoneTodaySub;
  String habitsCommitmentSub(int percent);
  String get habitsNoneTodaySub;
  String longestStreakLabel(int days);
  String habitsWeekAverage(int percent);
  String get xpUnit;
  String get xpTodaySub;
  String get xpNoneTodaySub;
  String weekReadout(OverviewNumberCardKind kind, int value);
  String dayReadout(OverviewNumberCardKind kind, DateTime date, int value);
  String barSemantics({
    required OverviewNumberCardKind kind,
    required DateTime date,
    required bool isToday,
    required int? value,
  });
  String cardDelta(OverviewNumberCard card);
  String get firstTwoWeeksNote;
  String shortWeekday(int weekday);
  String formatDuration(int minutes);

  // «إنجازاتك».
  String get achievementsTitle;
  String get newAchievementsTitle;
  String get newAchievementsBody;
  String achievementText(OverviewAchievement achievement);

  // «مشاريع قيد التنفيذ».
  String get projectsTitle;
  String projectNextTask(String title);
  String projectNearestDate(DateTime date, int daysUntil);
  String get allProjects;

  // States.
  String get loading;
  String get loadFailed;
  String get loadFailedBody;
  String get retry;
}

typedef OverviewStringsResolver =
    OverviewStrings Function(BuildContext context);
