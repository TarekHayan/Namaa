import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of FoundationLocalizations
/// returned by `FoundationLocalizations.of(context)`.
///
/// Applications need to include `FoundationLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: FoundationLocalizations.localizationsDelegates,
///   supportedLocales: FoundationLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the FoundationLocalizations.supportedLocales
/// property.
abstract class FoundationLocalizations {
  FoundationLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static FoundationLocalizations of(BuildContext context) {
    return Localizations.of<FoundationLocalizations>(
      context,
      FoundationLocalizations,
    )!;
  }

  static const LocalizationsDelegate<FoundationLocalizations> delegate =
      _FoundationLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Namaa'**
  String get appTitle;

  /// No description provided for @todayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayTitle;

  /// No description provided for @todayXp.
  ///
  /// In en, this message translates to:
  /// **'XP earned today'**
  String get todayXp;

  /// No description provided for @todayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get todayOpen;

  /// No description provided for @todayCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get todayCompleted;

  /// No description provided for @todayStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get todayStreak;

  /// No description provided for @todayDoFirst.
  ///
  /// In en, this message translates to:
  /// **'Start with what matters'**
  String get todayDoFirst;

  /// No description provided for @todayOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get todayOverdue;

  /// No description provided for @todayNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks scheduled today'**
  String get todayNoTasks;

  /// No description provided for @todayNoHabits.
  ///
  /// In en, this message translates to:
  /// **'No habits due today'**
  String get todayNoHabits;

  /// No description provided for @todayShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get todayShowMore;

  /// No description provided for @todayLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading this section…'**
  String get todayLoading;

  /// No description provided for @todaySourceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This section is unavailable right now.'**
  String get todaySourceUnavailable;

  /// No description provided for @todayOutdated.
  ///
  /// In en, this message translates to:
  /// **'Showing older information. Try again to update it.'**
  String get todayOutdated;

  /// No description provided for @todayPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get todayPreferences;

  /// No description provided for @todayLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get todayLanguage;

  /// No description provided for @todayEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get todayEnglish;

  /// No description provided for @todayArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get todayArabic;

  /// No description provided for @foundationReady.
  ///
  /// In en, this message translates to:
  /// **'Namaa is ready'**
  String get foundationReady;

  /// No description provided for @foundationBootstrapRecoverable.
  ///
  /// In en, this message translates to:
  /// **'Namaa could not finish starting. Please try again.'**
  String get foundationBootstrapRecoverable;

  /// No description provided for @foundationBootstrapBlocking.
  ///
  /// In en, this message translates to:
  /// **'Namaa could not start safely.'**
  String get foundationBootstrapBlocking;

  /// No description provided for @foundationLocaleRecoverable.
  ///
  /// In en, this message translates to:
  /// **'Your language preference could not be saved.'**
  String get foundationLocaleRecoverable;

  /// No description provided for @foundationRouteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This route is unavailable.'**
  String get foundationRouteUnavailable;

  /// No description provided for @foundationPlatformRecoverable.
  ///
  /// In en, this message translates to:
  /// **'This platform capability could not be verified.'**
  String get foundationPlatformRecoverable;

  /// No description provided for @foundationGenericFailure.
  ///
  /// In en, this message translates to:
  /// **'Namaa needs attention before it can continue.'**
  String get foundationGenericFailure;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @tasksSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your tasks.'**
  String get tasksSignInRequired;

  /// No description provided for @tasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksTitle;

  /// No description provided for @tasksEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Type your first task in the field above and press Enter, or open the full form.'**
  String get tasksEmptyHint;

  /// No description provided for @tasksFilterToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksFilterToday;

  /// No description provided for @tasksFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasksFilterAll;

  /// No description provided for @tasksFilterCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tasksFilterCompleted;

  /// No description provided for @tasksCategoryFilter.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get tasksCategoryFilter;

  /// No description provided for @taskCategoryWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get taskCategoryWork;

  /// No description provided for @taskCategoryStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get taskCategoryStudy;

  /// No description provided for @taskCategoryPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get taskCategoryPersonal;

  /// No description provided for @taskCategoryHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get taskCategoryHealth;

  /// No description provided for @taskCategorySpiritual.
  ///
  /// In en, this message translates to:
  /// **'Spiritual'**
  String get taskCategorySpiritual;

  /// No description provided for @taskCategoryFinance.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get taskCategoryFinance;

  /// No description provided for @taskCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get taskCategoryOther;

  /// No description provided for @quadrantUrgentImportant.
  ///
  /// In en, this message translates to:
  /// **'Urgent & Important'**
  String get quadrantUrgentImportant;

  /// No description provided for @quadrantNotUrgentImportant.
  ///
  /// In en, this message translates to:
  /// **'Important, Not Urgent'**
  String get quadrantNotUrgentImportant;

  /// No description provided for @quadrantUrgentNotImportant.
  ///
  /// In en, this message translates to:
  /// **'Urgent, Not Important'**
  String get quadrantUrgentNotImportant;

  /// No description provided for @quadrantNotUrgentNotImportant.
  ///
  /// In en, this message translates to:
  /// **'Not Urgent & Not Important'**
  String get quadrantNotUrgentNotImportant;

  /// No description provided for @quadrantDo.
  ///
  /// In en, this message translates to:
  /// **'Do First'**
  String get quadrantDo;

  /// No description provided for @quadrantSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get quadrantSchedule;

  /// No description provided for @quadrantDelegate.
  ///
  /// In en, this message translates to:
  /// **'Delegate'**
  String get quadrantDelegate;

  /// No description provided for @quadrantEliminate.
  ///
  /// In en, this message translates to:
  /// **'Eliminate'**
  String get quadrantEliminate;

  /// No description provided for @taskCreate.
  ///
  /// In en, this message translates to:
  /// **'New Task'**
  String get taskCreate;

  /// No description provided for @taskEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Task'**
  String get taskEdit;

  /// No description provided for @taskDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get taskDelete;

  /// No description provided for @taskComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get taskComplete;

  /// No description provided for @taskReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get taskReopen;

  /// No description provided for @taskCompletedAt.
  ///
  /// In en, this message translates to:
  /// **'Completed {timestamp}'**
  String taskCompletedAt(String timestamp);

  /// No description provided for @taskSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get taskSave;

  /// No description provided for @taskCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get taskCancel;

  /// No description provided for @taskMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get taskMoreDetails;

  /// No description provided for @taskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get taskTitleLabel;

  /// No description provided for @taskTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What would you like to accomplish today?'**
  String get taskTitleHint;

  /// No description provided for @taskDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get taskDescriptionLabel;

  /// No description provided for @taskDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get taskDescriptionHint;

  /// No description provided for @taskDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Estimated Duration'**
  String get taskDurationLabel;

  /// No description provided for @taskDurationUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get taskDurationUnit;

  /// No description provided for @taskDurationNone.
  ///
  /// In en, this message translates to:
  /// **'No duration'**
  String get taskDurationNone;

  /// No description provided for @taskDurationMinus.
  ///
  /// In en, this message translates to:
  /// **'Subtract 5 minutes'**
  String get taskDurationMinus;

  /// No description provided for @taskDurationPlus.
  ///
  /// In en, this message translates to:
  /// **'Add 5 minutes'**
  String get taskDurationPlus;

  /// No description provided for @taskScheduledDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Scheduled Date'**
  String get taskScheduledDateLabel;

  /// No description provided for @taskScheduledTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get taskScheduledTimeLabel;

  /// No description provided for @taskDeadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get taskDeadlineLabel;

  /// No description provided for @taskDeadlineTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline time'**
  String get taskDeadlineTimeLabel;

  /// No description provided for @taskClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get taskClear;

  /// No description provided for @taskCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get taskCategoryLabel;

  /// No description provided for @taskQuadrantLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get taskQuadrantLabel;

  /// No description provided for @taskTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get taskTitleRequired;

  /// No description provided for @taskDurationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Duration must be positive'**
  String get taskDurationInvalid;

  /// No description provided for @taskDurationSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{≈ 1 focus session} other{≈ {count} focus sessions}}'**
  String taskDurationSessions(int count);

  /// No description provided for @taskFocusSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus setup'**
  String get taskFocusSetupTitle;

  /// No description provided for @taskFocusSetupNeedDuration.
  ///
  /// In en, this message translates to:
  /// **'Set the duration first'**
  String get taskFocusSetupNeedDuration;

  /// No description provided for @taskFocusSetupClamped.
  ///
  /// In en, this message translates to:
  /// **'Focus time was set to the task\'s duration'**
  String get taskFocusSetupClamped;

  /// No description provided for @taskFocusSetupFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get taskFocusSetupFocus;

  /// No description provided for @taskFocusSetupShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get taskFocusSetupShortBreak;

  /// No description provided for @taskFocusSetupLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get taskFocusSetupLongBreak;

  /// No description provided for @taskFocusSetupEvery.
  ///
  /// In en, this message translates to:
  /// **'Long break after every … sessions'**
  String get taskFocusSetupEvery;

  /// No description provided for @taskFocusSetupRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from {min} to {max}'**
  String taskFocusSetupRangeError(int min, int max);

  /// No description provided for @taskFocusSetupMinus.
  ///
  /// In en, this message translates to:
  /// **'Decrease · {name}'**
  String taskFocusSetupMinus(String name);

  /// No description provided for @taskFocusSetupPlus.
  ///
  /// In en, this message translates to:
  /// **'Increase · {name}'**
  String taskFocusSetupPlus(String name);

  /// No description provided for @tasksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get tasksEmpty;

  /// No description provided for @tasksFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not load tasks.'**
  String get tasksFailure;

  /// No description provided for @tasksConflictNotice.
  ///
  /// In en, this message translates to:
  /// **'Two versions of one task differ between your devices.'**
  String get tasksConflictNotice;

  /// No description provided for @tasksLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading tasks…'**
  String get tasksLoading;

  /// No description provided for @tasksQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a task…'**
  String get tasksQuickAdd;

  /// No description provided for @tasksQuickAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tasksQuickAddButton;

  /// No description provided for @tasksQuickAddDetails.
  ///
  /// In en, this message translates to:
  /// **'Task with full details'**
  String get tasksQuickAddDetails;

  /// No description provided for @tasksFilters.
  ///
  /// In en, this message translates to:
  /// **'Filter tasks'**
  String get tasksFilters;

  /// No description provided for @tasksTodayHeading.
  ///
  /// In en, this message translates to:
  /// **'Today · {date}'**
  String tasksTodayHeading(String date);

  /// No description provided for @tasksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String tasksProgress(int done, int total);

  /// No description provided for @tasksCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'Completed today'**
  String get tasksCompletedToday;

  /// No description provided for @tasksEarlierDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task from an earlier day} other{{count} tasks from earlier days}}'**
  String tasksEarlierDays(int count);

  /// No description provided for @tasksSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get tasksSyncing;

  /// No description provided for @tasksSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed; your changes are saved on this device and will retry automatically.'**
  String get tasksSyncFailed;

  /// No description provided for @tasksConflictView.
  ///
  /// In en, this message translates to:
  /// **'View differences'**
  String get tasksConflictView;

  /// No description provided for @tasksConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync differences'**
  String get tasksConflictsTitle;

  /// No description provided for @tasksConflictsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Tasks'**
  String get tasksConflictsBack;

  /// No description provided for @tasksConflictEntry.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get tasksConflictEntry;

  /// No description provided for @tasksConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Active version'**
  String get tasksConflictActive;

  /// No description provided for @tasksConflictSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved version'**
  String get tasksConflictSaved;

  /// No description provided for @tasksConflictsFooter.
  ///
  /// In en, this message translates to:
  /// **'View only; there is no action to take.'**
  String get tasksConflictsFooter;

  /// No description provided for @tasksAllDone.
  ///
  /// In en, this message translates to:
  /// **'All of today’s tasks are done'**
  String get tasksAllDone;

  /// No description provided for @tasksAllDoneBody.
  ///
  /// In en, this message translates to:
  /// **'A tidy day. Take a break, or prepare something for tomorrow.'**
  String get tasksAllDoneBody;

  /// No description provided for @tasksCompletedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No completed tasks yet'**
  String get tasksCompletedEmpty;

  /// No description provided for @tasksCompletedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Tasks you complete appear here.'**
  String get tasksCompletedEmptyBody;

  /// No description provided for @tasksCategoryEmptyToday.
  ///
  /// In en, this message translates to:
  /// **'No {category} tasks today'**
  String tasksCategoryEmptyToday(String category);

  /// No description provided for @tasksCategoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No {category} tasks'**
  String tasksCategoryEmpty(String category);

  /// No description provided for @tasksClearCategory.
  ///
  /// In en, this message translates to:
  /// **'Clear category'**
  String get tasksClearCategory;

  /// No description provided for @tasksMatrixEmpty.
  ///
  /// In en, this message translates to:
  /// **'No open tasks'**
  String get tasksMatrixEmpty;

  /// No description provided for @tasksMatrixEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add a task and set its priority to see it here.'**
  String get tasksMatrixEmptyBody;

  /// No description provided for @tasksMatrixQuadrantEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks in “{name}”'**
  String tasksMatrixQuadrantEmpty(String name);

  /// No description provided for @tasksMatrixAddHere.
  ///
  /// In en, this message translates to:
  /// **'Add a task here'**
  String get tasksMatrixAddHere;

  /// No description provided for @tasksMatrixAddIn.
  ///
  /// In en, this message translates to:
  /// **'Add a task in “{name}”'**
  String tasksMatrixAddIn(String name);

  /// No description provided for @tasksMatrixMore.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more'**
  String tasksMatrixMore(int count);

  /// No description provided for @tasksMatrixShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all ({count})'**
  String tasksMatrixShowAll(int count);

  /// No description provided for @tasksMatrixAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tasksMatrixAll;

  /// No description provided for @tasksMatrixAllTasks.
  ///
  /// In en, this message translates to:
  /// **'All tasks'**
  String get tasksMatrixAllTasks;

  /// No description provided for @tasksMatrixBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the matrix'**
  String get tasksMatrixBack;

  /// No description provided for @tasksMatrixTileEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get tasksMatrixTileEmpty;

  /// No description provided for @tasksMatrixQuietDoFirst.
  ///
  /// In en, this message translates to:
  /// **'The essential is done. Breathe.'**
  String get tasksMatrixQuietDoFirst;

  /// No description provided for @tasksMatrixQuietSchedule.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting to be planned.'**
  String get tasksMatrixQuietSchedule;

  /// No description provided for @tasksMatrixQuietDelegate.
  ///
  /// In en, this message translates to:
  /// **'Nothing to hand off.'**
  String get tasksMatrixQuietDelegate;

  /// No description provided for @tasksMatrixQuietEliminate.
  ///
  /// In en, this message translates to:
  /// **'All clean.'**
  String get tasksMatrixQuietEliminate;

  /// No description provided for @tasksMatrixEmptyQuiet.
  ///
  /// In en, this message translates to:
  /// **'Press + to add a task here'**
  String get tasksMatrixEmptyQuiet;

  /// No description provided for @tasksMatrixShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get tasksMatrixShowLess;

  /// No description provided for @tasksMatrixQuickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add to “{name}”'**
  String tasksMatrixQuickAddHint(String name);

  /// No description provided for @tasksMatrixUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get tasksMatrixUrgent;

  /// No description provided for @tasksMatrixNotUrgent.
  ///
  /// In en, this message translates to:
  /// **'Not urgent'**
  String get tasksMatrixNotUrgent;

  /// No description provided for @tasksMatrixImportant.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get tasksMatrixImportant;

  /// No description provided for @tasksMatrixNotImportant.
  ///
  /// In en, this message translates to:
  /// **'Not important'**
  String get tasksMatrixNotImportant;

  /// No description provided for @tasksMatrixDropHere.
  ///
  /// In en, this message translates to:
  /// **'Drop here to move it to “{name}”'**
  String tasksMatrixDropHere(String name);

  /// No description provided for @tasksFailureBody.
  ///
  /// In en, this message translates to:
  /// **'Your tasks are saved on this device; try again.'**
  String get tasksFailureBody;

  /// No description provided for @taskSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get taskSaveFailed;

  /// No description provided for @taskStaleDay.
  ///
  /// In en, this message translates to:
  /// **'A new day started and the list refreshed, so the completion was not saved. Try again.'**
  String get taskStaleDay;

  /// No description provided for @taskToastCompletedXp.
  ///
  /// In en, this message translates to:
  /// **'Well done! +{xp} XP'**
  String taskToastCompletedXp(int xp);

  /// No description provided for @taskToastCompleted.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get taskToastCompleted;

  /// No description provided for @taskUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get taskUndo;

  /// No description provided for @tasksMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get tasksMoreActions;

  /// No description provided for @tasksSideTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasksSideTasks;

  /// No description provided for @tasksSideProjects.
  ///
  /// In en, this message translates to:
  /// **'Projects'**
  String get tasksSideProjects;

  /// No description provided for @tasksSideLabel.
  ///
  /// In en, this message translates to:
  /// **'Show tasks or projects'**
  String get tasksSideLabel;

  /// No description provided for @tasksNewProject.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get tasksNewProject;

  /// No description provided for @preferencesCompletionSounds.
  ///
  /// In en, this message translates to:
  /// **'Completion sounds'**
  String get preferencesCompletionSounds;

  /// No description provided for @taskNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get taskNoDate;

  /// No description provided for @taskEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get taskEditAction;

  /// No description provided for @taskMovePriority.
  ///
  /// In en, this message translates to:
  /// **'Move priority'**
  String get taskMovePriority;

  /// No description provided for @taskCompleteAction.
  ///
  /// In en, this message translates to:
  /// **'Complete task'**
  String get taskCompleteAction;

  /// No description provided for @taskPointsKept.
  ///
  /// In en, this message translates to:
  /// **'Your completion points stay, and are not given again if you complete it again.'**
  String get taskPointsKept;

  /// No description provided for @taskChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This task changed on another device. Your edits here stay, and “Save” keeps them.'**
  String get taskChangedElsewhere;

  /// No description provided for @taskTodayDay.
  ///
  /// In en, this message translates to:
  /// **'Today, {day}'**
  String taskTodayDay(String day);

  /// No description provided for @taskNoTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get taskNoTime;

  /// No description provided for @taskNoDeadline.
  ///
  /// In en, this message translates to:
  /// **'No deadline'**
  String get taskNoDeadline;

  /// No description provided for @taskDeadlineBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The deadline must be after the start'**
  String get taskDeadlineBeforeStart;

  /// No description provided for @taskDeadlineClearedBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The deadline was cleared because it was before the start. Pick a new one.'**
  String get taskDeadlineClearedBeforeStart;

  /// No description provided for @taskMoreDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Description, deadline, duration'**
  String get taskMoreDetailsHint;

  /// No description provided for @taskDeleteTask.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get taskDeleteTask;

  /// No description provided for @taskDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this task?'**
  String get taskDeleteQuestion;

  /// No description provided for @taskDiscardQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get taskDiscardQuestion;

  /// No description provided for @taskDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get taskDiscard;

  /// No description provided for @taskKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get taskKeepEditing;

  /// No description provided for @taskSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get taskSaving;

  /// No description provided for @taskClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get taskClose;

  /// No description provided for @taskMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String taskMinutesShort(int count);

