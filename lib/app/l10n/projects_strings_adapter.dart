import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';

ProjectsStrings resolveProjectsStrings(BuildContext context) =>
    _AppProjectsStrings(FoundationLocalizations.of(context));

final class _AppProjectsStrings implements ProjectsStrings {
  const _AppProjectsStrings(this._l10n);

  final FoundationLocalizations _l10n;

  @override
  String get retry => _l10n.projectsRetry;
  @override
  String get close => _l10n.projectsClose;
  @override
  String get cancel => _l10n.projectsCancel;
  @override
  String get undo => _l10n.projectsUndo;
  @override
  String get listTitle => _l10n.projectsListTitle;
  @override
  String listActiveCount(int count) => _l10n.projectsListActiveCount(count);
  @override
  String get listFinishedHeading => _l10n.projectsListFinishedHeading;
  @override
  String get listEmptyTitle => _l10n.projectsListEmptyTitle;
  @override
  String get listEmptyBody => _l10n.projectsListEmptyBody;
  @override
  String get listNew => _l10n.projectsListNew;
  @override
  String get listLoading => _l10n.projectsListLoading;
  @override
  String get listFailure => _l10n.projectsListFailure;
  @override
  String get listFailureBody => _l10n.projectsListFailureBody;
  @override
  String get cardFinished => _l10n.projectsCardFinished;
  @override
  String get cardLinked => _l10n.projectsCardLinked;
  @override
  String get cardNoTasks => _l10n.projectsCardNoTasks;
  @override
  String cardProgress(int done, int total) =>
      _l10n.projectsCardProgress(done, total);
  @override
  String cardDeadline(String date) => _l10n.projectsCardDeadline(date);
  @override
  String cardOverdue(String date) => _l10n.projectsCardOverdue(date);
  @override
  String cardSemantics(String name, int done, int total) =>
      _l10n.projectsCardSemantics(name, done, total);
  @override
  String get pageBack => _l10n.projectsPageBack;
  @override
  String get pageMenu => _l10n.projectsPageMenu;
  @override
  String get pageLoading => _l10n.projectsPageLoading;
  @override
  String get pageFailure => _l10n.projectsPageFailure;
  @override
  String get pageGoneTitle => _l10n.projectsPageGoneTitle;
  @override
  String get pageGoneBody => _l10n.projectsPageGoneBody;
  @override
  String get pageGoneBack => _l10n.projectsPageGoneBack;
  @override
  String get pageEmptyTitle => _l10n.projectsPageEmptyTitle;
  @override
  String get pageEmptyBody => _l10n.projectsPageEmptyBody;
  @override
  String pageTasksProgress(int done, int total) =>
      _l10n.projectsPageTasksProgress(done, total);
  @override
  String get pageFinished => _l10n.projectsPageFinished;
  @override
  String pageProgressSemantics(int done, int total) =>
      _l10n.projectsPageProgressSemantics(done, total);
  @override
  String pageFinishedAnnounce(String name) =>
      _l10n.projectsPageFinishedAnnounce(name);
  @override
  String get menuEditProject => _l10n.projectsMenuEditProject;
  @override
  String get menuOpenMap => _l10n.projectsMenuOpenMap;
  @override
  String get menuConvertToMap => _l10n.projectsMenuConvertToMap;
  @override
  String get menuAddNote => _l10n.projectsMenuAddNote;
  @override
  String get menuDeleteProject => _l10n.projectsMenuDeleteProject;
  @override
  String get linkedMapNote => _l10n.projectsLinkedMapNote;
  @override
  String get branchMenu => _l10n.projectsBranchMenu;
  @override
  String get branchFinished => _l10n.projectsBranchFinished;
  @override
  String get branchEmpty => _l10n.projectsBranchEmpty;
  @override
  String branchCount(int done, int total) =>
      _l10n.projectsBranchCount(done, total);
  @override
  String get branchStateOpen => _l10n.projectsBranchStateOpen;
  @override
  String get branchStateClosed => _l10n.projectsBranchStateClosed;
  @override
  String branchSemantics(String name, int done, int total, String state) =>
      _l10n.projectsBranchSemantics(name, done, total, state);
  @override
  String branchFinishedAnnounce(String name) =>
      _l10n.projectsBranchFinishedAnnounce(name);
  @override
  String get menuEditBranch => _l10n.projectsMenuEditBranch;
  @override
  String get menuAddToBranch => _l10n.projectsMenuAddToBranch;
  @override
  String get menuMoveTo => _l10n.projectsMenuMoveTo;
  @override
  String get menuDelete => _l10n.projectsMenuDelete;
  @override
  String get taskMenu => _l10n.projectsTaskMenu;
  @override
  String get taskComplete => _l10n.projectsTaskComplete;
  @override
  String get taskReopen => _l10n.projectsTaskReopen;
  @override
  String get taskToday => _l10n.projectsTaskToday;
  @override
  String get taskOverdue => _l10n.projectsTaskOverdue;
  @override
  String get taskAfterProject => _l10n.projectsTaskAfterProject;
  @override
  String get taskAfterProjectBranch => _l10n.projectsTaskAfterProjectBranch;
  @override
  String taskDate(String date) => _l10n.projectsTaskDate(date);
  @override
  String taskDeadline(String date) => _l10n.projectsTaskDeadline(date);
  @override
  String taskMinutes(int minutes) => _l10n.projectsTaskMinutes(minutes);
  @override
  String get menuEditTask => _l10n.projectsMenuEditTask;
  @override
  String get noteMenu => _l10n.projectsNoteMenu;
  @override
  String get noteShow => _l10n.projectsNoteShow;
  @override
  String get noteHide => _l10n.projectsNoteHide;
  @override
  String get menuEditNote => _l10n.projectsMenuEditNote;
  @override
  String get addTask => _l10n.projectsAddTask;
  @override
  String get addToProject => _l10n.projectsAddToProject;
  @override
  String get addTaskHint => _l10n.projectsAddTaskHint;
  @override
  String get addBranchHint => _l10n.projectsAddBranchHint;
  @override
  String get addNoteHint => _l10n.projectsAddNoteHint;
  @override
  String get addKindTask => _l10n.projectsAddKindTask;
  @override
  String get addKindBranch => _l10n.projectsAddKindBranch;
  @override
  String get addSubmit => _l10n.projectsAddSubmit;
  @override
  String get addKindGroup => _l10n.projectsAddKindGroup;
  @override
  String get moveTitle => _l10n.projectsMoveTitle;
  @override
  String get moveToProject => _l10n.projectsMoveToProject;
  @override
  String get moveLiftHint => _l10n.projectsMoveLiftHint;
  @override
  String get moveLifted => _l10n.projectsMoveLifted;
  @override
  String get moveDropInto => _l10n.projectsMoveDropInto;
  @override
  String get moveFailed => _l10n.projectsMoveFailed;
  @override
  String get deleteProjectTitle => _l10n.projectsDeleteProjectTitle;
  @override
  String deleteProjectBody(int tasks) => _l10n.projectsDeleteProjectBody(tasks);
  @override
  String get deleteProjectLinkedNote => _l10n.projectsDeleteProjectLinkedNote;
  @override
  String get deleteProjectBoth => _l10n.projectsDeleteProjectBoth;
  @override
  String get deleteProjectOnly => _l10n.projectsDeleteProjectOnly;
  @override
  String get deleteBranchTitle => _l10n.projectsDeleteBranchTitle;
  @override
  String deleteBranchBody(int tasks) => _l10n.projectsDeleteBranchBody(tasks);
  @override
  String get deleteConfirm => _l10n.projectsDeleteConfirm;
  @override
  String get taskDeletedToast => _l10n.projectsTaskDeletedToast;
  @override
  String get noteDeletedToast => _l10n.projectsNoteDeletedToast;
  @override
  String get projectSheetNew => _l10n.projectsSheetNew;
  @override
  String get projectSheetEdit => _l10n.projectsSheetEdit;
  @override
  String get projectNameLabel => _l10n.projectsNameLabel;
  @override
  String get projectNameHint => _l10n.projectsNameHint;
  @override
  String get projectNameRequired => _l10n.projectsNameRequired;
  @override
  String get projectDescriptionLabel => _l10n.projectsDescriptionLabel;
  @override
  String get projectDescriptionHint => _l10n.projectsDescriptionHint;
  @override
  String get branchSheetNew => _l10n.projectsBranchSheetNew;
  @override
  String get branchSheetEdit => _l10n.projectsBranchSheetEdit;
  @override
  String get branchTitleLabel => _l10n.projectsBranchTitleLabel;
  @override
  String get branchTitleHint => _l10n.projectsBranchTitleHint;
  @override
  String get branchTitleRequired => _l10n.projectsBranchTitleRequired;
  @override
  String get noteSheetEdit => _l10n.projectsNoteSheetEdit;
  @override
  String get noteTextLabel => _l10n.projectsNoteTextLabel;
  @override
  String get noteTextRequired => _l10n.projectsNoteTextRequired;
  @override
  String get startLabel => _l10n.projectsStartLabel;
  @override
  String get deadlineLabel => _l10n.projectsDeadlineLabel;
  @override
  String get noDate => _l10n.projectsNoDate;
  @override
  String get clearDate => _l10n.projectsClearDate;
  @override
  String get deadlineBeforeStart => _l10n.projectsDeadlineBeforeStart;
  @override
  String get save => _l10n.projectsSave;
  @override
  String get saving => _l10n.projectsSaving;
  @override
  String get saveFailed => _l10n.projectsSaveFailed;
  @override
  String get discardQuestion => _l10n.projectsDiscardQuestion;
  @override
  String get discard => _l10n.projectsDiscard;
  @override
  String get keepEditing => _l10n.projectsKeepEditing;

