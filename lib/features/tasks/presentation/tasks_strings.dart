import 'package:flutter/widgets.dart';

/// Feature-owned localization contract. The app layer adapts generated ARB
/// resources to this surface so Tasks presentation never depends outward on
/// application composition.
abstract interface class TasksStrings {
  String get retry;
  String get tasksSignInRequired;

  // Filters, headings and the list.
  String get tasksFilters;
  String get tasksFilterToday;
  String get tasksFilterAll;
  String get tasksFilterCompleted;
  String get tasksCategoryFilter;
  String tasksTodayHeading(String date);
  String tasksProgress(int done, int total);
  String get tasksCompletedToday;
  String tasksEarlierDays(int count);

  // Categories and priorities.
  String get taskCategoryWork;
  String get taskCategoryStudy;
  String get taskCategoryPersonal;
  String get taskCategoryHealth;
  String get taskCategorySpiritual;
  String get taskCategoryFinance;
  String get taskCategoryOther;
  String get quadrantUrgentImportant;
  String get quadrantNotUrgentImportant;
  String get quadrantUrgentNotImportant;
  String get quadrantNotUrgentNotImportant;
  String get quadrantDo;
  String get quadrantSchedule;
  String get quadrantDelegate;
  String get quadrantEliminate;

  // Quick add.
  String get tasksQuickAdd;
  String get tasksQuickAddButton;
  String get tasksQuickAddDetails;

  // The task row and its menu.
  String get tasksMoreActions;
  String get taskEditAction;
  String get taskMovePriority;
  String get taskDelete;
  String get taskComplete;
  String get taskReopen;
  String get taskDeleteQuestion;
  String get taskCancel;
  String taskCompletedAt(String timestamp);
  String taskMinutesShort(int count);
  String taskDeadlineMeta(String when);
  String taskOverdueWeekday(String weekday);
  String taskOverdueDate(String date);
  String taskOverdueDeadline(String time);
  String taskXpBadge(int xp);

  // Toasts.
  String taskToastCompletedXp(int xp);
  String get taskToastCompleted;
  String get taskUndo;
  String get taskSaveFailed;
  String get taskStaleDay;

  // States, banners and the sync differences page.
  String get tasksEmpty;
  String get tasksEmptyHint;
  String get taskCreate;
  String get tasksAllDone;
  String get tasksAllDoneBody;
  String get tasksCompletedEmpty;
  String get tasksCompletedEmptyBody;
  String tasksCategoryEmptyToday(String category);
  String tasksCategoryEmpty(String category);
  String get tasksClearCategory;

  // The matrix.
  String get tasksMatrixEmpty;
  String get tasksMatrixEmptyBody;
  String tasksMatrixQuadrantEmpty(String name);
  String get tasksMatrixAddHere;
  String tasksMatrixAddIn(String name);
  String tasksMatrixMore(int count);
  String tasksMatrixShowAll(int count);
  String get tasksMatrixAll;
  String get tasksMatrixAllTasks;
  String get tasksMatrixBack;
  String get tasksMatrixTileEmpty;
  String get tasksMatrixQuietDoFirst;
  String get tasksMatrixQuietSchedule;
  String get tasksMatrixQuietDelegate;
  String get tasksMatrixQuietEliminate;
  String get tasksMatrixEmptyQuiet;
  String get tasksMatrixShowLess;
  String tasksMatrixQuickAddHint(String name);
  String get tasksMatrixUrgent;
  String get tasksMatrixNotUrgent;
  String get tasksMatrixImportant;
  String get tasksMatrixNotImportant;
  String tasksMatrixDropHere(String name);
  String get tasksLoading;
  String get tasksFailure;
  String get tasksFailureBody;
  String get tasksSyncing;
  String get tasksSyncFailed;
  String get tasksConflictNotice;
  String get tasksConflictView;
  String get tasksConflictsTitle;
  String get tasksConflictsBack;
  String get tasksConflictEntry;
  String get tasksConflictActive;
  String get tasksConflictSaved;
  String get tasksConflictsFooter;

  // The task sheet.
  String get taskEdit;
  String get taskClose;
  String get taskSave;
  String get taskSaving;
  String get taskTitleLabel;
  String get taskTitleHint;
  String get taskTitleRequired;
  String get taskScheduledDateLabel;
  String get taskScheduledTimeLabel;
  String get taskDeadlineLabel;
  String get taskDeadlineTimeLabel;
  String taskTodayDay(String day);
  String get taskNoTime;
  String get taskNoDeadline;
  String get taskDeadlineBeforeStart;
  String get taskDeadlineClearedBeforeStart;
  String get taskClear;
  String get taskQuadrantLabel;
  String get taskCategoryLabel;
  String get taskMoreDetails;
  String get taskMoreDetailsHint;
  String get taskDescriptionLabel;
  String get taskDescriptionHint;
  String get taskDurationLabel;
  String get taskDurationUnit;
  String get taskDurationNone;
  String get taskDurationMinus;
  String get taskDurationPlus;
  String get taskDurationInvalid;

  /// «≈ N جلسات تركيز»: the estimate split into focus sessions.
  String taskDurationSessions(int count);

  /// «3 جلسات · 75 د»: a task's completed focus sessions and their minutes.
  String taskFocusStatsMeta(int sessions, int minutes);
  String get taskFocusStatsTitle;

  /// «فتح المشروع»: the label of a project task's name, which opens its project.
  String get taskOpenProject;

  /// «آخر جلسة: …»: [when] is a formatted day and time.
  String taskFocusStatsLast(String when);

  /// The «إعداد التركيز» section of the task sheet (010, 2026-12-13).
  String get taskFocusSetupTitle;

  /// Shown instead of the switch's effect while the task has no duration.
  String get taskFocusSetupNeedDuration;

  /// The focus length was lowered to the task's duration.
  String get taskFocusSetupClamped;
  String get taskFocusSetupFocus;
  String get taskFocusSetupShortBreak;
  String get taskFocusSetupLongBreak;
  String get taskFocusSetupEvery;
  String taskFocusSetupRangeError(int min, int max);
  String taskFocusSetupMinus(String name);
  String taskFocusSetupPlus(String name);
  String get tasksSideTasks;
  String get tasksSideProjects;
  String get tasksSideLabel;
  String get tasksNewProject;
  String get taskNoDate;
  String get taskCompleteAction;
  String get taskPointsKept;
  String get taskChangedElsewhere;
  String get taskDeleteTask;
  String get taskDiscardQuestion;
  String get taskDiscard;
  String get taskKeepEditing;

  // Dates and times in the active language (Latin digits).
  String formatDay(DateTime day);
  String formatWeekday(DateTime day);
  String formatTime(DateTime time);
  String formatDayTime(DateTime moment);
}

typedef TasksStringsResolver = TasksStrings Function(BuildContext context);