  /// No description provided for @taskFocusStatsMeta.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 session} other{{sessions} sessions}} · {minutes} min'**
  String taskFocusStatsMeta(int sessions, int minutes);

  /// No description provided for @taskFocusStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get taskFocusStatsTitle;

  /// No description provided for @taskOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open project'**
  String get taskOpenProject;

  /// No description provided for @taskFocusStatsLast.
  ///
  /// In en, this message translates to:
  /// **'Last session: {when}'**
  String taskFocusStatsLast(String when);

  /// No description provided for @taskDeadlineMeta.
  ///
  /// In en, this message translates to:
  /// **'Due {when}'**
  String taskDeadlineMeta(String when);

  /// No description provided for @taskOverdueWeekday.
  ///
  /// In en, this message translates to:
  /// **'From {weekday}'**
  String taskOverdueWeekday(String weekday);

  /// No description provided for @taskOverdueDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String taskOverdueDate(String date);

  /// No description provided for @taskOverdueDeadline.
  ///
  /// In en, this message translates to:
  /// **'Deadline was {time}'**
  String taskOverdueDeadline(String time);

  /// No description provided for @tasksDayPattern.
  ///
  /// In en, this message translates to:
  /// **'EEE d MMM'**
  String get tasksDayPattern;

  /// No description provided for @taskDayTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String taskDayTime(String day, String time);

  /// No description provided for @taskXpBadge.
  ///
  /// In en, this message translates to:
  /// **'+{xp} XP'**
  String taskXpBadge(int xp);

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get habitsTitle;

  /// No description provided for @habitsSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your habits.'**
  String get habitsSignInRequired;

  /// No description provided for @habitsCreate.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get habitsCreate;

  /// No description provided for @habitEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit habit'**
  String get habitEdit;

  /// No description provided for @habitsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No habits yet'**
  String get habitsEmpty;

  /// No description provided for @habitsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Start with one small habit; repeating it is enough.'**
  String get habitsEmptyHint;

  /// No description provided for @habitsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading habits…'**
  String get habitsLoading;

  /// No description provided for @habitsLoadFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not load habits.'**
  String get habitsLoadFailure;

  /// No description provided for @habitsLoadFailureBody.
  ///
  /// In en, this message translates to:
  /// **'Your habits are saved on this device; try again.'**
  String get habitsLoadFailureBody;

  /// No description provided for @habitsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get habitsSyncing;

  /// No description provided for @habitsSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed; your changes are saved on this device and will retry automatically.'**
  String get habitsSyncFailed;

  /// No description provided for @habitsConflictNotice.
  ///
  /// In en, this message translates to:
  /// **'Two versions of one habit differ between your devices.'**
  String get habitsConflictNotice;

  /// No description provided for @habitsConflictView.
  ///
  /// In en, this message translates to:
  /// **'View differences'**
  String get habitsConflictView;

  /// No description provided for @habitsConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync differences'**
  String get habitsConflictsTitle;

  /// No description provided for @habitsConflictsBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Habits'**
  String get habitsConflictsBack;

  /// No description provided for @habitsConflictEntry.
  ///
  /// In en, this message translates to:
  /// **'Habit'**
  String get habitsConflictEntry;

  /// No description provided for @habitsConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Active version'**
  String get habitsConflictActive;

  /// No description provided for @habitsConflictSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved version'**
  String get habitsConflictSaved;

  /// No description provided for @habitsConflictsFooter.
  ///
  /// In en, this message translates to:
  /// **'View only; there is no action to take.'**
  String get habitsConflictsFooter;

  /// No description provided for @habitsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get habitsSaveFailed;

  /// No description provided for @habitsSummary.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} {total, plural, =1{habit} other{habits}} due today done'**
  String habitsSummary(int done, int total);

  /// No description provided for @habitsNoneDue.
  ///
  /// In en, this message translates to:
  /// **'No habits due today'**
  String get habitsNoneDue;

  /// No description provided for @habitsAllDone.
  ///
  /// In en, this message translates to:
  /// **'All of today’s habits are done'**
  String get habitsAllDone;

  /// No description provided for @habitOfTotal.
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String habitOfTotal(int total);

  /// No description provided for @habitsGroupDue.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get habitsGroupDue;

  /// No description provided for @habitsGroupNotDue.
  ///
  /// In en, this message translates to:
  /// **'Not due today'**
  String get habitsGroupNotDue;

  /// No description provided for @habitStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1-day streak} other{{count}-day streak}}'**
  String habitStreak(int count);

  /// No description provided for @habitStreakStartsToday.
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get habitStreakStartsToday;

  /// No description provided for @habitRowLine.
  ///
  /// In en, this message translates to:
  /// **'{days} · {streak}'**
  String habitRowLine(String days, String streak);

  /// No description provided for @habitEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get habitEveryDay;

  /// No description provided for @habitEveryDaySentence.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get habitEveryDaySentence;

  /// No description provided for @habitDayRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to}'**
  String habitDayRange(String from, String to);

  /// No description provided for @habitDayRangeSentence.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String habitDayRangeSentence(String from, String to);

  /// No description provided for @habitDaySeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get habitDaySeparator;

  /// No description provided for @habitMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get habitMonday;

  /// No description provided for @habitTuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get habitTuesday;

  /// No description provided for @habitWednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get habitWednesday;

  /// No description provided for @habitThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get habitThursday;

  /// No description provided for @habitFriday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get habitFriday;

  /// No description provided for @habitSaturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get habitSaturday;

  /// No description provided for @habitSunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get habitSunday;

  /// No description provided for @habitWeekdayShort.
  ///
  /// In en, this message translates to:
  /// **'{day, select, mon{Mon} tue{Tue} wed{Wed} thu{Thu} fri{Fri} sat{Sat} sun{Sun} other{}}'**
  String habitWeekdayShort(String day);

  /// No description provided for @habitWeekdayLetter.
  ///
  /// In en, this message translates to:
  /// **'{day, select, mon{M} tue{T} wed{W} thu{T} fri{F} sat{S} sun{S} other{}}'**
  String habitWeekdayLetter(String day);

  /// No description provided for @habitCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in today'**
  String get habitCheckIn;

  /// No description provided for @habitUndoCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Undo today’s check-in'**
  String get habitUndoCheckIn;

  /// No description provided for @habitUndoOne.
  ///
  /// In en, this message translates to:
  /// **'Undo one count'**
  String get habitUndoOne;

  /// No description provided for @habitAddOne.
  ///
  /// In en, this message translates to:
  /// **'Add one  +1'**
  String get habitAddOne;

  /// No description provided for @habitDoneButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get habitDoneButton;

  /// No description provided for @habitPlusOne.
  ///
  /// In en, this message translates to:
  /// **'Add 1'**
  String get habitPlusOne;

  /// No description provided for @habitMinusOne.
  ///
  /// In en, this message translates to:
  /// **'Subtract 1'**
  String get habitMinusOne;

  /// No description provided for @habitPlusFive.
  ///
  /// In en, this message translates to:
  /// **'Add 5'**
  String get habitPlusFive;

  /// No description provided for @habitReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get habitReset;

  /// No description provided for @habitCountOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {target}'**
  String habitCountOf(int count, int target);

  /// No description provided for @habitCountToday.
  ///
  /// In en, this message translates to:
  /// **'{count} of {target} today'**
  String habitCountToday(int count, int target);

  /// No description provided for @habitNotCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Not checked in yet'**
  String get habitNotCheckedIn;

  /// No description provided for @habitNotDueLine.
  ///
  /// In en, this message translates to:
  /// **'Not due today · {days}'**
  String habitNotDueLine(String days);

  /// No description provided for @habitClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get habitClose;

  /// No description provided for @habitSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get habitSave;

  /// No description provided for @habitSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get habitSaving;

  /// No description provided for @habitCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get habitCancel;

  /// No description provided for @habitDiscardQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get habitDiscardQuestion;

  /// No description provided for @habitDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get habitDiscard;

  /// No description provided for @habitKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get habitKeepEditing;

  /// No description provided for @habitChangedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This habit changed on another device. Your edits here stay, and “Save” keeps them.'**
  String get habitChangedElsewhere;

  /// No description provided for @habitToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get habitToday;

  /// No description provided for @habitDoneToday.
  ///
  /// In en, this message translates to:
  /// **'Done today'**
  String get habitDoneToday;

  /// No description provided for @habitNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Habit name'**
  String get habitNameLabel;

  /// No description provided for @habitNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'For example: read 10 pages'**
  String get habitNamePlaceholder;

  /// No description provided for @habitNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the habit name'**
  String get habitNameRequired;

  /// No description provided for @habitDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat on'**
  String get habitDaysLabel;

  /// No description provided for @habitDaysRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one day'**
  String get habitDaysRequired;

  /// No description provided for @habitScheduleNote.
  ///
  /// In en, this message translates to:
  /// **'Changing the days starts a new schedule from today; past days keep the old one.'**
  String get habitScheduleNote;

  /// No description provided for @habitTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily target'**
  String get habitTargetLabel;

  /// No description provided for @habitTargetDecreaseTen.
  ///
  /// In en, this message translates to:
  /// **'Decrease by 10'**
  String get habitTargetDecreaseTen;

  /// No description provided for @habitTargetDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get habitTargetDecrease;

  /// No description provided for @habitTargetIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get habitTargetIncrease;

  /// No description provided for @habitTargetIncreaseTen.
  ///
  /// In en, this message translates to:
  /// **'Increase by 10'**
  String get habitTargetIncreaseTen;

  /// No description provided for @habitTargetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a target from 1 to 9999'**
  String get habitTargetInvalid;

  /// No description provided for @habitTargetHelp.
  ///
  /// In en, this message translates to:
  /// **'A target of 1 means one check-in a day; anything above is a counter.'**
  String get habitTargetHelp;

  /// No description provided for @habitTargetFixed.
  ///
  /// In en, this message translates to:
  /// **'The target is set when the habit is created and does not change.'**
  String get habitTargetFixed;

  /// No description provided for @habitTargetPerDay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once a day} other{{count} a day}}'**
  String habitTargetPerDay(int count);

  /// No description provided for @habitPerDaySentence.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{once a day} other{{count} a day}}'**
  String habitPerDaySentence(int count);

  /// No description provided for @habitReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder time (optional)'**
  String get habitReminderLabel;

  /// No description provided for @habitReminderNone.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get habitReminderNone;

  /// No description provided for @habitReminderClear.
  ///
  /// In en, this message translates to:
  /// **'Clear time'**
  String get habitReminderClear;

  /// No description provided for @habitReminderNote.
  ///
  /// In en, this message translates to:
  /// **'Notifications are not active yet. The chosen time is saved to turn them on later.'**
  String get habitReminderNote;

  /// No description provided for @habitHistory.
  ///
  /// In en, this message translates to:
  /// **'History and streak'**
  String get habitHistory;

  /// No description provided for @habitCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get habitCurrentStreak;

  /// No description provided for @habitNoCompletedDays.
  ///
  /// In en, this message translates to:
  /// **'No completed days yet'**
  String get habitNoCompletedDays;

  /// No description provided for @habitLegendDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get habitLegendDone;

  /// No description provided for @habitLegendOpen.
  ///
  /// In en, this message translates to:
  /// **'Due, not done'**
  String get habitLegendOpen;

  /// No description provided for @habitLegendNotDue.
  ///
  /// In en, this message translates to:
  /// **'Not due'**
  String get habitLegendNotDue;

  /// No description provided for @habitLegendToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get habitLegendToday;

  /// No description provided for @habitCellLabel.
  ///
  /// In en, this message translates to:
  /// **'{date}, {state}'**
  String habitCellLabel(String date, String state);

  /// No description provided for @habitStarted.
  ///
  /// In en, this message translates to:
  /// **'Habit started: {days}, {perDay}'**
  String habitStarted(String days, String perDay);

  /// No description provided for @habitDaysChanged.
  ///
  /// In en, this message translates to:
  /// **'Days changed to {days} (was {previous})'**
  String habitDaysChanged(String days, String previous);

  /// No description provided for @habitFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String habitFromDate(String date);

  /// No description provided for @habitDatePattern.
  ///
  /// In en, this message translates to:
  /// **'EEE d MMM'**
  String get habitDatePattern;

  /// No description provided for @habitDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete habit'**
  String get habitDeleteAction;

  /// No description provided for @habitDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this habit?'**
  String get habitDeleteQuestion;

  /// No description provided for @habitDeleteConfirmPrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete this habit and its history?'**
  String get habitDeleteConfirmPrompt;

  /// No description provided for @habitDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get habitDeleteConfirm;

  /// No description provided for @habitKeepAction.
  ///
  /// In en, this message translates to:
  /// **'Keep habit'**
  String get habitKeepAction;

  /// No description provided for @mindMapsTitle.
  ///
  /// In en, this message translates to:
  /// **'Mind Maps'**
  String get mindMapsTitle;

  /// No description provided for @mindMapsCreate.
  ///
  /// In en, this message translates to:
  /// **'New map'**
  String get mindMapsCreate;

  /// No description provided for @mindMapsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search maps'**
  String get mindMapsSearch;

  /// No description provided for @mindMapsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get mindMapsClearSearch;

  /// No description provided for @mindMapsEmptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'No maps yet. Create your first one.'**
  String get mindMapsEmptyLibrary;

  /// No description provided for @mindMapsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Break a big idea into small ideas, and link them to your tasks.'**
  String get mindMapsEmptyHint;

  /// No description provided for @mindMapsEmptySearch.
  ///
  /// In en, this message translates to:
  /// **'No maps match “{query}”.'**
  String mindMapsEmptySearch(String query);

  /// No description provided for @mindMapsEmptySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Try another word from the title or description.'**
  String get mindMapsEmptySearchHint;

  /// No description provided for @mindMapsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading maps…'**
  String get mindMapsLoading;

  /// No description provided for @mindMapsLoadFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not load maps. Try again.'**
  String get mindMapsLoadFailure;

  /// No description provided for @mindMapsRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get mindMapsRetry;

  /// No description provided for @mindMapsNotFound.
  ///
  /// In en, this message translates to:
  /// **'This map is no longer available.'**
  String get mindMapsNotFound;

  /// No description provided for @mindMapsSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your mind maps.'**
  String get mindMapsSignInRequired;

  /// No description provided for @mindMapSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the change. Try again.'**
  String get mindMapSaveFailed;

  /// No description provided for @mindMapEditedToday.
  ///
  /// In en, this message translates to:
  /// **'Edited today {time}'**
  String mindMapEditedToday(String time);

  /// No description provided for @mindMapEditedYesterday.
  ///
  /// In en, this message translates to:
  /// **'Edited yesterday'**
  String get mindMapEditedYesterday;

  /// No description provided for @mindMapEditedOn.
  ///
  /// In en, this message translates to:
  /// **'Edited {date}'**
  String mindMapEditedOn(String date);

  /// No description provided for @mindMapCardMenu.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get mindMapCardMenu;

  /// No description provided for @mindMapRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get mindMapRename;

  /// No description provided for @mindMapEditDescription.
  ///
  /// In en, this message translates to:
  /// **'Edit description'**
  String get mindMapEditDescription;

  /// No description provided for @mindMapDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate map'**
  String get mindMapDuplicate;

  /// No description provided for @mindMapDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get mindMapDelete;

  /// No description provided for @mindMapDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Map duplicated'**
  String get mindMapDuplicated;

  /// No description provided for @mindMapDeleteMapQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String mindMapDeleteMapQuestion(String title);

  /// No description provided for @mindMapDeleteMapBody.
  ///
  /// In en, this message translates to:
  /// **'The map and all its ideas will be deleted.'**
  String get mindMapDeleteMapBody;

  /// No description provided for @mindMapDeleteLinkedMapBody.
  ///
  /// In en, this message translates to:
  /// **'This map belongs to a project. Delete it alone and the project keeps all its tasks, or delete both.'**
  String get mindMapDeleteLinkedMapBody;

  /// No description provided for @mindMapDeleteLinkedMapBoth.
  ///
  /// In en, this message translates to:
  /// **'Delete map and project'**
  String get mindMapDeleteLinkedMapBoth;

  /// No description provided for @mindMapDeleteLinkedMapOnly.
  ///
  /// In en, this message translates to:
  /// **'Delete map only'**
  String get mindMapDeleteLinkedMapOnly;

  /// No description provided for @mindMapCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get mindMapCancel;

  /// No description provided for @mindMapSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get mindMapSyncing;

  /// No description provided for @mindMapSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync failed; your changes are saved on this device and will retry automatically.'**
  String get mindMapSyncFailed;

  /// No description provided for @mindMapLibraryConflictNotice.
  ///
  /// In en, this message translates to:
  /// **'Two versions of one map differ between your devices.'**
  String get mindMapLibraryConflictNotice;

  /// No description provided for @mindMapEditorConflictNotice.
  ///
  /// In en, this message translates to:
  /// **'Two versions of this map differ between your devices.'**
  String get mindMapEditorConflictNotice;

  /// No description provided for @mindMapConflictView.
  ///
  /// In en, this message translates to:
  /// **'View differences'**
  String get mindMapConflictView;

  /// No description provided for @mindMapConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync differences'**
  String get mindMapConflictsTitle;

  /// No description provided for @mindMapConflictsBackLibrary.
  ///
  /// In en, this message translates to:
  /// **'Back to maps'**
  String get mindMapConflictsBackLibrary;

  /// No description provided for @mindMapConflictsBackEditor.
  ///
  /// In en, this message translates to:
  /// **'Back to the map'**
  String get mindMapConflictsBackEditor;

  /// No description provided for @mindMapConflictEntry.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mindMapConflictEntry;

  /// No description provided for @mindMapConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Active version'**
  String get mindMapConflictActive;

  /// No description provided for @mindMapConflictSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved version'**
  String get mindMapConflictSaved;

  /// No description provided for @mindMapConflictsFooter.
  ///
  /// In en, this message translates to:
  /// **'For viewing only; there is nothing to do.'**
  String get mindMapConflictsFooter;

  /// No description provided for @mindMapSheetCreate.
  ///
  /// In en, this message translates to:
  /// **'New map'**
  String get mindMapSheetCreate;

  /// No description provided for @mindMapSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mindMapSheetEdit;

  /// No description provided for @mindMapTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Map title'**
  String get mindMapTitleLabel;

  /// No description provided for @mindMapTitleHint.
  ///
  /// In en, this message translates to:
  /// **'For example: new site plan'**
  String get mindMapTitleHint;

  /// No description provided for @mindMapTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Write a title for the map'**
  String get mindMapTitleRequired;

  /// No description provided for @mindMapDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get mindMapDescriptionLabel;

  /// No description provided for @mindMapDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this map about?'**
  String get mindMapDescriptionHint;

  /// No description provided for @mindMapClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get mindMapClose;

  /// No description provided for @mindMapSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get mindMapSave;

  /// No description provided for @mindMapSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get mindMapSaving;

  /// No description provided for @mindMapCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get mindMapCreateAction;

  /// No description provided for @mindMapDiscardQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get mindMapDiscardQuestion;

  /// No description provided for @mindMapDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get mindMapDiscard;

  /// No description provided for @mindMapKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get mindMapKeepEditing;

  /// No description provided for @mindMapAllMaps.
  ///
  /// In en, this message translates to:
  /// **'All maps'**
  String get mindMapAllMaps;

