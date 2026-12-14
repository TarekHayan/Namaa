/// The mind map canvas tokens: how a saved idea color resolves to one of the
/// six idea colors, and the canvas sizes.
///
/// The six colors themselves belong to the theme (`NamaaTheme.mapNodes`, read
/// through `AppColors.mapNodes`). Like the other theme files, this is the only
/// place the rest of these values is written; the canvas and the sheets use
/// them by name.
library;

import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// The six idea colors' identities in their fixed order: blue, purple, red,
/// orange, yellow and green. The order is the contract with the picker and
/// with the theme's `mapNodes`.
///
/// Saved values are never rewritten. Every value an earlier palette stored
/// ([earlierStored], [legacyArgb], [legacyConnectionSlate]) keeps working: it
/// stands for one of the six colors through [_earlierPosition].
abstract final class AppMapColors {
  /// The value a pick of each of the six idea colors stores: blue, purple,
  /// red, orange, yellow, green. Each is the value maps already saved for
  /// that color, so existing saves stay identical.
  static const List<int> stored = [
    0xFF336A88,
    0xFF76557E,
    0xFF8A4F62,
    0xFF885346,
    0xFF77602D,
    0xFF397054,
  ];

  /// The ten values the previous (pastel) palette stored, by position: sea,
  /// plum, sand, clay, green, slate, rose, moss, indigo and umber.
  static const List<int> earlierStored = [
    0xFF336A88,
    0xFF76557E,
    0xFF77602D,
    0xFF885346,
    0xFF397054,
    0xFF4B5D6E,
    0xFF8A4F62,
    0xFF5A6B34,
    0xFF4E568C,
    0xFF6F5F4B,
  ];

  /// The ten colors the first maps stored (emerald, forest, sage, mint, teal,
  /// blue, purple, amber, rose, neutral), at the same positions as
  /// [earlierStored].
  static const List<int> legacyArgb = [
    0xff10b981,
    0xff059669,
    0xff84cc16,
    0xff14b8a6,
    0xff06b6d4,
    0xff3b82f6,
    0xffa855f7,
    0xfff59e0b,
    0xfff43f5e,
    0xff94a3b8,
  ];

  /// The six colors that each of the ten earlier positions now draws as:
  /// blue, purple, yellow, orange, green, blue, red, green, purple, orange.
  static const List<int> _earlierPosition = [0, 1, 4, 3, 5, 0, 2, 5, 1, 3];

  /// The slate that older maps stored as their default connection color; it
  /// draws as the first idea color (blue), like the first legacy color.
  static const int legacyConnectionSlate = 0xff64748b;

  /// The positions of the six idea colors in the theme's `mapNodes`, so a
  /// default is named, not counted.
  static const int blue = 0;
  static const int purple = 1;
  static const int red = 2;
  static const int orange = 3;
  static const int yellow = 4;
  static const int green = 5;

  /// The position (0 to 5) of the idea color a saved [argb] stands for, or
  /// null for a color this palette does not know.
  static int? indexOf(int argb) {
    final current = stored.indexOf(argb);
    if (current >= 0) return current;
    final earlier = earlierStored.indexOf(argb);
    if (earlier >= 0) return _earlierPosition[earlier];
    final legacy = legacyArgb.indexOf(argb);
    if (legacy >= 0) return _earlierPosition[legacy];
    if (argb == legacyConnectionSlate) return 0;
    return null;
  }

  /// The color to draw for a saved [argb] in the theme of [colors]. A color
  /// outside the palette draws as it is.
  static Color resolve(int argb, AppColors colors) {
    final index = indexOf(argb);
    return index == null ? Color(argb) : colors.mapNodes[index];
  }

  /// The value a pick of the idea color at [index] stores.
  static int storedArgb(int index) => stored[index];
}

