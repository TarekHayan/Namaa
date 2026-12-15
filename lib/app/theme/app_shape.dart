/// Namaa's shape and spacing tokens. Widgets use these names, never literal
/// radii or gaps, so a redesign changes them here, once.
library;

import 'package:flutter/widgets.dart';

/// Corner radii: one value per role.
abstract final class AppRadii {
  /// Tags, tooltips, key caps.
  static const double sm = 8;

  /// Navigation items, buttons, inputs, chips' inner tray.
  static const double md = 12;

  /// Picker rows, select fields, and empty-state tiles.
  static const double mdLg = 14;

  /// Cards and rows.
  static const double lg = 16;

  /// Focus cards (timer, settings, history, empty, error).
  static const double lgXl = 20;

  /// Habit due and not-due cards.
  static const double habitCard = 22;

  /// Habit 5-week calendar legend swatches.
  static const double habitLegendSwatch = 5;

  /// Sheets, dialogs, large covers.
  static const double xl = 24;

  /// Pills and round markers.
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius mdLgAll = BorderRadius.all(Radius.circular(mdLg));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius lgXlAll = BorderRadius.all(Radius.circular(lgXl));
  static const BorderRadius habitCardAll = BorderRadius.all(
    Radius.circular(habitCard),
  );
  static const BorderRadius habitLegendSwatchAll = BorderRadius.all(
    Radius.circular(habitLegendSwatch),
  );
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));

  /// The top corners of a bottom sheet.
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Spacing on a 4 px base.
abstract final class AppSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s10 = 40;
  static const double s12 = 48;
}

/// Fixed control sizes.
abstract final class AppSizes {
  /// The smallest touch target.
  static const double touchTarget = 48;

  /// The visible height of a filter chip (inside a [touchTarget] tap area).
  static const double chip = 36;

  /// The gap between a chip's leading check mark and its label in compact pills.
  static const double chipIconGap = 6;

  /// The refined button heights: small, medium, large.
  static const double buttonSmall = 48;
  static const double buttonMedium = 52;
  static const double buttonLarge = 58;

  /// The completion button of a task row.
  static const double completeButton = 52;

  /// The height of a text field (a title, a quick-add field).
  static const double field = 52;

  /// The add button inside the quick-add field.
  static const double fieldButton = 44;

  /// The round completion mark of a task row, and the glyph inside it.
  static const double markCircle = 24;
  static const double markIcon = 16;

  /// The round radio of a single-choice list row.
  static const double choiceRadio = 20;

  /// The outline of an unfilled round mark, thick and thin.
  static const double dotRing = 2;
  static const double dotRingThin = 1.5;

  /// The small dots of a map idea's color.
  static const double dotSm = 8;
  static const double dotMd = 10;

  /// The smallest height of a priority tag.
  static const double tagHeight = 22;

  /// A small count badge inside a chip, and the XP badge of a task row.
  static const double countBadge = 20;

  /// The thin progress meter beside a list heading.
  static const double meterWidth = 56;
  static const double meterHeight = 6;

  /// The width of a row menu and of the category menu.
  static const double menuWidth = 260;
  static const double categoryMenuWidth = 220;

  /// The matrix (Eisenhower priorities). A phone overview tile's smallest
  /// height, and the gap between tiles.
  static const double matrixTile = 196;
  static const double matrixGap = 10;

  /// The padding inside a phone tile, and the gap between task row cards.
  static const double matrixTilePadding = 14;
  static const double matrixRowGap = 6;

  /// The icon tile of a priority: usual, «do first», and in the dock.
  static const double matrixIconTile = 40;
  static const double matrixIconTileLg = 44;
  static const double matrixIconTileSm = 32;

  /// The visible «+» of a part, inside a [touchTarget] area.
  static const double matrixAddButton = 44;

  /// The smallest height of a task row card in the matrix.
  static const double matrixRow = 64;

  /// The width of the axis labels' tracks beside and above the grid, on a
  /// phone and in the wide layout.
  static const double matrixAxisSide = 20;
  static const double matrixAxisSideWide = 24;
  static const double matrixAxisTop = 24;
  static const double matrixAxisTopWide = 28;

  /// The soft glow of the open part's color at the top of its page.
  static const double matrixGlow = 220;

  /// The most of the open quadrant page its head may take; past it the head
  /// scrolls (large text on a short screen).
  static const double matrixHeadMaxShare = 0.55;

  /// The text tabs of an open part: their height.
  static const double matrixTabs = 48;