  /// No description provided for @mindMapUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get mindMapUndo;

  /// No description provided for @mindMapRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get mindMapRedo;

  /// No description provided for @mindMapArrangeAndAppearance.
  ///
  /// In en, this message translates to:
  /// **'Arrange & appearance'**
  String get mindMapArrangeAndAppearance;

  /// No description provided for @mindMapMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get mindMapMoreOptions;

  /// No description provided for @mindMapDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mindMapDone;

  /// No description provided for @mindMapAutoArrange.
  ///
  /// In en, this message translates to:
  /// **'Auto-arrange'**
  String get mindMapAutoArrange;

  /// No description provided for @mindMapLayoutRadial.
  ///
  /// In en, this message translates to:
  /// **'Radial'**
  String get mindMapLayoutRadial;

  /// No description provided for @mindMapLayoutTree.
  ///
  /// In en, this message translates to:
  /// **'Tree'**
  String get mindMapLayoutTree;

  /// No description provided for @mindMapLayoutHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get mindMapLayoutHorizontal;

  /// No description provided for @mindMapLayoutVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get mindMapLayoutVertical;

  /// No description provided for @mindMapLayoutFreeform.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get mindMapLayoutFreeform;

  /// No description provided for @mindMapProgressLine.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} · {percent}%'**
  String mindMapProgressLine(int done, int total, int percent);

  /// No description provided for @mindMapCentralProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String mindMapCentralProgress(int done, int total);

  /// No description provided for @mindMapCentralNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get mindMapCentralNoTasks;

  /// No description provided for @mindMapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mindMapZoomIn;

  /// No description provided for @mindMapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mindMapZoomOut;

  /// No description provided for @mindMapFit.
  ///
  /// In en, this message translates to:
  /// **'Fit map'**
  String get mindMapFit;

  /// No description provided for @mindMapCanvasLabel.
  ///
  /// In en, this message translates to:
  /// **'Map canvas. Use the arrow keys to move between ideas.'**
  String get mindMapCanvasLabel;

  /// No description provided for @mindMapCentralHintPhone.
  ///
  /// In en, this message translates to:
  /// **'Tap the idea and press “+” to add a main idea'**
  String get mindMapCentralHintPhone;

  /// No description provided for @mindMapCentralHintDesktop.
  ///
  /// In en, this message translates to:
  /// **'Press Tab to add a main idea'**
  String get mindMapCentralHintDesktop;

  /// No description provided for @mindMapAddMainIdea.
  ///
  /// In en, this message translates to:
  /// **'Add main idea'**
  String get mindMapAddMainIdea;

  /// No description provided for @mindMapAddBranch.
  ///
  /// In en, this message translates to:
  /// **'Add branch'**
  String get mindMapAddBranch;

  /// No description provided for @mindMapAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get mindMapAddNote;

  /// No description provided for @mindMapQuickAddNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write the task\'s note'**
  String get mindMapQuickAddNoteHint;

  /// No description provided for @mindMapEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get mindMapEdit;

  /// No description provided for @mindMapLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get mindMapLink;

  /// No description provided for @mindMapDeleteIdea.
  ///
  /// In en, this message translates to:
  /// **'Delete idea'**
  String get mindMapDeleteIdea;

  /// No description provided for @mindMapDeleteIdeaQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete this idea?'**
  String get mindMapDeleteIdeaQuestion;

  /// No description provided for @mindMapDeleteIdeaBelowBody.
  ///
  /// In en, this message translates to:
  /// **'It has ideas under it. If you delete it alone, they stay as independent ideas.'**
  String get mindMapDeleteIdeaBelowBody;

  /// No description provided for @mindMapDeleteIdeaWithBelow.
  ///
  /// In en, this message translates to:
  /// **'Delete it and what is under it'**
  String get mindMapDeleteIdeaWithBelow;

  /// No description provided for @mindMapDeleteIdeaAlone.
  ///
  /// In en, this message translates to:
  /// **'Delete it alone'**
  String get mindMapDeleteIdeaAlone;

  /// No description provided for @mindMapAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get mindMapAdd;

  /// No description provided for @mindMapIdeaTitle.
  ///
  /// In en, this message translates to:
  /// **'Idea title'**
  String get mindMapIdeaTitle;

  /// No description provided for @mindMapQuickAddHint.
  ///
  /// In en, this message translates to:
  /// **'Idea title…'**
  String get mindMapQuickAddHint;

  /// No description provided for @mindMapQuickAddNextHint.
  ///
  /// In en, this message translates to:
  /// **'Next idea title…'**
  String get mindMapQuickAddNextHint;

  /// No description provided for @mindMapQuickAddUnder.
  ///
  /// In en, this message translates to:
  /// **'Under “{title}”'**
  String mindMapQuickAddUnder(String title);

  /// No description provided for @mindMapKindCentral.
  ///
  /// In en, this message translates to:
  /// **'Central idea'**
  String get mindMapKindCentral;

  /// No description provided for @mindMapKindMainIdea.
  ///
  /// In en, this message translates to:
  /// **'Main idea'**
  String get mindMapKindMainIdea;

  /// No description provided for @mindMapKindBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get mindMapKindBranch;

  /// No description provided for @mindMapKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get mindMapKindTask;

  /// No description provided for @mindMapKindNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get mindMapKindNote;

  /// No description provided for @mindMapRenameLabel.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get mindMapRenameLabel;

  /// No description provided for @mindMapIdeaTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Write the idea’s title'**
  String get mindMapIdeaTitleRequired;

  /// No description provided for @mindMapDropUnder.
  ///
  /// In en, this message translates to:
  /// **'Move under “{title}”'**
  String mindMapDropUnder(String title);

  /// No description provided for @mindMapDropInvalidBranch.
  ///
  /// In en, this message translates to:
  /// **'Cannot move under its own branch'**
  String get mindMapDropInvalidBranch;

  /// No description provided for @mindMapDropInvalidCentral.
  ///
  /// In en, this message translates to:
  /// **'The central idea cannot move under another idea'**
  String get mindMapDropInvalidCentral;

  /// No description provided for @mindMapDropInvalidLinked.
  ///
  /// In en, this message translates to:
  /// **'Cannot move under an idea it is linked to'**
  String get mindMapDropInvalidLinked;

  /// No description provided for @mindMapDropInvalidNote.
  ///
  /// In en, this message translates to:
  /// **'Ideas cannot go under a note'**
  String get mindMapDropInvalidNote;

  /// No description provided for @mindMapDropInvalidNoteLimit.
  ///
  /// In en, this message translates to:
  /// **'This task already has a note'**
  String get mindMapDropInvalidNoteLimit;

  /// No description provided for @mindMapDropInvalidTask.
  ///
  /// In en, this message translates to:
  /// **'Only a note can go under a task'**
  String get mindMapDropInvalidTask;

  /// No description provided for @mindMapDropInvalidNoteHome.
  ///
  /// In en, this message translates to:
  /// **'A note goes only under a task'**
  String get mindMapDropInvalidNoteHome;

  /// No description provided for @mindMapLinkedStrip.
  ///
  /// In en, this message translates to:
  /// **'Linked to a project'**
  String get mindMapLinkedStrip;

  /// No description provided for @mindMapLinkedStripProject.
  ///
  /// In en, this message translates to:
  /// **'Linked to the project “{name}”'**
  String mindMapLinkedStripProject(String name);

  /// No description provided for @mindMapOpenProject.
  ///
  /// In en, this message translates to:
  /// **'Open the project'**
  String get mindMapOpenProject;

  /// No description provided for @mindMapConvertToProject.
  ///
  /// In en, this message translates to:
  /// **'Turn into a project'**
  String get mindMapConvertToProject;

  /// No description provided for @mindMapDeleteLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'{tasks, plural, =0{It has ideas under it.} =1{It has 1 project task under it.} other{It has {tasks} project tasks under it.}} If you delete it alone, what is under it takes its place.'**
  String mindMapDeleteLinkedBody(int tasks);

  /// No description provided for @mindMapLinkedRuleRefused.
  ///
  /// In en, this message translates to:
  /// **'A project\'s map does not allow this: only a task is ticked, and only a note goes under a task.'**
  String get mindMapLinkedRuleRefused;

  /// No description provided for @mindMapProjectOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the project. Try again.'**
  String get mindMapProjectOpenFailed;

  /// No description provided for @mindMapLinkedCardChip.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get mindMapLinkedCardChip;

  /// No description provided for @mindMapLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the idea to link with “{title}”'**
  String mindMapLinkHint(String title);

  /// No description provided for @mindMapStatusNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get mindMapStatusNotDone;

  /// No description provided for @mindMapStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get mindMapStatusCompleted;

  /// No description provided for @mindMapNodeParent.
  ///
  /// In en, this message translates to:
  /// **'parent: {parent}'**
  String mindMapNodeParent(String parent);

  /// No description provided for @mindMapNodeIndependent.
  ///
  /// In en, this message translates to:
  /// **'independent'**
  String get mindMapNodeIndependent;

