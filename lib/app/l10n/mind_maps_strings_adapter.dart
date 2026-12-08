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
  String cardCounts(int count, int done) =>
      _l10n.mindMapCardCounts(count, done);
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
  String get arrange => _l10n.mindMapArrange;
  @override
  String arrangeCurrent(String name) => _l10n.mindMapArrangeCurrent(name);
  @override
  String get mapAppearance => _l10n.mindMapAppearance;
  @override
  String get moreOptions => _l10n.mindMapMoreOptions;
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
  String get addMainIdea => _l10n.mindMapAddMainIdea;
  @override
  String get addBranch => _l10n.mindMapAddBranch;
  @override
  String get edit => _l10n.mindMapEdit;
  @override
  String get link => _l10n.mindMapLink;
  @override
  String get addSibling => _l10n.mindMapAddSibling;
  @override
  String get deleteIdea => _l10n.mindMapDeleteIdea;
  @override
  String get deleteIdeaQuestion => _l10n.mindMapDeleteIdeaQuestion;
  @override
  String get add => _l10n.mindMapAdd;
  @override
  String get ideaTitle => _l10n.mindMapIdeaTitle;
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
  String linkHint(String title) => _l10n.mindMapLinkHint(title);
  @override
  String taskCompleted(String title) => _l10n.mindMapTaskCompleted(title);
  @override
  String get statusNotStarted => _l10n.mindMapStatusNotStarted;
  @override
  String get statusOpen => _l10n.mindMapStatusOpen;
  @override
  String get statusInProgress => _l10n.mindMapStatusInProgress;
  @override
  String get statusCompleted => _l10n.mindMapStatusCompleted;
  @override
  String get priorityLow => _l10n.mindMapPriorityLow;
  @override
  String get priorityMedium => _l10n.mindMapPriorityMedium;
  @override
  String get priorityHigh => _l10n.mindMapPriorityHigh;
  @override
  String nodeParent(String parent) => _l10n.mindMapNodeParent(parent);
  @override
  String get nodeIndependent => _l10n.mindMapNodeIndependent;
  @override
  String get nodeLinkedTask => _l10n.mindMapNodeLinkedTask;
  @override
  String nodeAnnouncement(
    String title,
    String kind,
    String status,
    String parent,
  ) => _l10n.mindMapNodeAnnouncement(title, kind, status, parent);
  @override
  String nodeAnnouncementLinked(
    String title,
    String kind,
    String status,
    String parent,
    String link,
  ) => _l10n.mindMapNodeAnnouncementLinked(title, kind, status, parent, link);
  @override
  String get ideaSheetTitle => _l10n.mindMapIdeaSheetTitle;
  @override
  String get ideaTitleLabel => _l10n.mindMapIdeaTitleLabel;
  @override
  String get ideaDescriptionHint => _l10n.mindMapIdeaDescriptionHint;
  @override
  String get statusLabel => _l10n.mindMapStatusLabel;
  @override
  String get statusFollowsTask => _l10n.mindMapStatusFollowsTask;
  @override
  String get priorityLabel => _l10n.mindMapPriorityLabel;
  @override
  String get linkedTask => _l10n.mindMapLinkedTask;
  @override
  String get linkTask => _l10n.mindMapLinkTask;
  @override
  String get completeTask => _l10n.mindMapCompleteTask;
  @override
  String get reopenTask => _l10n.mindMapReopenTask;
  @override
  String get changeTask => _l10n.mindMapChangeTask;
  @override
  String get unlinkTask => _l10n.mindMapUnlinkTask;
  @override
  String get taskUnavailable => _l10n.mindMapTaskUnavailable;
  @override
  String get pickTask => _l10n.mindMapPickTask;
  @override
  String get taskOpen => _l10n.mindMapTaskOpen;
  @override
  String get taskDone => _l10n.mindMapTaskDone;
  @override
  String get chooserTitle => _l10n.mindMapChooserTitle;
  @override
  String get searchTasks => _l10n.mindMapSearchTasks;
  @override
  String get noTasks => _l10n.mindMapNoTasks;
  @override
  String get loadingTasks => _l10n.mindMapLoadingTasks;
  @override
  String get tasksFailure => _l10n.mindMapTasksFailure;
  @override
  String get back => _l10n.mindMapBack;
  @override
  String get linkAction => _l10n.mindMapLinkAction;
  @override
  String get linksLabel => _l10n.mindMapLinksLabel;
  @override
  String get parentIdea => _l10n.mindMapParentIdea;
  @override
  String get independent => _l10n.mindMapIndependent;
  @override
  String get unlinkSide => _l10n.mindMapUnlinkSide;
  @override
  String get addLink => _l10n.mindMapAddLink;
  @override
  String get appearanceLabel => _l10n.mindMapAppearanceLabel;
  @override
  String get colorLabel => _l10n.mindMapColorLabel;
  @override
  String get shapeLabel => _l10n.mindMapShapeLabel;
  @override
  String get sizeLabel => _l10n.mindMapSizeLabel;
  @override
  String get iconLabel => _l10n.mindMapIconLabel;
  @override
  String get iconNone => _l10n.mindMapIconNone;
  @override
  String get sizeSmall => _l10n.mindMapSizeSmall;
  @override
  String get sizeMedium => _l10n.mindMapSizeMedium;
  @override
  String get sizeLarge => _l10n.mindMapSizeLarge;
  @override
  String get shapeRounded => _l10n.mindMapShapeRounded;
  @override
  String get shapeRectangle => _l10n.mindMapShapeRectangle;
  @override
  String get shapeCircle => _l10n.mindMapShapeCircle;
  @override
  String get shapePill => _l10n.mindMapShapePill;
  @override
  String get shapeGlass => _l10n.mindMapShapeGlass;
  @override
  String get shapeLevelDefault => _l10n.mindMapShapeLevelDefault;
  @override
  String get shapeLevelDefaultSub => _l10n.mindMapShapeLevelDefaultSub;
  @override
  String get shapeSquare => _l10n.mindMapShapeSquare;
  @override
  String get sizeFollowsLevel => _l10n.mindMapSizeFollowsLevel;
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
  String get colorSea => _l10n.mindMapColorSea;
  @override
  String get colorPlum => _l10n.mindMapColorPlum;
  @override
  String get colorSand => _l10n.mindMapColorSand;
  @override
  String get colorClay => _l10n.mindMapColorClay;
  @override
  String get colorGreen => _l10n.mindMapColorGreen;
  @override
  String get colorSlate => _l10n.mindMapColorSlate;
  @override
  String get colorRose => _l10n.mindMapColorRose;
  @override
  String get colorMoss => _l10n.mindMapColorMoss;
  @override
  String get colorIndigo => _l10n.mindMapColorIndigo;
  @override
  String get colorUmber => _l10n.mindMapColorUmber;
  @override
  String get iconTarget => _l10n.mindMapIconTarget;
  @override
  String get iconFlag => _l10n.mindMapIconFlag;
  @override
  String get iconSparkle => _l10n.mindMapIconSparkle;
  @override
  String get iconList => _l10n.mindMapIconList;
  @override
  String get iconCalendar => _l10n.mindMapIconCalendar;
  @override
  String get iconClock => _l10n.mindMapIconClock;
  @override
  String get iconHome => _l10n.mindMapIconHome;
  @override
  String get iconText => _l10n.mindMapIconText;
  @override
  String get iconTag => _l10n.mindMapIconTag;
  @override
  String get iconSun => _l10n.mindMapIconSun;
  @override
  String get iconMoon => _l10n.mindMapIconMoon;
  @override
  String get iconGlobe => _l10n.mindMapIconGlobe;
  @override
  String get iconUser => _l10n.mindMapIconUser;
  @override
  String get iconPencil => _l10n.mindMapIconPencil;
  @override
  String get iconCheck => _l10n.mindMapIconCheck;
  @override
  String get iconMaps => _l10n.mindMapIconMaps;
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
  String get newIdeaColor => _l10n.mindMapNewIdeaColor;
  @override
  String get newLinks => _l10n.mindMapNewLinks;
  @override
  String get lineSolid => _l10n.mindMapLineSolid;
  @override
  String get lineDashed => _l10n.mindMapLineDashed;
  @override
  String get lineDotted => _l10n.mindMapLineDotted;
  @override
  String get spacingLabel => _l10n.mindMapSpacingLabel;
  @override
  String get styleNote => _l10n.mindMapStyleNote;
}
