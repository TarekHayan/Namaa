import 'package:flutter/widgets.dart';

/// Feature-owned localization contract of Projects. The app layer adapts the
/// generated ARB resources to this surface (`projects_strings_adapter.dart`) so
/// Projects presentation never depends outward on application composition.
abstract interface class ProjectsStrings {
  String get retry;
  String get close;
  String get cancel;
  String get undo;

  // The projects list.
  String get listTitle;
  String listActiveCount(int count);
  String get listFinishedHeading;
  String get listEmptyTitle;
  String get listEmptyBody;
  String get listNew;
  String get listLoading;
  String get listFailure;
  String get listFailureBody;
  String get cardFinished;
  String get cardLinked;
  String get cardNoTasks;
  String cardProgress(int done, int total);
  String cardDeadline(String date);
  String cardOverdue(String date);
  String cardSemantics(String name, int done, int total);

  // The project page.
  String get pageBack;
  String get pageMenu;
  String get pageLoading;
  String get pageFailure;
  String get pageGoneTitle;
  String get pageGoneBody;
  String get pageGoneBack;
  String get pageEmptyTitle;
  String get pageEmptyBody;
  String pageTasksProgress(int done, int total);
  String get pageFinished;
  String pageProgressSemantics(int done, int total);
  String pageFinishedAnnounce(String name);
  String get menuEditProject;
  String get menuOpenMap;
  String get menuConvertToMap;
  String get menuAddNote;
  String get menuDeleteProject;
  String get linkedMapNote;

  // Branches.
  String get branchMenu;
  String get branchFinished;
  String get branchEmpty;
  String branchCount(int done, int total);
  String get branchStateOpen;
  String get branchStateClosed;
  String branchSemantics(String name, int done, int total, String state);
  String branchFinishedAnnounce(String name);
  String get menuEditBranch;
  String get menuAddToBranch;
  String get menuMoveTo;
  String get menuDelete;

  // Tasks and notes.
  String get taskMenu;
  String get taskComplete;
  String get taskReopen;
  String get taskToday;
  String get taskOverdue;
  String get taskAfterProject;
  String get taskAfterProjectBranch;
  String taskDate(String date);
  String taskDeadline(String date);
  String taskMinutes(int minutes);
  String get menuEditTask;
  String get noteMenu;
  String get noteShow;
  String get noteHide;
  String get menuEditNote;

  // Adding in place.
  String get addTask;
  String get addToProject;
  String get addTaskHint;
  String get addBranchHint;
  String get addNoteHint;
  String get addKindTask;
  String get addKindBranch;
  String get addSubmit;
  String get addKindGroup;

  // Moving.
  String get moveTitle;
  String get moveToProject;
  String get moveLiftHint;
  String get moveLifted;
  String get moveDropInto;
  String get moveFailed;

  // Deleting and undoing.
  String get deleteProjectTitle;
  String deleteProjectBody(int tasks);
  String get deleteProjectLinkedNote;
  String get deleteProjectBoth;
  String get deleteProjectOnly;
  String get deleteBranchTitle;
  String deleteBranchBody(int tasks);
  String get deleteConfirm;
  String get taskDeletedToast;
  String get noteDeletedToast;

  // The project sheet and the branch sheet.
  String get projectSheetNew;
  String get projectSheetEdit;
  String get projectNameLabel;
  String get projectNameHint;
  String get projectNameRequired;
  String get projectDescriptionLabel;
  String get projectDescriptionHint;
  String get branchSheetNew;
  String get branchSheetEdit;
  String get branchTitleLabel;
  String get branchTitleHint;
  String get branchTitleRequired;
  String get noteSheetEdit;
  String get noteTextLabel;
  String get noteTextRequired;
  String get startLabel;
  String get deadlineLabel;
  String get noDate;
  String get clearDate;
  String get deadlineBeforeStart;
  String get save;
  String get saving;
  String get saveFailed;
  String get discardQuestion;
  String get discard;
  String get keepEditing;

  /// The text for an [AppFailure.messageKey] of the projects commands, the
  /// completion service and the stores. Unknown keys get a generic text.
  String failureMessage(String messageKey);

  // Dates in the active language (Latin digits).
  String formatDay(DateTime day);
}

typedef ProjectsStringsResolver =
    ProjectsStrings Function(BuildContext context);
