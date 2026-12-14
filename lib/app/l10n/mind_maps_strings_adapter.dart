import 'package:flutter/widgets.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/mind_maps/presentation/mind_maps_strings.dart';

MindMapsStrings resolveMindMapsStrings(BuildContext context) =>
    _AppMindMapsStrings(FoundationLocalizations.of(context));

final class _AppMindMapsStrings implements MindMapsStrings {
  const _AppMindMapsStrings(this._l10n);
  final FoundationLocalizations _l10n;

  @override
  String get create => _l10n.mindMapsCreate;
  @override
  String get search => _l10n.mindMapsSearch;
  @override
  String get clearSearch => _l10n.mindMapsClearSearch;
  @override
  String get emptyLibrary => _l10n.mindMapsEmptyLibrary;
  @override
  String get emptyLibraryHint => _l10n.mindMapsEmptyHint;
  @override
  String emptySearch(String query) => _l10n.mindMapsEmptySearch(query);
  @override
  String get emptySearchHint => _l10n.mindMapsEmptySearchHint;
  @override
  String get loading => _l10n.mindMapsLoading;
  @override
  String get loadFailure => _l10n.mindMapsLoadFailure;
  @override
  String get retry => _l10n.mindMapsRetry;
  @override
  String get notFound => _l10n.mindMapsNotFound;
  @override
  String get signInRequired => _l10n.mindMapsSignInRequired;
  @override
  String get saveFailed => _l10n.mindMapSaveFailed;
  @override
  String editedToday(String time) => _l10n.mindMapEditedToday(time);
  @override
  String get editedYesterday => _l10n.mindMapEditedYesterday;
  @override
  String editedOn(String date) => _l10n.mindMapEditedOn(date);
  @override
  String get cardMenu => _l10n.mindMapCardMenu;
  @override
  String get rename => _l10n.mindMapRename;
  @override
  String get editDescription => _l10n.mindMapEditDescription;
  @override
  String get duplicate => _l10n.mindMapDuplicate;
  @override
  String get delete => _l10n.mindMapDelete;
  @override
  String get duplicated => _l10n.mindMapDuplicated;
  @override
  String deleteMapQuestion(String title) =>
      _l10n.mindMapDeleteMapQuestion(title);
  @override
  String get deleteMapBody => _l10n.mindMapDeleteMapBody;