/// Visual metrics for one idea kind (by kind, not by level).
@immutable
final class AppMapKindMetrics {
  const AppMapKindMetrics({
    required this.width,
    required this.height,
    required this.radius,
    required this.titleSize,
    required this.titleWeight,
    required this.titleLineHeight,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.gap,
  });

  final double width;
  final double height;
  final double radius;
  final double titleSize;
  final FontWeight titleWeight;
  final double titleLineHeight;
  final double horizontalPadding;
  final double verticalPadding;
  final double gap;

  double get descriptionSize => titleSize - 3 < 11 ? 11 : titleSize - 3;
}

/// Kept only for existing test expectations until tests are updated in a later
/// step; production code reads [AppMapSizes] and [AppMapKindMetrics].
abstract final class AppMapLevelLooks {
  static double fillShare(int level) => level <= 0 ? 1.0 : 0.20;
  static const double touchTarget = 48;
}

/// Canvas and editor sizes.
abstract final class AppMapSizes {
  /// The five kinds at 100% text scale.
  static const AppMapKindMetrics centralKind = AppMapKindMetrics(
    width: 252,
    height: 96,
    radius: 28,
    titleSize: 19,
    titleWeight: FontWeight.w700,
    titleLineHeight: 1.2,
    horizontalPadding: 18,
    verticalPadding: 10,
    gap: 12,
  );

  static const AppMapKindMetrics mainIdeaKind = AppMapKindMetrics(
    width: 188,
    height: 56,
    radius: 16,
    titleSize: 16,
    titleWeight: FontWeight.w700,
    titleLineHeight: 1.25,
    horizontalPadding: 14,
    verticalPadding: 8,
    gap: 8,
  );

  static const AppMapKindMetrics branchKind = AppMapKindMetrics(
    width: 164,
    height: 42,
    radius: 999,
    titleSize: 14,
    titleWeight: FontWeight.w600,
    titleLineHeight: 1.25,
    horizontalPadding: 10,
    verticalPadding: 3,
    gap: 8,
  );

  static const AppMapKindMetrics taskKind = AppMapKindMetrics(
    width: 172,
    height: 50,
    radius: 12,
    titleSize: 13,
    titleWeight: FontWeight.w500,
    titleLineHeight: 1.25,
    horizontalPadding: 10,
    verticalPadding: 6,
    gap: 10,
  );

  static const AppMapKindMetrics noteKind = AppMapKindMetrics(
    width: 136,
    height: 56,
    radius: 16,
    titleSize: 12,
    titleWeight: FontWeight.w500,
    titleLineHeight: 1.3,
    horizontalPadding: 12,
    verticalPadding: 6,
    gap: 0,
  );

  /// Task corner radius (also referenced by existing tests).
  static const double kindRoundedRadius = 12;

  /// Title and description line limits.
  static const int titleMaxLines = 2;
  static const int lowZoomTitleMaxLines = 1;
  static const int descriptionMaxLines = 2;
  static const double descriptionGap = 2;

  /// Central progress ring and subtitle tokens.
  static const double centralRingSize = 52;
  static const double centralRingStrokeRatio = 0.09;
  static const double centralRingTextSize = 13;
  static const double centralRingTrackOpacity = 0.20;
  static const double centralSubtitleSize = 12;
  static const double centralSubtitleOpacity = 0.80;
  static const double centralSubtitleGap = 2;
  static const double centralHaloWidth = 6;
  static const double centralHaloOpacity = 0.16;

  /// Family color fill and border opacities on main idea and lines.
  static const double mainFillOpacity = 0.20;
  static const double mainBorderWidth = 2.0;
  static const double mainBorderOpacity = 0.60;

  /// Branch start color bar and padding tokens.
  static const double branchColorBarWidth = 10;
  static const double branchStartPadding = 18;
  static const double branchBorderWidth = 1.0;

  /// Task border and done opacity tokens.
  static const double taskBorderWidth = 1.0;
  static const double taskDoneSurfaceOpacity = 0.70;
  static const double doneStrikeOpacity = 0.60;

