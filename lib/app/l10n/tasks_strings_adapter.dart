import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

TasksStrings resolveTasksStrings(BuildContext context) =>
    _AppTasksStrings(FoundationLocalizations.of(context));

final class _AppTasksStrings implements TasksStrings {
  const _AppTasksStrings(this._l10n);

  final FoundationLocalizations _l10n;

  @override
  String get retry => _l10n.retry;
  @override
  String get tasksSignInRequired => _l10n.tasksSignInRequired;
  @override
  String get tasksFilters => _l10n.tasksFilters;
  @override
  String get tasksFilterToday => _l10n.tasksFilterToday;
  @override
  String get tasksFilterAll => _l10n.tasksFilterAll;
  @override
  String get tasksFilterCompleted => _l10n.tasksFilterCompleted;
  @override
  @override
  String get tasksCategoryFilter => _l10n.tasksCategoryFilter;
  @override
  String tasksTodayHeading(String date) => _l10n.tasksTodayHeading(date);
  @override
  @override
  String tasksProgress(int done, int total) => _l10n.tasksProgress(done, total);
  @override
  String get tasksCompletedToday => _l10n.tasksCompletedToday;
  @override
  String tasksEarlierDays(int count) => _l10n.tasksEarlierDays(count);
  @override
  String get taskCategoryWork => _l10n.taskCategoryWork;
  @override
  String get taskCategoryStudy => _l10n.taskCategoryStudy;
  @override
  String get taskCategoryPersonal => _l10n.taskCategoryPersonal;
  @override
  String get taskCategoryHealth => _l10n.taskCategoryHealth;
  @override
  String get taskCategorySpiritual => _l10n.taskCategorySpiritual;
  @override
  String get taskCategoryFinance => _l10n.taskCategoryFinance;
  @override
  String get taskCategoryOther => _l10n.taskCategoryOther;
  @override
  String get quadrantUrgentImportant => _l10n.quadrantUrgentImportant;
  @override
  String get quadrantNotUrgentImportant => _l10n.quadrantNotUrgentImportant;
  @override
  String get quadrantUrgentNotImportant => _l10n.quadrantUrgentNotImportant;
  @override
  String get quadrantNotUrgentNotImportant =>
      _l10n.quadrantNotUrgentNotImportant;
  @override
  String get quadrantDo => _l10n.quadrantDo;
  @override
  String get quadrantSchedule => _l10n.quadrantSchedule;
  @override
  String get quadrantDelegate => _l10n.quadrantDelegate;
  @override
  String get quadrantEliminate => _l10n.quadrantEliminate;
  @override
  String get tasksQuickAdd => _l10n.tasksQuickAdd;
  @override
  String get tasksQuickAddButton => _l10n.tasksQuickAddButton;
  @override
  String get tasksQuickAddDetails => _l10n.tasksQuickAddDetails;
  @override
  String get tasksMoreActions => _l10n.tasksMoreActions;
  @override
  String get taskEditAction => _l10n.taskEditAction;
  @override
  String get taskMovePriority => _l10n.taskMovePriority;
  @override
  String get taskDelete => _l10n.taskDelete;
  @override
  String get taskComplete => _l10n.taskComplete;
  @override
  String get taskReopen => _l10n.taskReopen;
  @override
  String get taskDeleteQuestion => _l10n.taskDeleteQuestion;
  @override
  String get taskCancel => _l10n.taskCancel;
  @override
  String taskCompletedAt(String timestamp) => _l10n.taskCompletedAt(timestamp);
  @override
  String taskMinutesShort(int count) => _l10n.taskMinutesShort(count);
  @override
  String taskDeadlineMeta(String when) => _l10n.taskDeadlineMeta(when);
  @override
  String taskOverdueWeekday(String weekday) =>
      _l10n.taskOverdueWeekday(weekday);
  @override
  String taskOverdueDate(String date) => _l10n.taskOverdueDate(date);
  @override
  String taskOverdueDeadline(String time) => _l10n.taskOverdueDeadline(time);
  @override
  String taskXpBadge(int xp) => _l10n.taskXpBadge(xp);
  @override
  String taskToastCompletedXp(int xp) => _l10n.taskToastCompletedXp(xp);
  @override
  String get taskToastCompleted => _l10n.taskToastCompleted;
  @override
  String get taskUndo => _l10n.taskUndo;
  @override
  String get taskSaveFailed => _l10n.taskSaveFailed;
  @override
  String get taskStaleDay => _l10n.taskStaleDay;
  @override
  String get tasksEmpty => _l10n.tasksEmpty;
  @override
  String get tasksEmptyHint => _l10n.tasksEmptyHint;
  @override
  String get taskCreate => _l10n.taskCreate;
  @override
  String get tasksAllDone => _l10n.tasksAllDone;
  @override
  String get tasksAllDoneBody => _l10n.tasksAllDoneBody;
  @override
  @override
  String get tasksCompletedEmpty => _l10n.tasksCompletedEmpty;
  @override
  String get tasksCompletedEmptyBody => _l10n.tasksCompletedEmptyBody;
  @override
  String tasksCategoryEmptyToday(String category) =>
      _l10n.tasksCategoryEmptyToday(category);
  @override
  String tasksCategoryEmpty(String category) =>
      _l10n.tasksCategoryEmpty(category);
  @override
  String get tasksClearCategory => _l10n.tasksClearCategory;
  @override
  String get tasksMatrixEmpty => _l10n.tasksMatrixEmpty;
  @override
  String get tasksMatrixEmptyBody => _l10n.tasksMatrixEmptyBody;
  @override
  String tasksMatrixQuadrantEmpty(String name) =>
      _l10n.tasksMatrixQuadrantEmpty(name);
  @override
  String get tasksMatrixAddHere => _l10n.tasksMatrixAddHere;
  @override
  String tasksMatrixAddIn(String name) => _l10n.tasksMatrixAddIn(name);
  @override
  String tasksMatrixMore(int count) => _l10n.tasksMatrixMore(count);
  @override
  String tasksMatrixShowAll(int count) => _l10n.tasksMatrixShowAll(count);
  @override
  String get tasksMatrixAll => _l10n.tasksMatrixAll;
  @override
  String get tasksMatrixAllTasks => _l10n.tasksMatrixAllTasks;
  @override
  String get tasksMatrixBack => _l10n.tasksMatrixBack;
  @override
  String get tasksMatrixTileEmpty => _l10n.tasksMatrixTileEmpty;
  @override
  String get tasksMatrixQuietDoFirst => _l10n.tasksMatrixQuietDoFirst;
  @override
  String get tasksMatrixQuietSchedule => _l10n.tasksMatrixQuietSchedule;
  @override
  String get tasksMatrixQuietDelegate => _l10n.tasksMatrixQuietDelegate;
  @override
  String get tasksMatrixQuietEliminate => _l10n.tasksMatrixQuietEliminate;
  @override
  String get tasksMatrixEmptyQuiet => _l10n.tasksMatrixEmptyQuiet;
  @override
  String get tasksMatrixShowLess => _l10n.tasksMatrixShowLess;
  @override
  String tasksMatrixQuickAddHint(String name) =>
      _l10n.tasksMatrixQuickAddHint(name);
  @override
  String get tasksMatrixUrgent => _l10n.tasksMatrixUrgent;
  @override
  String get tasksMatrixNotUrgent => _l10n.tasksMatrixNotUrgent;
  @override
  String get tasksMatrixImportant => _l10n.tasksMatrixImportant;
  @override
  String get tasksMatrixNotImportant => _l10n.tasksMatrixNotImportant;
  @override
  String tasksMatrixDropHere(String name) => _l10n.tasksMatrixDropHere(name);
  @override
  String get tasksLoading => _l10n.tasksLoading;
  @override
  String get tasksFailure => _l10n.tasksFailure;
  @override
  String get tasksFailureBody => _l10n.tasksFailureBody;
  @override
  String get tasksSyncing => _l10n.tasksSyncing;
  @override
  String get tasksSyncFailed => _l10n.tasksSyncFailed;
  @override
  String get tasksConflictNotice => _l10n.tasksConflictNotice;
  @override
  String get tasksConflictView => _l10n.tasksConflictView;
  @override
  String get tasksConflictsTitle => _l10n.tasksConflictsTitle;
  @override
  String get tasksConflictsBack => _l10n.tasksConflictsBack;
  @override
  String get tasksConflictEntry => _l10n.tasksConflictEntry;
  @override
  String get tasksConflictActive => _l10n.tasksConflictActive;
  @override
  String get tasksConflictSaved => _l10n.tasksConflictSaved;
  @override
  String get tasksConflictsFooter => _l10n.tasksConflictsFooter;
  @override
  String get taskEdit => _l10n.taskEdit;
  @override
  String get taskClose => _l10n.taskClose;
  @override
  String get taskSave => _l10n.taskSave;
  @override
  String get taskSaving => _l10n.taskSaving;
  @override
  String get taskTitleLabel => _l10n.taskTitleLabel;
  @override
  String get taskTitleHint => _l10n.taskTitleHint;
  @override
  String get taskTitleRequired => _l10n.taskTitleRequired;
  @override
  String get taskScheduledDateLabel => _l10n.taskScheduledDateLabel;
  @override
  String get taskScheduledTimeLabel => _l10n.taskScheduledTimeLabel;
  @override
  String get taskDeadlineLabel => _l10n.taskDeadlineLabel;
  @override
  String get taskDeadlineTimeLabel => _l10n.taskDeadlineTimeLabel;
  @override
  String taskTodayDay(String day) => _l10n.taskTodayDay(day);
  @override
  String get taskNoTime => _l10n.taskNoTime;
  @override
  String get taskNoDeadline => _l10n.taskNoDeadline;
  @override
  String get taskDeadlineBeforeStart => _l10n.taskDeadlineBeforeStart;
  @override
  String get taskDeadlineClearedBeforeStart =>
      _l10n.taskDeadlineClearedBeforeStart;
  @override
  String get taskClear => _l10n.taskClear;
  @override
  String get taskQuadrantLabel => _l10n.taskQuadrantLabel;
  @override
  String get taskCategoryLabel => _l10n.taskCategoryLabel;
  @override
  String get taskMoreDetails => _l10n.taskMoreDetails;
  @override
  String get taskMoreDetailsHint => _l10n.taskMoreDetailsHint;
  @override
  String get taskDescriptionLabel => _l10n.taskDescriptionLabel;
  @override
  String get taskDescriptionHint => _l10n.taskDescriptionHint;
  @override
  String get taskDurationLabel => _l10n.taskDurationLabel;
  @override
  String get taskDurationUnit => _l10n.taskDurationUnit;
  @override
  String get taskDurationNone => _l10n.taskDurationNone;
  @override
  String get taskDurationMinus => _l10n.taskDurationMinus;
  @override
  String get taskDurationPlus => _l10n.taskDurationPlus;
  @override
  String taskDurationSessions(int count) => _l10n.taskDurationSessions(count);
  @override
  String taskFocusStatsMeta(int sessions, int minutes) =>
      _l10n.taskFocusStatsMeta(sessions, minutes);
  @override
  String get taskFocusStatsTitle => _l10n.taskFocusStatsTitle;
  @override
  String get taskOpenProject => _l10n.taskOpenProject;
  @override
  String taskFocusStatsLast(String when) => _l10n.taskFocusStatsLast(when);
  @override
  String get taskFocusSetupTitle => _l10n.taskFocusSetupTitle;
  @override
  String get taskFocusSetupNeedDuration => _l10n.taskFocusSetupNeedDuration;
  @override
  String get taskFocusSetupClamped => _l10n.taskFocusSetupClamped;
  @override
  String get taskFocusSetupFocus => _l10n.taskFocusSetupFocus;
  @override
  String get taskFocusSetupShortBreak => _l10n.taskFocusSetupShortBreak;
  @override
  String get taskFocusSetupLongBreak => _l10n.taskFocusSetupLongBreak;
  @override
  String get taskFocusSetupEvery => _l10n.taskFocusSetupEvery;
  @override
  String taskFocusSetupRangeError(int min, int max) =>
      _l10n.taskFocusSetupRangeError(min, max);
  @override
  String taskFocusSetupMinus(String name) => _l10n.taskFocusSetupMinus(name);
  @override
  String taskFocusSetupPlus(String name) => _l10n.taskFocusSetupPlus(name);
  @override
  String get taskDurationInvalid => _l10n.taskDurationInvalid;
  @override
  String get tasksSideTasks => _l10n.tasksSideTasks;
  @override
  String get tasksSideProjects => _l10n.tasksSideProjects;
  @override
  String get tasksSideLabel => _l10n.tasksSideLabel;
  @override
  String get tasksNewProject => _l10n.tasksNewProject;
  @override
  String get taskNoDate => _l10n.taskNoDate;
  @override
  String get taskCompleteAction => _l10n.taskCompleteAction;
  @override
  String get taskPointsKept => _l10n.taskPointsKept;
  @override
  String get taskChangedElsewhere => _l10n.taskChangedElsewhere;
  @override
  String get taskDeleteTask => _l10n.taskDeleteTask;
  @override
  String get taskDiscardQuestion => _l10n.taskDiscardQuestion;
  @override
  String get taskDiscard => _l10n.taskDiscard;
  @override
  String get taskKeepEditing => _l10n.taskKeepEditing;

  @override
  String formatDay(DateTime day) =>
      DateFormat(_l10n.tasksDayPattern, _l10n.localeName).format(day);

  @override
  String formatWeekday(DateTime day) =>
      DateFormat.EEEE(_l10n.localeName).format(day);

  @override
  String formatTime(DateTime time) =>
      DateFormat.Hm(_l10n.localeName).format(time);

  @override
  String formatDayTime(DateTime moment) =>
      _l10n.taskDayTime(formatDay(moment), formatTime(moment));
}