  /// No description provided for @mindMapNodeAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'{title}, {kind}, {status}, {parent}'**
  String mindMapNodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  );

  /// No description provided for @mindMapIdeaSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Idea'**
  String get mindMapIdeaSheetTitle;

  /// No description provided for @mindMapIdeaTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get mindMapIdeaTitleLabel;

  /// No description provided for @mindMapIdeaDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Short description (optional)'**
  String get mindMapIdeaDescriptionHint;

  /// No description provided for @mindMapTaskStart.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get mindMapTaskStart;

  /// No description provided for @mindMapTaskEnd.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get mindMapTaskEnd;

  /// No description provided for @mindMapDatesNeedProject.
  ///
  /// In en, this message translates to:
  /// **'A task\'s dates and priority are kept in a project. Turn the map into a project to set them here, and the task shows in Today and the matrix.'**
  String get mindMapDatesNeedProject;

  /// No description provided for @mindMapBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get mindMapBack;

  /// No description provided for @mindMapNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New mind map'**
  String get mindMapNewTitle;

  /// No description provided for @mindMapNewFromScratch.
  ///
  /// In en, this message translates to:
  /// **'From scratch'**
  String get mindMapNewFromScratch;

  /// No description provided for @mindMapNewFromScratchHint.
  ///
  /// In en, this message translates to:
  /// **'Start with an empty map and build it yourself'**
  String get mindMapNewFromScratchHint;

  /// No description provided for @mindMapNewFromProject.
  ///
  /// In en, this message translates to:
  /// **'From a project'**
  String get mindMapNewFromProject;

  /// No description provided for @mindMapNewFromProjectHint.
  ///
  /// In en, this message translates to:
  /// **'The project becomes a map: its branches, tasks and notes are the ideas'**
  String get mindMapNewFromProjectHint;

  /// No description provided for @mindMapPickProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a project'**
  String get mindMapPickProjectTitle;

  /// No description provided for @mindMapSearchProjects.
  ///
  /// In en, this message translates to:
  /// **'Search projects'**
  String get mindMapSearchProjects;

  /// No description provided for @mindMapNoProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects'**
  String get mindMapNoProjects;

  /// No description provided for @mindMapCreateFromProject.
  ///
  /// In en, this message translates to:
  /// **'Create map'**
  String get mindMapCreateFromProject;

  /// No description provided for @mindMapLinksLabel.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get mindMapLinksLabel;

  /// No description provided for @mindMapParentIdea.
  ///
  /// In en, this message translates to:
  /// **'Parent idea'**
  String get mindMapParentIdea;

  /// No description provided for @mindMapIndependent.
  ///
  /// In en, this message translates to:
  /// **'Independent'**
  String get mindMapIndependent;

  /// No description provided for @mindMapUnlinkSide.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get mindMapUnlinkSide;

  /// No description provided for @mindMapAppearanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get mindMapAppearanceLabel;

  /// No description provided for @mindMapColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get mindMapColorLabel;

  /// No description provided for @mindMapLineShape.
  ///
  /// In en, this message translates to:
  /// **'Line shape'**
  String get mindMapLineShape;

  /// No description provided for @mindMapLineShapeCurved.
  ///
  /// In en, this message translates to:
  /// **'Curved'**
  String get mindMapLineShapeCurved;

  /// No description provided for @mindMapLineShapeStraight.
  ///
  /// In en, this message translates to:
  /// **'Straight'**
  String get mindMapLineShapeStraight;

  /// No description provided for @mindMapLineShapeElbow.
  ///
  /// In en, this message translates to:
  /// **'Elbow'**
  String get mindMapLineShapeElbow;

  /// No description provided for @mindMapLineShapeHint.
  ///
  /// In en, this message translates to:
  /// **'Changes every line in this map'**
  String get mindMapLineShapeHint;

  /// No description provided for @mindMapColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get mindMapColorBlue;

  /// No description provided for @mindMapColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get mindMapColorPurple;

  /// No description provided for @mindMapColorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get mindMapColorRed;

  /// No description provided for @mindMapColorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get mindMapColorOrange;

  /// No description provided for @mindMapColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get mindMapColorYellow;

  /// No description provided for @mindMapColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get mindMapColorGreen;

  /// No description provided for @mindMapBackgroundLabel.
  ///
  /// In en, this message translates to:
  /// **'Canvas background'**
  String get mindMapBackgroundLabel;

  /// No description provided for @mindMapBackgroundBasic.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get mindMapBackgroundBasic;

  /// No description provided for @mindMapBackgroundGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get mindMapBackgroundGrid;

  /// No description provided for @mindMapBackgroundDots.
  ///
  /// In en, this message translates to:
  /// **'Dots'**
  String get mindMapBackgroundDots;

  /// No description provided for @mindMapBackgroundDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get mindMapBackgroundDark;

  /// No description provided for @mindMapBackgroundPlain.
  ///
  /// In en, this message translates to:
  /// **'Plain'**
  String get mindMapBackgroundPlain;

  /// No description provided for @mindMapSpacingLabel.
  ///
  /// In en, this message translates to:
  /// **'Spacing between ideas'**
  String get mindMapSpacingLabel;

  /// No description provided for @todayNewTask.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get todayNewTask;

  /// No description provided for @todayNewHabit.
  ///
  /// In en, this message translates to:
  /// **'New habit'**
  String get todayNewHabit;

  /// No description provided for @todayCompleteTask.
  ///
  /// In en, this message translates to:
  /// **'Complete task'**
  String get todayCompleteTask;

  /// No description provided for @todayReopenTask.
  ///
  /// In en, this message translates to:
  /// **'Reopen task'**
  String get todayReopenTask;

  /// No description provided for @todayCompleteHabit.
  ///
  /// In en, this message translates to:
  /// **'Complete habit'**
  String get todayCompleteHabit;

  /// No description provided for @todayUndoHabit.
  ///
  /// In en, this message translates to:
  /// **'Undo habit'**
  String get todayUndoHabit;

  /// No description provided for @todaySaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get todaySaving;

  /// No description provided for @todaySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check the item and try again.'**
  String get todaySaveFailed;

  /// No description provided for @todayUncertain.
  ///
  /// In en, this message translates to:
  /// **'Save result is uncertain. Check the current item before trying again.'**
  String get todayUncertain;

  /// No description provided for @todayStaleDay.
  ///
  /// In en, this message translates to:
  /// **'The day changed. Review today\'s items before acting.'**
  String get todayStaleDay;

  /// No description provided for @todayAgenda.
  ///
  /// In en, this message translates to:
  /// **'Today\'s agenda'**
  String get todayAgenda;

  /// No description provided for @todayTimed.
  ///
  /// In en, this message translates to:
  /// **'Timed'**
  String get todayTimed;

  /// No description provided for @todayUntimed.
  ///
  /// In en, this message translates to:
  /// **'Untimed'**
  String get todayUntimed;

  /// No description provided for @todayMinuteUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get todayMinuteUnit;

  /// No description provided for @todayNoPriorityTasks.
  ///
  /// In en, this message translates to:
  /// **'No urgent and important tasks due today or overdue.'**
  String get todayNoPriorityTasks;

  /// No description provided for @todayOpenMatrix.
  ///
  /// In en, this message translates to:
  /// **'Open task matrix'**
  String get todayOpenMatrix;

  /// No description provided for @todayOpenOverdue.
  ///
  /// In en, this message translates to:
  /// **'Open overdue tasks'**
  String get todayOpenOverdue;

  /// No description provided for @dashboardGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get dashboardGreetingMorning;

  /// No description provided for @dashboardGreetingLater.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get dashboardGreetingLater;

  /// No description provided for @dashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One place for your priorities and daily rhythm.'**
  String get dashboardSubtitle;

  /// No description provided for @dashboardOverview.
  ///
  /// In en, this message translates to:
  /// **'Your day at a glance'**
  String get dashboardOverview;

  /// No description provided for @dashboardTasksProgress.
  ///
  /// In en, this message translates to:
  /// **'Tasks completed'**
  String get dashboardTasksProgress;

  /// No description provided for @dashboardHabitsProgress.
  ///
  /// In en, this message translates to:
  /// **'Habits completed'**
  String get dashboardHabitsProgress;

  /// No description provided for @dashboardXpEarned.
  ///
  /// In en, this message translates to:
  /// **'XP earned today'**
  String get dashboardXpEarned;

  /// No description provided for @dashboardExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore your space'**
  String get dashboardExplore;

  /// No description provided for @dashboardMindMapsHint.
  ///
  /// In en, this message translates to:
  /// **'Turn ideas into clear paths'**
  String get dashboardMindMapsHint;

  /// No description provided for @dashboardPreviewDescription.
  ///
  /// In en, this message translates to:
  /// **'A glimpse of the spaces we are building next.'**
  String get dashboardPreviewDescription;

  /// No description provided for @dashboardSampleBadge.
  ///
  /// In en, this message translates to:
  /// **'SAMPLE DATA'**
  String get dashboardSampleBadge;

  /// No description provided for @dashboardSidebarTagline.
  ///
  /// In en, this message translates to:
  /// **'Space for a balanced day'**
  String get dashboardSidebarTagline;

  /// No description provided for @dashboardComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get dashboardComingSoon;

  /// No description provided for @dashboardPrayerShort.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get dashboardPrayerShort;

  /// No description provided for @dashboardXpPendingSync.
  ///
  /// In en, this message translates to:
  /// **'Awaiting sync confirmation'**
  String get dashboardXpPendingSync;

  /// No description provided for @dashboardMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get dashboardMore;

  /// No description provided for @dashboardQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick add'**
  String get dashboardQuickAdd;

  /// No description provided for @dashboardPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get dashboardPrayer;

  /// No description provided for @dashboardPrayerDetail.
  ///
  /// In en, this message translates to:
  /// **'Next: Asr · 3:25 PM'**
  String get dashboardPrayerDetail;

  /// No description provided for @dashboardQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran reading'**
  String get dashboardQuran;

  /// No description provided for @dashboardQuranDetail.
  ///
  /// In en, this message translates to:
  /// **'7 of 20 pages this week'**
  String get dashboardQuranDetail;

  /// No description provided for @dashboardFinance.
  ///
  /// In en, this message translates to:
  /// **'Personal finances'**
  String get dashboardFinance;

  /// No description provided for @dashboardFinanceDetail.
  ///
  /// In en, this message translates to:
  /// **'Monthly goal · 4,250 / 8,000'**
  String get dashboardFinanceDetail;

  /// No description provided for @dashboardEncryptedBadge.
  ///
  /// In en, this message translates to:
  /// **'Locally saved & encrypted'**
  String get dashboardEncryptedBadge;

  /// No description provided for @dashboardProductiveDay.
  ///
  /// In en, this message translates to:
  /// **'Balanced & productive day'**
  String get dashboardProductiveDay;

  /// No description provided for @dashboardLevelBadge.
  ///
  /// In en, this message translates to:
  /// **'Lv.{level} • {xp} XP'**
  String dashboardLevelBadge(int level, int xp);

  /// No description provided for @dashboardSampleNotice.
  ///
  /// In en, this message translates to:
  /// **'Preview of upcoming feature. Values are demo samples.'**
  String get dashboardSampleNotice;

  /// No description provided for @dashboardPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Prayers'**
  String get dashboardPrayerTitle;

  /// No description provided for @dashboardPrayerCity.
  ///
  /// In en, this message translates to:
  /// **'Riyadh'**
  String get dashboardPrayerCity;

  /// No description provided for @dashboardPrayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get dashboardPrayerFajr;

  /// No description provided for @dashboardPrayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get dashboardPrayerDhuhr;

  /// No description provided for @dashboardPrayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get dashboardPrayerAsr;

  /// No description provided for @dashboardPrayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get dashboardPrayerMaghrib;

  /// No description provided for @dashboardPrayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get dashboardPrayerIsha;

  /// No description provided for @dashboardPrayerNext.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get dashboardPrayerNext;

  /// No description provided for @dashboardPrayerRemaining.
  ///
  /// In en, this message translates to:
  /// **'3h 24m remaining'**
  String get dashboardPrayerRemaining;

  /// No description provided for @dashboardPrayerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dashboardPrayerDone;

  /// No description provided for @dashboardPrayerUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get dashboardPrayerUpcoming;

  /// No description provided for @dashboardQuranSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Quran & Memorization'**
  String get dashboardQuranSectionTitle;

  /// No description provided for @dashboardQuranWirdTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Reading • Surah Al-Kahf'**
  String get dashboardQuranWirdTitle;

  /// No description provided for @dashboardQuranProgressInfo.
  ///
  /// In en, this message translates to:
  /// **'Juz 15 • Page 302 of 304 • 75% done'**
  String get dashboardQuranProgressInfo;

  /// No description provided for @dashboardQuranRemainingPages.
  ///
  /// In en, this message translates to:
  /// **'2 pages remaining to finish reading'**
  String get dashboardQuranRemainingPages;

  /// No description provided for @dashboardQuranAyahQuote.
  ///
  /// In en, this message translates to:
  /// **'«And as for the wall, it belonged to two orphan boys in the city, and there was beneath it a treasure for them...»'**
  String get dashboardQuranAyahQuote;

  /// No description provided for @dashboardQuranAyahRef.
  ///
  /// In en, this message translates to:
  /// **'Surah Al-Kahf • Ayah 82'**
  String get dashboardQuranAyahRef;

  /// No description provided for @dashboardQuranContinueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get dashboardQuranContinueReading;

  /// No description provided for @dashboardQuranMemorizationTitle.
  ///
  /// In en, this message translates to:
  /// **'Memorization Review • Surah Al-Mulk'**
  String get dashboardQuranMemorizationTitle;

  /// No description provided for @dashboardQuranMemorizationDetail.
  ///
  /// In en, this message translates to:
  /// **'Verses 1-5 mastered ✓ • Verses 6-10 pending'**
  String get dashboardQuranMemorizationDetail;

  /// No description provided for @dashboardQuranStartRecite.
  ///
  /// In en, this message translates to:
  /// **'Start recitation'**
  String get dashboardQuranStartRecite;

  /// No description provided for @dashboardFinanceSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal Finance Snapshot'**
  String get dashboardFinanceSectionTitle;

  /// No description provided for @dashboardFinanceMonth.
  ///
  /// In en, this message translates to:
  /// **'Current month example'**
  String get dashboardFinanceMonth;

  /// No description provided for @dashboardFinanceTotalBalance.
  ///
  /// In en, this message translates to:
  /// **'Total Balance'**
  String get dashboardFinanceTotalBalance;

  /// No description provided for @dashboardFinanceAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available to Spend'**
  String get dashboardFinanceAvailable;

  /// No description provided for @dashboardFinanceSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get dashboardFinanceSavings;

  /// No description provided for @dashboardFinanceCurrency.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get dashboardFinanceCurrency;

  /// No description provided for @dashboardFinanceFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'7-Day Cash Flow'**
  String get dashboardFinanceFlowTitle;

  /// No description provided for @dashboardFinanceIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get dashboardFinanceIncome;

  /// No description provided for @dashboardFinanceExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get dashboardFinanceExpense;

  /// No description provided for @dashboardFinanceBudgetConsumption.
  ///
  /// In en, this message translates to:
  /// **'Monthly Budget Usage'**
  String get dashboardFinanceBudgetConsumption;

  /// No description provided for @dashboardFinanceBudgetConsumed.
  ///
  /// In en, this message translates to:
  /// **'52% consumed'**
  String get dashboardFinanceBudgetConsumed;

  /// No description provided for @dashboardFinanceSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get dashboardFinanceSpent;

  /// No description provided for @dashboardFinanceRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get dashboardFinanceRemaining;

  /// No description provided for @dashboardFinanceDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'16 days left'**
  String get dashboardFinanceDaysLeft;

  /// No description provided for @dashboardFinanceAddIncome.
  ///
  /// In en, this message translates to:
  /// **'+ Income'**
  String get dashboardFinanceAddIncome;

  /// No description provided for @dashboardFinanceAddExpense.
  ///
  /// In en, this message translates to:
  /// **'- Expense'**
  String get dashboardFinanceAddExpense;

  /// No description provided for @dashboardFinanceAddSaving.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get dashboardFinanceAddSaving;

  /// No description provided for @dashboardFocusSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus & Spiritual Routine'**
  String get dashboardFocusSectionTitle;

  /// No description provided for @dashboardFocusCompletedToday.
  ///
  /// In en, this message translates to:
  /// **'50 min completed today'**
  String get dashboardFocusCompletedToday;

  /// No description provided for @dashboardAdhkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Adhkar & Sunan'**
  String get dashboardAdhkarTitle;

  /// No description provided for @dashboardAdhkarMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning Adhkar'**
  String get dashboardAdhkarMorning;

  /// No description provided for @dashboardAdhkarEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening Adhkar'**
  String get dashboardAdhkarEvening;

  /// No description provided for @dashboardAdhkarQiyam.
  ///
  /// In en, this message translates to:
  /// **'Qiyam & Witr'**
  String get dashboardAdhkarQiyam;

  /// No description provided for @dashboardTrackAdhkarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Morning {morning} · Evening {evening}'**
  String dashboardTrackAdhkarSubtitle(String morning, String evening);

  /// No description provided for @dashboardTrackQiyamRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded'**
  String get dashboardTrackQiyamRecorded;

  /// No description provided for @dashboardReflectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Reflection'**
  String get dashboardReflectionTitle;

  /// No description provided for @dashboardReflectionQuote.
  ///
  /// In en, this message translates to:
  /// **'«The most beloved deeds to Allah are those done regularly, even if small.»'**
  String get dashboardReflectionQuote;

  /// No description provided for @dashboardReflectionAction.
  ///
  /// In en, this message translates to:
  /// **'Write reflection'**
  String get dashboardReflectionAction;

  /// No description provided for @dashboardTrack.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get dashboardTrack;

  /// No description provided for @dashboardCounters.
  ///
  /// In en, this message translates to:
  /// **'Counters'**
  String get dashboardCounters;

  /// No description provided for @dashboardTodayProgress.
  ///
  /// In en, this message translates to:
  /// **'Today\'s progress'**
  String get dashboardTodayProgress;

  /// No description provided for @dashboardNextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get dashboardNextPrayer;

  /// No description provided for @dashboardDailyQuran.
  ///
  /// In en, this message translates to:
  /// **'Daily Quran portion'**
  String get dashboardDailyQuran;

  /// No description provided for @dashboardQuickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get dashboardQuickAccess;

  /// No description provided for @dashboardDailyTimeline.
  ///
  /// In en, this message translates to:
  /// **'Daily timeline'**
  String get dashboardDailyTimeline;

  /// No description provided for @dashboardFinancialSummary.
  ///
  /// In en, this message translates to:
  /// **'Financial summary'**
  String get dashboardFinancialSummary;

  /// No description provided for @dashboardCountersSection.
  ///
  /// In en, this message translates to:
  /// **'Counters preview'**
  String get dashboardCountersSection;

  /// No description provided for @dashboardOverallProgress.
  ///
  /// In en, this message translates to:
  /// **'Overall progress'**
  String get dashboardOverallProgress;

  /// No description provided for @dashboardLevel.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get dashboardLevel;

  /// No description provided for @dashboardStreak.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get dashboardStreak;

  /// No description provided for @dashboardLiveValue.
  ///
  /// In en, this message translates to:
  /// **'Live data'**
  String get dashboardLiveValue;

  /// No description provided for @dashboardSampleValue.
  ///
  /// In en, this message translates to:
  /// **'Sample data'**
  String get dashboardSampleValue;

  /// No description provided for @dashboardLoadingValue.
  ///
  /// In en, this message translates to:
  /// **'Loading value…'**
  String get dashboardLoadingValue;

  /// No description provided for @dashboardEmptyValue.
  ///
  /// In en, this message translates to:
  /// **'No value available yet'**
  String get dashboardEmptyValue;

  /// No description provided for @dashboardStaleValue.
  ///
  /// In en, this message translates to:
  /// **'Outdated data'**
  String get dashboardStaleValue;

  /// No description provided for @dashboardUnavailableValue.
  ///
  /// In en, this message translates to:
  /// **'Value unavailable'**
  String get dashboardUnavailableValue;

  /// No description provided for @dashboardUmmAlQuraCalendar.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura calendar'**
  String get dashboardUmmAlQuraCalendar;

  /// No description provided for @dashboardHijriDateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Hijri date unavailable'**
  String get dashboardHijriDateUnavailable;

  /// No description provided for @dashboardHijriDate.
  ///
  /// In en, this message translates to:
  /// **'{day} {month} {year} AH'**
  String dashboardHijriDate(String day, String month, String year);

  /// No description provided for @dashboardHijriMuharram.
  ///
  /// In en, this message translates to:
  /// **'Muharram'**
  String get dashboardHijriMuharram;

  /// No description provided for @dashboardHijriSafar.
  ///
  /// In en, this message translates to:
  /// **'Safar'**
  String get dashboardHijriSafar;

  /// No description provided for @dashboardHijriRabiAlAwwal.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Awwal'**
  String get dashboardHijriRabiAlAwwal;

  /// No description provided for @dashboardHijriRabiAlThani.
  ///
  /// In en, this message translates to:
  /// **'Rabi al-Thani'**
  String get dashboardHijriRabiAlThani;

  /// No description provided for @dashboardHijriJumadaAlAwwal.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Awwal'**
  String get dashboardHijriJumadaAlAwwal;

  /// No description provided for @dashboardHijriJumadaAlThani.
  ///
  /// In en, this message translates to:
  /// **'Jumada al-Thani'**
  String get dashboardHijriJumadaAlThani;

  /// No description provided for @dashboardHijriRajab.
  ///
  /// In en, this message translates to:
  /// **'Rajab'**
  String get dashboardHijriRajab;

  /// No description provided for @dashboardHijriShaban.
  ///
  /// In en, this message translates to:
  /// **'Sha\'ban'**
  String get dashboardHijriShaban;

  /// No description provided for @dashboardHijriRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get dashboardHijriRamadan;

  /// No description provided for @dashboardHijriShawwal.
  ///
  /// In en, this message translates to:
  /// **'Shawwal'**
  String get dashboardHijriShawwal;

  /// No description provided for @dashboardHijriDhuAlQidah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Qidah'**
  String get dashboardHijriDhuAlQidah;

  /// No description provided for @dashboardHijriDhuAlHijjah.
  ///
  /// In en, this message translates to:
  /// **'Dhu al-Hijjah'**
  String get dashboardHijriDhuAlHijjah;

  /// No description provided for @dashboardComingSoonPrayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get dashboardComingSoonPrayerTitle;

  /// No description provided for @dashboardComingSoonQuranTitle.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get dashboardComingSoonQuranTitle;

  /// No description provided for @dashboardComingSoonAdhkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get dashboardComingSoonAdhkarTitle;

  /// No description provided for @dashboardComingSoonQiyamTitle.
  ///
  /// In en, this message translates to:
  /// **'Qiyam'**
  String get dashboardComingSoonQiyamTitle;

  /// No description provided for @dashboardComingSoonCountersTitle.
  ///
  /// In en, this message translates to:
  /// **'Counters'**
  String get dashboardComingSoonCountersTitle;

  /// No description provided for @dashboardComingSoonFinanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get dashboardComingSoonFinanceTitle;

  /// No description provided for @prayerSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get prayerSaveFailed;

  /// No description provided for @prayerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTitle;

  /// No description provided for @prayerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow prayer times and record today\'s prayers'**
  String get prayerSubtitle;

  /// No description provided for @prayerCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get prayerCancel;

  /// No description provided for @prayerResidentRakahs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} obligatory rak\'ah for a resident} other{{count} obligatory rak\'ahs for a resident}}'**
  String prayerResidentRakahs(int count);

  /// No description provided for @prayerRecitationFajr.
  ///
  /// In en, this message translates to:
  /// **'Recitation is aloud in both rak\'ahs.'**
  String get prayerRecitationFajr;

  /// No description provided for @prayerRecitationQuiet.
  ///
  /// In en, this message translates to:
  /// **'Recitation is quiet.'**
  String get prayerRecitationQuiet;

  /// No description provided for @prayerRecitationMaghrib.
  ///
  /// In en, this message translates to:
  /// **'The first two are aloud; the third is quiet.'**
  String get prayerRecitationMaghrib;

  /// No description provided for @prayerRecitationIsha.
  ///
  /// In en, this message translates to:
  /// **'The first two are aloud; the last two are quiet.'**
  String get prayerRecitationIsha;

  /// No description provided for @prayerOptionalFajr.
  ///
  /// In en, this message translates to:
  /// **'Two regular Sunnah rak\'ahs before Fajr.'**
  String get prayerOptionalFajr;

  /// No description provided for @prayerOptionalDhuhr.
  ///
  /// In en, this message translates to:
  /// **'A reported regular Sunnah pattern is four before Dhuhr and two after.'**
  String get prayerOptionalDhuhr;

  /// No description provided for @prayerOptionalAsr.
  ///
  /// In en, this message translates to:
  /// **'Four before Asr after its time begins are recommended voluntary prayer, not regular Sunnah.'**
  String get prayerOptionalAsr;

  /// No description provided for @prayerOptionalMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Two regular Sunnah rak\'ahs after Maghrib.'**
  String get prayerOptionalMaghrib;

  /// No description provided for @prayerOptionalIsha.
  ///
  /// In en, this message translates to:
  /// **'Two regular Sunnah rak\'ahs after Isha.'**
  String get prayerOptionalIsha;

  /// No description provided for @prayerGuidanceContext.
  ///
  /// In en, this message translates to:
  /// **'Brief voluntary-prayer guidance; some details differ between schools.'**
  String get prayerGuidanceContext;

  /// No description provided for @prayerRecitationHeading.
  ///
  /// In en, this message translates to:
  /// **'Aloud and quiet recitation'**
  String get prayerRecitationHeading;

  /// No description provided for @prayerJahrTitle.
  ///
  /// In en, this message translates to:
  /// **'Aloud'**
  String get prayerJahrTitle;

  /// No description provided for @prayerJahrDefinition.
  ///
  /// In en, this message translates to:
  /// **'Recitation that can be heard by those nearby.'**
  String get prayerJahrDefinition;

  /// No description provided for @prayerSirrTitle.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get prayerSirrTitle;

  /// No description provided for @prayerSirrDefinition.
  ///
  /// In en, this message translates to:
  /// **'Recitation in a lowered voice, not only reading mentally.'**
  String get prayerSirrDefinition;

  /// No description provided for @prayerGuidanceScope.
  ///
  /// In en, this message translates to:
  /// **'General guidance on ordinary recitation, not a judgment on your prayer.'**
  String get prayerGuidanceScope;

  /// No description provided for @prayerGuidanceSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Egypt\'s Dar al-Ifta'**
  String get prayerGuidanceSource;

  /// No description provided for @prayerStreakSoon.
  ///
  /// In en, this message translates to:
  /// **'Prayer streak: coming soon'**
  String get prayerStreakSoon;

  /// No description provided for @prayerProgressBadge.
  ///
  /// In en, this message translates to:
  /// **'{done}/5 Complete ({percent}%)'**
  String prayerProgressBadge(int done, int percent);

  /// No description provided for @prayerSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times for your location'**
  String get prayerSetupTitle;

  /// No description provided for @prayerSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Allow location while using the app so prayer times are calculated for where you are. Your saved location keeps working offline.'**
  String get prayerSetupBody;

  /// No description provided for @prayerUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Update my location'**
  String get prayerUseLocation;

  /// No description provided for @prayerCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'My current location'**
  String get prayerCurrentLocation;

  /// No description provided for @prayerLocationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Device location is off. Turn it on, then try again.'**
  String get prayerLocationDisabled;

  /// No description provided for @prayerLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is off. Allow it in the app settings to get your prayer times.'**
  String get prayerLocationDenied;

  /// No description provided for @prayerLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get an accurate location right now. Try again.'**
  String get prayerLocationUnavailable;

  /// No description provided for @prayerCityEdit.
  ///
  /// In en, this message translates to:
  /// **'Prayer settings'**
  String get prayerCityEdit;

  /// No description provided for @prayerMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get prayerMethod;

  /// No description provided for @prayerDateZone.
  ///
  /// In en, this message translates to:
  /// **'City date and time zone'**
  String get prayerDateZone;

  /// No description provided for @prayerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Time unavailable for this location and date'**
  String get prayerUnavailable;

  /// No description provided for @prayerScheduleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Prayer times could not be calculated for this date.'**
  String get prayerScheduleUnavailable;

  /// No description provided for @prayerFajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get prayerFajr;

  /// No description provided for @prayerDhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get prayerDhuhr;

  /// No description provided for @prayerAsr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get prayerAsr;

  /// No description provided for @prayerMaghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get prayerMaghrib;

  /// No description provided for @prayerIsha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get prayerIsha;

  /// No description provided for @prayerSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get prayerSunrise;

  /// No description provided for @prayerMiddleNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of night'**
  String get prayerMiddleNight;

  /// No description provided for @prayerLastThird.
  ///
  /// In en, this message translates to:
  /// **'Last third of night'**
  String get prayerLastThird;

  /// No description provided for @prayerComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get prayerComingSoon;

  /// No description provided for @prayerEgyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian'**
  String get prayerEgyptian;

  /// No description provided for @prayerMwl.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get prayerMwl;

  /// No description provided for @prayerUmmAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm al-Qura (Isha 90 minutes after Maghrib, 120 in Ramadan)'**
  String get prayerUmmAlQura;

  /// No description provided for @prayerDubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get prayerDubai;

  /// No description provided for @prayerNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get prayerNorthAmerica;

  /// No description provided for @prayerKuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get prayerKuwait;

  /// No description provided for @prayerQatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar (fixed 90-minute Isha)'**
  String get prayerQatar;

  /// No description provided for @prayerAttribution.
  ///
  /// In en, this message translates to:
  /// **'Times: AlAdhan API annual timetable, with a labelled local calculation fallback.'**
  String get prayerAttribution;

  /// No description provided for @prayerSourceApi.
  ///
  /// In en, this message translates to:
  /// **'Times: AlAdhan API annual timetable (saved on this device)'**
  String get prayerSourceApi;

  /// No description provided for @prayerSourceLocal.
  ///
  /// In en, this message translates to:
  /// **'Times: local calculation fallback; confirm with your local mosque'**
  String get prayerSourceLocal;

  /// No description provided for @prayerSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Open Prayer after signing in.'**
  String get prayerSignInRequired;

  /// No description provided for @adhkarSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Open Adhkar after signing in.'**
  String get adhkarSignInRequired;

  /// No description provided for @qiyamSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Open Night prayer after signing in.'**
  String get qiyamSignInRequired;

  /// No description provided for @prayerStatusOnTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get prayerStatusOnTime;

  /// No description provided for @prayerStatusLate.
  ///
  /// In en, this message translates to:
  /// **'Completed late'**
  String get prayerStatusLate;

  /// No description provided for @prayerStatusMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get prayerStatusMissed;

  /// No description provided for @prayerStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get prayerStatusPending;

  /// No description provided for @prayerStatusReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get prayerStatusReset;

  /// No description provided for @prayerStatusSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get prayerStatusSaving;

  /// No description provided for @prayerStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this device'**
  String get prayerStatusSaved;

  /// No description provided for @prayerStatusSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this status. Try again.'**
  String get prayerStatusSaveFailed;

  /// No description provided for @prayerStatusSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {status}'**
  String prayerStatusSelected(String status);

  /// No description provided for @prayerConflicts.
  ///
  /// In en, this message translates to:
  /// **'Prayer changes to review'**
  String get prayerConflicts;

  /// No description provided for @prayerConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get prayerConflictActive;

  /// No description provided for @prayerConflictRetained.
  ///
  /// In en, this message translates to:
  /// **'Other saved version'**
  String get prayerConflictRetained;

  /// No description provided for @prayerConflictReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Past prayer records are read-only'**
  String get prayerConflictReadOnly;

  /// No description provided for @prayerLocationRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get prayerLocationRetry;

  /// No description provided for @prayerOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get prayerOpenSettings;

  /// No description provided for @prayerSettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get prayerSettingsSave;

  /// No description provided for @adhkarTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get adhkarTitle;

  /// No description provided for @adhkarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening adhkar from authentic hadith'**
  String get adhkarSubtitle;

  /// No description provided for @adhkarTabMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get adhkarTabMorning;

  /// No description provided for @adhkarTabEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get adhkarTabEvening;

  /// No description provided for @adhkarProgress.
  ///
  /// In en, this message translates to:
  /// **'{list} ({count} / {total})'**
  String adhkarProgress(String list, int count, int total);

  /// No description provided for @adhkarPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String adhkarPercent(int percent);

  /// No description provided for @adhkarStartsAt.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String adhkarStartsAt(String time);

  /// No description provided for @adhkarSetupPrompt.
  ///
  /// In en, this message translates to:
  /// **'Turn on prayer location so adhkar times apply'**
  String get adhkarSetupPrompt;

  /// No description provided for @adhkarCountSemantic.
  ///
  /// In en, this message translates to:
  /// **'Count, {count} of {target}'**
  String adhkarCountSemantic(int count, int target);

  /// No description provided for @adhkarStreak.
  ///
  /// In en, this message translates to:
  /// **'Day streak: {days}'**
  String adhkarStreak(int days);

  /// No description provided for @quranAttribution.
  ///
  /// In en, this message translates to:
  /// **'Quran text and font: King Fahd Glorious Quran Printing Complex (KFGQPC), Madinah Mushaf, Hafs — provided through the Quran Foundation.'**
  String get quranAttribution;

  /// No description provided for @myAdhkarTab.
  ///
  /// In en, this message translates to:
  /// **'My adhkar'**
  String get myAdhkarTab;

  /// No description provided for @myAdhkarHeading.
  ///
  /// In en, this message translates to:
  /// **'Your own adhkar and duas'**
  String get myAdhkarHeading;

  /// No description provided for @myAdhkarNote.
  ///
  /// In en, this message translates to:
  /// **'Your personal collection. The app does not review it, and it has no points or streak.'**
  String get myAdhkarNote;

  /// No description provided for @myAdhkarLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your collection could not be loaded.'**
  String get myAdhkarLoadFailed;

  /// No description provided for @myAdhkarCreateGroup.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get myAdhkarCreateGroup;

  /// No description provided for @myAdhkarCreateGroupDisabled.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit: 100 groups.'**
  String get myAdhkarCreateGroupDisabled;

  /// No description provided for @myAdhkarGroupEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No adhkar} =1{1 dhikr} other{{count} adhkar}}'**
  String myAdhkarGroupEntries(int count);

  /// No description provided for @myAdhkarRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get myAdhkarRename;

  /// No description provided for @myAdhkarDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get myAdhkarDelete;

  /// No description provided for @myAdhkarGroupSheetTitleCreate.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get myAdhkarGroupSheetTitleCreate;

  /// No description provided for @myAdhkarGroupSheetTitleRename.
  ///
  /// In en, this message translates to:
  /// **'Rename group'**
  String get myAdhkarGroupSheetTitleRename;

  /// No description provided for @myAdhkarGroupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get myAdhkarGroupNameLabel;

  /// No description provided for @myAdhkarCounter.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit}'**
  String myAdhkarCounter(int used, int limit);

  /// No description provided for @myAdhkarGroupNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name of 1 to 60 characters.'**
  String get myAdhkarGroupNameInvalid;

  /// No description provided for @myAdhkarGroupDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this group?'**
  String get myAdhkarGroupDeleteTitle;

  /// No description provided for @myAdhkarGroupDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No adhkar will be deleted.} =1{One dhikr will be deleted.} other{{count} adhkar will be deleted.}} Adhkar that are also in other groups stay there.'**
  String myAdhkarGroupDeleteBody(int count);

  /// No description provided for @myAdhkarCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get myAdhkarCancel;

  /// No description provided for @myAdhkarSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get myAdhkarSave;

  /// No description provided for @myAdhkarEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your own group'**
  String get myAdhkarEmptyTitle;

  /// No description provided for @myAdhkarEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Create groups like “Fajr”, “Ramadan” and “Duas for distress”, then save your duas and adhkar in them.'**
  String get myAdhkarEmptyBody;

  /// No description provided for @myAdhkarAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get myAdhkarAdd;

  /// No description provided for @myAdhkarAddDisabled.
  ///
  /// In en, this message translates to:
  /// **'You have reached the limit: 1000 adhkar.'**
  String get myAdhkarAddDisabled;

  /// No description provided for @myAdhkarGroupEmpty.
  ///
  /// In en, this message translates to:
  /// **'No adhkar in this group yet. Use “Add” to save your first one.'**
  String get myAdhkarGroupEmpty;

  /// No description provided for @myAdhkarBackToGroups.
  ///
  /// In en, this message translates to:
  /// **'Back to groups'**
  String get myAdhkarBackToGroups;

  /// No description provided for @myAdhkarOtherGroups.
  ///
  /// In en, this message translates to:
  /// **'Also in: {names}'**
  String myAdhkarOtherGroups(String names);

  /// No description provided for @myAdhkarEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get myAdhkarEdit;

  /// No description provided for @myAdhkarCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get myAdhkarCopy;

  /// No description provided for @myAdhkarCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get myAdhkarCopied;

  /// No description provided for @myAdhkarEntrySheetTitleAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a dhikr or dua'**
  String get myAdhkarEntrySheetTitleAdd;

  /// No description provided for @myAdhkarEntrySheetTitleEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit dhikr or dua'**
  String get myAdhkarEntrySheetTitleEdit;

  /// No description provided for @myAdhkarTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get myAdhkarTextLabel;

  /// No description provided for @myAdhkarTextHint.
  ///
  /// In en, this message translates to:
  /// **'The supplication or dhikr text'**
  String get myAdhkarTextHint;

  /// No description provided for @myAdhkarSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source (optional)'**
  String get myAdhkarSourceLabel;

  /// No description provided for @myAdhkarSourceHint.
  ///
  /// In en, this message translates to:
  /// **'A book, a scholar or a link'**
  String get myAdhkarSourceHint;

  /// No description provided for @myAdhkarGroupsLabel.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get myAdhkarGroupsLabel;

  /// No description provided for @myAdhkarTextInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter text of 1 to 2000 characters.'**
  String get myAdhkarTextInvalid;

  /// No description provided for @myAdhkarSourceInvalid.
  ///
  /// In en, this message translates to:
  /// **'The source can have at most 500 characters.'**
  String get myAdhkarSourceInvalid;

  /// No description provided for @myAdhkarGroupSetInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one group.'**
  String get myAdhkarGroupSetInvalid;

  /// No description provided for @myAdhkarGroupDeleted.
  ///
  /// In en, this message translates to:
  /// **'That group was deleted.'**
  String get myAdhkarGroupDeleted;

  /// No description provided for @myAdhkarItemDeleted.
  ///
  /// In en, this message translates to:
  /// **'That dhikr was deleted.'**
  String get myAdhkarItemDeleted;

  /// No description provided for @myAdhkarGroupUnknown.
  ///
  /// In en, this message translates to:
  /// **'That group no longer exists.'**
  String get myAdhkarGroupUnknown;

  /// No description provided for @myAdhkarItemUnknown.
  ///
  /// In en, this message translates to:
  /// **'That dhikr no longer exists.'**
  String get myAdhkarItemUnknown;

  /// No description provided for @myAdhkarSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get myAdhkarSaveFailed;

  /// No description provided for @myAdhkarEntryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this dhikr?'**
  String get myAdhkarEntryDeleteTitle;

  /// No description provided for @myAdhkarEntryDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It will be deleted from all its groups on all your devices, and cannot be restored.'**
  String get myAdhkarEntryDeleteBody;

  /// No description provided for @adhkarContentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load the adhkar content.'**
  String get adhkarContentUnavailable;

  /// No description provided for @adhkarCountingLocked.
  ///
  /// In en, this message translates to:
  /// **'Prayer times are not available right now; counting is paused until they return.'**
  String get adhkarCountingLocked;

  /// No description provided for @adhkarOpenPrayerSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up prayer location'**
  String get adhkarOpenPrayerSetup;

  /// No description provided for @adhkarListMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning adhkar'**
  String get adhkarListMorning;

  /// No description provided for @adhkarListEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening adhkar'**
  String get adhkarListEvening;

  /// No description provided for @adhkarDoneCount.
  ///
  /// In en, this message translates to:
  /// **'{count} complete'**
  String adhkarDoneCount(int count);

  /// No description provided for @adhkarStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get adhkarStart;

  /// No description provided for @adhkarContinueFrom.
  ///
  /// In en, this message translates to:
  /// **'Continue from dhikr {position}'**
  String adhkarContinueFrom(int position);

  /// No description provided for @adhkarReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read the list again'**
  String get adhkarReadAgain;

  /// No description provided for @adhkarCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhkar complete!'**
  String get adhkarCompleteTitle;

  /// No description provided for @adhkarPoints.
  ///
  /// In en, this message translates to:
  /// **'+15 points'**
  String get adhkarPoints;

  /// No description provided for @adhkarListButton.
  ///
  /// In en, this message translates to:
  /// **'Adhkar list'**
  String get adhkarListButton;

  /// No description provided for @adhkarClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get adhkarClose;

  /// No description provided for @adhkarResetCount.
  ///
  /// In en, this message translates to:
  /// **'Reset count'**
  String get adhkarResetCount;

  /// No description provided for @adhkarVirtue.
  ///
  /// In en, this message translates to:
  /// **'Virtue of this dhikr'**
  String get adhkarVirtue;

  /// No description provided for @adhkarDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get adhkarDone;

  /// No description provided for @adhkarNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get adhkarNext;

  /// No description provided for @adhkarRepeat.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Once} =2{Twice} other{{count} times}}'**
  String adhkarRepeat(int count);

  /// No description provided for @adhkarPosition.
  ///
  /// In en, this message translates to:
  /// **'{position} | {total}'**
  String adhkarPosition(int position, int total);

  /// No description provided for @adhkarBackToAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Back to Adhkar'**
  String get adhkarBackToAdhkar;

  /// No description provided for @adhkarRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get adhkarRetry;

  /// No description provided for @adhkarResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset this count?'**
  String get adhkarResetTitle;

  /// No description provided for @adhkarResetBody.
  ///
  /// In en, this message translates to:
  /// **'The count for this dhikr will go back to zero.'**
  String get adhkarResetBody;

  /// No description provided for @adhkarResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get adhkarResetConfirm;

  /// No description provided for @adhkarKeyCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get adhkarKeyCount;

  /// No description provided for @adhkarKeyMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get adhkarKeyMove;

  /// No description provided for @adhkarPreviousItem.
  ///
  /// In en, this message translates to:
  /// **'Previous dhikr'**
  String get adhkarPreviousItem;

  /// No description provided for @adhkarNextItem.
  ///
  /// In en, this message translates to:
  /// **'Next dhikr'**
  String get adhkarNextItem;

  /// No description provided for @myAdhkarMenuLabel.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get myAdhkarMenuLabel;

  /// No description provided for @adhkarSyncToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String adhkarSyncToday(String time);

  /// No description provided for @adhkarSyncYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday {time}'**
  String adhkarSyncYesterday(String time);

  /// No description provided for @qiyamTitle.
  ///
  /// In en, this message translates to:
  /// **'Night prayer'**
  String get qiyamTitle;

  /// No description provided for @qiyamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer of the night and quiet supplication'**
  String get qiyamSubtitle;

  /// No description provided for @qiyamLastThird.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night {time}'**
  String qiyamLastThird(String time);

  /// No description provided for @qiyamLastThirdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cannot work out the last third of the night right now'**
  String get qiyamLastThirdUnavailable;

  /// No description provided for @qiyamOpenPrayerSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up prayer location'**
  String get qiyamOpenPrayerSetup;

  /// No description provided for @qiyamDidYouPray.
  ///
  /// In en, this message translates to:
  /// **'Did you pray Qiyam tonight?'**
  String get qiyamDidYouPray;

  /// No description provided for @qiyamBestTime.
  ///
  /// In en, this message translates to:
  /// **'The best time for Qiyam is the last third of the night, before Fajr.'**
  String get qiyamBestTime;

  /// No description provided for @qiyamYesXp.
  ///
  /// In en, this message translates to:
  /// **'Yes, praise be to God (+30 points)'**
  String get qiyamYesXp;

  /// No description provided for @qiyamNo.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get qiyamNo;

  /// No description provided for @qiyamRakahsLabel.
  ///
  /// In en, this message translates to:
  /// **'Number of rak’ahs'**
  String get qiyamRakahsLabel;

  /// No description provided for @qiyamRakahsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 rak\'ah} two{2 rak\'ahs} few{{count} rak\'ahs} many{{count} rak\'ahs} other{{count} rak\'ahs}}'**
  String qiyamRakahsCount(int count);

  /// No description provided for @qiyamStartTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get qiyamStartTime;

  /// No description provided for @qiyamEndTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get qiyamEndTime;

  /// No description provided for @qiyamWitr.
  ///
  /// In en, this message translates to:
  /// **'I prayed Witr'**
  String get qiyamWitr;

  /// No description provided for @qiyamNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Thoughts and supplication'**
  String get qiyamNotesLabel;

  /// No description provided for @qiyamNotesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Private thoughts or supplications (optional)'**
  String get qiyamNotesPlaceholder;

  /// No description provided for @qiyamNoteCounter.
  ///
  /// In en, this message translates to:
  /// **'{count} / 500'**
  String qiyamNoteCounter(int count);

  /// No description provided for @qiyamSupplicationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Transmitted supplications for prostration and Qunut'**
  String get qiyamSupplicationsTitle;

  /// No description provided for @qiyamSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get qiyamSaving;

  /// No description provided for @qiyamSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get qiyamSaved;

  /// No description provided for @qiyamSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get qiyamSaveFailed;

  /// No description provided for @qiyamNightInvalidRakahs.
  ///
  /// In en, this message translates to:
  /// **'Choose a whole number of rak’ahs (2, 4, 8 or 11).'**
  String get qiyamNightInvalidRakahs;

  /// No description provided for @qiyamNightNoteTooLong.
  ///
  /// In en, this message translates to:
  /// **'The note is longer than 500 characters.'**
  String get qiyamNightNoteTooLong;

  /// No description provided for @qiyamNightNotPerformedDetails.
  ///
  /// In en, this message translates to:
  /// **'Details are not kept with the answer “Not yet”.'**
  String get qiyamNightNotPerformedDetails;

  /// No description provided for @qiyamNightChanged.
  ///
  /// In en, this message translates to:
  /// **'The night has changed; record the current night.'**
  String get qiyamNightChanged;

  /// No description provided for @qiyamRecordingLocked.
  ///
  /// In en, this message translates to:
  /// **'Times are not available right now; recording is paused until they return.'**
  String get qiyamRecordingLocked;

  /// No description provided for @qiyamReadOnly.
  ///
  /// In en, this message translates to:
  /// **'This night’s record is view only.'**
  String get qiyamReadOnly;

  /// No description provided for @qiyamXpEarned.
  ///
  /// In en, this message translates to:
  /// **'Qiyam complete! +30 points'**
  String get qiyamXpEarned;

  /// No description provided for @qiyamStreak.
  ///
  /// In en, this message translates to:
  /// **'Qiyam streak: {nights}'**
  String qiyamStreak(int nights);

  /// No description provided for @qiyamStreakFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the Qiyam streak.'**
  String get qiyamStreakFailed;

  /// No description provided for @qiyamHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous nights'**
  String get qiyamHistoryTitle;

  /// No description provided for @qiyamHistoryPrayedWithWitr.
  ///
  /// In en, this message translates to:
  /// **'Prayed · {count} rak’ahs · with Witr'**
  String qiyamHistoryPrayedWithWitr(int count);

  /// No description provided for @qiyamHistoryPrayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed · {count} rak’ahs'**
  String qiyamHistoryPrayed(int count);

  /// No description provided for @qiyamHistoryNotPerformed.
  ///
  /// In en, this message translates to:
  /// **'Did not pray'**
  String get qiyamHistoryNotPerformed;

  /// No description provided for @qiyamHistoryNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get qiyamHistoryNotRecorded;

  /// No description provided for @qiyamHistoryLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get qiyamHistoryLoadMore;

  /// No description provided for @qiyamHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load previous nights.'**
  String get qiyamHistoryFailed;

  /// No description provided for @qiyamSegYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get qiyamSegYes;

  /// No description provided for @qiyamNoCalm.
  ///
  /// In en, this message translates to:
  /// **'There is still time; you can change your answer to “Yes” at any point tonight.'**
  String get qiyamNoCalm;

  /// No description provided for @qiyamDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get qiyamDetailsTitle;

  /// No description provided for @qiyamSupplicationWitr.
  ///
  /// In en, this message translates to:
  /// **'Witr supplication'**
  String get qiyamSupplicationWitr;

  /// No description provided for @qiyamSupplicationQunut.
  ///
  /// In en, this message translates to:
  /// **'Qunut'**
  String get qiyamSupplicationQunut;

  /// No description provided for @qiyamShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get qiyamShowAll;

  /// No description provided for @qiyamShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get qiyamShowLess;

  /// No description provided for @qiyamPickTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a time'**
  String get qiyamPickTime;

  /// No description provided for @qiyamTimeOutsideWindow.
  ///
  /// In en, this message translates to:
  /// **'Pick a time between Isha ({isha}) and Fajr ({fajr}).'**
  String qiyamTimeOutsideWindow(String isha, String fajr);

  /// No description provided for @qiyamEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'The end time comes after the start time.'**
  String get qiyamEndAfterStart;

  /// No description provided for @qiyamStartBeforeEnd.
  ///
  /// In en, this message translates to:
  /// **'The start time comes before the end time.'**
  String get qiyamStartBeforeEnd;

  /// No description provided for @qiyamNightDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Night details'**
  String get qiyamNightDetailsTitle;

  /// No description provided for @qiyamDetailStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get qiyamDetailStatus;

  /// No description provided for @qiyamDetailWitr.
  ///
  /// In en, this message translates to:
  /// **'Witr'**
  String get qiyamDetailWitr;

  /// No description provided for @qiyamDetailPrayed.
  ///
  /// In en, this message translates to:
  /// **'Prayed'**
  String get qiyamDetailPrayed;

  /// No description provided for @qiyamDetailNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get qiyamDetailNo;

  /// No description provided for @qiyamClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get qiyamClose;

  /// No description provided for @qiyamNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note'**
  String get qiyamNoNote;

  /// No description provided for @qiyamConflictBack.
  ///
  /// In en, this message translates to:
  /// **'Back to Qiyam'**
  String get qiyamConflictBack;

  /// No description provided for @qiyamConflictTonight.
  ///
  /// In en, this message translates to:
  /// **'Qiyam · Tonight'**
  String get qiyamConflictTonight;

  /// No description provided for @qiyamConflictNight.
  ///
  /// In en, this message translates to:
  /// **'Qiyam · {date}'**
  String qiyamConflictNight(String date);

  /// No description provided for @qiyamConflictAnswerYes.
  ///
  /// In en, this message translates to:
  /// **'Yes · {count} rak’ahs'**
  String qiyamConflictAnswerYes(int count);

  /// No description provided for @qiyamConflictAnswerYesWitr.
  ///
  /// In en, this message translates to:
  /// **'Yes · {count} rak’ahs · with Witr'**
  String qiyamConflictAnswerYesWitr(int count);

  /// No description provided for @adhkarConflicts.
  ///
  /// In en, this message translates to:
  /// **'Sync differences'**
  String get adhkarConflicts;

  /// No description provided for @adhkarConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Active version'**
  String get adhkarConflictActive;

  /// No description provided for @adhkarConflictRetained.
  ///
  /// In en, this message translates to:
  /// **'Saved version'**
  String get adhkarConflictRetained;

  /// No description provided for @adhkarConflictReadOnly.
  ///
  /// In en, this message translates to:
  /// **'View only; there is no action to take.'**
  String get adhkarConflictReadOnly;

  /// No description provided for @adhkarConflictCount.
  ///
  /// In en, this message translates to:
  /// **'Count: {count}'**
  String adhkarConflictCount(int count);

  /// No description provided for @qiyamConflicts.
  ///
  /// In en, this message translates to:
  /// **'Sync differences'**
  String get qiyamConflicts;

  /// No description provided for @qiyamConflictActive.
  ///
  /// In en, this message translates to:
  /// **'Active version'**
  String get qiyamConflictActive;

  /// No description provided for @qiyamConflictRetained.
  ///
  /// In en, this message translates to:
  /// **'Saved version'**
  String get qiyamConflictRetained;

  /// No description provided for @qiyamConflictReadOnly.
  ///
  /// In en, this message translates to:
  /// **'View only; there is no action to take.'**
  String get qiyamConflictReadOnly;

  /// No description provided for @adhkarConflictListMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning adhkar'**
  String get adhkarConflictListMorning;

  /// No description provided for @adhkarConflictListEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening adhkar'**
  String get adhkarConflictListEvening;

  /// No description provided for @myAdhkarConflictGroup.
  ///
  /// In en, this message translates to:
  /// **'My adhkar · Group'**
  String get myAdhkarConflictGroup;

  /// No description provided for @myAdhkarConflictEntry.
  ///
  /// In en, this message translates to:
  /// **'My adhkar · Dhikr'**
  String get myAdhkarConflictEntry;

  /// No description provided for @myAdhkarConflictDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get myAdhkarConflictDeleted;

  /// No description provided for @adhkarConflictItem.
  ///
  /// In en, this message translates to:
  /// **'Dhikr {position}'**
  String adhkarConflictItem(int position);

  /// No description provided for @worldHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get worldHome;

  /// No description provided for @worldAchieve.
  ///
  /// In en, this message translates to:
  /// **'Achieve'**
  String get worldAchieve;

  /// No description provided for @worldSerenity.
  ///
  /// In en, this message translates to:
  /// **'Serenity'**
  String get worldSerenity;

  /// No description provided for @worldBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get worldBalance;

  /// No description provided for @worldWellbeing.
  ///
  /// In en, this message translates to:
  /// **'Wellbeing'**
  String get worldWellbeing;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabTasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tabTasks;

  /// No description provided for @tabMatrix.
  ///
  /// In en, this message translates to:
  /// **'Matrix'**
  String get tabMatrix;

  /// No description provided for @tabHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get tabHabits;

  /// No description provided for @tabMindMaps.
  ///
  /// In en, this message translates to:
  /// **'Maps'**
  String get tabMindMaps;

  /// No description provided for @tabFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get tabFocus;

  /// No description provided for @tabTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get tabTimes;

  /// No description provided for @tabAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get tabAdhkar;

  /// No description provided for @tabQiyam.
  ///
  /// In en, this message translates to:
  /// **'Qiyam'**
  String get tabQiyam;

  /// No description provided for @tabQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get tabQuran;

  /// No description provided for @tabCounters.
  ///
  /// In en, this message translates to:
  /// **'Counters'**
  String get tabCounters;

  /// No description provided for @frameCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse side bar'**
  String get frameCollapse;

  /// No description provided for @frameExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand side bar'**
  String get frameExpand;

  /// No description provided for @framePoints.
  ///
  /// In en, this message translates to:
  /// **'Your total points'**
  String get framePoints;

  /// No description provided for @frameWellbeingLater.
  ///
  /// In en, this message translates to:
  /// **'Wellbeing · later'**
  String get frameWellbeingLater;

  /// No description provided for @frameChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your account'**
  String get frameChecking;

  /// No description provided for @frameNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find this page'**
  String get frameNotFoundTitle;

  /// No description provided for @frameNotFoundBody.
  ///
  /// In en, this message translates to:
  /// **'It may have moved or no longer exists.'**
  String get frameNotFoundBody;

  /// No description provided for @frameBackHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get frameBackHome;

  /// No description provided for @soonQuranTitle.
  ///
  /// In en, this message translates to:
  /// **'Quran is coming soon'**
  String get soonQuranTitle;

  /// No description provided for @soonQuranBody.
  ///
  /// In en, this message translates to:
  /// **'Quran reading and your daily portion in one place. Nothing to do here yet.'**
  String get soonQuranBody;

  /// No description provided for @soonCountersTitle.
  ///
  /// In en, this message translates to:
  /// **'Counters are coming soon'**
  String get soonCountersTitle;

  /// No description provided for @soonCountersBody.
  ///
  /// In en, this message translates to:
  /// **'Tasbih and free dhikr counters. Nothing to do here yet.'**
  String get soonCountersBody;

  /// No description provided for @soonBalanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Balance is coming soon'**
  String get soonBalanceTitle;

  /// No description provided for @soonBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'Expenses, income and budgets in one place. Nothing to do here yet.'**
  String get soonBalanceBody;

  /// No description provided for @soonTrialTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get soonTrialTitle;

  /// No description provided for @soonTrialBody.
  ///
  /// In en, this message translates to:
  /// **'This part opens in a coming version. Try the “Achieve” world for now.'**
  String get soonTrialBody;

  /// No description provided for @overviewGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get overviewGreetingMorning;

  /// No description provided for @overviewGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get overviewGreetingEvening;

  /// No description provided for @overviewDatePattern.
  ///
  /// In en, this message translates to:
  /// **'EEEE, d MMMM'**
  String get overviewDatePattern;

  /// No description provided for @overviewTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s tasks'**
  String get overviewTodayTitle;

  /// No description provided for @overviewLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the overview'**
  String get overviewLoading;

  /// No description provided for @overviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The overview could not load'**
  String get overviewLoadFailed;

  /// No description provided for @overviewLoadFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get overviewLoadFailedBody;

  /// No description provided for @overviewRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get overviewRetry;

  /// No description provided for @overviewBriefNewUser.
  ///
  /// In en, this message translates to:
  /// **'Welcome. Once you add your first task or habit, this page will show what is on you today and the numbers of your work.'**
  String get overviewBriefNewUser;

  /// No description provided for @overviewBriefNothingToday.
  ///
  /// In en, this message translates to:
  /// **'Nothing is on you today.'**
  String get overviewBriefNothingToday;

  /// No description provided for @overviewBriefAllDone.
  ///
  /// In en, this message translates to:
  /// **'You finished everything for today.'**
  String get overviewBriefAllDone;

  /// No description provided for @overviewBriefDeadlinesOnly.
  ///
  /// In en, this message translates to:
  /// **'No tasks today, and some deadlines are close.'**
  String get overviewBriefDeadlinesOnly;

  /// No description provided for @overviewBriefTasksAndHabits.
  ///
  /// In en, this message translates to:
  /// **'You have {tasks} and {habits} to do today.'**
  String overviewBriefTasksAndHabits(String tasks, String habits);

  /// No description provided for @overviewBriefTasksOnly.
  ///
  /// In en, this message translates to:
  /// **'You have {tasks} to do today.'**
  String overviewBriefTasksOnly(String tasks);

  /// No description provided for @overviewBriefHabitsOnly.
  ///
  /// In en, this message translates to:
  /// **'You have {habits} to do today.'**
  String overviewBriefHabitsOnly(String habits);

  /// No description provided for @overviewBriefNextAppointment.
  ///
  /// In en, this message translates to:
  /// **'Next appointment: {title} {time}.'**
  String overviewBriefNextAppointment(String title, String time);

  /// No description provided for @overviewBriefLateYesterday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task is late from yesterday.} other{{count} tasks are late from yesterday.}}'**
  String overviewBriefLateYesterday(int count);

  /// No description provided for @overviewBriefLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task is late.} other{{count} tasks are late.}}'**
  String overviewBriefLate(int count);

  /// No description provided for @overviewProgressFraction.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String overviewProgressFraction(int done, int total);

  /// No description provided for @overviewProgressSemantics.
  ///
  /// In en, this message translates to:
  /// **'Today’s progress: {done} of {total}, {percent}%'**
  String overviewProgressSemantics(int done, int total, int percent);

  /// No description provided for @overviewPluralTasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task} other{{count} tasks}}'**
  String overviewPluralTasks(int count);

  /// No description provided for @overviewPluralHabits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 habit} other{{count} habits}}'**
  String overviewPluralHabits(int count);

  /// No description provided for @overviewPluralDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String overviewPluralDays(int count);

  /// No description provided for @overviewPluralDaysGenitive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String overviewPluralDaysGenitive(int count);

  /// No description provided for @overviewPluralPoints.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 point} other{{count} points}}'**
  String overviewPluralPoints(int count);

  /// No description provided for @overviewPluralSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String overviewPluralSessions(int count);

  /// No description provided for @overviewPluralHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String overviewPluralHours(int count);

  /// No description provided for @overviewPluralMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String overviewPluralMinutes(int count);

  /// No description provided for @overviewOnYouToday.
  ///
  /// In en, this message translates to:
  /// **'On you today'**
  String get overviewOnYouToday;

  /// No description provided for @overviewGroupLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get overviewGroupLate;

  /// No description provided for @overviewGroupHabitsLeft.
  ///
  /// In en, this message translates to:
  /// **'Habits left'**
  String get overviewGroupHabitsLeft;

  /// No description provided for @overviewGroupDeadlines.
  ///
  /// In en, this message translates to:
  /// **'Coming deadlines'**
  String get overviewGroupDeadlines;

  /// No description provided for @overviewMoreRows.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String overviewMoreRows(int count);

  /// No description provided for @overviewMoreRowsSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count} more, opens the page'**
  String overviewMoreRowsSemantics(int count);

  /// No description provided for @overviewLateDays.
  ///
  /// In en, this message translates to:
  /// **'Late {days}'**
  String overviewLateDays(String days);

  /// No description provided for @overviewDueToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get overviewDueToday;

  /// No description provided for @overviewDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get overviewDueTomorrow;

  /// No description provided for @overviewDueInTwoDays.
  ///
  /// In en, this message translates to:
  /// **'In 2 days'**
  String get overviewDueInTwoDays;

  /// No description provided for @overviewDueInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days}'**
  String overviewDueInDays(String days);

  /// No description provided for @overviewTaskDeadline.
  ///
  /// In en, this message translates to:
  /// **'Due: {when}'**
  String overviewTaskDeadline(String when);

  /// No description provided for @overviewTaskDeadlineToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String overviewTaskDeadlineToday(String time);

  /// No description provided for @overviewHabitNotLogged.
  ///
  /// In en, this message translates to:
  /// **'Not logged yet'**
  String get overviewHabitNotLogged;

  /// No description provided for @overviewAllDoneBoth.
  ///
  /// In en, this message translates to:
  /// **'Done today: {tasks} and {habits}.'**
  String overviewAllDoneBoth(String tasks, String habits);

  /// No description provided for @overviewAllDoneTasksOnly.
  ///
  /// In en, this message translates to:
  /// **'Done today: {tasks}.'**
  String overviewAllDoneTasksOnly(String tasks);

  /// No description provided for @overviewAllDoneHabitsOnly.
  ///
  /// In en, this message translates to:
  /// **'Done today: {habits}.'**
  String overviewAllDoneHabitsOnly(String habits);

  /// No description provided for @overviewQuietDay.
  ///
  /// In en, this message translates to:
  /// **'A quiet day. No tasks, habits or close deadlines.'**
  String get overviewQuietDay;

  /// No description provided for @overviewNewTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Here you will find late items, today’s tasks, habits left and close deadlines, ordered by time and priority.'**
  String get overviewNewTodayBody;

  /// No description provided for @overviewNumbersTitle.
  ///
  /// In en, this message translates to:
  /// **'Your numbers'**
  String get overviewNumbersTitle;

  /// No description provided for @overviewNewNumbersBody.
  ///
  /// In en, this message translates to:
  /// **'After your first day of work this will show tasks done, focus time, habits and points, with the last 7 days.'**
  String get overviewNewNumbersBody;

  /// No description provided for @overviewCardTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Tasks done'**
  String get overviewCardTasksTitle;

  /// No description provided for @overviewCardTasksSub.
  ///
  /// In en, this message translates to:
  /// **'Today’s tasks'**
  String get overviewCardTasksSub;

  /// No description provided for @overviewCardTasksNone.
  ///
  /// In en, this message translates to:
  /// **'No tasks today'**
  String get overviewCardTasksNone;

  /// No description provided for @overviewCardFocusTitle.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get overviewCardFocusTitle;

  /// No description provided for @overviewCardFocusNone.
  ///
  /// In en, this message translates to:
  /// **'No sessions today'**
  String get overviewCardFocusNone;

  /// No description provided for @overviewCardHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get overviewCardHabitsTitle;

  /// No description provided for @overviewCardHabitsCommitment.
  ///
  /// In en, this message translates to:
  /// **'Today’s commitment {percent}%'**
  String overviewCardHabitsCommitment(int percent);

  /// No description provided for @overviewCardHabitsNone.
  ///
  /// In en, this message translates to:
  /// **'No habits today'**
  String get overviewCardHabitsNone;

  /// No description provided for @overviewCardHabitsStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest streak: {days}'**
  String overviewCardHabitsStreak(String days);

  /// No description provided for @overviewCardHabitsAvg.
  ///
  /// In en, this message translates to:
  /// **'Average commitment: {percent}%'**
  String overviewCardHabitsAvg(int percent);

  /// No description provided for @overviewCardXpTitle.
  ///
  /// In en, this message translates to:
  /// **'XP points'**
  String get overviewCardXpTitle;

  /// No description provided for @overviewCardXpUnit.
  ///
  /// In en, this message translates to:
  /// **'pts'**
  String get overviewCardXpUnit;

  /// No description provided for @overviewCardXpToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get overviewCardXpToday;

  /// No description provided for @overviewCardXpNone.
  ///
  /// In en, this message translates to:
  /// **'No points today'**
  String get overviewCardXpNone;

  /// No description provided for @overviewUnitOfTotal.
  ///
  /// In en, this message translates to:
  /// **'of {total}'**
  String overviewUnitOfTotal(int total);

  /// No description provided for @overviewHoursShort.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get overviewHoursShort;

  /// No description provided for @overviewMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get overviewMinutesShort;

  /// No description provided for @overviewDurationPair.
  ///
  /// In en, this message translates to:
  /// **'{hours} {minutes}'**
  String overviewDurationPair(String hours, String minutes);

  /// No description provided for @overviewWeekReadout.
  ///
  /// In en, this message translates to:
  /// **'This week: {value}'**
  String overviewWeekReadout(String value);

  /// No description provided for @overviewDayReadout.
  ///
  /// In en, this message translates to:
  /// **'{weekday}: {value}'**
  String overviewDayReadout(String weekday, String value);

  /// No description provided for @overviewBarTodayMarker.
  ///
  /// In en, this message translates to:
  /// **'{weekday} (today)'**
  String overviewBarTodayMarker(String weekday);

  /// No description provided for @overviewBarNoData.
  ///
  /// In en, this message translates to:
  /// **'no data'**
  String get overviewBarNoData;

  /// No description provided for @overviewDeltaFirstTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'The comparison appears after two weeks of work'**
  String get overviewDeltaFirstTwoWeeks;

  /// No description provided for @overviewDeltaSame.
  ///
  /// In en, this message translates to:
  /// **'Same as the previous week'**
  String get overviewDeltaSame;

  /// No description provided for @overviewDeltaMore.
  ///
  /// In en, this message translates to:
  /// **'More by {value} than the previous week'**
  String overviewDeltaMore(String value);

  /// No description provided for @overviewDeltaLess.
  ///
  /// In en, this message translates to:
  /// **'Less by {value} than the previous week'**
  String overviewDeltaLess(String value);

  /// No description provided for @overviewDeltaHigherPercent.
  ///
  /// In en, this message translates to:
  /// **'Higher by {percent}% than the previous week'**
  String overviewDeltaHigherPercent(int percent);

  /// No description provided for @overviewDeltaLowerPercent.
  ///
  /// In en, this message translates to:
  /// **'Lower by {percent}% than the previous week'**
  String overviewDeltaLowerPercent(int percent);

  /// No description provided for @overviewWeekdayShortMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get overviewWeekdayShortMon;

  /// No description provided for @overviewWeekdayShortTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get overviewWeekdayShortTue;

  /// No description provided for @overviewWeekdayShortWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get overviewWeekdayShortWed;

  /// No description provided for @overviewWeekdayShortThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get overviewWeekdayShortThu;

  /// No description provided for @overviewWeekdayShortFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get overviewWeekdayShortFri;

  /// No description provided for @overviewWeekdayShortSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get overviewWeekdayShortSat;

  /// No description provided for @overviewWeekdayShortSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get overviewWeekdayShortSun;

  /// No description provided for @overviewAchievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your week’s achievements'**
  String get overviewAchievementsTitle;

  /// No description provided for @overviewNewAchievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your achievements'**
  String get overviewNewAchievementsTitle;

  /// No description provided for @overviewNewAchievementsBody.
  ///
  /// In en, this message translates to:
  /// **'Your best day, longest streak, finished project and most focused task, only when they are true.'**
  String get overviewNewAchievementsBody;

  /// No description provided for @overviewAchBestDay.
  ///
  /// In en, this message translates to:
  /// **'Best day this week: {weekday}, {tasks} done.'**
  String overviewAchBestDay(String weekday, String tasks);

  /// No description provided for @overviewAchStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest habit streak: {habit}, {days} in a row.'**
  String overviewAchStreak(String habit, String days);

  /// No description provided for @overviewAchProject.
  ///
  /// In en, this message translates to:
  /// **'You finished the project “{project}” this week.'**
  String overviewAchProject(String project);

  /// No description provided for @overviewAchFocus.
  ///
  /// In en, this message translates to:
  /// **'Most focused task: {task}, {duration}.'**
  String overviewAchFocus(String task, String duration);

  /// No description provided for @overviewProjectsTitle.
  ///
  /// In en, this message translates to:
  /// **'Projects in progress'**
  String get overviewProjectsTitle;

  /// No description provided for @overviewProjectNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String overviewProjectNext(String title);

  /// No description provided for @overviewProjectsAll.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get overviewProjectsAll;

  /// No description provided for @introClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get introClose;

  /// No description provided for @introSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introNext;

  /// No description provided for @introPrev.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get introPrev;

  /// No description provided for @introStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get introStart;

  /// No description provided for @introGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get introGotIt;

  /// No description provided for @introNever.
  ///
  /// In en, this message translates to:
  /// **'Don’t show this again'**
  String get introNever;

  /// No description provided for @introStepText.
  ///
  /// In en, this message translates to:
  /// **'{i} of {n}'**
  String introStepText(int i, int n);

  /// No description provided for @introStepLabel.
  ///
  /// In en, this message translates to:
  /// **'Step {i} of {n}'**
  String introStepLabel(int i, int n);

  /// No description provided for @introSoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get introSoon;

  /// No description provided for @introAchieveWelcome1Title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Achieve'**
  String get introAchieveWelcome1Title;

  /// No description provided for @introAchieveWelcome1Line.
  ///
  /// In en, this message translates to:
  /// **'A calm place for your tasks, projects, habits and big ideas. Here it is in a minute.'**
  String get introAchieveWelcome1Line;

  /// No description provided for @introAchieveWelcome2Title.
  ///
  /// In en, this message translates to:
  /// **'The idea of Achieve'**
  String get introAchieveWelcome2Title;

  /// No description provided for @introAchieveWelcome2Line.
  ///
  /// In en, this message translates to:
  /// **'We turn what you want into small steps, and watch them grow day by day.'**
  String get introAchieveWelcome2Line;

  /// No description provided for @introAchieveLineOverview.
  ///
  /// In en, this message translates to:
  /// **'Your daily secretary: what is on you today, your numbers, and what you achieved this week.'**
  String get introAchieveLineOverview;

  /// No description provided for @introAchieveLineTasks.
  ///
  /// In en, this message translates to:
  /// **'Two parts: “Tasks” for things done once, and “Projects” for bigger goals.'**
  String get introAchieveLineTasks;

  /// No description provided for @introAchieveLineMatrix.
  ///
  /// In en, this message translates to:
  /// **'We tell the important from the urgent, for your tasks and your projects\' tasks.'**
  String get introAchieveLineMatrix;

  /// No description provided for @introAchieveLineHabits.
  ///
  /// In en, this message translates to:
  /// **'We build the small things that repeat.'**
  String get introAchieveLineHabits;

  /// No description provided for @introAchieveLineMaps.
  ///
  /// In en, this message translates to:
  /// **'We open a big idea into branches and tasks, and turn it into a project.'**
  String get introAchieveLineMaps;

  /// No description provided for @introAchieveLineFocus.
  ///
  /// In en, this message translates to:
  /// **'Short, distraction-free sessions with breaks.'**
  String get introAchieveLineFocus;

  /// No description provided for @introAchieveWelcome3Title.
  ///
  /// In en, this message translates to:
  /// **'We introduce, then step aside'**
  String get introAchieveWelcome3Title;

  /// No description provided for @introAchieveWelcome3Line.
  ///
  /// In en, this message translates to:
  /// **'Each new part introduces itself in two sentences.'**
  String get introAchieveWelcome3Line;

  /// No description provided for @introPromiseLabel.
  ///
  /// In en, this message translates to:
  /// **'Promise'**
  String get introPromiseLabel;

  /// No description provided for @introAchieveWelcome3Promise.
  ///
  /// In en, this message translates to:
  /// **'Choose “Don’t show this again” and this intro won’t appear again.'**
  String get introAchieveWelcome3Promise;

  /// No description provided for @introTasksLead.
  ///
  /// In en, this message translates to:
  /// **'There are two parts at the top: “Tasks” and “Projects”.'**
  String get introTasksLead;

  /// No description provided for @introTasksPoint1.
  ///
  /// In en, this message translates to:
  /// **'“Tasks”: each task is one thing to get done. It takes one line to add and has no steps.'**
  String get introTasksPoint1;

  /// No description provided for @introTasksPoint2.
  ///
  /// In en, this message translates to:
  /// **'“Projects”: a bigger goal with branches and tasks that fills up as you finish them. A project can have a map if you want one.'**
  String get introTasksPoint2;

  /// No description provided for @introTasksPoint3.
  ///
  /// In en, this message translates to:
  /// **'Dated project tasks show in Today and the matrix with their project\'s name, and earn points the first time you complete them.'**
  String get introTasksPoint3;

  /// No description provided for @introMatrixLead.
  ///
  /// In en, this message translates to:
  /// **'Here we tell the important from the urgent.'**
  String get introMatrixLead;

  /// No description provided for @introMatrixPoint1.
  ///
  /// In en, this message translates to:
  /// **'Four quadrants: “Do first”, “Plan”, “Delegate” and “Ignore”.'**
  String get introMatrixPoint1;

  /// No description provided for @introMatrixPoint2.
  ///
  /// In en, this message translates to:
  /// **'A task moves between quadrants by dragging as its priority changes. On a phone, open a quadrant to see its tasks.'**
  String get introMatrixPoint2;

  /// No description provided for @introMatrixPoint3.
  ///
  /// In en, this message translates to:
  /// **'Dated project tasks show here with their project\'s name, and you can add a task right inside any quadrant.'**
  String get introMatrixPoint3;

  /// No description provided for @introHabitsLead.
  ///
  /// In en, this message translates to:
  /// **'Here we build the small things that repeat.'**
  String get introHabitsLead;

  /// No description provided for @introHabitsPoint1.
  ///
  /// In en, this message translates to:
  /// **'Each habit has its days and a daily target: once, or a count.'**
  String get introHabitsPoint1;

  /// No description provided for @introHabitsPoint2.
  ///
  /// In en, this message translates to:
  /// **'Today’s progress is logged with one tap, or “+1” for a counter.'**
  String get introHabitsPoint2;

  /// No description provided for @introHabitsPoint3.
  ///
  /// In en, this message translates to:
  /// **'Each habit’s streak and its last five weeks appear in its sheet.'**
  String get introHabitsPoint3;

  /// No description provided for @introMapsLead.
  ///
  /// In en, this message translates to:
  /// **'Here a big idea branches into smaller ones.'**
  String get introMapsLead;

  /// No description provided for @introMapsPoint1.
  ///
  /// In en, this message translates to:
  /// **'Every map starts from a central idea, and each kind has its own shape: main idea, branch, task and note.'**
  String get introMapsPoint1;

  /// No description provided for @introMapsPoint2.
  ///
  /// In en, this message translates to:
  /// **'Ideas are added with the “+” beside them. Nothing branches from a task, and it takes one note only.'**
  String get introMapsPoint2;

  /// No description provided for @introMapsPoint3.
  ///
  /// In en, this message translates to:
  /// **'Turn a map into a project to give its tasks a priority and dates, and a change in one shows in the other.'**
  String get introMapsPoint3;

  /// No description provided for @introFocusLead.
  ///
  /// In en, this message translates to:
  /// **'Work on one thing at a time, in short sessions with breaks between.'**
  String get introFocusLead;

  /// No description provided for @introFocusPoint1.
  ///
  /// In en, this message translates to:
  /// **'Pick 25/5 or 50/10, or adjust the minutes yourself.'**
  String get introFocusPoint1;

  /// No description provided for @introFocusPoint2.
  ///
  /// In en, this message translates to:
  /// **'Link the session to an open task, even one inside a project, or start without one.'**
  String get introFocusPoint2;

  /// No description provided for @introFocusPoint3.
  ///
  /// In en, this message translates to:
  /// **'Each completed session earns points by its length, up to 120 points a day.'**
  String get introFocusPoint3;

  /// No description provided for @introReplayTitle.
  ///
  /// In en, this message translates to:
  /// **'Show intros again'**
  String get introReplayTitle;

  /// No description provided for @introReplayHelp.
  ///
  /// In en, this message translates to:
  /// **'All intros will show again when you enter each world and tab.'**
  String get introReplayHelp;

  /// No description provided for @introReplayToast.
  ///
  /// In en, this message translates to:
  /// **'Intros will show again'**
  String get introReplayToast;

  /// No description provided for @focusModeFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focusModeFocus;

  /// No description provided for @focusModeShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get focusModeShortBreak;

  /// No description provided for @focusModeLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get focusModeLongBreak;

  /// No description provided for @focusModeGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Timer mode'**
  String get focusModeGroupLabel;

  /// No description provided for @focusTimerLabel.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get focusTimerLabel;

  /// No description provided for @focusStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get focusStart;

  /// No description provided for @focusPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get focusPause;

  /// No description provided for @focusResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get focusResume;

  /// No description provided for @focusReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get focusReset;

  /// No description provided for @focusSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get focusSkip;

  /// No description provided for @focusMinusMinute.
  ///
  /// In en, this message translates to:
  /// **'Subtract one minute'**
  String get focusMinusMinute;

  /// No description provided for @focusPlusMinute.
  ///
  /// In en, this message translates to:
  /// **'Add one minute'**
  String get focusPlusMinute;

  /// No description provided for @focusMinuteShort.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get focusMinuteShort;

  /// No description provided for @focusPausedMark.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get focusPausedMark;

  /// No description provided for @focusChimeOn.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get focusChimeOn;

  /// No description provided for @focusChimeOff.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get focusChimeOff;

  /// No description provided for @focusChimeOnLabel.
  ///
  /// In en, this message translates to:
  /// **'End chime: on'**
  String get focusChimeOnLabel;

  /// No description provided for @focusChimeOffLabel.
  ///
  /// In en, this message translates to:
  /// **'End chime: muted'**
  String get focusChimeOffLabel;

  /// No description provided for @focusPresetLabel.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get focusPresetLabel;

  /// No description provided for @focusPreset25.
  ///
  /// In en, this message translates to:
  /// **'25/5'**
  String get focusPreset25;

  /// No description provided for @focusPreset50.
  ///
  /// In en, this message translates to:
  /// **'50/10'**
  String get focusPreset50;

  /// No description provided for @focusPresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get focusPresetCustom;

  /// No description provided for @focusSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Session settings'**
  String get focusSettingsLabel;

  /// No description provided for @focusLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get focusLoading;

  /// No description provided for @focusLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your sessions. Try again.'**
  String get focusLoadError;

  /// No description provided for @focusRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get focusRetry;

  /// No description provided for @focusSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get focusSaveFailed;

  /// No description provided for @focusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Focus session complete · +{xp, plural, =1{1 point} other{{xp} points}}'**
  String focusCompleted(int xp);

  /// No description provided for @focusCompletedCapped.
  ///
  /// In en, this message translates to:
  /// **'Focus session complete · you reached today’s Focus points limit'**
  String get focusCompletedCapped;

  /// No description provided for @focusBreakFinished.
  ///
  /// In en, this message translates to:
  /// **'Break finished'**
  String get focusBreakFinished;

  /// No description provided for @focusSemanticsRemaining.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute left} other{{minutes} minutes left}}'**
  String focusSemanticsRemaining(int minutes);

  /// No description provided for @focusSemanticsUnderMinute.
  ///
  /// In en, this message translates to:
  /// **'Less than a minute left'**
  String get focusSemanticsUnderMinute;

  /// No description provided for @focusRemainingUnderMinuteInline.
  ///
  /// In en, this message translates to:
  /// **'less than a minute left'**
  String get focusRemainingUnderMinuteInline;

  /// No description provided for @focusSemanticsCountdown.
  ///
  /// In en, this message translates to:
  /// **'{mode} · {remaining}'**
  String focusSemanticsCountdown(String mode, String remaining);

  /// No description provided for @focusAnnounceStarted.
  ///
  /// In en, this message translates to:
  /// **'{mode, select, focus{Focus session started} shortBreak{Short break started} other{Long break started}} · {minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String focusAnnounceStarted(String mode, int minutes);

  /// No description provided for @focusAnnouncePaused.
  ///
  /// In en, this message translates to:
  /// **'Timer paused, {remaining}'**
  String focusAnnouncePaused(String remaining);

  /// No description provided for @focusAnnounceResumed.
  ///
  /// In en, this message translates to:
  /// **'Timer resumed, {remaining}'**
  String focusAnnounceResumed(String remaining);

  /// No description provided for @focusAnnounceModeChanged.
  ///
  /// In en, this message translates to:
  /// **'{mode, select, focus{Focus} shortBreak{Short break} other{Long break}} selected, {minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String focusAnnounceModeChanged(String mode, int minutes);

  /// No description provided for @focusTaskLabel.
  ///
  /// In en, this message translates to:
  /// **'Linked task'**
  String get focusTaskLabel;

  /// No description provided for @focusNoTask.
  ///
  /// In en, this message translates to:
  /// **'No task'**
  String get focusNoTask;

  /// No description provided for @focusNoOpenTasks.
  ///
  /// In en, this message translates to:
  /// **'No open tasks'**
  String get focusNoOpenTasks;

  /// No description provided for @focusNoOpenTasksHint.
  ///
  /// In en, this message translates to:
  /// **'Add a task in Tasks and it will show up here to link to a focus session.'**
  String get focusNoOpenTasksHint;

  /// No description provided for @focusTaskPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a task'**
  String get focusTaskPickerTitle;

  /// No description provided for @focusSessionOf.
  ///
  /// In en, this message translates to:
  /// **'Session {current} of {total}'**
  String focusSessionOf(int current, int total);

  /// No description provided for @focusSessionsAllDone.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{Session done} other{All {total} sessions done}}'**
  String focusSessionsAllDone(int total);

  /// No description provided for @focusClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get focusClose;

  /// No description provided for @focusTaskToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get focusTaskToday;

  /// No description provided for @focusTaskTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get focusTaskTomorrow;

  /// No description provided for @focusStatsLabel.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get focusStatsLabel;

  /// No description provided for @focusStatsSessions.
  ///
  /// In en, this message translates to:
  /// **'sessions'**
  String get focusStatsSessions;

  /// No description provided for @focusStatsMinutes.
  ///
  /// In en, this message translates to:
  /// **'focus minutes'**
  String get focusStatsMinutes;

  /// No description provided for @focusStatsXp.
  ///
  /// In en, this message translates to:
  /// **'Focus points'**
  String get focusStatsXp;

  /// No description provided for @focusHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Completed sessions'**
  String get focusHistoryTitle;

  /// No description provided for @focusMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, one{{minutes} min} other{{minutes} min}}'**
  String focusMinutes(int minutes);

  /// No description provided for @focusXpAwarded.
  ///
  /// In en, this message translates to:
  /// **'{xp, plural, one{+{xp} point} other{+{xp} points}}'**
  String focusXpAwarded(int xp);

  /// No description provided for @focusHistoryYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get focusHistoryYesterday;

  /// No description provided for @focusHistoryDayPattern.
  ///
  /// In en, this message translates to:
  /// **'d MMMM'**
  String get focusHistoryDayPattern;

  /// No description provided for @focusHistoryDayYearPattern.
  ///
  /// In en, this message translates to:
  /// **'d MMMM y'**
  String get focusHistoryDayYearPattern;

  /// No description provided for @focusLoadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more'**
  String get focusLoadingMore;

  /// No description provided for @focusEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The focus sessions you finish will show up here.'**
  String get focusEmptyTitle;

  /// No description provided for @focusEmptyStart.
  ///
  /// In en, this message translates to:
  /// **'Start a focus session'**
  String get focusEmptyStart;

  /// No description provided for @focusHistoryErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Could not load your sessions'**
  String get focusHistoryErrorTitle;

  /// No description provided for @focusHistoryErrorBody.
  ///
  /// In en, this message translates to:
  /// **'The timer still works. Check your connection and try again.'**
  String get focusHistoryErrorBody;

  /// No description provided for @focusNotifyFocusEnded.
  ///
  /// In en, this message translates to:
  /// **'Focus session finished'**
  String get focusNotifyFocusEnded;

  /// No description provided for @focusNotifyBreakEnded.
  ///
  /// In en, this message translates to:
  /// **'Break finished'**
  String get focusNotifyBreakEnded;

  /// No description provided for @focusFloatingTimer.
  ///
  /// In en, this message translates to:
  /// **'Show the timer over pages'**
  String get focusFloatingTimer;

  /// No description provided for @focusFloatingTimerHint.
  ///
  /// In en, this message translates to:
  /// **'A small timer stays in the page corner during a session.'**
  String get focusFloatingTimerHint;

  /// No description provided for @focusFloatingSemantics.
  ///
  /// In en, this message translates to:
  /// **'{mode} · {time} left. Open Focus'**
  String focusFloatingSemantics(String mode, String time);

  /// No description provided for @focusFloatingSemanticsPaused.
  ///
  /// In en, this message translates to:
  /// **'{mode} · paused, {time} left. Open Focus'**
  String focusFloatingSemanticsPaused(String mode, String time);

  /// No description provided for @focusCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom lengths'**
  String get focusCustomTitle;

  /// No description provided for @focusCustomLead.
  ///
  /// In en, this message translates to:
  /// **'Choose each mode’s length in minutes.'**
  String get focusCustomLead;

  /// No description provided for @focusCustomUnit.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get focusCustomUnit;

  /// No description provided for @focusCustomRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 180'**
  String get focusCustomRangeError;

  /// No description provided for @focusCustomStopNote.
  ///
  /// In en, this message translates to:
  /// **'The current timer will stop when you save.'**
  String get focusCustomStopNote;

  /// No description provided for @focusCustomSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get focusCustomSave;

  /// No description provided for @focusCustomCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get focusCustomCancel;

  /// No description provided for @focusCustomMinus.
  ///
  /// In en, this message translates to:
  /// **'Subtract one minute · {mode}'**
  String focusCustomMinus(String mode);

  /// No description provided for @focusCustomPlus.
  ///
  /// In en, this message translates to:
  /// **'Add one minute · {mode}'**
  String focusCustomPlus(String mode);

  /// No description provided for @focusCustomFieldSemantics.
  ///
  /// In en, this message translates to:
  /// **'{mode}, {minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String focusCustomFieldSemantics(String mode, int minutes);

  /// No description provided for @focusPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Task focus setup'**
  String get focusPlanTitle;

  /// No description provided for @focusPlanLead.
  ///
  /// In en, this message translates to:
  /// **'Choose the session and break lengths for this task.'**
  String get focusPlanLead;

  /// No description provided for @focusPlanEvery.
  ///
  /// In en, this message translates to:
  /// **'Long break after every … sessions'**
  String get focusPlanEvery;

  /// No description provided for @focusPlanFocusRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to {max}'**
  String focusPlanFocusRangeError(int max);

  /// No description provided for @focusPlanEveryRangeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 2 to 8'**
  String get focusPlanEveryRangeError;

  /// No description provided for @focusPlanEveryMinus.
  ///
  /// In en, this message translates to:
  /// **'Decrease the sessions before the long break'**
  String get focusPlanEveryMinus;

  /// No description provided for @focusPlanEveryPlus.
  ///
  /// In en, this message translates to:
  /// **'Increase the sessions before the long break'**
  String get focusPlanEveryPlus;

  /// No description provided for @focusPlanEverySemantics.
  ///
  /// In en, this message translates to:
  /// **'Long break after every {count} sessions'**
  String focusPlanEverySemantics(int count);

  /// No description provided for @focusPlanEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit setup'**
  String get focusPlanEdit;

  /// No description provided for @focusPlanSummary.
  ///
  /// In en, this message translates to:
  /// **'Focus {focus} min · break {short} min · long {long} min every {every} sessions'**
  String focusPlanSummary(int focus, int short, int long, int every);

  /// No description provided for @focusPlanSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the focus setup'**
  String get focusPlanSaveFailed;

  /// No description provided for @focusTaskDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Is the task done?'**
  String get focusTaskDoneTitle;

  /// No description provided for @focusTaskDoneBody.
  ///
  /// In en, this message translates to:
  /// **'You finished the focus time set for “{title}”.'**
  String focusTaskDoneBody(String title);

  /// No description provided for @focusTaskDoneYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, it\'s done'**
  String get focusTaskDoneYes;

  /// No description provided for @focusTaskDoneNo.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get focusTaskDoneNo;

  /// No description provided for @focusTaskDoneCompleted.
  ///
  /// In en, this message translates to:
  /// **'Task completed'**
  String get focusTaskDoneCompleted;

  /// No description provided for @focusTaskDoneFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the task'**
  String get focusTaskDoneFailed;

  /// No description provided for @focusFullscreenEnter.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get focusFullscreenEnter;

  /// No description provided for @focusFullscreenExit.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get focusFullscreenExit;

  /// No description provided for @focusFullscreenEscHint.
  ///
  /// In en, this message translates to:
  /// **'Press Esc to exit'**
  String get focusFullscreenEscHint;

  /// No description provided for @focusFullscreenSemantics.
  ///
  /// In en, this message translates to:
  /// **'{mode}, {time} left'**
  String focusFullscreenSemantics(String mode, String time);

  /// No description provided for @projectsRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get projectsRetry;

  /// No description provided for @projectsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get projectsClose;

  /// No description provided for @projectsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get projectsCancel;

  /// No description provided for @projectsUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get projectsUndo;

  /// No description provided for @projectsListTitle.
  ///
  /// In en, this message translates to:
  /// **'My projects'**
  String get projectsListTitle;

  /// No description provided for @projectsListActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String projectsListActiveCount(int count);

  /// No description provided for @projectsListFinishedHeading.
  ///
  /// In en, this message translates to:
  /// **'Finished projects'**
  String get projectsListFinishedHeading;

  /// No description provided for @projectsListEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No projects yet'**
  String get projectsListEmptyTitle;

  /// No description provided for @projectsListEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A project is a big goal made of parts. Start with your first one.'**
  String get projectsListEmptyBody;

  /// No description provided for @projectsListNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsListNew;

  /// No description provided for @projectsListLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading projects'**
  String get projectsListLoading;

  /// No description provided for @projectsListFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not load projects'**
  String get projectsListFailure;

  /// No description provided for @projectsListFailureBody.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get projectsListFailureBody;

  /// No description provided for @projectsCardFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get projectsCardFinished;

  /// No description provided for @projectsCardLinked.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get projectsCardLinked;

  /// No description provided for @projectsCardNoTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet'**
  String get projectsCardNoTasks;

  /// No description provided for @projectsCardProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String projectsCardProgress(int done, int total);

  /// No description provided for @projectsCardDeadline.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String projectsCardDeadline(String date);

  /// No description provided for @projectsCardOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue · {date}'**
  String projectsCardOverdue(String date);

  /// No description provided for @projectsCardSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}, {done} of {total}'**
  String projectsCardSemantics(String name, int done, int total);

  /// No description provided for @projectsPageBack.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get projectsPageBack;

  /// No description provided for @projectsPageMenu.
  ///
  /// In en, this message translates to:
  /// **'Project options'**
  String get projectsPageMenu;

  /// No description provided for @projectsPageLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the project'**
  String get projectsPageLoading;

  /// No description provided for @projectsPageFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not load the project'**
  String get projectsPageFailure;

  /// No description provided for @projectsPageGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This project is gone'**
  String get projectsPageGoneTitle;

  /// No description provided for @projectsPageGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It was deleted on another device, or belongs to another account.'**
  String get projectsPageGoneBody;

  /// No description provided for @projectsPageGoneBack.
  ///
  /// In en, this message translates to:
  /// **'Back to projects'**
  String get projectsPageGoneBack;

  /// No description provided for @projectsPageEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'The project is empty'**
  String get projectsPageEmptyTitle;

  /// No description provided for @projectsPageEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Start with a task, or a sub-task that gathers tasks.'**
  String get projectsPageEmptyBody;

  /// No description provided for @projectsPageTasksProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =0{no tasks} =1{1 task} other{{total} tasks}}'**
  String projectsPageTasksProgress(int done, int total);

  /// No description provided for @projectsPageFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get projectsPageFinished;

  /// No description provided for @projectsPageProgressSemantics.
  ///
  /// In en, this message translates to:
  /// **'Project progress: {done} of {total}'**
  String projectsPageProgressSemantics(int done, int total);

  /// No description provided for @projectsPageFinishedAnnounce.
  ///
  /// In en, this message translates to:
  /// **'You finished “{name}”'**
  String projectsPageFinishedAnnounce(String name);

  /// No description provided for @projectsMenuEditProject.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectsMenuEditProject;

  /// No description provided for @projectsMenuOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open the map'**
  String get projectsMenuOpenMap;

  /// No description provided for @projectsMenuConvertToMap.
  ///
  /// In en, this message translates to:
  /// **'Turn into a map'**
  String get projectsMenuConvertToMap;

  /// No description provided for @projectsMenuAddNote.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get projectsMenuAddNote;

  /// No description provided for @projectsMenuDeleteProject.
  ///
  /// In en, this message translates to:
  /// **'Delete project'**
  String get projectsMenuDeleteProject;

  /// No description provided for @projectsLinkedMapNote.
  ///
  /// In en, this message translates to:
  /// **'Linked to a map'**
  String get projectsLinkedMapNote;

  /// No description provided for @projectsBranchMenu.
  ///
  /// In en, this message translates to:
  /// **'Sub-task options'**
  String get projectsBranchMenu;

  /// No description provided for @projectsBranchFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get projectsBranchFinished;

  /// No description provided for @projectsBranchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get projectsBranchEmpty;

  /// No description provided for @projectsBranchCount.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String projectsBranchCount(int done, int total);

  /// No description provided for @projectsBranchStateOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get projectsBranchStateOpen;

  /// No description provided for @projectsBranchStateClosed.
  ///
  /// In en, this message translates to:
  /// **'closed'**
  String get projectsBranchStateClosed;

  /// No description provided for @projectsBranchSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}, {done} of {total}, {state}'**
  String projectsBranchSemantics(
    String name,
    int done,
    int total,
    String state,
  );

  /// No description provided for @projectsBranchFinishedAnnounce.
  ///
  /// In en, this message translates to:
  /// **'You finished the sub-task “{name}”'**
  String projectsBranchFinishedAnnounce(String name);

  /// No description provided for @projectsMenuEditBranch.
  ///
  /// In en, this message translates to:
  /// **'Edit sub-task'**
  String get projectsMenuEditBranch;

  /// No description provided for @projectsMenuAddToBranch.
  ///
  /// In en, this message translates to:
  /// **'Add inside'**
  String get projectsMenuAddToBranch;

  /// No description provided for @projectsMenuMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Move to a sub-task'**
  String get projectsMenuMoveTo;

  /// No description provided for @projectsMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectsMenuDelete;

  /// No description provided for @projectsTaskMenu.
  ///
  /// In en, this message translates to:
  /// **'Task options'**
  String get projectsTaskMenu;

  /// No description provided for @projectsTaskComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete the task'**
  String get projectsTaskComplete;

  /// No description provided for @projectsTaskReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen the task'**
  String get projectsTaskReopen;

  /// No description provided for @projectsTaskToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get projectsTaskToday;

  /// No description provided for @projectsTaskOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get projectsTaskOverdue;

  /// No description provided for @projectsTaskAfterProject.
  ///
  /// In en, this message translates to:
  /// **'After the project\'s deadline'**
  String get projectsTaskAfterProject;

  /// No description provided for @projectsTaskAfterProjectBranch.
  ///
  /// In en, this message translates to:
  /// **'After the project\'s deadline'**
  String get projectsTaskAfterProjectBranch;

  /// No description provided for @projectsTaskDate.
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String projectsTaskDate(String date);

  /// No description provided for @projectsTaskDeadline.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String projectsTaskDeadline(String date);

  /// No description provided for @projectsTaskMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String projectsTaskMinutes(int minutes);

  /// No description provided for @projectsMenuEditTask.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get projectsMenuEditTask;

  /// No description provided for @projectsNoteMenu.
  ///
  /// In en, this message translates to:
  /// **'Note options'**
  String get projectsNoteMenu;

  /// No description provided for @projectsNoteShow.
  ///
  /// In en, this message translates to:
  /// **'Show the note'**
  String get projectsNoteShow;

  /// No description provided for @projectsNoteHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the note'**
  String get projectsNoteHide;

  /// No description provided for @projectsMenuEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get projectsMenuEditNote;

  /// No description provided for @projectsAddTask.
  ///
  /// In en, this message translates to:
  /// **'Add a task'**
  String get projectsAddTask;

  /// No description provided for @projectsAddToProject.
  ///
  /// In en, this message translates to:
  /// **'Add to the project'**
  String get projectsAddToProject;

  /// No description provided for @projectsAddTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Task name'**
  String get projectsAddTaskHint;

  /// No description provided for @projectsAddBranchHint.
  ///
  /// In en, this message translates to:
  /// **'Sub-task name'**
  String get projectsAddBranchHint;

  /// No description provided for @projectsAddNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note text'**
  String get projectsAddNoteHint;

  /// No description provided for @projectsAddKindTask.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get projectsAddKindTask;

  /// No description provided for @projectsAddKindBranch.
  ///
  /// In en, this message translates to:
  /// **'Sub-task'**
  String get projectsAddKindBranch;

  /// No description provided for @projectsAddSubmit.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get projectsAddSubmit;

  /// No description provided for @projectsAddKindGroup.
  ///
  /// In en, this message translates to:
  /// **'What to add'**
  String get projectsAddKindGroup;

  /// No description provided for @projectsMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get projectsMoveTitle;

  /// No description provided for @projectsMoveToProject.
  ///
  /// In en, this message translates to:
  /// **'The project itself'**
  String get projectsMoveToProject;

  /// No description provided for @projectsMoveLiftHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to move the row'**
  String get projectsMoveLiftHint;

  /// No description provided for @projectsMoveLifted.
  ///
  /// In en, this message translates to:
  /// **'Row lifted. Drag it to its place'**
  String get projectsMoveLifted;

  /// No description provided for @projectsMoveDropInto.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get projectsMoveDropInto;

  /// No description provided for @projectsMoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not move it'**
  String get projectsMoveFailed;

  /// No description provided for @projectsDeleteProjectTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this project?'**
  String get projectsDeleteProjectTitle;

  /// No description provided for @projectsDeleteProjectBody.
  ///
  /// In en, this message translates to:
  /// **'The project and everything in it will be deleted ({tasks, plural, =0{no tasks} =1{1 task} other{{tasks} tasks}}).'**
  String projectsDeleteProjectBody(int tasks);

  /// No description provided for @projectsDeleteProjectLinkedNote.
  ///
  /// In en, this message translates to:
  /// **'The project has a linked map. You can keep it or delete it too.'**
  String get projectsDeleteProjectLinkedNote;

  /// No description provided for @projectsDeleteProjectBoth.
  ///
  /// In en, this message translates to:
  /// **'Delete project and map'**
  String get projectsDeleteProjectBoth;

  /// No description provided for @projectsDeleteProjectOnly.
  ///
  /// In en, this message translates to:
  /// **'Delete project only'**
  String get projectsDeleteProjectOnly;

  /// No description provided for @projectsDeleteBranchTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sub-task?'**
  String get projectsDeleteBranchTitle;

  /// No description provided for @projectsDeleteBranchBody.
  ///
  /// In en, this message translates to:
  /// **'The sub-task and everything in it will be deleted ({tasks, plural, =0{no tasks} =1{1 task} other{{tasks} tasks}}).'**
  String projectsDeleteBranchBody(int tasks);

  /// No description provided for @projectsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get projectsDeleteConfirm;

  /// No description provided for @projectsTaskDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Task deleted'**
  String get projectsTaskDeletedToast;

  /// No description provided for @projectsNoteDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get projectsNoteDeletedToast;

  /// No description provided for @projectsSheetNew.
  ///
  /// In en, this message translates to:
  /// **'New project'**
  String get projectsSheetNew;

  /// No description provided for @projectsSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit project'**
  String get projectsSheetEdit;

  /// No description provided for @projectsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Project name'**
  String get projectsNameLabel;

  /// No description provided for @projectsNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example: build an app'**
  String get projectsNameHint;

  /// No description provided for @projectsNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a project name'**
  String get projectsNameRequired;

  /// No description provided for @projectsDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get projectsDescriptionLabel;

  /// No description provided for @projectsDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'What is this project for?'**
  String get projectsDescriptionHint;

  /// No description provided for @projectsBranchSheetNew.
  ///
  /// In en, this message translates to:
  /// **'New sub-task'**
  String get projectsBranchSheetNew;

  /// No description provided for @projectsBranchSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit sub-task'**
  String get projectsBranchSheetEdit;

  /// No description provided for @projectsBranchTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Sub-task name'**
  String get projectsBranchTitleLabel;

  /// No description provided for @projectsBranchTitleHint.
  ///
  /// In en, this message translates to:
  /// **'For example: design'**
  String get projectsBranchTitleHint;

  /// No description provided for @projectsBranchTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a sub-task name'**
  String get projectsBranchTitleRequired;

  /// No description provided for @projectsNoteSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get projectsNoteSheetEdit;

  /// No description provided for @projectsNoteTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Note text'**
  String get projectsNoteTextLabel;

  /// No description provided for @projectsNoteTextRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the note text'**
  String get projectsNoteTextRequired;

  /// No description provided for @projectsStartLabel.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get projectsStartLabel;

  /// No description provided for @projectsDeadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get projectsDeadlineLabel;

  /// No description provided for @projectsNoDate.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get projectsNoDate;

  /// No description provided for @projectsClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear the date'**
  String get projectsClearDate;

  /// No description provided for @projectsDeadlineBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The deadline is before the start'**
  String get projectsDeadlineBeforeStart;

  /// No description provided for @projectsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get projectsSave;

  /// No description provided for @projectsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get projectsSaving;

  /// No description provided for @projectsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get projectsSaveFailed;

  /// No description provided for @projectsDiscardQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get projectsDiscardQuestion;

  /// No description provided for @projectsDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get projectsDiscard;

  /// No description provided for @projectsKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get projectsKeepEditing;

  /// No description provided for @projectsErrorSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue.'**
  String get projectsErrorSignIn;

  /// No description provided for @projectsErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This item no longer exists.'**
  String get projectsErrorNotFound;

  /// No description provided for @projectsErrorInvalidParent.
  ///
  /// In en, this message translates to:
  /// **'It cannot go here.'**
  String get projectsErrorInvalidParent;

  /// No description provided for @projectsErrorInvalidMove.
  ///
  /// In en, this message translates to:
  /// **'It cannot be moved there.'**
  String get projectsErrorInvalidMove;

  /// No description provided for @projectsErrorNotRestorable.
  ///
  /// In en, this message translates to:
  /// **'This deletion cannot be undone.'**
  String get projectsErrorNotRestorable;

  /// No description provided for @projectsErrorNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'The item was not deleted.'**
  String get projectsErrorNotDeleted;

  /// No description provided for @projectsErrorAccount.
  ///
  /// In en, this message translates to:
  /// **'The account changed. Open projects again.'**
  String get projectsErrorAccount;

  /// No description provided for @projectsErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Projects could not be read from this device.'**
  String get projectsErrorUnreadable;

  /// No description provided for @projectsErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get projectsErrorGeneric;

  /// No description provided for @projectsErrorMapConflict.
  ///
  /// In en, this message translates to:
  /// **'This map cannot be turned into a project: some of its ideas are already used by an older project.'**
  String get projectsErrorMapConflict;

  /// No description provided for @projectsValidationNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a project name.'**
  String get projectsValidationNameRequired;

  /// No description provided for @projectsValidationTitleRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a title.'**
  String get projectsValidationTitleRequired;

  /// No description provided for @projectsValidationTextRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the text.'**
  String get projectsValidationTextRequired;

  /// No description provided for @projectsValidationInvalidValue.
  ///
  /// In en, this message translates to:
  /// **'An invalid value. Check the dates and fields.'**
  String get projectsValidationInvalidValue;
}

class _FoundationLocalizationsDelegate
    extends LocalizationsDelegate<FoundationLocalizations> {
  const _FoundationLocalizationsDelegate();

  @override
  Future<FoundationLocalizations> load(Locale locale) {
    return SynchronousFuture<FoundationLocalizations>(
      lookupFoundationLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_FoundationLocalizationsDelegate old) => false;
}

FoundationLocalizations lookupFoundationLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return FoundationLocalizationsAr();
    case 'en':
      return FoundationLocalizationsEn();
  }

  throw FlutterError(
    'FoundationLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