  /// Counter pill tokens (main idea and branch).
  static const double counterFontSize = 12;
  static const double counterHorizontalPadding = 8;
  static const double counterVerticalPadding = 2;
  static const double counterFillOpacity = 0.10;

  /// Note bubble tail and border tokens.
  static const double noteTailSize = 12;
  static const double noteBorderWidth = 1.0;
  static const double noteGap = 12;

  /// Status circle (22 px visual inside at least 48 px tap target).
  static const double statusCircle = 22;
  static const double statusCheckIcon = 14;
  static const double statusCircleStroke = 2.0;

  /// State rings (drawn outside with strokeAlignOutside).
  static const double ringOffset = 3;
  static const double hoverRingWidth = 1.5;
  static const double hoverRingOpacity = 0.40;
  static const double selectionRingWidth = 2.5;
  static const double focusRingWidth = 3.0;

  /// Drop target dashed outline and refused reason pill.
  static const double dropOutline = 2.5;
  static const double dropOutlineOffset = 4.0;
  static const double dropDashLength = 6;
  static const double dropDashGap = 4;
  static const double reasonTopGap = 10;
  static const double reasonMaxWidth = 220;
  static const double reasonRadius = 10;
  static const double reasonHorizontalPadding = 10;
  static const double reasonVerticalPadding = 6;
  static const double reasonFontSize = 12;
  static const double reasonLineHeight = 16 / 12;
  static const double reasonBorderWidth = 1;

  /// In-place rename field inside a node card.
  static const double renameInset = 6;
  static const double renameRadius = 8;
  static const double renameBorderWidth = 1.5;
  static const double renameFontSize = 13;
  static const double renameHorizontalPadding = 8;
  static const double renameFillOpacity = 0.78;

  /// Parent line widths by depth level (1 / 2 / 3+) and opacity.
  static const double lineWidthLevel1 = 5.0;
  static const double lineWidthLevel2 = 3.2;
  static const double lineWidthLevel3 = 2.0;
  static const double parentLineOpacity = 0.78;
  static const double lineMutedOpacity = 0.25;

  static double lineWidthForLevel(int level) => level <= 1
      ? lineWidthLevel1
      : level == 2
      ? lineWidthLevel2
      : lineWidthLevel3;

  /// Legacy test-only constants; replaced in lib by [lineWidthForLevel].
  static const double lineWidth = 2.5;
  static const double dashedLine = 7;
  static const double dottedLine = 1;

  /// Opacity of the idea being dragged.
  static const double dragOpacity = 0.35;

  /// Side links: dashed 5/6, 1.6 px, quiet grey 45%.
  static const double sideLineWidth = 1.6;
  static const double sideLineHighlight = 3.6;
  static const double sideDash = 5;
  static const double sideGap = 6;
  static const double sideLineOpacity = 0.45;

  /// How far a side link bows, in canvas units.
  static const double sideBow = 70;

  /// The canvas zoom: smallest manual zoom, smallest fit zoom, largest, a step
  /// of the buttons and keys, the zoom below which descriptions are hidden, and
  /// low-zoom 1-line mode.
  static const double minZoom = 0.2;
  static const double fitMinZoom = 0.1;
  static const double maxZoom = 3;
  static const double zoomStep = 1.25;
  static const double detailZoom = 0.6;
  static const double lowZoom = 0.55;

  /// The room kept around the map when it is fitted, and the largest fit zoom.
  static const double fitMargin = 100;
  static const double fitMarginNarrow = 24;
  static const double fitMaxZoom = 1;

  /// A key press pans the view this far, and Alt with an arrow moves the
  /// selected idea this far.
  static const double keyPan = 60;
  static const double nudge = 40;

  /// The background dots and grid of the canvas.
  static const double patternGap = 22;
  static const double patternDot = 1;
  static const double patternAlpha = 0.1;
  static const double patternPreviewGap = 8;
  static const double patternPreviewAlpha = 0.2;

