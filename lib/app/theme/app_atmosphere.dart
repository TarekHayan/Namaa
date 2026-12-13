/// Sizes of the world atmosphere: the symbol pattern, the light from above and
/// the touch of the world's scene at the end of the header. The strengths and
/// the symbols belong to the theme (`AppAtmosphere` in `namaa_theme.dart`).
library;

/// Where the symbols sit and how big the layers are. A window wider than
/// [wideFrom] uses the roomier values.
abstract final class AppAtmosphereMetrics {
  /// The window width from which the atmosphere uses its wide values.
  static const double wideFrom = 900;

  /// The distance between two symbols' cells: phone and wide.
  static const double cell = 66;
  static const double cellWide = 84;

  /// The glow reaches at least this far down.
  static const double glowMinHeight = 320;

  /// The glow's ellipse, as a share of the page width: phone and wide.
  static const double glowReach = 1.2;
  static const double glowReachWide = 0.7;

  /// Where the glow's middle color sits along its radius.
  static const double glowMidStop = 0.45;

  /// A symbol's first row sits this far from the top edge.
  static const double firstRow = 14;

  /// A symbol fainter than this is not drawn.
  static const double faintest = 0.02;

  /// A symbol is drawn on a grid of this size.
  static const double symbolGrid = 20;

  /// A symbol's line width on screen.
  static const double symbolStroke = 1.5;

  /// The scene at the header's end: size on a phone and when wide, its
  /// distance from the top and from the end edge.
  static const double sceneWidth = 112;
  static const double sceneHeight = 64;
  static const double sceneWidthWide = 220;
  static const double sceneHeightWide = 120;
  static const double sceneTop = 10;
  static const double sceneInset = 12;

  /// The share of the scene that stays solid before it fades toward the title.
  static const double sceneSolid = 0.5;
}
