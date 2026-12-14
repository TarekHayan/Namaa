import 'package:flutter/widgets.dart';

/// Every text the Habits screen shows, already translated. The app adapter
/// (`habits_strings_adapter.dart`) maps it onto the ARB files.
abstract interface class HabitsStrings {
  // The page.
  String get create;
  String get edit;
  String get empty;
  String get emptyHint;
  String get loading;
  String get loadFailure;
  String get loadFailureBody;
  String get retry;
  String get signInRequired;
  String get saveFailed;
  String summary(int done, int total);
  String get allDone;
  String ofTotal(int total);
  String get noneDue;
  String get groupDue;
  String get groupNotDue;
  String get syncing;
  String get syncFailed;
  String get conflictNotice;
  String get conflictView;
  String get conflictsTitle;
  String get conflictsBack;
  String get conflictEntry;
  String get conflictActive;
  String get conflictSaved;
  String get conflictsFooter;

  // Weekdays: the full name, the short name and the single letter of the
  // toggles; weekday 1 is Monday and 7 is Sunday.
  String weekday(int weekday);
  String weekdayShort(int weekday);
  String weekdayLetter(int weekday);
  String get everyDay;
  String get everyDaySentence;
  String dayRange(String from, String to);
  String dayRangeSentence(String from, String to);
  String get daySeparator;

  // The row and card.
  String streak(int count);
  String get streakStartsToday;
  String rowLine(String days, String streak);
  String get checkIn;
  String get undoCheckIn;
  String get undoOne;
  String get addOne;
  String get doneButton;
  String get plusOne;
  String get minusOne;
  String get plusFive;
  String get reset;
  String countOf(int count, int target);
  String countToday(int count, int target);
  String get notCheckedIn;
  String notDueLine(String days);

  // The sheet.
  String get close;
  String get save;
  String get saving;
  String get cancel;
  String get discardQuestion;
  String get discard;
  String get keepEditing;
  String get changedElsewhere;
  String get today;
  String get doneToday;
  String get nameLabel;
  String get namePlaceholder;
  String get nameRequired;
  String get daysLabel;
  String get daysRequired;
  String get scheduleNote;
  String get targetLabel;
  String get targetDecreaseTen;
  String get targetDecrease;
  String get targetIncrease;
  String get targetIncreaseTen;
  String get targetInvalid;
  String get targetHelp;
  String get targetFixed;
  String targetPerDay(int target);
  String perDaySentence(int target);
  String get reminderLabel;
  String get reminderNone;
  String get reminderClear;
  String get reminderNote;
  String get history;
  String get currentStreak;
  String get noCompletedDays;
  String get legendDone;
  String get legendOpen;
  String get legendNotDue;
  String get legendToday;
  String cellLabel(String date, String state);
  String started(String days, String perDay);
  String daysChanged(String days, String previous);
  String fromDate(String date);
  String get deleteAction;
  String get deleteQuestion;
  String get deleteConfirmPrompt;
  String get deleteConfirm;
  String get keepAction;

  /// A date as the schedule record and the strip's cells show it.
  String formatDate(DateTime date);

  /// A minute of the day (0 to 1439) as a time of day.
  String formatTime(int minuteOfDay);
}

typedef HabitsStringsResolver = HabitsStrings Function(BuildContext context);
