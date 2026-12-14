import 'package:flutter/widgets.dart';

/// Every text the Mind Maps screens show, already translated. The app
/// adapter (`mind_maps_strings_adapter.dart`) maps it onto the ARB files.
abstract interface class MindMapsStrings {
  String get create;
  String get search;
  String get clearSearch;
  String get emptyLibrary;
  String get emptyLibraryHint;
  String emptySearch(String query);
  String get emptySearchHint;
  String get loading;
  String get loadFailure;
  String get retry;
  String get notFound;
  String get signInRequired;
  String get saveFailed;
  String cardCounts(int count, int done);
  String editedToday(String time);
  String get editedYesterday;
  String editedOn(String date);
  String get cardMenu;
  String get rename;
  String get editDescription;
  String get duplicate;
  String get delete;
  String get duplicated;
  String deleteMapQuestion(String title);
  String get deleteMapBody;
  String get cancel;
  String get syncing;
  String get syncFailed;
  String get libraryConflictNotice;
  String get editorConflictNotice;
  String get conflictView;
  String get conflictsTitle;
  String get conflictsBackLibrary;
  String get conflictsBackEditor;
  String get conflictEntry;
  String get conflictActive;
  String get conflictSaved;
  String get conflictsFooter;
  String get mapSheetCreate;
  String get mapSheetEdit;
  String get mapTitleLabel;
  String get mapTitleHint;
  String get mapTitleRequired;
  String get mapDescriptionLabel;
  String get mapDescriptionHint;
  String get close;
  String get save;
  String get saving;
  String get createAction;
  String get discardQuestion;
  String get discard;
  String get keepEditing;
  String get allMaps;
  String get undo;
  String get redo;
  String get arrange;
  String arrangeCurrent(String name);
  String get mapAppearance;
  String get moreOptions;
  String get autoArrange;
  String get layoutRadial;
  String get layoutTree;
  String get layoutHorizontal;
  String get layoutVertical;
  String get layoutFreeform;
  String progressLine(int done, int total, int percent);
  String get zoomIn;
  String get zoomOut;
  String get fit;
  String get canvasLabel;
  String get centralHintPhone;
  String get centralHintDesktop;
  String get addMainIdea;
  String get addBranch;
  String get edit;
  String get link;
  String get deleteIdea;
  String get deleteIdeaQuestion;
  String get add;
  String get ideaTitle;
  String get quickAddHint;
  String get quickAddNextHint;
  String quickAddUnder(String title);
  String get kindCentral;
  String get kindMainIdea;
  String get kindBranch;
  String get kindTask;
  String get kindNote;
  String get renameLabel;
  String get ideaTitleRequired;
  String dropUnder(String title);
  String get dropInvalidBranch;
  String get dropInvalidCentral;
  String get dropInvalidLinked;
  String get dropInvalidNote;
  String get dropInvalidProject;

  // A map a project holds (011).
  String get statusFollowsBranchTasks;
  String get linkedStripTitle;
  String linkedStripProject(String name);
  String get openProject;
  String get convertToProject;
  String get deleteLinkedQuestion;
  String deleteLinkedBody(int tasks);
  String get linkedRuleRefused;
  String get projectOpenFailed;
  String get linkedCardChip;
  String linkHint(String title);
  String taskCompleted(String title);
  String get statusNotStarted;
  String get statusOpen;
  String get statusInProgress;
  String get statusCompleted;
  String get priorityLow;
  String get priorityMedium;
  String get priorityHigh;
  String nodeParent(String parent);
  String get nodeIndependent;
  String get nodeLinkedTask;
  String nodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  );
  String nodeAnnouncementLinked(
    String title,
    String kind,
    String status,
    String parent,
    String link,
  );
  String get ideaSheetTitle;
  String get ideaTitleLabel;
  String get ideaDescriptionHint;
  String get statusLabel;
  String get statusFollowsTask;
  String get priorityLabel;
  String get linkedTask;
  String get linkTask;
  String get completeTask;
  String get reopenTask;
  String get changeTask;
  String get unlinkTask;
  String get taskUnavailable;
  String get pickTask;
  String get taskOpen;
  String get taskDone;
  String get chooserTitle;
  String get searchTasks;
  String get noTasks;
  String get loadingTasks;
  String get tasksFailure;
  String get back;
  String get linkAction;
  String get newMapTitle;
  String get newFromScratch;
  String get newFromScratchHint;
  String get newFromTask;
  String get newFromTaskHint;
  String get pickTaskTitle;
  String get createFromTask;
  String get linksLabel;
  String get parentIdea;
  String get independent;
  String get unlinkSide;
  String get addLink;
  String get appearanceLabel;
  String get colorLabel;
  String get lineShape;
  String get lineShapeCurved;
  String get lineShapeStraight;
  String get lineShapeElbow;
  String get lineShapeHint;
  String get colorBlue;
  String get colorPurple;
  String get colorRed;
  String get colorOrange;
  String get colorYellow;
  String get colorGreen;
  String get backgroundLabel;
  String get backgroundBasic;
  String get backgroundGrid;
  String get backgroundDots;
  String get backgroundDark;
  String get backgroundPlain;
  String get spacingLabel;
}

typedef MindMapsStringsResolver =
    MindMapsStrings Function(BuildContext context);