  @override
  String formatDay(DateTime day) =>
      DateFormat(_l10n.tasksDayPattern, _l10n.localeName).format(day);

  @override
  String failureMessage(String messageKey) => switch (messageKey) {
    'projects.auth.sign_in_required' => _l10n.projectsErrorSignIn,
    'projects.error.not_found' => _l10n.projectsErrorNotFound,
    'projects.error.invalid_parent' => _l10n.projectsErrorInvalidParent,
    'projects.error.invalid_move' => _l10n.projectsErrorInvalidMove,
    'projects.error.not_restorable' => _l10n.projectsErrorNotRestorable,
    'projects.error.not_deleted' => _l10n.projectsErrorNotDeleted,
    'projects.error.account' => _l10n.projectsErrorAccount,
    'projects.error.unreadable' => _l10n.projectsErrorUnreadable,
    'projects.validation.name_required' => _l10n.projectsValidationNameRequired,
    'projects.validation.title_required' =>
      _l10n.projectsValidationTitleRequired,
    'projects.validation.text_required' => _l10n.projectsValidationTextRequired,
    'projects.validation.invalid_value' => _l10n.projectsValidationInvalidValue,
    'project_map.error.conversion_conflict' => _l10n.projectsErrorMapConflict,
    _ => _l10n.projectsErrorGeneric,
  };
}
