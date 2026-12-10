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

/// How an idea of one size is drawn.
@immutable
final class AppMapNodeMetrics {
  const AppMapNodeMetrics({
    required this.titleSize,
    required this.maxWidth,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.minHeight,
    required this.circleDiameter,
  });

  /// The title's font size; the description is [descriptionSize] of it.
  final double titleSize;

  /// The widest an idea grows before its text wraps.
  final double maxWidth;
  final double horizontalPadding;
  final double verticalPadding;
  final double minHeight;

  /// The size of a circle-shaped idea.
  final double circleDiameter;

  /// The description's font size: three less than the title, at least 11.
  double get descriptionSize => titleSize - 3 < 11 ? 11 : titleSize - 3;
}

/// How an idea looks at each level of the map (the approved "MapLevelLooks"
/// board). The box sizes and title sizes that the layout engine also needs
/// live in the domain's `MapLevelLook`; everything that is only drawing is
/// here. Index 0 is the central idea, 1 the main ideas, 2 everything deeper.
abstract final class AppMapLevelLooks {
  static int _at(int level) => level <= 0
      ? 0
      : level == 1
      ? 1
      : 2;

  /// The title's font weight.
  static FontWeight titleWeight(int level) =>
      const [FontWeight.w700, FontWeight.w700, FontWeight.w600][_at(level)];

  /// The share of the idea color in the fill (the central idea is solid).
  static double fillShare(int level) => const [1.0, 0.14, 0.07][_at(level)];

  /// The border width (the central idea has none).
  static double borderWidth(int level) => const [0.0, 2.0, 1.5][_at(level)];

  /// The inner padding of a rectangular idea, across and down.
  static const double horizontalPadding = 12;
  static double verticalPadding(int level) => const [4.0, 9.0, 7.0][_at(level)];

  /// The title's line height: the central idea's and the others'.
  static double lineHeight(int level) => level <= 0 ? 1.35 : 1.4;

  /// A circle or a sticky note keeps this padding around its text, and its
  /// small row of status and link sits this far above the title, with this gap
  /// between the marks.
  static const double roundPadding = 4;
  static const double roundRowGap = 6;
  static const double roundRowBottom = 3;

  /// The share of a circle's width and height its text may
  /// take before the shape grows.
  static const double circleTextShare = 0.72;

  /// The shape grows by this factor, at most this many times, until the text
  /// fits.
  static const double growth = 1.12;
  static const int growthAttempts = 24;

  /// A pill's touch area is expanded (without drawing) to this size.
  static const double touchTarget = 48;
}

/// Canvas and editor sizes.
abstract final class AppMapSizes {
  /// Small, medium and large ideas.
  static const List<AppMapNodeMetrics> nodes = [
    AppMapNodeMetrics(
      titleSize: 13,
      maxWidth: 150,
      horizontalPadding: 10,
      verticalPadding: 7,
      minHeight: 36,
      circleDiameter: 92,
    ),
    AppMapNodeMetrics(
      titleSize: 15,
      maxWidth: 190,
      horizontalPadding: 12,
      verticalPadding: 9,
      minHeight: 44,
      circleDiameter: 110,
    ),
    AppMapNodeMetrics(
      titleSize: 17,
      maxWidth: 230,
      horizontalPadding: 14,
      verticalPadding: 12,
      minHeight: 54,
      circleDiameter: 130,
    ),
  ];

  /// The central idea.
  static const AppMapNodeMetrics central = AppMapNodeMetrics(
    titleSize: 18,
    maxWidth: 240,
    horizontalPadding: 20,
    verticalPadding: 14,
    minHeight: 56,
    circleDiameter: 110,
  );

  /// The corners of an idea by shape: a task is a rounded rectangle.
  static const double kindRoundedRadius = 12;
  static const double rectangleRadius = 4;

  /// A sticky note (a note idea): the radius of its three plain corners, the
  /// size of its folded corner (the end-top one) and how much of the idea
  /// color fills the card and its fold.
  static const double noteRadius = 4;
  static const double noteFold = 14;
  static const double noteFillShare = 0.24;
  static const double noteFoldShare = 0.5;