  /// A new idea's dashed placeholder.
  static const double placeholderWidth = 164;
  static const double placeholderHeight = 42;
  static const double placeholderRadius = 12;

  /// The room the label of a drop target takes above the idea.
  static const double dropLabelGap = 10;
  static const double dropTilt = -0.05;

  /// Hit padding added around an idea when looking for a drop target.
  static const double dropSlop = 6;

  /// The floating top bar and overflow menu.
  static const double topBarMargin = 10;
  static const double topBarDesktopWidth = 560;
  static const double topBarHeight = 52;
  static const double topBarRadius = 20;
  static const double topBarAlpha = 0.94;
  static const double topBarCompactWrapWidth = 360;
  static const double topBarProgressWidth = 44;
  static const double topBarProgressHeight = 4;
  static const double moreMenuWidth = 220;
  static const double tool = 48;
  static const double toolSmall = 40;

  /// Selected idea tools capsule (phone bottom center, desktop floating).
  static const double toolsCapsuleBottom = 16;
  static const double toolsCapsuleRadius = 20;
  static const double toolsCapsuleAlpha = 0.96;
  static const double toolsCapsuleButtonWidth = 56;
  static const double toolsCapsuleButtonHeight = 52;
  static const double toolsDesktopButtonHeight = 40;
  static const double toolbarGap = 12;
  static const double toolbarEdge = 10;
  static const double handleArea = 48;
  static const double handleDisc = 32;

  /// Zoom corner controls.
  static const double zoomPhoneBottom = 84;
  static const double zoomPhoneStart = 10;
  static const double zoomDesktopEdge = 14;
  static const double zoomGroupRadius = 16;
  static const double zoomSmallWrapMaxWidth = 170;
  static const double zoomPercentMinWidth = 34;

  /// Unified arrange and appearance panel (desktop popover / phone sheet).
  static const double arrangePanelWidth = 300;
  static const double arrangePanelGap = 8;
  static const double diagramWidth = 44;
  static const double diagramHeight = 30;
  static const double diagramLine = 1.2;
  static const double diagramDot = 2;
  static const double diagramRoot = 3;
  static const double arrangeThumbMinHeight = 56;

  /// Idea editor desktop popover and phone bottom sheet.
  static const double ideaPopoverWidth = 320;
  static const double ideaPopoverMaxHeight = 460;
  static const double ideaPopoverControlHeight = 44;
  static const double ideaPopoverSectionGap = 10;
  static const double ideaPopoverLabelGap = 4;
  static const double ideaPopoverGap = 14;
  static const double ideaPopoverEdge = 12;
  static const double phoneSheetMaxHeightFactor = 0.88;

  /// Quick add bar (400 px desktop, full width phone) and shape chips.
  static const double quickAddWidth = 400;
  static const double quickAddEdge = 10;
  static const double quickAddDesktopBottom = 20;
  static const double quickAddChipHeight = 48;

  static const double previewMaxWidth = 220;
  static const double lineShapePreviewHeight = 36;
  static const double sampleDot = 6;

  /// Spacing slider (70%..160% factor mapped to 84..300 stored spacing).
  static const double spacingMin = 84;
  static const double spacingMax = 300;
  static const double spacingFactorMin = 0.70;
  static const double spacingFactorMax = 1.60;
  static const double spacingFactorStep = 0.05;

  /// Library cards, live thumbnails, 4-column desktop grid and 236 px menu.
  static const double cardRadius = 20;
  static const double cardProgress = 3;
  static const double thumbAspect = 160 / 96;
  static const double thumbRadius = 12;
  static const double thumbMaxScale = 0.30;
  static const double thumbReferenceWidth = 160;
  static const double newMapMenuWidth = 236;
  static const double newMapMenuItemMinHeight = 52;
  static const double libraryMaxWidth = 1240;
  static const double twoColumnsFrom = 360;
  static const double fourColumnsFrom = 900;
  static const double gridGap = 12;
}
