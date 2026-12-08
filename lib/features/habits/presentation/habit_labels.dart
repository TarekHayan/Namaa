import 'package:flutter/material.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

/// The words the Habits screen builds from a habit's values.
abstract final class HabitLabels {
  /// The weekday numbers in the order of the active language's week: the day
  /// the material locale starts its week on (Saturday in Arabic, Sunday in
  /// English) first.
  static List<int> weekOrder(BuildContext context) {
    final index = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    return habitWeekOrder(index == 0 ? DateTime.sunday : index);
  }

  /// The days a habit repeats on. The row uses the short form: «كل يوم» for
  /// all seven, a range («الأحد–الخميس») for three or more consecutive days,
  /// the rest joined by commas. A single day keeps its full name. With
  /// [sentence] the days are written for a sentence of the schedule record:
  /// full names and «من … إلى …».
  static String days(
    Set<int> weekdays,
    List<int> order,
    HabitsStrings l10n, {
    bool sentence = false,
  }) {
    if (weekdays.length == DateTime.daysPerWeek) {
      return sentence ? l10n.everyDaySentence : l10n.everyDay;
    }
    final full = sentence || weekdays.length == 1;
    String name(int day) => full ? l10n.weekday(day) : l10n.weekdayShort(day);
    return [
      for (final run in habitDayRuns(weekdays, order))
        if (!run.isRange)
          name(run.first)
        else if (sentence)
          l10n.dayRangeSentence(name(run.first), name(run.last))
        else
          l10n.dayRange(name(run.first), name(run.last)),
    ].join(l10n.daySeparator);
  }

  /// The quiet line under a habit's name: its days and, when it has one, its
  /// streak. A streak of zero is not shown on the row.
  static String rowLine({
    required Set<int> weekdays,
    required int streak,
    required List<int> order,
    required HabitsStrings l10n,
  }) {
    final text = days(weekdays, order, l10n);
    return streak > 0 ? l10n.rowLine(text, l10n.streak(streak)) : text;
  }

  /// «مرة واحدة في اليوم» or «8 في اليوم».
  static String perDay(int target, HabitsStrings l10n) =>
      l10n.targetPerDay(target);

  /// One line of the schedule record: how the habit started, or what its days
  /// changed to.
  static String scheduleChange(
    HabitScheduleChange change,
    List<int> order,
    HabitsStrings l10n,
  ) {
    final days = HabitLabels.days(
      change.revision.weekdays.toSet(),
      order,
      l10n,
      sentence: true,
    );
    final previous = change.previous;
    if (previous == null) {
      return l10n.started(
        days,
        l10n.perDaySentence(change.revision.dailyTarget),
      );
    }
    return l10n.daysChanged(
      days,
      HabitLabels.days(previous.weekdays.toSet(), order, l10n, sentence: true),
    );
  }

  /// A local date (`yyyy-MM-dd`) in the schedule record's date style.
  static String date(String localDate, HabitsStrings l10n) =>
      l10n.formatDate(parseHabitLocalDate(localDate));
}
