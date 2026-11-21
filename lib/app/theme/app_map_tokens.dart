/// The mind map canvas tokens: the ten idea colors (a light and a dark value
/// each), how a saved color resolves to them, and the canvas sizes.
///
/// Like the other theme files, this is the only place these values are
/// written; the canvas and the sheets use them by name.
library;

import 'package:flutter/widgets.dart';

/// One of the ten idea colors, with the value used on a light page and the
/// one used on a dark page.
@immutable
final class AppMapSwatch {
  const AppMapSwatch({required this.light, required this.dark});

  final Color light;
  final Color dark;

  /// The color for a page of [brightness].
  Color of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// The value a new choice of this swatch stores: the light value.
  int get storedArgb => light.toARGB32();
}

/// The ten idea colors in their fixed order: sea, plum, sand, clay, green,
/// slate, rose, moss, indigo and umber. The order is the contract with the
/// palette of earlier maps ([legacyArgb]) and with the picker.
abstract final class AppMapColors {
  static const List<AppMapSwatch> swatches = [
    AppMapSwatch(light: Color(0xFF336A88), dark: Color(0xFF92C6E5)),
    AppMapSwatch(light: Color(0xFF76557E), dark: Color(0xFFD2B0DA)),
    AppMapSwatch(light: Color(0xFF77602D), dark: Color(0xFFD3BB8A)),
    AppMapSwatch(light: Color(0xFF885346), dark: Color(0xFFE7AEA0)),
    AppMapSwatch(light: Color(0xFF397054), dark: Color(0xFF97CCAE)),
    AppMapSwatch(light: Color(0xFF4B5D6E), dark: Color(0xFFA9B8C6)),
    AppMapSwatch(light: Color(0xFF8A4F62), dark: Color(0xFFE3A9BB)),
    AppMapSwatch(light: Color(0xFF5A6B34), dark: Color(0xFFBFCB8F)),
    AppMapSwatch(light: Color(0xFF4E568C), dark: Color(0xFFAEB4E6)),
    AppMapSwatch(light: Color(0xFF6F5F4B), dark: Color(0xFFCDBBA3)),
  ];

  /// The ten colors earlier maps stored (emerald, forest, sage, mint, teal,
  /// blue, purple, amber, rose, neutral). Each draws as the swatch at the same
  /// position; the saved value is never rewritten.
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

  /// The slate that older maps stored as their default connection color; it
  /// draws as the first swatch, like the first legacy color.
  static const int legacyConnectionSlate = 0xff64748b;

  /// The position (0 to 9) of the swatch a saved [argb] stands for, or null
  /// for a color this palette does not know.
  static int? indexOf(int argb) {
    final legacy = legacyArgb.indexOf(argb);
    if (legacy >= 0) return legacy;
    if (argb == legacyConnectionSlate) return 0;
    for (var i = 0; i < swatches.length; i++) {
      if (swatches[i].storedArgb == argb) return i;
    }
    return null;
  }

  /// The color to draw for a saved [argb] on a page of [brightness]. A color
  /// outside the palette draws as it is.
  static Color resolve(int argb, Brightness brightness) {
    final index = indexOf(argb);
    return index == null ? Color(argb) : swatches[index].of(brightness);
  }

  /// The value a pick of the swatch at [index] stores.
  static int storedArgb(int index) => swatches[index].storedArgb;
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

  /// The icon beside the title.
  double get iconSize => titleSize + 2;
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

  /// The corners of an idea by shape.
  static const double roundedRadius = 14;
  static const double rectangleRadius = 4;
  static const double centralRadius = 18;

  /// The status mark of an idea, its check and the gap that follows it.
  static const double statusMark = 18;
  static const double statusCheck = 12;
  static const double statusRing = 2;
  static const double nodeGap = 8;

  /// The link mark at the end of a linked idea.
  static const double linkMark = 15;

  /// The outline of an idea, of a glass idea, and of a drop target.
  static const double nodeOutline = 1.5;
  static const double glassOutline = 1;
  static const double dropOutline = 2;

  /// The selected ring: a gap in the page color, then the ring.
  static const double selectionGap = 2;
  static const double selectionRing = 3;

  /// How strongly the idea color tints the idea (light and dark pages), and a
  /// glass idea's tint.
  static const double tintLight = 0.12;
  static const double tintDark = 0.2;
  static const double glassTint = 0.08;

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
  /// and the zoom below which descriptions and icons are hidden.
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

  /// An icon choice in the idea sheet and its grid width.
  static const double iconChoice = 44;
  static const double shapeSample = 22;
  static const double shapeSampleHeight = 14;

  /// The live preview of an idea in the sheet.
  static const double previewMaxWidth = 220;

  /// A background choice's preview height.
  static const double backgroundPreview = 40;

  static const double curveSampleWidth = 200;
  static const double curveSampleHeight = 40;
  static const double sampleDot = 6;
  static const double sampleRectangleRadius = 2;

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