  /// The ring around the part a drag hovers over, and around a part that
  /// wakes for it.
  static const double matrixRing = 2;

  /// How opaque the part a dragged task comes from stays.
  static const double matrixSourceOpacity = 0.55;

  /// The text sizes of the matrix beside the type roles: a preview line, an
  /// empty text and a tab (13), and the count of an open part's head (28).
  static const double matrixText = 13;
  static const double matrixPreviewIcon = 14;
  static const double matrixCountLg = 28;

  /// The dashed outline of a drop target and of the gap a dragged row leaves,
  /// and the length of one dash and of the gap between dashes.
  static const double dashedOutline = 1.5;
  static const double dropOutline = 2;
  static const double dashLength = 6;
  static const double dashGap = 4;

  /// The smallest height of an option inside a menu.
  static const double menuOption = 52;

  /// The smallest height of a selectable option tile (a priority).
  static const double optionTile = 56;

  /// The thick outline of a focused or invalid field and of a focused row.
  static const double outline = 2;

  /// A skeleton line (a title, a description) and its tag.
  static const double skeletonLine = 12;
  static const double skeletonTag = 18;

  /// Icon sizes.
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double icon = 24;
  static const double iconLg = 28;

  /// The square icon tile of a side-bar group header.
  static const double worldTileSm = 28;

  /// The icon tile on a world cover (phone, wide).
  static const double worldTile = 36;
  static const double worldTileLg = 48;

  /// The heights of the overview v2 skeleton cards while it loads.
  static const List<double> overviewSkeleton = [116, 220, 200, 140];

  /// Achieve overview v2 metrics (OverviewSpec.dc.html).
  static const double overviewBriefPadding = 18;
  static const double overviewBriefRing = 88;
  static const double overviewBriefRingCompact = 64;
  static const double overviewBriefRingStroke = 8;
  static const double overviewRowMinHeight = 64;
  static const double overviewRowPaddingV = 10;
  static const double overviewRowPaddingH = 14;
  static const double overviewMoreMinHeight = 52;
  static const double overviewMarkTile = 36;
  static const double overviewMarkRadius = 10;
  static const double overviewMarkIcon = 16;
  static const double overviewHabitMarkMinShare = 0.08;
  static const double overviewNumberCardPaddingH = 14;
  static const double overviewNumberCardPaddingTop = 14;
  static const double overviewNumberCardPaddingBottom = 12;
  static const double overviewBarTrackHeight = 52;
  static const double overviewBarColumnMinHeight = 60;
  static const double overviewBarWidthShare = 0.62;
  static const double overviewBarMaxWidth = 30;
  static const double overviewBarMinWidth = 6;
  static const double overviewBarZeroHeight = 3;
  static const double overviewBarMinFillShare = 0.10;
  static const double overviewBarGhostShare = 0.22;
  static const double overviewBarGhostStroke = 1.5;
  static const double overviewBarSelectedBorder = 2;
  static const double overviewBarTodayDot = 4;
  static const double overviewBarColumnGap = 2;
  static const double overviewBarTopRadius = 5;
  static const double overviewBarBottomRadius = 2;
  static const double overviewProjectBarHeight = 4;
  static const double overviewAchievementTile = 24;
  static const double overviewAchievementRadius = 8;
  static const double overviewHeroNumberSize = 33;
  static const double overviewHeroUnitSize = 14;
  static const double overviewBriefGreetingSize = 19;
  static const double overviewBriefTextSize = 16;
  static const double overviewBriefPercentSize = 18;
  static const double overviewBriefPercentCompactSize = 14;
  static const double overviewSectionHeadingSize = 18;
  static const double overviewGroupTitleSize = 15;
  static const double overviewWeekdayLabelSize = 11;
  static const double overviewTrackAlpha = 0.10;
  static const double overviewCountBadgeAlpha = 0.08;
  static const double overviewHabitFillAlpha = 0.75;
  static const double overviewBarPastAlpha = 0.42;
  static const double overviewBarSelectedBgAlpha = 0.13;
  static const double overviewBarHoverAlpha = 0.05;
  static const double overviewBarZeroAlpha = 0.30;
  static const double overviewBarGhostAlpha = 0.28;
  static const double overviewPriorityFillAlpha = 0.16;

  /// The scene of an empty state (an empty list, a finished day), in place of
  /// an icon badge.
  static const double emptySceneWidth = 240;
  static const double emptySceneHeight = 160;

