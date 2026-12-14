import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

HabitsStrings resolveHabitsStrings(BuildContext context) =>
    _AppHabitsStrings(FoundationLocalizations.of(context));

final class _AppHabitsStrings implements HabitsStrings {
  const _AppHabitsStrings(this._l10n);
  final FoundationLocalizations _l10n;

  static const List<String> _days = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];

  static String _dayKey(int weekday) {
    if (weekday < DateTime.monday || weekday > DateTime.sunday) {
      throw ArgumentError.value(weekday, 'weekday');
    }
    return _days[weekday - 1];
  }

  @override
  String get create => _l10n.habitsCreate;
  @override
  String get edit => _l10n.habitEdit;
  @override
  String get empty => _l10n.habitsEmpty;
  @override
  String get emptyHint => _l10n.habitsEmptyHint;
  @override
  String get loading => _l10n.habitsLoading;
  @override
  String get loadFailure => _l10n.habitsLoadFailure;
  @override
  String get loadFailureBody => _l10n.habitsLoadFailureBody;
  @override
  String get retry => _l10n.retry;
  @override
  String get signInRequired => _l10n.habitsSignInRequired;
  @override
  String get saveFailed => _l10n.habitsSaveFailed;
  @override
  String summary(int done, int total) => _l10n.habitsSummary(done, total);
  @override
  String get allDone => _l10n.habitsAllDone;
  @override
  String ofTotal(int total) => _l10n.habitOfTotal(total);
  @override
  String get noneDue => _l10n.habitsNoneDue;
  @override
  String get groupDue => _l10n.habitsGroupDue;
  @override
  String get groupNotDue => _l10n.habitsGroupNotDue;
  @override
  String get syncing => _l10n.habitsSyncing;
  @override
  String get syncFailed => _l10n.habitsSyncFailed;
  @override
  String get conflictNotice => _l10n.habitsConflictNotice;
  @override
  String get conflictView => _l10n.habitsConflictView;
  @override
  String get conflictsTitle => _l10n.habitsConflictsTitle;
  @override
  String get conflictsBack => _l10n.habitsConflictsBack;
  @override
  String get conflictEntry => _l10n.habitsConflictEntry;
  @override
  String get conflictActive => _l10n.habitsConflictActive;
  @override
  String get conflictSaved => _l10n.habitsConflictSaved;
  @override
  String get conflictsFooter => _l10n.habitsConflictsFooter;

  @override
  String weekday(int weekday) => switch (weekday) {
    DateTime.monday => _l10n.habitMonday,
    DateTime.tuesday => _l10n.habitTuesday,
    DateTime.wednesday => _l10n.habitWednesday,
    DateTime.thursday => _l10n.habitThursday,
    DateTime.friday => _l10n.habitFriday,
    DateTime.saturday => _l10n.habitSaturday,
    DateTime.sunday => _l10n.habitSunday,
    _ => throw ArgumentError.value(weekday, 'weekday'),
  };
  @override
  String weekdayShort(int weekday) => _l10n.habitWeekdayShort(_dayKey(weekday));
  @override
  String weekdayLetter(int weekday) =>
      _l10n.habitWeekdayLetter(_dayKey(weekday));
  @override
  String get everyDay => _l10n.habitEveryDay;
  @override
  String get everyDaySentence => _l10n.habitEveryDaySentence;
  @override
  String dayRange(String from, String to) => _l10n.habitDayRange(from, to);
  @override
  String dayRangeSentence(String from, String to) =>
      _l10n.habitDayRangeSentence(from, to);
  @override
  String get daySeparator => _l10n.habitDaySeparator;

  @override
  String streak(int count) => _l10n.habitStreak(count);
  @override
  String get streakStartsToday => _l10n.habitStreakStartsToday;
  @override
  String rowLine(String days, String streak) =>
      _l10n.habitRowLine(days, streak);
  @override
  String get checkIn => _l10n.habitCheckIn;
  @override
  String get undoCheckIn => _l10n.habitUndoCheckIn;
  @override
  String get undoOne => _l10n.habitUndoOne;
  @override
  String get addOne => _l10n.habitAddOne;
  @override
  String get doneButton => _l10n.habitDoneButton;
  @override
  String get plusOne => _l10n.habitPlusOne;
  @override
  String get minusOne => _l10n.habitMinusOne;
  @override
  String get plusFive => _l10n.habitPlusFive;
  @override
  String get reset => _l10n.habitReset;
  @override
  String countOf(int count, int target) => _l10n.habitCountOf(count, target);
  @override
  String countToday(int count, int target) =>
      _l10n.habitCountToday(count, target);
  @override
  String get notCheckedIn => _l10n.habitNotCheckedIn;
  @override
  String notDueLine(String days) => _l10n.habitNotDueLine(days);

  @override
  String get close => _l10n.habitClose;
  @override
  String get save => _l10n.habitSave;
  @override
  String get saving => _l10n.habitSaving;
  @override
  String get cancel => _l10n.habitCancel;
  @override
  String get discardQuestion => _l10n.habitDiscardQuestion;
  @override
  String get discard => _l10n.habitDiscard;
  @override
  String get keepEditing => _l10n.habitKeepEditing;
  @override
  String get changedElsewhere => _l10n.habitChangedElsewhere;
  @override
  String get today => _l10n.habitToday;
  @override
  String get doneToday => _l10n.habitDoneToday;
  @override
  String get nameLabel => _l10n.habitNameLabel;
  @override
  String get namePlaceholder => _l10n.habitNamePlaceholder;
  @override
  String get nameRequired => _l10n.habitNameRequired;
  @override
  String get daysLabel => _l10n.habitDaysLabel;
  @override
  String get daysRequired => _l10n.habitDaysRequired;
  @override
  String get scheduleNote => _l10n.habitScheduleNote;
  @override
  String get targetLabel => _l10n.habitTargetLabel;
  @override
  String get targetDecreaseTen => _l10n.habitTargetDecreaseTen;
  @override
  String get targetDecrease => _l10n.habitTargetDecrease;
  @override
  String get targetIncrease => _l10n.habitTargetIncrease;
  @override
  String get targetIncreaseTen => _l10n.habitTargetIncreaseTen;
  @override
  String get targetInvalid => _l10n.habitTargetInvalid;
  @override
  String get targetHelp => _l10n.habitTargetHelp;
  @override
  String get targetFixed => _l10n.habitTargetFixed;
  @override
  String targetPerDay(int target) => _l10n.habitTargetPerDay(target);
  @override
  String perDaySentence(int target) => _l10n.habitPerDaySentence(target);
  @override
  String get reminderLabel => _l10n.habitReminderLabel;
  @override
  String get reminderNone => _l10n.habitReminderNone;
  @override
  String get reminderClear => _l10n.habitReminderClear;
  @override
  String get reminderNote => _l10n.habitReminderNote;
  @override
  String get history => _l10n.habitHistory;
  @override
  String get currentStreak => _l10n.habitCurrentStreak;
  @override
  String get noCompletedDays => _l10n.habitNoCompletedDays;
  @override
  String get legendDone => _l10n.habitLegendDone;
  @override
  String get legendOpen => _l10n.habitLegendOpen;
  @override
  String get legendNotDue => _l10n.habitLegendNotDue;
  @override
  String get legendToday => _l10n.habitLegendToday;
  @override
  String cellLabel(String date, String state) =>
      _l10n.habitCellLabel(date, state);
  @override
  String started(String days, String perDay) =>
      _l10n.habitStarted(days, perDay);
  @override
  String daysChanged(String days, String previous) =>
      _l10n.habitDaysChanged(days, previous);
  @override
  String fromDate(String date) => _l10n.habitFromDate(date);
  @override
  String get deleteAction => _l10n.habitDeleteAction;
  @override
  String get deleteQuestion => _l10n.habitDeleteQuestion;
  @override
  String get deleteConfirmPrompt => _l10n.habitDeleteConfirmPrompt;
  @override
  String get deleteConfirm => _l10n.habitDeleteConfirm;
  @override
  String get keepAction => _l10n.habitKeepAction;

  @override
  String formatDate(DateTime date) =>
      DateFormat(_l10n.habitDatePattern, _l10n.localeName).format(date);

  @override
  String formatTime(int minuteOfDay) => DateFormat.Hm(
    _l10n.localeName,
  ).format(DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60));
}
