import 'package:flutter/widgets.dart';

import '../domain/overview_models.dart';

/// Every text the «إنجاز» overview shows, already translated. The app adapter
/// (`overview_strings_adapter.dart`) maps it onto the ARB files.
abstract interface class OverviewStrings {
  // The cover.
  String get coverLabel;
  String get greetingMorning;
  String get greetingEvening;
  String dateLine(DateTime day);
  String tasksChip(int done, int total);
  String get allDone;

  // Today's tasks.
  String get todayTitle;
  String get allTasks;
  String get noOpenTasks;
  String completeTask(String title);
  String get doFirst;
  String get today;
  String time(int minuteOfDay);

  // Habits and maps.
  String get habitsTitle;
  String get allHabits;
  String get lastMap;
  String get allMaps;
  String mapProgress(int done, int total, int percent);
  String mapLabel(String title, int done, int total);

  // Focus.
  String get focusTitle;
  String get openFocus;
  String get focusNone;
  String focusToday(int sessions, int minutes);
  String focusModeName(OverviewFocusMode mode);
  String focusLive(OverviewFocusMode mode, String time);
  String focusPaused(OverviewFocusMode mode, String time);
  String focusSemantics(String summary);
  String focusSemanticsLive(String live, String summary);

  // The first visit.
  String get newTitle;
  String get newBody;
  String get firstTask;
  String get whatHere;
  String get tasksName;
  String get introTasks;
  String get habitsName;
  String get introHabits;
  String get mapsName;
  String get introMaps;

  // States and feedback.
  String get loading;
  String get loadFailed;
  String get retry;
  String get taskCompleted;
  String taskCompletedXp(int xp);
  String get undo;
  String get saveFailed;
  String get staleDay;
}

typedef OverviewStringsResolver =
    OverviewStrings Function(BuildContext context);