  /// The drag handle at the top of a bottom sheet.
  static const double sheetHandleWidth = 40;
  static const double sheetHandleHeight = 4;

  /// The pill behind a navigation icon (bottom bar and rail).
  static const double navPillWidth = 56;
  static const double navPillHeight = 32;

  /// A collapsed side bar's world group line.
  static const double groupLineWidth = 24;

  /// The "coming soon" dot on a navigation icon.
  static const double soonDot = 6;

  /// The active-tab indicator under a world tab.
  static const double tabIndicator = 3;

  /// The smallest height of a list row that has two lines of text (a habit).
  static const double listRow = 64;

  /// The progress ring of a counter row (a habit with a daily target above
  /// one): its outer size, its stroke and the core inside it.
  static const double counterRing = 26;
  static const double counterRingStroke = 4;
  static const double counterRingCore = 18;
  static const double counterRingIcon = 12;

  /// The icon tile of the «عادة جديدة» button.
  static const double addTile = 32;

  /// A counter row keeps its count and «+1» beside the name while the row is
  /// at least this wide at the default text size (it scales with the text);
  /// narrower, they go under the name.
  static const double counterInlineWidth = 300;

  /// The «+1» button of a counter row.
  static const double stepButtonWidth = 52;
  static const double stepButtonHeight = 48;

  /// The width of the number field between a stepper's − and + buttons.
  static const double stepperField = 96;
  static const double habitTargetField = 80;
  static const double habitStepSmall = 40;

  /// A weekday toggle's visible round disc (inside a [touchTarget] tap area).
  static const double dayToggle = 44;

  /// A day cell of the history strip (used by legacy row), calendar gaps,
  /// and legend swatches.
  static const double stripCell = 28;
  static const double habitCalendarGap = 6;
  static const double legendSwatch = 16;

  /// Habit Today summary card geometry and typography overrides.
  static const double habitTodayCountSize = 56;
  static const double habitTodayCountCompactSize = 40;
  static const double habitTodayCountTracking = -1.0;
  static const double habitTodayTextSize = 15;
  static const double habitTodayDoneIcon = 56;
  static const double habitTodayDoneCheck = 40;
  static const double habitTodayButtonHeight = 44;
  static const double habitTodayButtonPaddingH = 14;
  static const double habitTodayPaddingH = 2;
  static const double habitTodayBarHeight = 6;

  /// Habit list card and sheet shared text-scale/spacing geometry.
  static const double habitCardGap = 10;
  static const double habitCardHeaderGap = 14;
  static const double habitTextGap = 2;
  static const double habitGhostCheckAlpha = 0.5;
  static const double habitBaseTextSize = 16;
  static const double habitLargeTextSize = 24;
  static const double habitTargetMinField = 56;
  static const double habitCardRing = 56;
  static const double habitCardRingStroke = 5;
  static const double habitCardRingFillInset = 3;
  static const double habitCardRingCheck = 26;
  static const double habitCardNameSize = 17;
  static const double habitCardCounterCountSize = 17;
  static const double habitCardCounterTargetSize = 11;
  static const double habitOffDashWidth = 12;
  static const double habitOffDashHeight = 2;
  static const double habitNotDueOpacity = 0.9;
  static const double habitNotDueGroupOpacity = 0.85;

  /// Habit streak badge geometry.
  static const double habitStreakMinHeight = 26;
  static const double habitStreakIcon = 14;
  static const double habitStreakRingGap = 2;
  static const double habitStreakOuterRingSpread = 3;

  /// Habit sheet summary header, 168 px counter ring, and streak display.
  static const double habitSheetSummaryRing = 64;
  static const double habitSheetSummaryRingStroke = 6;
  static const double habitSheetSummaryNameSize = 18;
  static const double habitSheetRing = 168;
  static const double habitSheetRingStroke = 8;
  static const double habitSheetCountSize = 38;
  static const double habitSheetStreakSize = 28;

  /// Habit skeleton card heights.
  static const double habitSkeletonTodayHeight = 96;
  static const double habitSkeletonCardHeight = 104;

  /// A button-shaped block in a list skeleton.
  static const double skeletonButtonWidth = 48;
  static const double skeletonButtonHeight = 36;

  /// A color swatch: its round disc, and the thick ring around the chosen one.
  /// The tap area is [touchTarget].
  static const double swatchDisc = 32;
  static const double swatchRing = 2;

  /// The height of an intro pop-up's scene band along the top of the card.
  static const double introBand = 78;

