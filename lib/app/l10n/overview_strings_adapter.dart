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

  @override
  String get coverLabel => _l10n.overviewCoverLabel;
  @override
  String get greetingMorning => _l10n.overviewGreetingMorning;
  @override
  String get greetingEvening => _l10n.overviewGreetingEvening;
  @override
  String dateLine(DateTime day) =>
      DateFormat(_l10n.overviewDatePattern, _l10n.localeName).format(day);
  @override
  String tasksChip(int done, int total) => _l10n.overviewTasksChip(done, total);
  @override
  String get allDone => _l10n.tasksAllDone;

  @override
  String get todayTitle => _l10n.overviewTodayTitle;
  @override
  String get allTasks => _l10n.overviewAllTasks;
  @override
  String get noOpenTasks => _l10n.overviewNoOpenTasks;
  @override
  String completeTask(String title) => _l10n.overviewCompleteTask(title);
  @override
  String get doFirst => _l10n.quadrantDo;
  @override
  String get today => _l10n.tasksFilterToday;
  @override
  String time(int minuteOfDay) => DateFormat.Hm(
    _l10n.localeName,
  ).format(DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60));

  @override
  String get habitsTitle => _l10n.habitsTitle;
  @override
  String get allHabits => _l10n.overviewAllHabits;
  @override
  String get lastMap => _l10n.overviewLastMap;
  @override
  String get allMaps => _l10n.overviewAllMaps;
  @override
  String get openFocus => _l10n.overviewOpenFocus;
  @override
  String mapProgress(int done, int total, int percent) =>
      _l10n.overviewMapProgress(done, total, percent);
  @override
  String mapLabel(String title, int done, int total) =>
      _l10n.overviewMapLabel(title, done, total);

  @override
  String get focusTitle => _l10n.overviewFocus;
  @override
  String get focusNone => _l10n.overviewFocusNone;
  @override
  String focusToday(int sessions, int minutes) =>
      _l10n.overviewFocusToday(sessions, minutes);
  @override
  String focusModeName(OverviewFocusMode mode) => switch (mode) {
    OverviewFocusMode.focus => _l10n.focusModeFocus,
    OverviewFocusMode.shortBreak => _l10n.focusModeShortBreak,
    OverviewFocusMode.longBreak => _l10n.focusModeLongBreak,
  };
  @override
  String focusLive(OverviewFocusMode mode, String time) =>
      _l10n.overviewFocusLive(focusModeName(mode), time);
  @override
  String focusPaused(OverviewFocusMode mode, String time) =>
      _l10n.overviewFocusPaused(focusModeName(mode), time);
  @override
  String focusSemantics(String summary) =>
      _l10n.overviewFocusSemantics(summary);
  @override
  String focusSemanticsLive(String live, String summary) =>
      _l10n.overviewFocusSemanticsLive(live, summary);

  @override
  String get newTitle => _l10n.overviewNewTitle;
  @override
  String get newBody => _l10n.overviewNewBody;
  @override
  String get firstTask => _l10n.overviewFirstTask;
  @override
  String get whatHere => _l10n.overviewWhatHere;
  @override
  String get tasksName => _l10n.tabTasks;
  @override
  String get introTasks => _l10n.overviewIntroTasks;
  @override
  String get habitsName => _l10n.tabHabits;
  @override
  String get introHabits => _l10n.overviewIntroHabits;
  @override
  String get mapsName => _l10n.tabMindMaps;
  @override
  String get introMaps => _l10n.overviewIntroMaps;

  @override
  String get loading => _l10n.overviewLoading;
  @override
  String get loadFailed => _l10n.overviewLoadFailed;
  @override
  String get retry => _l10n.retry;
  @override
  String get taskCompleted => _l10n.taskToastCompleted;
  @override
  String taskCompletedXp(int xp) => _l10n.taskToastCompletedXp(xp);
  @override
  String get undo => _l10n.taskUndo;
  @override
  String get saveFailed => _l10n.taskSaveFailed;
  @override
  String get staleDay => _l10n.taskStaleDay;
}