  @override
  String get deleteLinkedMapBody => _l10n.mindMapDeleteLinkedMapBody;
  @override
  String get deleteLinkedMapBoth => _l10n.mindMapDeleteLinkedMapBoth;
  @override
  String get deleteLinkedMapOnly => _l10n.mindMapDeleteLinkedMapOnly;
  @override
  String get taskStart => _l10n.mindMapTaskStart;
  @override
  String get taskEnd => _l10n.mindMapTaskEnd;
  @override
  String get taskNoDate => _l10n.taskNoDate;
  @override
  String get datesNeedProject => _l10n.mindMapDatesNeedProject;
  @override
  String get cancel => _l10n.mindMapCancel;
  @override
  String get syncing => _l10n.mindMapSyncing;
  @override
  String get syncFailed => _l10n.mindMapSyncFailed;
  @override
  String get libraryConflictNotice => _l10n.mindMapLibraryConflictNotice;
  @override
  String get editorConflictNotice => _l10n.mindMapEditorConflictNotice;
  @override
  String get conflictView => _l10n.mindMapConflictView;
  @override
  String get conflictsTitle => _l10n.mindMapConflictsTitle;
  @override
  String get conflictsBackLibrary => _l10n.mindMapConflictsBackLibrary;
  @override
  String get conflictsBackEditor => _l10n.mindMapConflictsBackEditor;
  @override
  String get conflictEntry => _l10n.mindMapConflictEntry;
  @override
  String get conflictActive => _l10n.mindMapConflictActive;
  @override
  String get conflictSaved => _l10n.mindMapConflictSaved;
  @override
  String get conflictsFooter => _l10n.mindMapConflictsFooter;
  @override
  String get mapSheetCreate => _l10n.mindMapSheetCreate;
  @override
  String get mapSheetEdit => _l10n.mindMapSheetEdit;
  @override
  String get mapTitleLabel => _l10n.mindMapTitleLabel;
  @override
  String get mapTitleHint => _l10n.mindMapTitleHint;
  @override
  String get mapTitleRequired => _l10n.mindMapTitleRequired;
  @override
  String get mapDescriptionLabel => _l10n.mindMapDescriptionLabel;
  @override
  String get mapDescriptionHint => _l10n.mindMapDescriptionHint;
  @override
  String get close => _l10n.mindMapClose;
  @override
  String get save => _l10n.mindMapSave;
  @override
  String get saving => _l10n.mindMapSaving;
  @override
  String get createAction => _l10n.mindMapCreateAction;
  @override
  String get discardQuestion => _l10n.mindMapDiscardQuestion;
  @override
  String get discard => _l10n.mindMapDiscard;
  @override
  String get keepEditing => _l10n.mindMapKeepEditing;
  @override
  String get allMaps => _l10n.mindMapAllMaps;
  @override
  String get undo => _l10n.mindMapUndo;
  @override
  String get redo => _l10n.mindMapRedo;
  @override
  String get arrangeAndAppearance => _l10n.mindMapArrangeAndAppearance;
  @override
  String get moreOptions => _l10n.mindMapMoreOptions;
  @override
  String get done => _l10n.mindMapDone;
  @override
  String get autoArrange => _l10n.mindMapAutoArrange;
  @override
  String get layoutRadial => _l10n.mindMapLayoutRadial;
  @override
  String get layoutTree => _l10n.mindMapLayoutTree;
  @override
  String get layoutHorizontal => _l10n.mindMapLayoutHorizontal;
  @override
  String get layoutVertical => _l10n.mindMapLayoutVertical;
  @override
  String get layoutFreeform => _l10n.mindMapLayoutFreeform;
  @override
  String progressLine(int done, int total, int percent) =>
      _l10n.mindMapProgressLine(done, total, percent);
  @override
  String centralProgress(int done, int total) =>
      _l10n.mindMapCentralProgress(done, total);
  @override
  String get centralNoTasks => _l10n.mindMapCentralNoTasks;
  @override
  String get zoomIn => _l10n.mindMapZoomIn;
  @override
  String get zoomOut => _l10n.mindMapZoomOut;
  @override
  String get fit => _l10n.mindMapFit;
  @override
  String get canvasLabel => _l10n.mindMapCanvasLabel;
  @override
  String get centralHintPhone => _l10n.mindMapCentralHintPhone;
  @override
  String get centralHintDesktop => _l10n.mindMapCentralHintDesktop;
  @override
  String get addNote => _l10n.mindMapAddNote;
  @override
  String get addMainIdea => _l10n.mindMapAddMainIdea;
  @override
  String get addBranch => _l10n.mindMapAddBranch;
  @override
  String get edit => _l10n.mindMapEdit;
  @override
  String get link => _l10n.mindMapLink;
  @override
  String get deleteIdea => _l10n.mindMapDeleteIdea;
  @override
  String get deleteIdeaQuestion => _l10n.mindMapDeleteIdeaQuestion;
  @override
  String get deleteIdeaBelowBody => _l10n.mindMapDeleteIdeaBelowBody;
  @override
  String get deleteIdeaWithBelow => _l10n.mindMapDeleteIdeaWithBelow;
  @override
  String get deleteIdeaAlone => _l10n.mindMapDeleteIdeaAlone;
  @override
  String get add => _l10n.mindMapAdd;
  @override
  String get ideaTitle => _l10n.mindMapIdeaTitle;
  @override
  String get quickAddNoteHint => _l10n.mindMapQuickAddNoteHint;
  @override
  String get quickAddHint => _l10n.mindMapQuickAddHint;
  @override
  String get quickAddNextHint => _l10n.mindMapQuickAddNextHint;
  @override
  String quickAddUnder(String title) => _l10n.mindMapQuickAddUnder(title);
  @override
  String get kindCentral => _l10n.mindMapKindCentral;
  @override
  String get kindMainIdea => _l10n.mindMapKindMainIdea;
  @override
  String get kindBranch => _l10n.mindMapKindBranch;
  @override
  String get kindTask => _l10n.mindMapKindTask;
  @override
  String get kindNote => _l10n.mindMapKindNote;
  @override
  String get renameLabel => _l10n.mindMapRenameLabel;
  @override
  String get ideaTitleRequired => _l10n.mindMapIdeaTitleRequired;
  @override
  String dropUnder(String title) => _l10n.mindMapDropUnder(title);
  @override
  String get dropInvalidBranch => _l10n.mindMapDropInvalidBranch;
  @override
  String get dropInvalidCentral => _l10n.mindMapDropInvalidCentral;
  @override
  String get dropInvalidLinked => _l10n.mindMapDropInvalidLinked;
  @override
  String get dropInvalidNote => _l10n.mindMapDropInvalidNote;
  @override
  String get dropInvalidNoteLimit => _l10n.mindMapDropInvalidNoteLimit;
  @override
  String linkHint(String title) => _l10n.mindMapLinkHint(title);
  @override
  String get statusNotStarted => _l10n.mindMapStatusNotStarted;
  @override
  String get statusInProgress => _l10n.mindMapStatusInProgress;
  @override
  String get statusCompleted => _l10n.mindMapStatusCompleted;
  @override
  String nodeParent(String parent) => _l10n.mindMapNodeParent(parent);
  @override
  String get nodeIndependent => _l10n.mindMapNodeIndependent;
  @override
  String nodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  ) => _l10n.mindMapNodeAnnouncement(title, kind, status, parent);
  @override
  String get ideaSheetTitle => _l10n.mindMapIdeaSheetTitle;
  @override
  String get ideaTitleLabel => _l10n.mindMapIdeaTitleLabel;
  @override
  String get ideaDescriptionHint => _l10n.mindMapIdeaDescriptionHint;
  @override
  String get statusLabel => _l10n.mindMapStatusLabel;
  @override
  String get back => _l10n.mindMapBack;
  @override
  String get newMapTitle => _l10n.mindMapNewTitle;
  @override
  String get newFromScratch => _l10n.mindMapNewFromScratch;
  @override
  String get newFromScratchHint => _l10n.mindMapNewFromScratchHint;
  @override
  String get newFromProject => _l10n.mindMapNewFromProject;
  @override
  String get newFromProjectHint => _l10n.mindMapNewFromProjectHint;
  @override
  String get pickProjectTitle => _l10n.mindMapPickProjectTitle;
  @override
  String get searchProjects => _l10n.mindMapSearchProjects;
  @override
  String get noProjects => _l10n.mindMapNoProjects;
  @override
  String get createFromProject => _l10n.mindMapCreateFromProject;
  @override
  String get linksLabel => _l10n.mindMapLinksLabel;
  @override
  String get parentIdea => _l10n.mindMapParentIdea;
  @override
  String get independent => _l10n.mindMapIndependent;
  @override
  String get unlinkSide => _l10n.mindMapUnlinkSide;
  @override
  String get appearanceLabel => _l10n.mindMapAppearanceLabel;
  @override
  String get colorLabel => _l10n.mindMapColorLabel;
  @override
  String get lineShape => _l10n.mindMapLineShape;
  @override
  String get lineShapeCurved => _l10n.mindMapLineShapeCurved;
  @override
  String get lineShapeStraight => _l10n.mindMapLineShapeStraight;
  @override
  String get lineShapeElbow => _l10n.mindMapLineShapeElbow;
  @override
  String get lineShapeHint => _l10n.mindMapLineShapeHint;
  @override
  String get colorBlue => _l10n.mindMapColorBlue;
  @override
  String get colorPurple => _l10n.mindMapColorPurple;
  @override
  String get colorRed => _l10n.mindMapColorRed;
  @override
  String get colorOrange => _l10n.mindMapColorOrange;
  @override
  String get colorYellow => _l10n.mindMapColorYellow;
  @override
  String get colorGreen => _l10n.mindMapColorGreen;
  @override
  String get backgroundLabel => _l10n.mindMapBackgroundLabel;
  @override
  String get backgroundBasic => _l10n.mindMapBackgroundBasic;
  @override
  String get backgroundGrid => _l10n.mindMapBackgroundGrid;
  @override
  String get backgroundDots => _l10n.mindMapBackgroundDots;
  @override
  String get backgroundDark => _l10n.mindMapBackgroundDark;
  @override
  String get backgroundPlain => _l10n.mindMapBackgroundPlain;
  @override
  String get spacingLabel => _l10n.mindMapSpacingLabel;

  @override
  String get dropInvalidTask => _l10n.mindMapDropInvalidTask;
  @override
  String get dropInvalidNoteHome => _l10n.mindMapDropInvalidNoteHome;
  @override
  String get statusFollowsBranchTasks => _l10n.mindMapStatusFollowsBranchTasks;
  @override
  String get linkedStripTitle => _l10n.mindMapLinkedStrip;
  @override
  String linkedStripProject(String name) =>
      _l10n.mindMapLinkedStripProject(name);
  @override
  String get openProject => _l10n.mindMapOpenProject;
  @override
  String get convertToProject => _l10n.mindMapConvertToProject;
  @override
  String deleteLinkedBody(int tasks) => _l10n.mindMapDeleteLinkedBody(tasks);
  @override
  String get linkedRuleRefused => _l10n.mindMapLinkedRuleRefused;
  @override
  String get projectOpenFailed => _l10n.mindMapProjectOpenFailed;
  @override
  String get linkedCardChip => _l10n.mindMapLinkedCardChip;
}