  /// The icon tile of a row or a point inside an intro pop-up.
  static const double introTile = 36;

  /// The dots of a step indicator: the other steps and the current one.
  static const double stepDot = 8;
  static const double stepDotCurrent = 22;

  /// The round close button's visible disc inside its [touchTarget] area.
  static const double closeDisc = 36;

  /// The box of a checkbox row, and the glyph inside it.
  static const double checkBox = 24;
  static const double checkBoxIcon = 16;

  /// The Namaa mark at the top of the side bar.
  static const double brandMark = 40;

  /// Focus countdown ring diameters: min, phone max, tablet max, desktop max,
  /// and horizontal inset inside the card.
  static const double focusRingMin = 168;
  static const double focusRingPhoneMax = 220;
  static const double focusRingTabletMax = 240;
  static const double focusRingDesktopMax = 232;
  static const double focusRingInset = 8;

  /// Focus countdown ring stroke widths at >= focusRingPhoneMax and below.
  static const double focusRingStroke = 12;
  static const double focusRingStrokeCompact = 10;

  /// Focus countdown digit max size, ring-diameter multiplier, and >5-char scale.
  static const double focusTimeMaxFontSize = 66;
  static const double focusTimeFontScale = 0.25;
  static const double focusTimeLongScale = 0.84;

  /// Focus primary start/pause/resume action button dimensions and paused pill height.
  static const double focusPrimaryButtonHeight = 56;
  static const double focusPrimaryButtonMinWidth = 148;
  static const double focusNudgeButtonSize = 56;

  /// The custom-lengths sheet: the value box keeps at least this width beside
  /// − and +, its number field is [focusCustomInputWidth] wide at normal text,
  /// and its small icons (error, note) are [focusCustomNoteIcon].
  static const double focusCustomValueBasis = 120;
  static const double focusCustomInputWidth = 48;
  static const double focusCustomNoteIcon = 16;
  static const double focusCustomStepIcon = 20;
  static const double focusCustomStepIconLarge = 28;

  /// The text scale from which the custom-lengths rows wrap and their buttons
  /// grow to [focusNudgeButtonSize].
  static const double focusCustomLargeTextScale = 1.5;
  static const double focusSecondaryButtonPaddingH = 14;
  static const double focusPausedPillMinHeight = 32;
  static const double focusTaskLineGap = 6;

  /// Read-only select field dimensions (the Focus task selector).
  static const double selectFieldMinHeight = 56;
  static const double selectFieldPaddingH = 14;
  static const double selectFieldIconGap = 10;
  static const double selectFieldChevron = 18;

  /// Single-choice radio row dimensions (the Focus task picker rows).
  static const double radioRowMinHeight = 60;
  static const double radioRowPaddingV = 6;
  static const double radioRowPaddingH = 12;
  static const double radioRowMetaGap = 2;
  static const double radioRing = 24;
  static const double radioRingStroke = 2;
  static const double radioCheck = 14;

  /// Picker sheet list top padding and empty-state tile dimensions.
  static const double pickerListTop = 4;
  static const double pickerEmptyTile = 44;
  static const double pickerEmptyIcon = 22;

  /// Focus statistics, history rows, loading skeleton, empty and error cards.
  static const double focusStatPaddingH = 14;
  static const double focusStatLineGap = 2;
  static const double focusHistoryHeadTop = 14;
  static const double focusHistoryHeadBottom = 10;
  static const double focusHistoryRowMinHeight = 76;
  static const double focusHistoryTile = 40;
  static const double focusHistoryLineGap = 2;
  static const double focusHistoryLoadMoreMinHeight = 56;
  static const double focusHistorySpinner = 18;
  static const double focusHistorySpinnerStroke = 2;
  static const double focusHistorySpinnerGap = 10;
  static const double focusHistoryLoadMoreThreshold = 240;
  static const double focusSkeletonStatHeight = 76;
  static const double focusSkeletonTitleHeight = 13;
  static const double focusSkeletonSubHeight = 10;
  static const double focusSkeletonPointsWidth = 56;
  static const double focusEmptyBodyMaxWidth = 320;
  static const double focusErrorBadge = 48;

  /// Floating timer pill rendered over non-Focus pages.
  static const double focusFloatingBadge = 36;
  static const double focusFloatingPaddingStart = 6;
  static const double focusFloatingPaddingEnd = 14;
  static const double focusFloatingPaddingV = 6;
}