  /// The status mark of an idea, its check and the gap that follows it.
  static const double statusMark = 18;
  static const double statusCheck = 12;
  static const double statusRing = 2;
  static const double nodeGap = 8;

  /// The link mark at the end of a linked idea.
  static const double linkMark = 15;

  /// The outline of an idea and of a drop target.
  static const double dropOutline = 2;

  /// The selected ring: a gap in the page color, then the ring.
  static const double selectionGap = 2;
  static const double selectionRing = 3;

  /// The opacity of a finished idea, of the idea being dragged and of a
  /// parent line.
  static const double doneOpacity = 0.78;
  static const double dragOpacity = 0.35;
  static const double lineOpacity = 0.75;
  static const double sideLineOpacity = 0.8;
  static const double lineMutedOpacity = 0.25;

  /// The width of a side link, of an emphasized one, and of its dashes.
  static const double sideLineWidth = 1.8;
  static const double sideLineHighlight = 3.6;
  static const double sideDash = 6;
  static const double sideGap = 5;

  /// Dashes of the dashed and the dotted line styles.
  static const double dashedLine = 7;
  static const double dashedGap = 5;
  static const double dottedLine = 1;
  static const double dottedGap = 4;

  /// How far a side link bows, in canvas units.
  static const double sideBow = 70;

  /// The canvas zoom: smallest, largest, a step of the buttons and keys,
  /// and the zoom below which descriptions are hidden.
  static const double minZoom = 0.2;
  static const double maxZoom = 3;
  static const double zoomStep = 1.25;
  static const double detailZoom = 0.6;

  /// The room kept around the map when it is fitted, and the largest fit zoom.
  static const double fitMargin = 100;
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
  static const double placeholderWidth = 150;
  static const double placeholderHeight = 44;
  static const double placeholderRadius = 12;

  /// The room the label of a drop target takes above the idea.
  static const double dropLabelGap = 10;
  static const double dropTilt = -0.05;

  /// Hit padding added around an idea when looking for a drop target.
  static const double dropSlop = 6;

  /// The editor's top bar: phone and wide.
  static const double topBarPhone = 56;
  static const double topBarWide = 64;

  /// The tool buttons of the top bar and the view controls.
  static const double tool = 48;
  static const double toolSmall = 40;

  /// The little progress line under the title, and its width.
  static const double progressWidth = 32;
  static const double progressHeight = 4;

  /// The arrange menu's width, how far it sits from the end on wide screens,
  /// a row's height and its tiny diagram.
  static const double arrangeMenuWidth = 260;
  static const double arrangeMenuEnd = 180;
  static const double arrangeRow = 52;
  static const double diagramWidth = 44;
  static const double diagramHeight = 30;
  static const double diagramLine = 1.2;
  static const double diagramDot = 2;
  static const double diagramRoot = 3;

  /// The selection bar on a phone: its main button and the others.
  static const double barButton = 52;

  /// The floating toolbar's button height, and its offset above the idea.
  static const double toolbarButton = 44;
  static const double toolbarGap = 12;
  static const double toolbarEdge = 8;

  /// The «+» handle: its tap area and its disc.
  static const double handleArea = 48;
  static const double handleDisc = 32;

  /// The attached quick-add field on wide screens.
  static const double quickAddWidth = 280;

  /// The live preview of an idea in the sheet.
  static const double previewMaxWidth = 220;

  /// A background choice's preview height.
  static const double backgroundPreview = 40;

  static const double curveSampleWidth = 200;
  static const double curveSampleHeight = 40;
  static const double sampleDot = 6;

  /// The tiny preview of a line shape in the map appearance sheet.
  static const double lineShapePreviewHeight = 36;

  /// The smallest and largest spacing the map can have, and its step.
  static const double spacingMin = 120;
  static const double spacingMax = 300;

  /// The widths a connection can have.
  static const List<double> lineWidths = [1.5, 2.5, 4];

  /// A card in the library: the progress bar and its percentage.
  static const double cardProgress = 6;

  /// The widest the library grows, and where it gets two and three columns.
  static const double libraryMaxWidth = 1240;
  static const double twoColumnsFrom = 720;
  static const double threeColumnsFrom = 1100;
  static const double gridGap = 12;
}
