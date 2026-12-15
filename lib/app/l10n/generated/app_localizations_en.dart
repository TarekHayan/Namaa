// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class FoundationLocalizationsEn extends FoundationLocalizations {
  FoundationLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Namaa';

  @override
  String get todayTitle => 'Today';

  @override
  String get todayXp => 'XP earned today';

  @override
  String get todayOpen => 'Open';

  @override
  String get todayCompleted => 'Completed';

  @override
  String get todayStreak => 'Current streak';

  @override
  String get todayDoFirst => 'Start with what matters';

  @override
  String get todayOverdue => 'Overdue';

  @override
  String get todayNoTasks => 'No tasks scheduled today';

  @override
  String get todayNoHabits => 'No habits due today';

  @override
  String get todayShowMore => 'Show more';

  @override
  String get todayLoading => 'Loading this section…';

  @override
  String get todaySourceUnavailable => 'This section is unavailable right now.';

  @override
  String get todayOutdated =>
      'Showing older information. Try again to update it.';

  @override
  String get todayPreferences => 'Preferences';

  @override
  String get todayLanguage => 'Language';

  @override
  String get todayEnglish => 'English';

  @override
  String get todayArabic => 'العربية';

  @override
  String get foundationReady => 'Namaa is ready';

  @override
  String get foundationBootstrapRecoverable =>
      'Namaa could not finish starting. Please try again.';

  @override
  String get foundationBootstrapBlocking => 'Namaa could not start safely.';

  @override
  String get foundationLocaleRecoverable =>
      'Your language preference could not be saved.';

  @override
  String get foundationRouteUnavailable => 'This route is unavailable.';

  @override
  String get foundationPlatformRecoverable =>
      'This platform capability could not be verified.';

  @override
  String get foundationGenericFailure =>
      'Namaa needs attention before it can continue.';

  @override
  String get retry => 'Retry';

  @override
  String get tasksSignInRequired => 'Sign in to access your tasks.';

  @override
  String get tasksTitle => 'Tasks';

  @override
  String get tasksEmptyHint =>
      'Type your first task in the field above and press Enter, or open the full form.';

  @override
  String get tasksFilterToday => 'Today';

  @override
  String get tasksFilterAll => 'All';

  @override
  String get tasksFilterCompleted => 'Completed';

  @override
  String get tasksCategoryFilter => 'Category';

  @override
  String get taskCategoryWork => 'Work';

  @override
  String get taskCategoryStudy => 'Study';

  @override
  String get taskCategoryPersonal => 'Personal';

  @override
  String get taskCategoryHealth => 'Health';

  @override
  String get taskCategorySpiritual => 'Spiritual';

  @override
  String get taskCategoryFinance => 'Finance';

  @override
  String get taskCategoryOther => 'Other';

  @override
  String get quadrantUrgentImportant => 'Urgent & Important';

  @override
  String get quadrantNotUrgentImportant => 'Important, Not Urgent';

  @override
  String get quadrantUrgentNotImportant => 'Urgent, Not Important';

  @override
  String get quadrantNotUrgentNotImportant => 'Not Urgent & Not Important';

  @override
  String get quadrantDo => 'Do First';

  @override
  String get quadrantSchedule => 'Schedule';

  @override
  String get quadrantDelegate => 'Delegate';

  @override
  String get quadrantEliminate => 'Eliminate';

  @override
  String get taskCreate => 'New Task';

  @override
  String get taskEdit => 'Edit Task';

  @override
  String get taskDelete => 'Delete';

  @override
  String get taskComplete => 'Complete';

  @override
  String get taskReopen => 'Reopen';

  @override
  String taskCompletedAt(String timestamp) {
    return 'Completed $timestamp';
  }

  @override
  String get taskSave => 'Save';

  @override
  String get taskCancel => 'Cancel';

  @override
  String get taskMoreDetails => 'More details';

  @override
  String get taskTitleLabel => 'Title';

  @override
  String get taskTitleHint => 'What would you like to accomplish today?';

  @override
  String get taskDescriptionLabel => 'Description';

  @override
  String get taskDescriptionHint => 'Optional';

  @override
  String get taskDurationLabel => 'Estimated Duration';

  @override
  String get taskDurationUnit => 'min';

  @override
  String get taskDurationNone => 'No duration';

  @override
  String get taskDurationMinus => 'Subtract 5 minutes';

  @override
  String get taskDurationPlus => 'Add 5 minutes';

  @override
  String get taskScheduledDateLabel => 'Scheduled Date';

  @override
  String get taskScheduledTimeLabel => 'Time';

  @override
  String get taskDeadlineLabel => 'Deadline';

  @override
  String get taskDeadlineTimeLabel => 'Deadline time';

  @override
  String get taskClear => 'Clear';

  @override
  String get taskCategoryLabel => 'Category';

  @override
  String get taskQuadrantLabel => 'Priority';

  @override
  String get taskTitleRequired => 'Title is required';

  @override
  String get taskDurationInvalid => 'Duration must be positive';

  @override
  String taskDurationSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '≈ $count focus sessions',
      one: '≈ 1 focus session',
    );
    return '$_temp0';
  }

  @override
  String get taskFocusSetupTitle => 'Focus setup';

  @override
  String get taskFocusSetupNeedDuration => 'Set the duration first';

  @override
  String get taskFocusSetupClamped =>
      'Focus time was set to the task\'s duration';

  @override
  String get taskFocusSetupFocus => 'Focus time';

  @override
  String get taskFocusSetupShortBreak => 'Short break';

  @override
  String get taskFocusSetupLongBreak => 'Long break';

  @override
  String get taskFocusSetupEvery => 'Long break after every … sessions';

  @override
  String taskFocusSetupRangeError(int min, int max) {
    return 'Enter a number from $min to $max';
  }

  @override
  String taskFocusSetupMinus(String name) {
    return 'Decrease · $name';
  }

  @override
  String taskFocusSetupPlus(String name) {
    return 'Increase · $name';
  }

  @override
  String get tasksEmpty => 'No tasks yet';

  @override
  String get tasksFailure => 'Could not load tasks.';

  @override
  String get tasksConflictNotice =>
      'Two versions of one task differ between your devices.';

  @override
  String get tasksLoading => 'Loading tasks…';

  @override
  String get tasksQuickAdd => 'Add a task…';

  @override
  String get tasksQuickAddButton => 'Add';

  @override
  String get tasksQuickAddDetails => 'Task with full details';

  @override
  String get tasksFilters => 'Filter tasks';

  @override
  String tasksTodayHeading(String date) {
    return 'Today · $date';
  }

  @override
  String tasksProgress(int done, int total) {
    return '$done of $total done';
  }

  @override
  String get tasksCompletedToday => 'Completed today';

  @override
  String tasksEarlierDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks from earlier days',
      one: '1 task from an earlier day',
    );
    return '$_temp0';
  }

  @override
  String get tasksSyncing => 'Syncing…';

  @override
  String get tasksSyncFailed =>
      'Sync failed; your changes are saved on this device and will retry automatically.';

  @override
  String get tasksConflictView => 'View differences';

  @override
  String get tasksConflictsTitle => 'Sync differences';

  @override
  String get tasksConflictsBack => 'Back to Tasks';

  @override
  String get tasksConflictEntry => 'Task';

  @override
  String get tasksConflictActive => 'Active version';

  @override
  String get tasksConflictSaved => 'Saved version';

  @override
  String get tasksConflictsFooter => 'View only; there is no action to take.';

  @override
  String get tasksAllDone => 'All of today’s tasks are done';

  @override
  String get tasksAllDoneBody =>
      'A tidy day. Take a break, or prepare something for tomorrow.';

  @override
  String get tasksCompletedEmpty => 'No completed tasks yet';

  @override
  String get tasksCompletedEmptyBody => 'Tasks you complete appear here.';

  @override
  String tasksCategoryEmptyToday(String category) {
    return 'No $category tasks today';
  }

  @override
  String tasksCategoryEmpty(String category) {
    return 'No $category tasks';
  }

  @override
  String get tasksClearCategory => 'Clear category';

  @override
  String get tasksMatrixEmpty => 'No open tasks';

  @override
  String get tasksMatrixEmptyBody =>
      'Add a task and set its priority to see it here.';

  @override
  String tasksMatrixQuadrantEmpty(String name) {
    return 'No tasks in “$name”';
  }

  @override
  String get tasksMatrixAddHere => 'Add a task here';

  @override
  String tasksMatrixAddIn(String name) {
    return 'Add a task in “$name”';
  }

  @override
  String tasksMatrixMore(int count) {
    return '+ $count more';
  }

  @override
  String tasksMatrixShowAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get tasksMatrixAll => 'All';

  @override
  String get tasksMatrixAllTasks => 'All tasks';

  @override
  String get tasksMatrixBack => 'Back to the matrix';

  @override
  String get tasksMatrixTileEmpty => 'No tasks';

  @override
  String get tasksMatrixQuietDoFirst => 'The essential is done. Breathe.';

  @override
  String get tasksMatrixQuietSchedule => 'Nothing waiting to be planned.';

  @override
  String get tasksMatrixQuietDelegate => 'Nothing to hand off.';

  @override
  String get tasksMatrixQuietEliminate => 'All clean.';

  @override
  String get tasksMatrixEmptyQuiet => 'Press + to add a task here';

  @override
  String get tasksMatrixShowLess => 'Show less';

  @override
  String tasksMatrixQuickAddHint(String name) {
    return 'Add to “$name”';
  }

  @override
  String get tasksMatrixUrgent => 'Urgent';

  @override
  String get tasksMatrixNotUrgent => 'Not urgent';

  @override
  String get tasksMatrixImportant => 'Important';

  @override
  String get tasksMatrixNotImportant => 'Not important';

  @override
  String tasksMatrixDropHere(String name) {
    return 'Drop here to move it to “$name”';
  }

  @override
  String get tasksFailureBody =>
      'Your tasks are saved on this device; try again.';

  @override
  String get taskSaveFailed => 'Could not save. Try again.';

  @override
  String get taskStaleDay =>
      'A new day started and the list refreshed, so the completion was not saved. Try again.';

  @override
  String taskToastCompletedXp(int xp) {
    return 'Well done! +$xp XP';
  }

  @override
  String get taskToastCompleted => 'Task completed';

  @override
  String get taskUndo => 'Undo';

  @override
  String get tasksMoreActions => 'More actions';

  @override
  String get tasksSideTasks => 'Tasks';

  @override
  String get tasksSideProjects => 'Projects';

  @override
  String get tasksSideLabel => 'Show tasks or projects';

  @override
  String get tasksNewProject => 'New project';

  @override
  String get preferencesCompletionSounds => 'Completion sounds';

  @override
  String get taskNoDate => 'No date';

  @override
  String get taskEditAction => 'Edit';

  @override
  String get taskMovePriority => 'Move priority';

  @override
  String get taskCompleteAction => 'Complete task';

  @override
  String get taskPointsKept =>
      'Your completion points stay, and are not given again if you complete it again.';

  @override
  String get taskChangedElsewhere =>
      'This task changed on another device. Your edits here stay, and “Save” keeps them.';

  @override
  String taskTodayDay(String day) {
    return 'Today, $day';
  }

  @override
  String get taskNoTime => 'No time';

  @override
  String get taskNoDeadline => 'No deadline';

  @override
  String get taskDeadlineBeforeStart => 'The deadline must be after the start';

  @override
  String get taskDeadlineClearedBeforeStart =>
      'The deadline was cleared because it was before the start. Pick a new one.';

  @override
  String get taskMoreDetailsHint => 'Description, deadline, duration';

  @override
  String get taskDeleteTask => 'Delete task';

  @override
  String get taskDeleteQuestion => 'Delete this task?';

  @override
  String get taskDiscardQuestion => 'Discard changes?';

  @override
  String get taskDiscard => 'Discard';

  @override
  String get taskKeepEditing => 'Keep editing';

  @override
  String get taskSaving => 'Saving…';

  @override
  String get taskClose => 'Close';

  @override
  String taskMinutesShort(int count) {
    return '$count min';
  }

  @override
  String taskFocusStatsMeta(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$_temp0 · $minutes min';
  }

  @override
  String get taskFocusStatsTitle => 'Focus';

  @override
  String get taskOpenProject => 'Open project';

  @override
  String taskFocusStatsLast(String when) {
    return 'Last session: $when';
  }

  @override
  String taskDeadlineMeta(String when) {
    return 'Due $when';
  }

  @override
  String taskOverdueWeekday(String weekday) {
    return 'From $weekday';
  }

  @override
  String taskOverdueDate(String date) {
    return 'From $date';
  }

  @override
  String taskOverdueDeadline(String time) {
    return 'Deadline was $time';
  }

  @override
  String get tasksDayPattern => 'EEE d MMM';

  @override
  String taskDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String taskXpBadge(int xp) {
    return '+$xp XP';
  }

  @override
  String get habitsTitle => 'Habits';

  @override
  String get habitsSignInRequired => 'Sign in to access your habits.';

  @override
  String get habitsCreate => 'New habit';

  @override
  String get habitEdit => 'Edit habit';

  @override
  String get habitsEmpty => 'No habits yet';

  @override
  String get habitsEmptyHint =>
      'Start with one small habit; repeating it is enough.';

  @override
  String get habitsLoading => 'Loading habits…';

  @override
  String get habitsLoadFailure => 'Could not load habits.';

  @override
  String get habitsLoadFailureBody =>
      'Your habits are saved on this device; try again.';

  @override
  String get habitsSyncing => 'Syncing…';

  @override
  String get habitsSyncFailed =>
      'Sync failed; your changes are saved on this device and will retry automatically.';

  @override
  String get habitsConflictNotice =>
      'Two versions of one habit differ between your devices.';

  @override
  String get habitsConflictView => 'View differences';

  @override
  String get habitsConflictsTitle => 'Sync differences';

  @override
  String get habitsConflictsBack => 'Back to Habits';

  @override
  String get habitsConflictEntry => 'Habit';

  @override
  String get habitsConflictActive => 'Active version';

  @override
  String get habitsConflictSaved => 'Saved version';

  @override
  String get habitsConflictsFooter => 'View only; there is no action to take.';

  @override
  String get habitsSaveFailed => 'Could not save. Try again.';

  @override
  String habitsSummary(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'habits',
      one: 'habit',
    );
    return '$done of $total $_temp0 due today done';
  }

  @override
  String get habitsNoneDue => 'No habits due today';

  @override
  String get habitsAllDone => 'All of today’s habits are done';

  @override
  String habitOfTotal(int total) {
    return 'of $total';
  }

  @override
  String get habitsGroupDue => 'Due today';

  @override
  String get habitsGroupNotDue => 'Not due today';

  @override
  String habitStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-day streak',
      one: '1-day streak',
    );
    return '$_temp0';
  }

  @override
  String get habitStreakStartsToday => 'Starts today';

  @override
  String habitRowLine(String days, String streak) {
    return '$days · $streak';
  }

  @override
  String get habitEveryDay => 'Every day';

  @override
  String get habitEveryDaySentence => 'every day';

  @override
  String habitDayRange(String from, String to) {
    return '$from–$to';
  }

  @override
  String habitDayRangeSentence(String from, String to) {
    return '$from to $to';
  }

  @override
  String get habitDaySeparator => ', ';

  @override
  String get habitMonday => 'Monday';

  @override
  String get habitTuesday => 'Tuesday';

  @override
  String get habitWednesday => 'Wednesday';

  @override
  String get habitThursday => 'Thursday';

  @override
  String get habitFriday => 'Friday';

  @override
  String get habitSaturday => 'Saturday';

  @override
  String get habitSunday => 'Sunday';

  @override
  String habitWeekdayShort(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'Mon',
      'tue': 'Tue',
      'wed': 'Wed',
      'thu': 'Thu',
      'fri': 'Fri',
      'sat': 'Sat',
      'sun': 'Sun',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String habitWeekdayLetter(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      'mon': 'M',
      'tue': 'T',
      'wed': 'W',
      'thu': 'T',
      'fri': 'F',
      'sat': 'S',
      'sun': 'S',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get habitCheckIn => 'Check in today';

  @override
  String get habitUndoCheckIn => 'Undo today’s check-in';

  @override
  String get habitUndoOne => 'Undo one count';

  @override
  String get habitAddOne => 'Add one  +1';

  @override
  String get habitDoneButton => 'Done';

  @override
  String get habitPlusOne => 'Add 1';

  @override
  String get habitMinusOne => 'Subtract 1';

  @override
  String get habitPlusFive => 'Add 5';

  @override
  String get habitReset => 'Reset';

  @override
  String habitCountOf(int count, int target) {
    return '$count of $target';
  }

  @override
  String habitCountToday(int count, int target) {
    return '$count of $target today';
  }

  @override
  String get habitNotCheckedIn => 'Not checked in yet';

  @override
  String habitNotDueLine(String days) {
    return 'Not due today · $days';
  }

  @override
  String get habitClose => 'Close';

  @override
  String get habitSave => 'Save';

  @override
  String get habitSaving => 'Saving…';

  @override
  String get habitCancel => 'Cancel';

  @override
  String get habitDiscardQuestion => 'Discard changes?';

  @override
  String get habitDiscard => 'Discard';

  @override
  String get habitKeepEditing => 'Keep editing';

  @override
  String get habitChangedElsewhere =>
      'This habit changed on another device. Your edits here stay, and “Save” keeps them.';

  @override
  String get habitToday => 'Today';

  @override
  String get habitDoneToday => 'Done today';

  @override
  String get habitNameLabel => 'Habit name';

  @override
  String get habitNamePlaceholder => 'For example: read 10 pages';

  @override
  String get habitNameRequired => 'Write the habit name';

  @override
  String get habitDaysLabel => 'Repeat on';

  @override
  String get habitDaysRequired => 'Choose at least one day';

  @override
  String get habitScheduleNote =>
      'Changing the days starts a new schedule from today; past days keep the old one.';

  @override
  String get habitTargetLabel => 'Daily target';

  @override
  String get habitTargetDecreaseTen => 'Decrease by 10';

  @override
  String get habitTargetDecrease => 'Decrease';

  @override
  String get habitTargetIncrease => 'Increase';

  @override
  String get habitTargetIncreaseTen => 'Increase by 10';

  @override
  String get habitTargetInvalid => 'Enter a target from 1 to 9999';

  @override
  String get habitTargetHelp =>
      'A target of 1 means one check-in a day; anything above is a counter.';

  @override
  String get habitTargetFixed =>
      'The target is set when the habit is created and does not change.';

  @override
  String habitTargetPerDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count a day',
      one: 'Once a day',
    );
    return '$_temp0';
  }

  @override
  String habitPerDaySentence(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count a day',
      one: 'once a day',
    );
    return '$_temp0';
  }

  @override
  String get habitReminderLabel => 'Reminder time (optional)';

  @override
  String get habitReminderNone => 'No time';

  @override
  String get habitReminderClear => 'Clear time';

  @override
  String get habitReminderNote =>
      'Notifications are not active yet. The chosen time is saved to turn them on later.';

  @override
  String get habitHistory => 'History and streak';

  @override
  String get habitCurrentStreak => 'Current streak';

  @override
  String get habitNoCompletedDays => 'No completed days yet';

  @override
  String get habitLegendDone => 'Done';

  @override
  String get habitLegendOpen => 'Due, not done';

  @override
  String get habitLegendNotDue => 'Not due';

  @override
  String get habitLegendToday => 'Today';

  @override
  String habitCellLabel(String date, String state) {
    return '$date, $state';
  }

  @override
  String habitStarted(String days, String perDay) {
    return 'Habit started: $days, $perDay';
  }

  @override
  String habitDaysChanged(String days, String previous) {
    return 'Days changed to $days (was $previous)';
  }

  @override
  String habitFromDate(String date) {
    return 'From $date';
  }

  @override
  String get habitDatePattern => 'EEE d MMM';

  @override
  String get habitDeleteAction => 'Delete habit';

  @override
  String get habitDeleteQuestion => 'Delete this habit?';

  @override
  String get habitDeleteConfirmPrompt => 'Delete this habit and its history?';

  @override
  String get habitDeleteConfirm => 'Delete';

  @override
  String get habitKeepAction => 'Keep habit';

  @override
  String get mindMapsTitle => 'Mind Maps';

  @override
  String get mindMapsCreate => 'New map';

  @override
  String get mindMapsSearch => 'Search maps';

  @override
  String get mindMapsClearSearch => 'Clear search';

  @override
  String get mindMapsEmptyLibrary => 'No maps yet. Create your first one.';

  @override
  String get mindMapsEmptyHint =>
      'Break a big idea into small ideas, and link them to your tasks.';

  @override
  String mindMapsEmptySearch(String query) {
    return 'No maps match “$query”.';
  }

  @override
  String get mindMapsEmptySearchHint =>
      'Try another word from the title or description.';

  @override
  String get mindMapsLoading => 'Loading maps…';

  @override
  String get mindMapsLoadFailure => 'Could not load maps. Try again.';

  @override
  String get mindMapsRetry => 'Retry';

  @override
  String get mindMapsNotFound => 'This map is no longer available.';

  @override
  String get mindMapsSignInRequired => 'Sign in to access your mind maps.';

  @override
  String get mindMapSaveFailed => 'Could not save the change. Try again.';

  @override
  String mindMapEditedToday(String time) {
    return 'Edited today $time';
  }

  @override
  String get mindMapEditedYesterday => 'Edited yesterday';

  @override
  String mindMapEditedOn(String date) {
    return 'Edited $date';
  }

  @override
  String get mindMapCardMenu => 'More actions';

  @override
  String get mindMapRename => 'Rename';

  @override
  String get mindMapEditDescription => 'Edit description';

  @override
  String get mindMapDuplicate => 'Duplicate map';

  @override
  String get mindMapDelete => 'Delete';

  @override
  String get mindMapDuplicated => 'Map duplicated';

  @override
  String mindMapDeleteMapQuestion(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get mindMapDeleteMapBody =>
      'The map and all its ideas will be deleted.';

  @override
  String get mindMapDeleteLinkedMapBody =>
      'This map belongs to a project. Delete it alone and the project keeps all its tasks, or delete both.';

  @override
  String get mindMapDeleteLinkedMapBoth => 'Delete map and project';

  @override
  String get mindMapDeleteLinkedMapOnly => 'Delete map only';

  @override
  String get mindMapCancel => 'Cancel';

  @override
  String get mindMapSyncing => 'Syncing…';

  @override
  String get mindMapSyncFailed =>
      'Sync failed; your changes are saved on this device and will retry automatically.';

  @override
  String get mindMapLibraryConflictNotice =>
      'Two versions of one map differ between your devices.';

  @override
  String get mindMapEditorConflictNotice =>
      'Two versions of this map differ between your devices.';

  @override
  String get mindMapConflictView => 'View differences';

  @override
  String get mindMapConflictsTitle => 'Sync differences';

  @override
  String get mindMapConflictsBackLibrary => 'Back to maps';

  @override
  String get mindMapConflictsBackEditor => 'Back to the map';

  @override
  String get mindMapConflictEntry => 'Map';

  @override
  String get mindMapConflictActive => 'Active version';

  @override
  String get mindMapConflictSaved => 'Saved version';

  @override
  String get mindMapConflictsFooter =>
      'For viewing only; there is nothing to do.';

  @override
  String get mindMapSheetCreate => 'New map';

  @override
  String get mindMapSheetEdit => 'Map';

  @override
  String get mindMapTitleLabel => 'Map title';

  @override
  String get mindMapTitleHint => 'For example: new site plan';

  @override
  String get mindMapTitleRequired => 'Write a title for the map';

  @override
  String get mindMapDescriptionLabel => 'Description (optional)';

  @override
  String get mindMapDescriptionHint => 'What is this map about?';

  @override
  String get mindMapClose => 'Close';

  @override
  String get mindMapSave => 'Save';

  @override
  String get mindMapSaving => 'Saving…';

  @override
  String get mindMapCreateAction => 'Create';

  @override
  String get mindMapDiscardQuestion => 'Discard changes?';

  @override
  String get mindMapDiscard => 'Discard';

  @override
  String get mindMapKeepEditing => 'Keep editing';

  @override
  String get mindMapAllMaps => 'All maps';

  @override
  String get mindMapUndo => 'Undo';

  @override
  String get mindMapRedo => 'Redo';

  @override
  String get mindMapArrangeAndAppearance => 'Arrange & appearance';

  @override
  String get mindMapMoreOptions => 'More options';

  @override
  String get mindMapDone => 'Done';

  @override
  String get mindMapAutoArrange => 'Auto-arrange';

  @override
  String get mindMapLayoutRadial => 'Radial';

  @override
  String get mindMapLayoutTree => 'Tree';

  @override
  String get mindMapLayoutHorizontal => 'Horizontal';

  @override
  String get mindMapLayoutVertical => 'Vertical';

  @override
  String get mindMapLayoutFreeform => 'Free';

  @override
  String mindMapProgressLine(int done, int total, int percent) {
    return '$done of $total · $percent%';
  }

  @override
  String mindMapCentralProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get mindMapCentralNoTasks => 'No tasks yet';

  @override
  String get mindMapZoomIn => 'Zoom in';

  @override
  String get mindMapZoomOut => 'Zoom out';

  @override
  String get mindMapFit => 'Fit map';

  @override
  String get mindMapCanvasLabel =>
      'Map canvas. Use the arrow keys to move between ideas.';

  @override
  String get mindMapCentralHintPhone =>
      'Tap the idea and press “+” to add a main idea';

  @override
  String get mindMapCentralHintDesktop => 'Press Tab to add a main idea';

  @override
  String get mindMapAddMainIdea => 'Add main idea';

  @override
  String get mindMapAddBranch => 'Add branch';

  @override
  String get mindMapAddNote => 'Add note';

  @override
  String get mindMapQuickAddNoteHint => 'Write the task\'s note';

  @override
  String get mindMapEdit => 'Edit';

  @override
  String get mindMapLink => 'Link';

  @override
  String get mindMapDeleteIdea => 'Delete idea';

  @override
  String get mindMapDeleteIdeaQuestion => 'Delete this idea?';

  @override
  String get mindMapDeleteIdeaBelowBody =>
      'It has ideas under it. If you delete it alone, they stay as independent ideas.';

  @override
  String get mindMapDeleteIdeaWithBelow => 'Delete it and what is under it';

  @override
  String get mindMapDeleteIdeaAlone => 'Delete it alone';

  @override
  String get mindMapAdd => 'Add';

  @override
  String get mindMapIdeaTitle => 'Idea title';

  @override
  String get mindMapQuickAddHint => 'Idea title…';

  @override
  String get mindMapQuickAddNextHint => 'Next idea title…';

  @override
  String mindMapQuickAddUnder(String title) {
    return 'Under “$title”';
  }

  @override
  String get mindMapKindCentral => 'Central idea';

  @override
  String get mindMapKindMainIdea => 'Main idea';

  @override
  String get mindMapKindBranch => 'Branch';

  @override
  String get mindMapKindTask => 'Task';

  @override
  String get mindMapKindNote => 'Note';

  @override
  String get mindMapRenameLabel => 'Rename';

  @override
  String get mindMapIdeaTitleRequired => 'Write the idea’s title';

  @override
  String mindMapDropUnder(String title) {
    return 'Move under “$title”';
  }

  @override
  String get mindMapDropInvalidBranch => 'Cannot move under its own branch';

  @override
  String get mindMapDropInvalidCentral =>
      'The central idea cannot move under another idea';

  @override
  String get mindMapDropInvalidLinked =>
      'Cannot move under an idea it is linked to';

  @override
  String get mindMapDropInvalidNote => 'Ideas cannot go under a note';

  @override
  String get mindMapDropInvalidNoteLimit => 'This task already has a note';

  @override
  String get mindMapDropInvalidTask => 'Only a note can go under a task';

  @override
  String get mindMapDropInvalidNoteHome => 'A note goes only under a task';

  @override
  String get mindMapLinkedStrip => 'Linked to a project';

  @override
  String mindMapLinkedStripProject(String name) {
    return 'Linked to the project “$name”';
  }

  @override
  String get mindMapOpenProject => 'Open the project';

  @override
  String get mindMapConvertToProject => 'Turn into a project';

  @override
  String mindMapDeleteLinkedBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: 'It has $tasks project tasks under it.',
      one: 'It has 1 project task under it.',
      zero: 'It has ideas under it.',
    );
    return '$_temp0 If you delete it alone, what is under it takes its place.';
  }

  @override
  String get mindMapLinkedRuleRefused =>
      'A project\'s map does not allow this: only a task is ticked, and only a note goes under a task.';

  @override
  String get mindMapProjectOpenFailed =>
      'Could not open the project. Try again.';

  @override
  String get mindMapLinkedCardChip => 'Project';

  @override
  String mindMapLinkHint(String title) {
    return 'Choose the idea to link with “$title”';
  }

  @override
  String get mindMapStatusNotDone => 'Not done';

  @override
  String get mindMapStatusCompleted => 'Done';

  @override
  String mindMapNodeParent(String parent) {
    return 'parent: $parent';
  }

  @override
  String get mindMapNodeIndependent => 'independent';

  @override
  String mindMapNodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  ) {
    return '$title, $kind, $status, $parent';
  }

  @override
  String get mindMapIdeaSheetTitle => 'Idea';

  @override
  String get mindMapIdeaTitleLabel => 'Title';

  @override
  String get mindMapIdeaDescriptionHint => 'Short description (optional)';

  @override
  String get mindMapTaskStart => 'Start date';

  @override
  String get mindMapTaskEnd => 'End date';

  @override
  String get mindMapDatesNeedProject =>
      'A task\'s dates and priority are kept in a project. Turn the map into a project to set them here, and the task shows in Today and the matrix.';

  @override
  String get mindMapBack => 'Back';

  @override
  String get mindMapNewTitle => 'New mind map';

  @override
  String get mindMapNewFromScratch => 'From scratch';

  @override
  String get mindMapNewFromScratchHint =>
      'Start with an empty map and build it yourself';

  @override
  String get mindMapNewFromProject => 'From a project';

  @override
  String get mindMapNewFromProjectHint =>
      'The project becomes a map: its branches, tasks and notes are the ideas';

  @override
  String get mindMapPickProjectTitle => 'Choose a project';

  @override
  String get mindMapSearchProjects => 'Search projects';

  @override
  String get mindMapNoProjects => 'No projects';

  @override
  String get mindMapCreateFromProject => 'Create map';

  @override
  String get mindMapLinksLabel => 'Links';

  @override
  String get mindMapParentIdea => 'Parent idea';

  @override
  String get mindMapIndependent => 'Independent';

  @override
  String get mindMapUnlinkSide => 'Remove link';

  @override
  String get mindMapAppearanceLabel => 'Appearance';

  @override
  String get mindMapColorLabel => 'Color';

  @override
  String get mindMapLineShape => 'Line shape';

  @override
  String get mindMapLineShapeCurved => 'Curved';

  @override
  String get mindMapLineShapeStraight => 'Straight';

  @override
  String get mindMapLineShapeElbow => 'Elbow';

  @override
  String get mindMapLineShapeHint => 'Changes every line in this map';

  @override
  String get mindMapColorBlue => 'Blue';

  @override
  String get mindMapColorPurple => 'Purple';

  @override
  String get mindMapColorRed => 'Red';

  @override
  String get mindMapColorOrange => 'Orange';

  @override
  String get mindMapColorYellow => 'Yellow';

  @override
  String get mindMapColorGreen => 'Green';

  @override
  String get mindMapBackgroundLabel => 'Canvas background';

  @override
  String get mindMapBackgroundBasic => 'Default';

  @override
  String get mindMapBackgroundGrid => 'Grid';

  @override
  String get mindMapBackgroundDots => 'Dots';

  @override
  String get mindMapBackgroundDark => 'Dark';

  @override
  String get mindMapBackgroundPlain => 'Plain';

  @override
  String get mindMapSpacingLabel => 'Spacing between ideas';

  @override
  String get todayNewTask => 'New task';

  @override
  String get todayNewHabit => 'New habit';

  @override
  String get todayCompleteTask => 'Complete task';

  @override
  String get todayReopenTask => 'Reopen task';

  @override
  String get todayCompleteHabit => 'Complete habit';

  @override
  String get todayUndoHabit => 'Undo habit';

  @override
  String get todaySaving => 'Saving…';

  @override
  String get todaySaveFailed => 'Could not save. Check the item and try again.';

  @override
  String get todayUncertain =>
      'Save result is uncertain. Check the current item before trying again.';

  @override
  String get todayStaleDay =>
      'The day changed. Review today\'s items before acting.';

  @override
  String get todayAgenda => 'Today\'s agenda';

  @override
  String get todayTimed => 'Timed';

  @override
  String get todayUntimed => 'Untimed';

  @override
  String get todayMinuteUnit => 'min';

  @override
  String get todayNoPriorityTasks =>
      'No urgent and important tasks due today or overdue.';

  @override
  String get todayOpenMatrix => 'Open task matrix';

  @override
  String get todayOpenOverdue => 'Open overdue tasks';

  @override
  String get dashboardGreetingMorning => 'Good morning';

  @override
  String get dashboardGreetingLater => 'Good evening';

  @override
  String get dashboardSubtitle =>
      'One place for your priorities and daily rhythm.';

  @override
  String get dashboardOverview => 'Your day at a glance';

  @override
  String get dashboardTasksProgress => 'Tasks completed';

  @override
  String get dashboardHabitsProgress => 'Habits completed';

  @override
  String get dashboardXpEarned => 'XP earned today';

  @override
  String get dashboardExplore => 'Explore your space';

  @override
  String get dashboardMindMapsHint => 'Turn ideas into clear paths';

  @override
  String get dashboardPreviewDescription =>
      'A glimpse of the spaces we are building next.';

  @override
  String get dashboardSampleBadge => 'SAMPLE DATA';

  @override
  String get dashboardSidebarTagline => 'Space for a balanced day';

  @override
  String get dashboardComingSoon => 'Coming soon';

  @override
  String get dashboardPrayerShort => 'Prayer';

  @override
  String get dashboardXpPendingSync => 'Awaiting sync confirmation';

  @override
  String get dashboardMore => 'More';

  @override
  String get dashboardQuickAdd => 'Quick add';

  @override
  String get dashboardPrayer => 'Prayer times';

  @override
  String get dashboardPrayerDetail => 'Next: Asr · 3:25 PM';

  @override
  String get dashboardQuran => 'Quran reading';

  @override
  String get dashboardQuranDetail => '7 of 20 pages this week';

  @override
  String get dashboardFinance => 'Personal finances';

  @override
  String get dashboardFinanceDetail => 'Monthly goal · 4,250 / 8,000';

  @override
  String get dashboardEncryptedBadge => 'Locally saved & encrypted';

  @override
  String get dashboardProductiveDay => 'Balanced & productive day';

  @override
  String dashboardLevelBadge(int level, int xp) {
    return 'Lv.$level • $xp XP';
  }

  @override
  String get dashboardSampleNotice =>
      'Preview of upcoming feature. Values are demo samples.';

  @override
  String get dashboardPrayerTitle => 'Daily Prayers';

  @override
  String get dashboardPrayerCity => 'Riyadh';

  @override
  String get dashboardPrayerFajr => 'Fajr';

  @override
  String get dashboardPrayerDhuhr => 'Dhuhr';

  @override
  String get dashboardPrayerAsr => 'Asr';

  @override
  String get dashboardPrayerMaghrib => 'Maghrib';

  @override
  String get dashboardPrayerIsha => 'Isha';

  @override
  String get dashboardPrayerNext => 'Next prayer';

  @override
  String get dashboardPrayerRemaining => '3h 24m remaining';

  @override
  String get dashboardPrayerDone => 'Done';

  @override
  String get dashboardPrayerUpcoming => 'Waiting';

  @override
  String get dashboardQuranSectionTitle => 'Daily Quran & Memorization';

  @override
  String get dashboardQuranWirdTitle => 'Today\'s Reading • Surah Al-Kahf';

  @override
  String get dashboardQuranProgressInfo =>
      'Juz 15 • Page 302 of 304 • 75% done';

  @override
  String get dashboardQuranRemainingPages =>
      '2 pages remaining to finish reading';

  @override
  String get dashboardQuranAyahQuote =>
      '«And as for the wall, it belonged to two orphan boys in the city, and there was beneath it a treasure for them...»';

  @override
  String get dashboardQuranAyahRef => 'Surah Al-Kahf • Ayah 82';

  @override
  String get dashboardQuranContinueReading => 'Continue reading';

  @override
  String get dashboardQuranMemorizationTitle =>
      'Memorization Review • Surah Al-Mulk';

  @override
  String get dashboardQuranMemorizationDetail =>
      'Verses 1-5 mastered ✓ • Verses 6-10 pending';

  @override
  String get dashboardQuranStartRecite => 'Start recitation';

  @override
  String get dashboardFinanceSectionTitle => 'Personal Finance Snapshot';

  @override
  String get dashboardFinanceMonth => 'Current month example';

  @override
  String get dashboardFinanceTotalBalance => 'Total Balance';

  @override
  String get dashboardFinanceAvailable => 'Available to Spend';

  @override
  String get dashboardFinanceSavings => 'Savings';

  @override
  String get dashboardFinanceCurrency => 'SAR';

  @override
  String get dashboardFinanceFlowTitle => '7-Day Cash Flow';

  @override
  String get dashboardFinanceIncome => 'Income';

  @override
  String get dashboardFinanceExpense => 'Expense';

  @override
  String get dashboardFinanceBudgetConsumption => 'Monthly Budget Usage';

  @override
  String get dashboardFinanceBudgetConsumed => '52% consumed';

  @override
  String get dashboardFinanceSpent => 'Spent';

  @override
  String get dashboardFinanceRemaining => 'Remaining';

  @override
  String get dashboardFinanceDaysLeft => '16 days left';

  @override
  String get dashboardFinanceAddIncome => '+ Income';

  @override
  String get dashboardFinanceAddExpense => '- Expense';

  @override
  String get dashboardFinanceAddSaving => 'Savings';

  @override
  String get dashboardFocusSectionTitle => 'Focus & Spiritual Routine';

  @override
  String get dashboardFocusCompletedToday => '50 min completed today';

  @override
  String get dashboardAdhkarTitle => 'Daily Adhkar & Sunan';

  @override
  String get dashboardAdhkarMorning => 'Morning Adhkar';

  @override
  String get dashboardAdhkarEvening => 'Evening Adhkar';

  @override
  String get dashboardAdhkarQiyam => 'Qiyam & Witr';

  @override
  String dashboardTrackAdhkarSubtitle(String morning, String evening) {
    return 'Morning $morning · Evening $evening';
  }

  @override
  String get dashboardTrackQiyamRecorded => 'Recorded';

  @override
  String get dashboardReflectionTitle => 'Daily Reflection';

  @override
  String get dashboardReflectionQuote =>
      '«The most beloved deeds to Allah are those done regularly, even if small.»';

  @override
  String get dashboardReflectionAction => 'Write reflection';

  @override
  String get dashboardTrack => 'Track';

  @override
  String get dashboardCounters => 'Counters';

  @override
  String get dashboardTodayProgress => 'Today\'s progress';

  @override
  String get dashboardNextPrayer => 'Next prayer';

  @override
  String get dashboardDailyQuran => 'Daily Quran portion';

  @override
  String get dashboardQuickAccess => 'Quick access';

  @override
  String get dashboardDailyTimeline => 'Daily timeline';

  @override
  String get dashboardFinancialSummary => 'Financial summary';

  @override
  String get dashboardCountersSection => 'Counters preview';

  @override
  String get dashboardOverallProgress => 'Overall progress';

  @override
  String get dashboardLevel => 'Level';

  @override
  String get dashboardStreak => 'Streak';

  @override
  String get dashboardLiveValue => 'Live data';

  @override
  String get dashboardSampleValue => 'Sample data';

  @override
  String get dashboardLoadingValue => 'Loading value…';

  @override
  String get dashboardEmptyValue => 'No value available yet';

  @override
  String get dashboardStaleValue => 'Outdated data';

  @override
  String get dashboardUnavailableValue => 'Value unavailable';

  @override
  String get dashboardUmmAlQuraCalendar => 'Umm al-Qura calendar';

  @override
  String get dashboardHijriDateUnavailable => 'Hijri date unavailable';

  @override
  String dashboardHijriDate(String day, String month, String year) {
    return '$day $month $year AH';
  }

  @override
  String get dashboardHijriMuharram => 'Muharram';

  @override
  String get dashboardHijriSafar => 'Safar';

  @override
  String get dashboardHijriRabiAlAwwal => 'Rabi al-Awwal';

  @override
  String get dashboardHijriRabiAlThani => 'Rabi al-Thani';

  @override
  String get dashboardHijriJumadaAlAwwal => 'Jumada al-Awwal';

  @override
  String get dashboardHijriJumadaAlThani => 'Jumada al-Thani';

  @override
  String get dashboardHijriRajab => 'Rajab';

  @override
  String get dashboardHijriShaban => 'Sha\'ban';

  @override
  String get dashboardHijriRamadan => 'Ramadan';

  @override
  String get dashboardHijriShawwal => 'Shawwal';

  @override
  String get dashboardHijriDhuAlQidah => 'Dhu al-Qidah';

  @override
  String get dashboardHijriDhuAlHijjah => 'Dhu al-Hijjah';

  @override
  String get dashboardComingSoonPrayerTitle => 'Prayer';

  @override
  String get dashboardComingSoonQuranTitle => 'Quran';

  @override
  String get dashboardComingSoonAdhkarTitle => 'Adhkar';

  @override
  String get dashboardComingSoonQiyamTitle => 'Qiyam';

  @override
  String get dashboardComingSoonCountersTitle => 'Counters';

  @override
  String get dashboardComingSoonFinanceTitle => 'Finance';

  @override
  String get prayerSaveFailed => 'Could not save. Try again.';

  @override
  String get prayerTitle => 'Prayer times';

  @override
  String get prayerSubtitle =>
      'Follow prayer times and record today\'s prayers';

  @override
  String get prayerCancel => 'Cancel';

  @override
  String prayerResidentRakahs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count obligatory rak\'ahs for a resident',
      one: '$count obligatory rak\'ah for a resident',
    );
    return '$_temp0';
  }

  @override
  String get prayerRecitationFajr => 'Recitation is aloud in both rak\'ahs.';

  @override
  String get prayerRecitationQuiet => 'Recitation is quiet.';

  @override
  String get prayerRecitationMaghrib =>
      'The first two are aloud; the third is quiet.';

  @override
  String get prayerRecitationIsha =>
      'The first two are aloud; the last two are quiet.';

  @override
  String get prayerOptionalFajr => 'Two regular Sunnah rak\'ahs before Fajr.';

  @override
  String get prayerOptionalDhuhr =>
      'A reported regular Sunnah pattern is four before Dhuhr and two after.';

  @override
  String get prayerOptionalAsr =>
      'Four before Asr after its time begins are recommended voluntary prayer, not regular Sunnah.';

  @override
  String get prayerOptionalMaghrib =>
      'Two regular Sunnah rak\'ahs after Maghrib.';

  @override
  String get prayerOptionalIsha => 'Two regular Sunnah rak\'ahs after Isha.';

  @override
  String get prayerGuidanceContext =>
      'Brief voluntary-prayer guidance; some details differ between schools.';

  @override
  String get prayerRecitationHeading => 'Aloud and quiet recitation';

  @override
  String get prayerJahrTitle => 'Aloud';

  @override
  String get prayerJahrDefinition =>
      'Recitation that can be heard by those nearby.';

  @override
  String get prayerSirrTitle => 'Quiet';

  @override
  String get prayerSirrDefinition =>
      'Recitation in a lowered voice, not only reading mentally.';

  @override
  String get prayerGuidanceScope =>
      'General guidance on ordinary recitation, not a judgment on your prayer.';

  @override
  String get prayerGuidanceSource => 'Source: Egypt\'s Dar al-Ifta';

  @override
  String get prayerStreakSoon => 'Prayer streak: coming soon';

  @override
  String prayerProgressBadge(int done, int percent) {
    return '$done/5 Complete ($percent%)';
  }

  @override
  String get prayerSetupTitle => 'Prayer times for your location';

  @override
  String get prayerSetupBody =>
      'Allow location while using the app so prayer times are calculated for where you are. Your saved location keeps working offline.';

  @override
  String get prayerUseLocation => 'Update my location';

  @override
  String get prayerCurrentLocation => 'My current location';

  @override
  String get prayerLocationDisabled =>
      'Device location is off. Turn it on, then try again.';

  @override
  String get prayerLocationDenied =>
      'Location permission is off. Allow it in the app settings to get your prayer times.';

  @override
  String get prayerLocationUnavailable =>
      'Could not get an accurate location right now. Try again.';

  @override
  String get prayerCityEdit => 'Prayer settings';

  @override
  String get prayerMethod => 'Calculation method';

  @override
  String get prayerDateZone => 'City date and time zone';

  @override
  String get prayerUnavailable => 'Time unavailable for this location and date';

  @override
  String get prayerScheduleUnavailable =>
      'Prayer times could not be calculated for this date.';

  @override
  String get prayerFajr => 'Fajr';

  @override
  String get prayerDhuhr => 'Dhuhr';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Maghrib';

  @override
  String get prayerIsha => 'Isha';

  @override
  String get prayerSunrise => 'Sunrise';

  @override
  String get prayerMiddleNight => 'Middle of night';

  @override
  String get prayerLastThird => 'Last third of night';

  @override
  String get prayerComingSoon => 'Coming soon';

  @override
  String get prayerEgyptian => 'Egyptian';

  @override
  String get prayerMwl => 'Muslim World League';

  @override
  String get prayerUmmAlQura =>
      'Umm al-Qura (Isha 90 minutes after Maghrib, 120 in Ramadan)';

  @override
  String get prayerDubai => 'Dubai';

  @override
  String get prayerNorthAmerica => 'North America';

  @override
  String get prayerKuwait => 'Kuwait';

  @override
  String get prayerQatar => 'Qatar (fixed 90-minute Isha)';

  @override
  String get prayerAttribution =>
      'Times: AlAdhan API annual timetable, with a labelled local calculation fallback.';

  @override
  String get prayerSourceApi =>
      'Times: AlAdhan API annual timetable (saved on this device)';

  @override
  String get prayerSourceLocal =>
      'Times: local calculation fallback; confirm with your local mosque';

  @override
  String get prayerSignInRequired => 'Open Prayer after signing in.';

  @override
  String get adhkarSignInRequired => 'Open Adhkar after signing in.';

  @override
  String get qiyamSignInRequired => 'Open Night prayer after signing in.';

  @override
  String get prayerStatusOnTime => 'On time';

  @override
  String get prayerStatusLate => 'Completed late';

  @override
  String get prayerStatusMissed => 'Missed';

  @override
  String get prayerStatusPending => 'Not recorded';

  @override
  String get prayerStatusReset => 'Reset';

  @override
  String get prayerStatusSaving => 'Saving…';

  @override
  String get prayerStatusSaved => 'Saved on this device';

  @override
  String get prayerStatusSaveFailed => 'Could not save this status. Try again.';

  @override
  String prayerStatusSelected(String status) {
    return 'Selected: $status';
  }

  @override
  String get prayerConflicts => 'Prayer changes to review';

  @override
  String get prayerConflictActive => 'Current version';

  @override
  String get prayerConflictRetained => 'Other saved version';

  @override
  String get prayerConflictReadOnly => 'Past prayer records are read-only';

  @override
  String get prayerLocationRetry => 'Try again';

  @override
  String get prayerOpenSettings => 'Open settings';

  @override
  String get prayerSettingsSave => 'Save';

  @override
  String get adhkarTitle => 'Adhkar';

  @override
  String get adhkarSubtitle =>
      'Morning and evening adhkar from authentic hadith';

  @override
  String get adhkarTabMorning => 'Morning';

  @override
  String get adhkarTabEvening => 'Evening';

  @override
  String adhkarProgress(String list, int count, int total) {
    return '$list ($count / $total)';
  }

  @override
  String adhkarPercent(int percent) {
    return '$percent%';
  }

  @override
  String adhkarStartsAt(String time) {
    return 'Starts at $time';
  }

  @override
  String get adhkarSetupPrompt =>
      'Turn on prayer location so adhkar times apply';

  @override
  String adhkarCountSemantic(int count, int target) {
    return 'Count, $count of $target';
  }

  @override
  String adhkarStreak(int days) {
    return 'Day streak: $days';
  }

  @override
  String get quranAttribution =>
      'Quran text and font: King Fahd Glorious Quran Printing Complex (KFGQPC), Madinah Mushaf, Hafs — provided through the Quran Foundation.';

  @override
  String get myAdhkarTab => 'My adhkar';

  @override
  String get myAdhkarHeading => 'Your own adhkar and duas';

  @override
  String get myAdhkarNote =>
      'Your personal collection. The app does not review it, and it has no points or streak.';

  @override
  String get myAdhkarLoadFailed => 'Your collection could not be loaded.';

  @override
  String get myAdhkarCreateGroup => 'Create group';

  @override
  String get myAdhkarCreateGroupDisabled =>
      'You have reached the limit: 100 groups.';

  @override
  String myAdhkarGroupEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adhkar',
      one: '1 dhikr',
      zero: 'No adhkar',
    );
    return '$_temp0';
  }

  @override
  String get myAdhkarRename => 'Rename';

  @override
  String get myAdhkarDelete => 'Delete';

  @override
  String get myAdhkarGroupSheetTitleCreate => 'Create group';

  @override
  String get myAdhkarGroupSheetTitleRename => 'Rename group';

  @override
  String get myAdhkarGroupNameLabel => 'Group name';

  @override
  String myAdhkarCounter(int used, int limit) {
    return '$used / $limit';
  }

  @override
  String get myAdhkarGroupNameInvalid => 'Enter a name of 1 to 60 characters.';

  @override
  String get myAdhkarGroupDeleteTitle => 'Delete this group?';

  @override
  String myAdhkarGroupDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adhkar will be deleted.',
      one: 'One dhikr will be deleted.',
      zero: 'No adhkar will be deleted.',
    );
    return '$_temp0 Adhkar that are also in other groups stay there.';
  }

  @override
  String get myAdhkarCancel => 'Cancel';

  @override
  String get myAdhkarSave => 'Save';

  @override
  String get myAdhkarEmptyTitle => 'Start your own group';

  @override
  String get myAdhkarEmptyBody =>
      'Create groups like “Fajr”, “Ramadan” and “Duas for distress”, then save your duas and adhkar in them.';

  @override
  String get myAdhkarAdd => 'Add';

  @override
  String get myAdhkarAddDisabled => 'You have reached the limit: 1000 adhkar.';

  @override
  String get myAdhkarGroupEmpty =>
      'No adhkar in this group yet. Use “Add” to save your first one.';

  @override
  String get myAdhkarBackToGroups => 'Back to groups';

  @override
  String myAdhkarOtherGroups(String names) {
    return 'Also in: $names';
  }

  @override
  String get myAdhkarEdit => 'Edit';

  @override
  String get myAdhkarCopy => 'Copy';

  @override
  String get myAdhkarCopied => 'Copied';

  @override
  String get myAdhkarEntrySheetTitleAdd => 'Add a dhikr or dua';

  @override
  String get myAdhkarEntrySheetTitleEdit => 'Edit dhikr or dua';

  @override
  String get myAdhkarTextLabel => 'Text';

  @override
  String get myAdhkarTextHint => 'The supplication or dhikr text';

  @override
  String get myAdhkarSourceLabel => 'Source (optional)';

  @override
  String get myAdhkarSourceHint => 'A book, a scholar or a link';

  @override
  String get myAdhkarGroupsLabel => 'Groups';

  @override
  String get myAdhkarTextInvalid => 'Enter text of 1 to 2000 characters.';

  @override
  String get myAdhkarSourceInvalid =>
      'The source can have at most 500 characters.';

  @override
  String get myAdhkarGroupSetInvalid => 'Choose at least one group.';

  @override
  String get myAdhkarGroupDeleted => 'That group was deleted.';

  @override
  String get myAdhkarItemDeleted => 'That dhikr was deleted.';

  @override
  String get myAdhkarGroupUnknown => 'That group no longer exists.';

  @override
  String get myAdhkarItemUnknown => 'That dhikr no longer exists.';

  @override
  String get myAdhkarSaveFailed => 'Could not save. Try again.';

  @override
  String get myAdhkarEntryDeleteTitle => 'Delete this dhikr?';

  @override
  String get myAdhkarEntryDeleteBody =>
      'It will be deleted from all its groups on all your devices, and cannot be restored.';

  @override
  String get adhkarContentUnavailable => 'Could not load the adhkar content.';

  @override
  String get adhkarCountingLocked =>
      'Prayer times are not available right now; counting is paused until they return.';

  @override
  String get adhkarOpenPrayerSetup => 'Set up prayer location';

  @override
  String get adhkarListMorning => 'Morning adhkar';

  @override
  String get adhkarListEvening => 'Evening adhkar';

  @override
  String adhkarDoneCount(int count) {
    return '$count complete';
  }

  @override
  String get adhkarStart => 'Start';

  @override
  String adhkarContinueFrom(int position) {
    return 'Continue from dhikr $position';
  }

  @override
  String get adhkarReadAgain => 'Read the list again';

  @override
  String get adhkarCompleteTitle => 'Adhkar complete!';

  @override
  String get adhkarPoints => '+15 points';

  @override
  String get adhkarListButton => 'Adhkar list';

  @override
  String get adhkarClose => 'Close';

  @override
  String get adhkarResetCount => 'Reset count';

  @override
  String get adhkarVirtue => 'Virtue of this dhikr';

  @override
  String get adhkarDone => 'Done';

  @override
  String get adhkarNext => 'Next';

  @override
  String adhkarRepeat(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      two: 'Twice',
      one: 'Once',
    );
    return '$_temp0';
  }

  @override
  String adhkarPosition(int position, int total) {
    return '$position | $total';
  }

  @override
  String get adhkarBackToAdhkar => 'Back to Adhkar';

  @override
  String get adhkarRetry => 'Try again';

  @override
  String get adhkarResetTitle => 'Reset this count?';

  @override
  String get adhkarResetBody =>
      'The count for this dhikr will go back to zero.';

  @override
  String get adhkarResetConfirm => 'Reset';

  @override
  String get adhkarKeyCount => 'Count';

  @override
  String get adhkarKeyMove => 'Move';

  @override
  String get adhkarPreviousItem => 'Previous dhikr';

  @override
  String get adhkarNextItem => 'Next dhikr';

  @override
  String get myAdhkarMenuLabel => 'Options';

  @override
  String adhkarSyncToday(String time) {
    return 'Today $time';
  }

  @override
  String adhkarSyncYesterday(String time) {
    return 'Yesterday $time';
  }

  @override
  String get qiyamTitle => 'Night prayer';

  @override
  String get qiyamSubtitle => 'Prayer of the night and quiet supplication';

  @override
  String qiyamLastThird(String time) {
    return 'Last third of the night $time';
  }

  @override
  String get qiyamLastThirdUnavailable =>
      'Cannot work out the last third of the night right now';

  @override
  String get qiyamOpenPrayerSetup => 'Set up prayer location';

  @override
  String get qiyamDidYouPray => 'Did you pray Qiyam tonight?';

  @override
  String get qiyamBestTime =>
      'The best time for Qiyam is the last third of the night, before Fajr.';

  @override
  String get qiyamYesXp => 'Yes, praise be to God (+30 points)';

  @override
  String get qiyamNo => 'Not yet';

  @override
  String get qiyamRakahsLabel => 'Number of rak’ahs';

  @override
  String qiyamRakahsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rak\'ahs',
      many: '$count rak\'ahs',
      few: '$count rak\'ahs',
      two: '2 rak\'ahs',
      one: '1 rak\'ah',
    );
    return '$_temp0';
  }

  @override
  String get qiyamStartTime => 'Start time';

  @override
  String get qiyamEndTime => 'End time';

  @override
  String get qiyamWitr => 'I prayed Witr';

  @override
  String get qiyamNotesLabel => 'Thoughts and supplication';

  @override
  String get qiyamNotesPlaceholder =>
      'Private thoughts or supplications (optional)';

  @override
  String qiyamNoteCounter(int count) {
    return '$count / 500';
  }

  @override
  String get qiyamSupplicationsTitle =>
      'Transmitted supplications for prostration and Qunut';

  @override
  String get qiyamSaving => 'Saving…';

  @override
  String get qiyamSaved => 'Saved';

  @override
  String get qiyamSaveFailed => 'Could not save. Try again.';

  @override
  String get qiyamNightInvalidRakahs =>
      'Choose a whole number of rak’ahs (2, 4, 8 or 11).';

  @override
  String get qiyamNightNoteTooLong => 'The note is longer than 500 characters.';

  @override
  String get qiyamNightNotPerformedDetails =>
      'Details are not kept with the answer “Not yet”.';

  @override
  String get qiyamNightChanged =>
      'The night has changed; record the current night.';

  @override
  String get qiyamRecordingLocked =>
      'Times are not available right now; recording is paused until they return.';

  @override
  String get qiyamReadOnly => 'This night’s record is view only.';

  @override
  String get qiyamXpEarned => 'Qiyam complete! +30 points';

  @override
  String qiyamStreak(int nights) {
    return 'Qiyam streak: $nights';
  }

  @override
  String get qiyamStreakFailed => 'Could not load the Qiyam streak.';

  @override
  String get qiyamHistoryTitle => 'Previous nights';

  @override
  String qiyamHistoryPrayedWithWitr(int count) {
    return 'Prayed · $count rak’ahs · with Witr';
  }

  @override
  String qiyamHistoryPrayed(int count) {
    return 'Prayed · $count rak’ahs';
  }

  @override
  String get qiyamHistoryNotPerformed => 'Did not pray';

  @override
  String get qiyamHistoryNotRecorded => 'Not recorded';

  @override
  String get qiyamHistoryLoadMore => 'Load more';

  @override
  String get qiyamHistoryFailed => 'Could not load previous nights.';

  @override
  String get qiyamSegYes => 'Yes';

  @override
  String get qiyamNoCalm =>
      'There is still time; you can change your answer to “Yes” at any point tonight.';

  @override
  String get qiyamDetailsTitle => 'Details (optional)';

  @override
  String get qiyamSupplicationWitr => 'Witr supplication';

  @override
  String get qiyamSupplicationQunut => 'Qunut';

  @override
  String get qiyamShowAll => 'Show all';

  @override
  String get qiyamShowLess => 'Show less';

  @override
  String get qiyamPickTime => 'Pick a time';

  @override
  String qiyamTimeOutsideWindow(String isha, String fajr) {
    return 'Pick a time between Isha ($isha) and Fajr ($fajr).';
  }

  @override
  String get qiyamEndAfterStart => 'The end time comes after the start time.';

  @override
  String get qiyamStartBeforeEnd => 'The start time comes before the end time.';

  @override
  String get qiyamNightDetailsTitle => 'Night details';

  @override
  String get qiyamDetailStatus => 'Status';

  @override
  String get qiyamDetailWitr => 'Witr';

  @override
  String get qiyamDetailPrayed => 'Prayed';

  @override
  String get qiyamDetailNo => 'No';

  @override
  String get qiyamClose => 'Close';

  @override
  String get qiyamNoNote => 'No note';

  @override
  String get qiyamConflictBack => 'Back to Qiyam';

  @override
  String get qiyamConflictTonight => 'Qiyam · Tonight';

  @override
  String qiyamConflictNight(String date) {
    return 'Qiyam · $date';
  }

  @override
  String qiyamConflictAnswerYes(int count) {
    return 'Yes · $count rak’ahs';
  }

  @override
  String qiyamConflictAnswerYesWitr(int count) {
    return 'Yes · $count rak’ahs · with Witr';
  }

  @override
  String get adhkarConflicts => 'Sync differences';

  @override
  String get adhkarConflictActive => 'Active version';

  @override
  String get adhkarConflictRetained => 'Saved version';

  @override
  String get adhkarConflictReadOnly => 'View only; there is no action to take.';

  @override
  String adhkarConflictCount(int count) {
    return 'Count: $count';
  }

  @override
  String get qiyamConflicts => 'Sync differences';

  @override
  String get qiyamConflictActive => 'Active version';

  @override
  String get qiyamConflictRetained => 'Saved version';

  @override
  String get qiyamConflictReadOnly => 'View only; there is no action to take.';

  @override
  String get adhkarConflictListMorning => 'Morning adhkar';

  @override
  String get adhkarConflictListEvening => 'Evening adhkar';

  @override
  String get myAdhkarConflictGroup => 'My adhkar · Group';

  @override
  String get myAdhkarConflictEntry => 'My adhkar · Dhikr';

  @override
  String get myAdhkarConflictDeleted => 'Deleted';

  @override
  String adhkarConflictItem(int position) {
    return 'Dhikr $position';
  }

  @override
  String get worldHome => 'Home';

  @override
  String get worldAchieve => 'Achieve';

  @override
  String get worldSerenity => 'Serenity';

  @override
  String get worldBalance => 'Balance';

  @override
  String get worldWellbeing => 'Wellbeing';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabTasks => 'Tasks';

  @override
  String get tabMatrix => 'Matrix';

  @override
  String get tabHabits => 'Habits';

  @override
  String get tabMindMaps => 'Maps';

  @override
  String get tabFocus => 'Focus';

  @override
  String get tabTimes => 'Times';

  @override
  String get tabAdhkar => 'Adhkar';

  @override
  String get tabQiyam => 'Qiyam';

  @override
  String get tabQuran => 'Quran';

  @override
  String get tabCounters => 'Counters';

  @override
  String get frameCollapse => 'Collapse side bar';

  @override
  String get frameExpand => 'Expand side bar';

  @override
  String get framePoints => 'Your total points';

  @override
  String get frameWellbeingLater => 'Wellbeing · later';

  @override
  String get frameChecking => 'Checking your account';

  @override
  String get frameNotFoundTitle => 'We couldn\'t find this page';

  @override
  String get frameNotFoundBody => 'It may have moved or no longer exists.';

  @override
  String get frameBackHome => 'Back to Home';

  @override
  String get soonQuranTitle => 'Quran is coming soon';

  @override
  String get soonQuranBody =>
      'Quran reading and your daily portion in one place. Nothing to do here yet.';

  @override
  String get soonCountersTitle => 'Counters are coming soon';

  @override
  String get soonCountersBody =>
      'Tasbih and free dhikr counters. Nothing to do here yet.';

  @override
  String get soonBalanceTitle => 'Balance is coming soon';

  @override
  String get soonBalanceBody =>
      'Expenses, income and budgets in one place. Nothing to do here yet.';

  @override
  String get soonTrialTitle => 'Coming soon';

  @override
  String get soonTrialBody =>
      'This part opens in a coming version. Try the “Achieve” world for now.';

  @override
  String get overviewGreetingMorning => 'Good morning';

  @override
  String get overviewGreetingEvening => 'Good evening';

  @override
  String get overviewDatePattern => 'EEEE, d MMMM';

  @override
  String get overviewTodayTitle => 'Today’s tasks';

  @override
  String get overviewLoading => 'Loading the overview';

  @override
  String get overviewLoadFailed => 'The overview could not load';

  @override
  String get overviewLoadFailedBody => 'Check your connection and try again.';

  @override
  String get overviewRetry => 'Try again';

  @override
  String get overviewBriefNewUser =>
      'Welcome. Once you add your first task or habit, this page will show what is on you today and the numbers of your work.';

  @override
  String get overviewBriefNothingToday => 'Nothing is on you today.';

  @override
  String get overviewBriefAllDone => 'You finished everything for today.';

  @override
  String get overviewBriefDeadlinesOnly =>
      'No tasks today, and some deadlines are close.';

  @override
  String overviewBriefTasksAndHabits(String tasks, String habits) {
    return 'You have $tasks and $habits to do today.';
  }

  @override
  String overviewBriefTasksOnly(String tasks) {
    return 'You have $tasks to do today.';
  }

  @override
  String overviewBriefHabitsOnly(String habits) {
    return 'You have $habits to do today.';
  }

  @override
  String overviewBriefNextAppointment(String title, String time) {
    return 'Next appointment: $title $time.';
  }

  @override
  String overviewBriefLateYesterday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are late from yesterday.',
      one: '1 task is late from yesterday.',
    );
    return '$_temp0';
  }

  @override
  String overviewBriefLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks are late.',
      one: '1 task is late.',
    );
    return '$_temp0';
  }

  @override
  String overviewProgressFraction(int done, int total) {
    return '$done of $total';
  }

  @override
  String overviewProgressSemantics(int done, int total, int percent) {
    return 'Today’s progress: $done of $total, $percent%';
  }

  @override
  String overviewPluralTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habits',
      one: '1 habit',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralDaysGenitive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String overviewPluralHours(int count) {
    return '$count h';
  }

  @override
  String overviewPluralMinutes(int count) {
    return '$count min';
  }

  @override
  String get overviewOnYouToday => 'On you today';

  @override
  String get overviewGroupLate => 'Late';

  @override
  String get overviewGroupHabitsLeft => 'Habits left';

  @override
  String get overviewGroupDeadlines => 'Coming deadlines';

  @override
  String overviewMoreRows(int count) {
    return '+$count more';
  }

  @override
  String overviewMoreRowsSemantics(int count) {
    return '$count more, opens the page';
  }

  @override
  String overviewLateDays(String days) {
    return 'Late $days';
  }

  @override
  String get overviewDueToday => 'Today';

  @override
  String get overviewDueTomorrow => 'Tomorrow';

  @override
  String get overviewDueInTwoDays => 'In 2 days';

  @override
  String overviewDueInDays(String days) {
    return 'In $days';
  }

  @override
  String overviewTaskDeadline(String when) {
    return 'Due: $when';
  }

  @override
  String overviewTaskDeadlineToday(String time) {
    return 'Today $time';
  }

  @override
  String get overviewHabitNotLogged => 'Not logged yet';

  @override
  String overviewAllDoneBoth(String tasks, String habits) {
    return 'Done today: $tasks and $habits.';
  }

  @override
  String overviewAllDoneTasksOnly(String tasks) {
    return 'Done today: $tasks.';
  }

  @override
  String overviewAllDoneHabitsOnly(String habits) {
    return 'Done today: $habits.';
  }

  @override
  String get overviewQuietDay =>
      'A quiet day. No tasks, habits or close deadlines.';

  @override
  String get overviewNewTodayBody =>
      'Here you will find late items, today’s tasks, habits left and close deadlines, ordered by time and priority.';

  @override
  String get overviewNumbersTitle => 'Your numbers';

  @override
  String get overviewNewNumbersBody =>
      'After your first day of work this will show tasks done, focus time, habits and points, with the last 7 days.';

  @override
  String get overviewCardTasksTitle => 'Tasks done';

  @override
  String get overviewCardTasksSub => 'Today’s tasks';

  @override
  String get overviewCardTasksNone => 'No tasks today';

  @override
  String get overviewCardFocusTitle => 'Focus time';

  @override
  String get overviewCardFocusNone => 'No sessions today';

  @override
  String get overviewCardHabitsTitle => 'Habits';

  @override
  String overviewCardHabitsCommitment(int percent) {
    return 'Today’s commitment $percent%';
  }

  @override
  String get overviewCardHabitsNone => 'No habits today';

  @override
  String overviewCardHabitsStreak(String days) {
    return 'Longest streak: $days';
  }

  @override
  String overviewCardHabitsAvg(int percent) {
    return 'Average commitment: $percent%';
  }

  @override
  String get overviewCardXpTitle => 'XP points';

  @override
  String get overviewCardXpUnit => 'pts';

  @override
  String get overviewCardXpToday => 'Today';

  @override
  String get overviewCardXpNone => 'No points today';

  @override
  String overviewUnitOfTotal(int total) {
    return 'of $total';
  }

  @override
  String get overviewHoursShort => 'h';

  @override
  String get overviewMinutesShort => 'm';

  @override
  String overviewDurationPair(String hours, String minutes) {
    return '$hours $minutes';
  }

  @override
  String overviewWeekReadout(String value) {
    return 'This week: $value';
  }

  @override
  String overviewDayReadout(String weekday, String value) {
    return '$weekday: $value';
  }

  @override
  String overviewBarTodayMarker(String weekday) {
    return '$weekday (today)';
  }

  @override
  String get overviewBarNoData => 'no data';

  @override
  String get overviewDeltaFirstTwoWeeks =>
      'The comparison appears after two weeks of work';

  @override
  String get overviewDeltaSame => 'Same as the previous week';

  @override
  String overviewDeltaMore(String value) {
    return 'More by $value than the previous week';
  }

  @override
  String overviewDeltaLess(String value) {
    return 'Less by $value than the previous week';
  }

  @override
  String overviewDeltaHigherPercent(int percent) {
    return 'Higher by $percent% than the previous week';
  }

  @override
  String overviewDeltaLowerPercent(int percent) {
    return 'Lower by $percent% than the previous week';
  }

  @override
  String get overviewWeekdayShortMon => 'Mon';

  @override
  String get overviewWeekdayShortTue => 'Tue';

  @override
  String get overviewWeekdayShortWed => 'Wed';

  @override
  String get overviewWeekdayShortThu => 'Thu';

  @override
  String get overviewWeekdayShortFri => 'Fri';

  @override
  String get overviewWeekdayShortSat => 'Sat';

  @override
  String get overviewWeekdayShortSun => 'Sun';

  @override
  String get overviewAchievementsTitle => 'Your week’s achievements';

  @override
  String get overviewNewAchievementsTitle => 'Your achievements';

  @override
  String get overviewNewAchievementsBody =>
      'Your best day, longest streak, finished project and most focused task, only when they are true.';

  @override
  String overviewAchBestDay(String weekday, String tasks) {
    return 'Best day this week: $weekday, $tasks done.';
  }

  @override
  String overviewAchStreak(String habit, String days) {
    return 'Longest habit streak: $habit, $days in a row.';
  }

  @override
  String overviewAchProject(String project) {
    return 'You finished the project “$project” this week.';
  }

  @override
  String overviewAchFocus(String task, String duration) {
    return 'Most focused task: $task, $duration.';
  }

  @override
  String get overviewProjectsTitle => 'Projects in progress';

  @override
  String overviewProjectNext(String title) {
    return 'Next: $title';
  }

  @override
  String get overviewProjectsAll => 'All projects';

  @override
  String get introClose => 'Close';

  @override
  String get introSkip => 'Skip';

  @override
  String get introNext => 'Next';

  @override
  String get introPrev => 'Back';

  @override
  String get introStart => 'Start';

  @override
  String get introGotIt => 'Got it';

  @override
  String get introNever => 'Don’t show this again';

  @override
  String introStepText(int i, int n) {
    return '$i of $n';
  }

  @override
  String introStepLabel(int i, int n) {
    return 'Step $i of $n';
  }

  @override
  String get introSoon => 'Soon';

  @override
  String get introAchieveWelcome1Title => 'Welcome to Achieve';

  @override
  String get introAchieveWelcome1Line =>
      'A calm place for your tasks, projects, habits and big ideas. Here it is in a minute.';

  @override
  String get introAchieveWelcome2Title => 'The idea of Achieve';

  @override
  String get introAchieveWelcome2Line =>
      'We turn what you want into small steps, and watch them grow day by day.';

  @override
  String get introAchieveLineOverview =>
      'Your daily secretary: what is on you today, your numbers, and what you achieved this week.';

  @override
  String get introAchieveLineTasks =>
      'Two parts: “Tasks” for things done once, and “Projects” for bigger goals.';

  @override
  String get introAchieveLineMatrix =>
      'We tell the important from the urgent, for your tasks and your projects\' tasks.';

  @override
  String get introAchieveLineHabits => 'We build the small things that repeat.';

  @override
  String get introAchieveLineMaps =>
      'We open a big idea into branches and tasks, and turn it into a project.';

  @override
  String get introAchieveLineFocus =>
      'Short, distraction-free sessions with breaks.';

  @override
  String get introAchieveWelcome3Title => 'We introduce, then step aside';

  @override
  String get introAchieveWelcome3Line =>
      'Each new part introduces itself in two sentences.';

  @override
  String get introPromiseLabel => 'Promise';

  @override
  String get introAchieveWelcome3Promise =>
      'Choose “Don’t show this again” and this intro won’t appear again.';

  @override
  String get introTasksLead =>
      'There are two parts at the top: “Tasks” and “Projects”.';

  @override
  String get introTasksPoint1 =>
      '“Tasks”: each task is one thing to get done. It takes one line to add and has no steps.';

  @override
  String get introTasksPoint2 =>
      '“Projects”: a bigger goal with branches and tasks that fills up as you finish them. A project can have a map if you want one.';

  @override
  String get introTasksPoint3 =>
      'Dated project tasks show in Today and the matrix with their project\'s name, and earn points the first time you complete them.';

  @override
  String get introMatrixLead => 'Here we tell the important from the urgent.';

  @override
  String get introMatrixPoint1 =>
      'Four quadrants: “Do first”, “Plan”, “Delegate” and “Ignore”.';

  @override
  String get introMatrixPoint2 =>
      'A task moves between quadrants by dragging as its priority changes. On a phone, open a quadrant to see its tasks.';

  @override
  String get introMatrixPoint3 =>
      'Dated project tasks show here with their project\'s name, and you can add a task right inside any quadrant.';

  @override
  String get introHabitsLead => 'Here we build the small things that repeat.';

  @override
  String get introHabitsPoint1 =>
      'Each habit has its days and a daily target: once, or a count.';

  @override
  String get introHabitsPoint2 =>
      'Today’s progress is logged with one tap, or “+1” for a counter.';

  @override
  String get introHabitsPoint3 =>
      'Each habit’s streak and its last five weeks appear in its sheet.';

  @override
  String get introMapsLead => 'Here a big idea branches into smaller ones.';

  @override
  String get introMapsPoint1 =>
      'Every map starts from a central idea, and each kind has its own shape: main idea, branch, task and note.';

  @override
  String get introMapsPoint2 =>
      'Ideas are added with the “+” beside them. Nothing branches from a task, and it takes one note only.';

  @override
  String get introMapsPoint3 =>
      'Turn a map into a project to give its tasks a priority and dates, and a change in one shows in the other.';

  @override
  String get introFocusLead =>
      'Work on one thing at a time, in short sessions with breaks between.';

  @override
  String get introFocusPoint1 =>
      'Pick 25/5 or 50/10, or adjust the minutes yourself.';

  @override
  String get introFocusPoint2 =>
      'Link the session to an open task, even one inside a project, or start without one.';

  @override
  String get introFocusPoint3 =>
      'Each completed session earns points by its length, up to 120 points a day.';

  @override
  String get introReplayTitle => 'Show intros again';

  @override
  String get introReplayHelp =>
      'All intros will show again when you enter each world and tab.';

  @override
  String get introReplayToast => 'Intros will show again';

  @override
  String get focusModeFocus => 'Focus';

  @override
  String get focusModeShortBreak => 'Short break';

  @override
  String get focusModeLongBreak => 'Long break';

  @override
  String get focusModeGroupLabel => 'Timer mode';

  @override
  String get focusTimerLabel => 'Timer';

  @override
  String get focusStart => 'Start';

  @override
  String get focusPause => 'Pause';

  @override
  String get focusResume => 'Resume';

  @override
  String get focusReset => 'Reset';

  @override
  String get focusSkip => 'Skip';

  @override
  String get focusMinusMinute => 'Subtract one minute';

  @override
  String get focusPlusMinute => 'Add one minute';

  @override
  String get focusMinuteShort => 'min';

  @override
  String get focusPausedMark => 'Paused';

  @override
  String get focusChimeOn => 'Sound';

  @override
  String get focusChimeOff => 'Muted';

  @override
  String get focusChimeOnLabel => 'End chime: on';

  @override
  String get focusChimeOffLabel => 'End chime: muted';

  @override
  String get focusPresetLabel => 'Preset';

  @override
  String get focusPreset25 => '25/5';

  @override
  String get focusPreset50 => '50/10';

  @override
  String get focusPresetCustom => 'Custom';

  @override
  String get focusSettingsLabel => 'Session settings';

  @override
  String get focusLoading => 'Loading';

  @override
  String get focusLoadError => 'Could not load your sessions. Try again.';

  @override
  String get focusRetry => 'Try again';

  @override
  String get focusSaveFailed => 'Could not save. Try again.';

  @override
  String focusCompleted(int xp) {
    String _temp0 = intl.Intl.pluralLogic(
      xp,
      locale: localeName,
      other: '$xp points',
      one: '1 point',
    );
    return 'Focus session complete · +$_temp0';
  }

  @override
  String get focusCompletedCapped =>
      'Focus session complete · you reached today’s Focus points limit';

  @override
  String get focusBreakFinished => 'Break finished';

  @override
  String focusSemanticsRemaining(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String get focusSemanticsUnderMinute => 'Less than a minute left';

  @override
  String get focusRemainingUnderMinuteInline => 'less than a minute left';

  @override
  String focusSemanticsCountdown(String mode, String remaining) {
    return '$mode · $remaining';
  }

  @override
  String focusAnnounceStarted(String mode, int minutes) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'focus': 'Focus session started',
      'shortBreak': 'Short break started',
      'other': 'Long break started',
    });
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String focusAnnouncePaused(String remaining) {
    return 'Timer paused, $remaining';
  }

  @override
  String focusAnnounceResumed(String remaining) {
    return 'Timer resumed, $remaining';
  }

  @override
  String focusAnnounceModeChanged(String mode, int minutes) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'focus': 'Focus',
      'shortBreak': 'Short break',
      'other': 'Long break',
    });
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0 selected, $_temp1';
  }

  @override
  String get focusTaskLabel => 'Linked task';

  @override
  String get focusNoTask => 'No task';

  @override
  String get focusNoOpenTasks => 'No open tasks';

  @override
  String get focusNoOpenTasksHint =>
      'Add a task in Tasks and it will show up here to link to a focus session.';

  @override
  String get focusTaskPickerTitle => 'Choose a task';

  @override
  String focusSessionOf(int current, int total) {
    return 'Session $current of $total';
  }

  @override
  String focusSessionsAllDone(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'All $total sessions done',
      one: 'Session done',
    );
    return '$_temp0';
  }

  @override
  String get focusClose => 'Close';

  @override
  String get focusTaskToday => 'Today';

  @override
  String get focusTaskTomorrow => 'Tomorrow';

  @override
  String get focusStatsLabel => 'All time';

  @override
  String get focusStatsSessions => 'sessions';

  @override
  String get focusStatsMinutes => 'focus minutes';

  @override
  String get focusStatsXp => 'Focus points';

  @override
  String get focusHistoryTitle => 'Completed sessions';

  @override
  String focusMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '$minutes min',
    );
    return '$_temp0';
  }

  @override
  String focusXpAwarded(int xp) {
    String _temp0 = intl.Intl.pluralLogic(
      xp,
      locale: localeName,
      other: '+$xp points',
      one: '+$xp point',
    );
    return '$_temp0';
  }

  @override
  String get focusHistoryYesterday => 'Yesterday';

  @override
  String get focusHistoryDayPattern => 'd MMMM';

  @override
  String get focusHistoryDayYearPattern => 'd MMMM y';

  @override
  String get focusLoadingMore => 'Loading more';

  @override
  String get focusEmptyTitle =>
      'The focus sessions you finish will show up here.';

  @override
  String get focusEmptyStart => 'Start a focus session';

  @override
  String get focusHistoryErrorTitle => 'Could not load your sessions';

  @override
  String get focusHistoryErrorBody =>
      'The timer still works. Check your connection and try again.';

  @override
  String get focusNotifyFocusEnded => 'Focus session finished';

  @override
  String get focusNotifyBreakEnded => 'Break finished';

  @override
  String get focusFloatingTimer => 'Show the timer over pages';

  @override
  String get focusFloatingTimerHint =>
      'A small timer stays in the page corner during a session.';

  @override
  String focusFloatingSemantics(String mode, String time) {
    return '$mode · $time left. Open Focus';
  }

  @override
  String focusFloatingSemanticsPaused(String mode, String time) {
    return '$mode · paused, $time left. Open Focus';
  }

  @override
  String get focusCustomTitle => 'Custom lengths';

  @override
  String get focusCustomLead => 'Choose each mode’s length in minutes.';

  @override
  String get focusCustomUnit => 'min';

  @override
  String get focusCustomRangeError => 'Enter a number from 1 to 180';

  @override
  String get focusCustomStopNote =>
      'The current timer will stop when you save.';

  @override
  String get focusCustomSave => 'Save';

  @override
  String get focusCustomCancel => 'Cancel';

  @override
  String focusCustomMinus(String mode) {
    return 'Subtract one minute · $mode';
  }

  @override
  String focusCustomPlus(String mode) {
    return 'Add one minute · $mode';
  }

  @override
  String focusCustomFieldSemantics(String mode, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$mode, $_temp0';
  }

  @override
  String get focusPlanTitle => 'Task focus setup';

  @override
  String get focusPlanLead =>
      'Choose the session and break lengths for this task.';

  @override
  String get focusPlanEvery => 'Long break after every … sessions';

  @override
  String focusPlanFocusRangeError(int max) {
    return 'Enter a number from 1 to $max';
  }

  @override
  String get focusPlanEveryRangeError => 'Enter a number from 2 to 8';

  @override
  String get focusPlanEveryMinus =>
      'Decrease the sessions before the long break';

  @override
  String get focusPlanEveryPlus =>
      'Increase the sessions before the long break';

  @override
  String focusPlanEverySemantics(int count) {
    return 'Long break after every $count sessions';
  }

  @override
  String get focusPlanEdit => 'Edit setup';

  @override
  String focusPlanSummary(int focus, int short, int long, int every) {
    return 'Focus $focus min · break $short min · long $long min every $every sessions';
  }

  @override
  String get focusPlanSaveFailed => 'Could not save the focus setup';

  @override
  String get focusTaskDoneTitle => 'Is the task done?';

  @override
  String focusTaskDoneBody(String title) {
    return 'You finished the focus time set for “$title”.';
  }

  @override
  String get focusTaskDoneYes => 'Yes, it\'s done';

  @override
  String get focusTaskDoneNo => 'Not yet';

  @override
  String get focusTaskDoneCompleted => 'Task completed';

  @override
  String get focusTaskDoneFailed => 'Could not complete the task';

  @override
  String get focusFullscreenEnter => 'Full screen';

  @override
  String get focusFullscreenExit => 'Exit full screen';

  @override
  String get focusFullscreenEscHint => 'Press Esc to exit';

  @override
  String focusFullscreenSemantics(String mode, String time) {
    return '$mode, $time left';
  }

  @override
  String get projectsRetry => 'Try again';

  @override
  String get projectsClose => 'Close';

  @override
  String get projectsCancel => 'Cancel';

  @override
  String get projectsUndo => 'Undo';

  @override
  String get projectsListTitle => 'My projects';

  @override
  String projectsListActiveCount(int count) {
    return '$count active';
  }

  @override
  String get projectsListFinishedHeading => 'Finished projects';

  @override
  String get projectsListEmptyTitle => 'No projects yet';

  @override
  String get projectsListEmptyBody =>
      'A project is a big goal made of parts. Start with your first one.';

  @override
  String get projectsListNew => 'New project';

  @override
  String get projectsListLoading => 'Loading projects';

  @override
  String get projectsListFailure => 'Could not load projects';

  @override
  String get projectsListFailureBody => 'Check your connection and try again.';

  @override
  String get projectsCardFinished => 'Finished';

  @override
  String get projectsCardLinked => 'Map';

  @override
  String get projectsCardNoTasks => 'No tasks yet';

  @override
  String projectsCardProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String projectsCardDeadline(String date) {
    return 'Due $date';
  }

  @override
  String projectsCardOverdue(String date) {
    return 'Overdue · $date';
  }

  @override
  String projectsCardSemantics(String name, int done, int total) {
    return '$name, $done of $total';
  }

  @override
  String get projectsPageBack => 'Back to projects';

  @override
  String get projectsPageMenu => 'Project options';

  @override
  String get projectsPageLoading => 'Loading the project';

  @override
  String get projectsPageFailure => 'Could not load the project';

  @override
  String get projectsPageGoneTitle => 'This project is gone';

  @override
  String get projectsPageGoneBody =>
      'It was deleted on another device, or belongs to another account.';

  @override
  String get projectsPageGoneBack => 'Back to projects';

  @override
  String get projectsPageEmptyTitle => 'The project is empty';

  @override
  String get projectsPageEmptyBody =>
      'Start with a task, or a sub-task that gathers tasks.';

  @override
  String projectsPageTasksProgress(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return '$done of $_temp0';
  }

  @override
  String get projectsPageFinished => 'Finished';

  @override
  String projectsPageProgressSemantics(int done, int total) {
    return 'Project progress: $done of $total';
  }

  @override
  String projectsPageFinishedAnnounce(String name) {
    return 'You finished “$name”';
  }

  @override
  String get projectsMenuEditProject => 'Edit project';

  @override
  String get projectsMenuOpenMap => 'Open the map';

  @override
  String get projectsMenuConvertToMap => 'Turn into a map';

  @override
  String get projectsMenuAddNote => 'Add a note';

  @override
  String get projectsMenuDeleteProject => 'Delete project';

  @override
  String get projectsLinkedMapNote => 'Linked to a map';

  @override
  String get projectsBranchMenu => 'Sub-task options';

  @override
  String get projectsBranchFinished => 'Finished';

  @override
  String get projectsBranchEmpty => 'Empty';

  @override
  String projectsBranchCount(int done, int total) {
    return '$done of $total';
  }

  @override
  String get projectsBranchStateOpen => 'open';

  @override
  String get projectsBranchStateClosed => 'closed';

  @override
  String projectsBranchSemantics(
    String name,
    int done,
    int total,
    String state,
  ) {
    return '$name, $done of $total, $state';
  }

  @override
  String projectsBranchFinishedAnnounce(String name) {
    return 'You finished the sub-task “$name”';
  }

  @override
  String get projectsMenuEditBranch => 'Edit sub-task';

  @override
  String get projectsMenuAddToBranch => 'Add inside';

  @override
  String get projectsMenuMoveTo => 'Move to a sub-task';

  @override
  String get projectsMenuDelete => 'Delete';

  @override
  String get projectsTaskMenu => 'Task options';

  @override
  String get projectsTaskComplete => 'Complete the task';

  @override
  String get projectsTaskReopen => 'Reopen the task';

  @override
  String get projectsTaskToday => 'Today';

  @override
  String get projectsTaskOverdue => 'Overdue';

  @override
  String get projectsTaskAfterProject => 'After the project\'s deadline';

  @override
  String get projectsTaskAfterProjectBranch => 'After the project\'s deadline';

  @override
  String projectsTaskDate(String date) {
    return '$date';
  }

  @override
  String projectsTaskDeadline(String date) {
    return 'Due $date';
  }

  @override
  String projectsTaskMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get projectsMenuEditTask => 'Edit task';

  @override
  String get projectsNoteMenu => 'Note options';

  @override
  String get projectsNoteShow => 'Show the note';

  @override
  String get projectsNoteHide => 'Hide the note';

  @override
  String get projectsMenuEditNote => 'Edit note';

  @override
  String get projectsAddTask => 'Add a task';

  @override
  String get projectsAddToProject => 'Add to the project';

  @override
  String get projectsAddTaskHint => 'Task name';

  @override
  String get projectsAddBranchHint => 'Sub-task name';

  @override
  String get projectsAddNoteHint => 'Note text';

  @override
  String get projectsAddKindTask => 'Task';

  @override
  String get projectsAddKindBranch => 'Sub-task';

  @override
  String get projectsAddSubmit => 'Add';

  @override
  String get projectsAddKindGroup => 'What to add';

  @override
  String get projectsMoveTitle => 'Move to';

  @override
  String get projectsMoveToProject => 'The project itself';

  @override
  String get projectsMoveLiftHint => 'Press and hold to move the row';

  @override
  String get projectsMoveLifted => 'Row lifted. Drag it to its place';

  @override
  String get projectsMoveDropInto => 'Move here';

  @override
  String get projectsMoveFailed => 'Could not move it';

  @override
  String get projectsDeleteProjectTitle => 'Delete this project?';

  @override
  String projectsDeleteProjectBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return 'The project and everything in it will be deleted ($_temp0).';
  }

  @override
  String get projectsDeleteProjectLinkedNote =>
      'The project has a linked map. You can keep it or delete it too.';

  @override
  String get projectsDeleteProjectBoth => 'Delete project and map';

  @override
  String get projectsDeleteProjectOnly => 'Delete project only';

  @override
  String get projectsDeleteBranchTitle => 'Delete this sub-task?';

  @override
  String projectsDeleteBranchBody(int tasks) {
    String _temp0 = intl.Intl.pluralLogic(
      tasks,
      locale: localeName,
      other: '$tasks tasks',
      one: '1 task',
      zero: 'no tasks',
    );
    return 'The sub-task and everything in it will be deleted ($_temp0).';
  }

  @override
  String get projectsDeleteConfirm => 'Delete';

  @override
  String get projectsTaskDeletedToast => 'Task deleted';

  @override
  String get projectsNoteDeletedToast => 'Note deleted';

  @override
  String get projectsSheetNew => 'New project';

  @override
  String get projectsSheetEdit => 'Edit project';

  @override
  String get projectsNameLabel => 'Project name';

  @override
  String get projectsNameHint => 'For example: build an app';

  @override
  String get projectsNameRequired => 'Enter a project name';

  @override
  String get projectsDescriptionLabel => 'Description';

  @override
  String get projectsDescriptionHint => 'What is this project for?';

  @override
  String get projectsBranchSheetNew => 'New sub-task';

  @override
  String get projectsBranchSheetEdit => 'Edit sub-task';

  @override
  String get projectsBranchTitleLabel => 'Sub-task name';

  @override
  String get projectsBranchTitleHint => 'For example: design';

  @override
  String get projectsBranchTitleRequired => 'Enter a sub-task name';

  @override
  String get projectsNoteSheetEdit => 'Edit note';

  @override
  String get projectsNoteTextLabel => 'Note text';

  @override
  String get projectsNoteTextRequired => 'Enter the note text';

  @override
  String get projectsStartLabel => 'Start';

  @override
  String get projectsDeadlineLabel => 'Deadline';

  @override
  String get projectsNoDate => 'No date';

  @override
  String get projectsClearDate => 'Clear the date';

  @override
  String get projectsDeadlineBeforeStart => 'The deadline is before the start';

  @override
  String get projectsSave => 'Save';

  @override
  String get projectsSaving => 'Saving…';

  @override
  String get projectsSaveFailed => 'Could not save. Try again.';

  @override
  String get projectsDiscardQuestion => 'Discard your changes?';

  @override
  String get projectsDiscard => 'Discard';

  @override
  String get projectsKeepEditing => 'Keep editing';

  @override
  String get projectsErrorSignIn => 'Sign in to continue.';

  @override
  String get projectsErrorNotFound => 'This item no longer exists.';

  @override
  String get projectsErrorInvalidParent => 'It cannot go here.';

  @override
  String get projectsErrorInvalidMove => 'It cannot be moved there.';

  @override
  String get projectsErrorNotRestorable => 'This deletion cannot be undone.';

  @override
  String get projectsErrorNotDeleted => 'The item was not deleted.';

  @override
  String get projectsErrorAccount =>
      'The account changed. Open projects again.';

  @override
  String get projectsErrorUnreadable =>
      'Projects could not be read from this device.';

  @override
  String get projectsErrorGeneric => 'Something went wrong. Try again.';

  @override
  String get projectsErrorMapConflict =>
      'This map cannot be turned into a project: some of its ideas are already used by an older project.';

  @override
  String get projectsValidationNameRequired => 'Enter a project name.';

  @override
  String get projectsValidationTitleRequired => 'Enter a title.';

  @override
  String get projectsValidationTextRequired => 'Enter the text.';

  @override
  String get projectsValidationInvalidValue =>
      'An invalid value. Check the dates and fields.';
}
