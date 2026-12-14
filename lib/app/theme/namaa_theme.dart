/// The one active theme of the app and the values that define it.
///
/// The app shows one theme with fixed colors (the owner's decision of
/// 2026-11-21): the default is «نماء». It does not follow the device's light
/// or dark appearance. A theme is a single constant object holding, for every
/// world, its page base and accent family, plus the semantic colors, the
/// elevations, the map palette and the atmosphere. A second theme (a season, a
/// special day) is one more object of this class and changes no screen.
///
/// Widgets never read these values directly: `AppColors.of(context)` returns
/// the resolved tokens of the active theme for the active world.
library;

import 'package:flutter/material.dart';

import 'app_priority_palette.dart';
import 'app_world.dart';

/// The page base of one world: the page and three surfaces that step up in
/// lightness, borders and the three text strengths.
@immutable
final class AppWorldBase {
  const AppWorldBase({
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.surfaceTertiary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.borderStrong,
  });

  /// The page.
  final Color background;

  /// Surface 1: cards.
  final Color surface;

  /// Surface 2: raised parts.
  final Color surfaceSecondary;

  /// Surface 3: sheets, tracks, skeletons' base.
  final Color surfaceTertiary;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color borderStrong;
}

/// The semantic colors every world shares.
@immutable
final class AppSemanticColors {
  const AppSemanticColors({
    required this.warning,
    required this.warningText,
    required this.warningSoft,
    required this.error,
    required this.errorText,
    required this.errorSoft,
    required this.onError,
    required this.info,
    required this.infoText,
    required this.infoSoft,
    required this.scrim,
    required this.skeleton,
  });

  final Color warning;
  final Color warningText;
  final Color warningSoft;

  /// A filled error surface (a destructive button).
  final Color error;

  /// Error text and icons on the page surfaces.
  final Color errorText;
  final Color errorSoft;

  /// Text and icons on a filled [error] surface.
  final Color onError;

  /// Neutral information (slate, so it never reads as a world accent).
  final Color info;
  final Color infoText;
  final Color infoSoft;

  /// The dimmed layer behind sheets and dialogs.
  final Color scrim;

  /// A skeleton block (a loading placeholder).
  final Color skeleton;
}

/// The three elevations. Resting cards carry none: the border does.
@immutable
final class AppElevations {
  const AppElevations({
    required this.card,
    required this.raised,
    required this.overlay,
  });

  /// Elevation 1: resting cards and bars.
  final List<BoxShadow> card;

  /// Elevation 2: menus, tooltips, a dragged card.
  final List<BoxShadow> raised;

  /// Elevation 3: sheets, dialogs, drawers.
  final List<BoxShadow> overlay;
}

/// The atmosphere of a theme: the symbols each world scatters behind its pages
/// (SVG path data on a 20 by 20 grid), and how strong the layers are.
@immutable
final class AppAtmosphere {
  const AppAtmosphere({
    required this.symbols,
    required this.patternPeak,
    required this.glowTop,
    required this.glowMid,
    required this.fadeBelowHeader,
    required this.sceneOpacity,
  });

  /// The symbols of every world.
  final Map<AppWorld, List<String>> symbols;

  /// The symbol pattern's strongest opacity (right under the header).
  final double patternPeak;

  /// The glow's opacity at the top edge and half-way down it.
  final double glowTop;
  final double glowMid;

  /// How far the pattern and glow reach below the header and tabs.
  final double fadeBelowHeader;

  /// The touch of the world's scene at the end of the header.
  final double sceneOpacity;
}

/// Mind-map canvas colors that belong to the theme (note warm tones, drop
/// feedback, hover/focus rings). Read through `AppColors.of(context).mapPalette`.
@immutable
final class AppMapPalette {
  const AppMapPalette({
    required this.noteFill,
    required this.noteBorder,
    required this.noteText,
    required this.noteSelected,
    required this.dropValid,
    required this.dropRefusedBackground,
    required this.dropRefusedBorder,
    required this.dropRefusedText,
    required this.focusRing,
    required this.conflictBackground,
    required this.conflictBorder,
    required this.conflictText,
  });

  static const AppMapPalette namaa = AppMapPalette(
    noteFill: Color(0xFF3E3A26),
    noteBorder: Color(0x57FFD43B),
    noteText: Color(0xFFF6EFD2),
    noteSelected: Color(0xFFFFE9A0),
    dropValid: Color(0xFF3DDC84),
    dropRefusedBackground: Color(0xFF3A1D24),
    dropRefusedBorder: Color(0xFFFF8A8A),
    dropRefusedText: Color(0xFFFFD7D7),
    focusRing: Color(0xFFFFFFFF),
    conflictBackground: Color(0xFF3A3217),
    conflictBorder: Color(0xFFFFD43B),
    conflictText: Color(0xFFFFE9A0),
  );

  final Color noteFill;
  final Color noteBorder;
  final Color noteText;
  final Color noteSelected;
  final Color dropValid;
  final Color dropRefusedBackground;
  final Color dropRefusedBorder;
  final Color dropRefusedText;
  final Color focusRing;
  final Color conflictBackground;
  final Color conflictBorder;
  final Color conflictText;

  static AppMapPalette lerp(AppMapPalette a, AppMapPalette b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return AppMapPalette(
      noteFill: c(a.noteFill, b.noteFill),
      noteBorder: c(a.noteBorder, b.noteBorder),
      noteText: c(a.noteText, b.noteText),
      noteSelected: c(a.noteSelected, b.noteSelected),
      dropValid: c(a.dropValid, b.dropValid),
      dropRefusedBackground: c(
        a.dropRefusedBackground,
        b.dropRefusedBackground,
      ),
      dropRefusedBorder: c(a.dropRefusedBorder, b.dropRefusedBorder),
      dropRefusedText: c(a.dropRefusedText, b.dropRefusedText),
      focusRing: c(a.focusRing, b.focusRing),
      conflictBackground: c(a.conflictBackground, b.conflictBackground),
      conflictBorder: c(a.conflictBorder, b.conflictBorder),
      conflictText: c(a.conflictText, b.conflictText),
    );
  }
}

/// The theme object: everything one look of the app is made of.
@immutable
final class NamaaTheme extends ThemeExtension<NamaaTheme> {
  const NamaaTheme({
    required this.id,
    required this.materialBrightness,
    required this.bases,
    required this.accents,
    required this.semantic,
    required this.elevations,
    required this.mapNodes,
    required this.priorities,
    required this.atmosphere,
    this.mapPalette = AppMapPalette.namaa,
  });

  /// «نماء»: each world on its own deep shade with a light from above.
  static final NamaaTheme namaa = _namaa;

  /// A stable name of the theme.
  final String id;

  /// What Material's own widgets assume about the base (system dialogs,
  /// scrollbars, the keyboard). The only place a brightness is named.
  final Brightness materialBrightness;

  final Map<AppWorld, AppWorldBase> bases;
  final Map<AppWorld, AppWorldPalette> accents;
  final AppSemanticColors semantic;
  final AppElevations elevations;

  /// The six idea colors of a mind map, in their fixed order: blue, purple,
  /// red, orange, yellow, green.
  final List<Color> mapNodes;

  /// The four priority colors with their tints and edges.
  final AppPriorityPalette priorities;
  final AppAtmosphere atmosphere;
  final AppMapPalette mapPalette;

  AppWorldBase baseOf(AppWorld world) => bases[world]!;
  AppWorldPalette accentOf(AppWorld world) => accents[world]!;

  /// A theme is swapped, never blended.
  @override
  NamaaTheme copyWith() => this;

  @override
  NamaaTheme lerp(covariant NamaaTheme? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

const Color _onAccent = Color(0xFF050805);

/// A world's accent family on a deep base. Soft is the accent at 16%, the
/// track at 20%.
AppWorldPalette _accent({
  required int accent,
  required int strong,
  required int text,
}) => AppWorldPalette(
  accent: Color(0xFF000000 | accent),
  strong: Color(0xFF000000 | strong),
  soft: Color(0x29000000 | accent),
  track: Color(0x33000000 | accent),
  onAccent: _onAccent,
  text: Color(0xFF000000 | text),
);

AppWorldBase _base({
  required int background,
  required int surface,
  required int surface2,
  required int surface3,
  required int text,
  required int text2,
  required int text3,
}) => AppWorldBase(
  background: Color(0xFF000000 | background),
  surface: Color(0xFF000000 | surface),
  surfaceSecondary: Color(0xFF000000 | surface2),
  surfaceTertiary: Color(0xFF000000 | surface3),
  textPrimary: Color(0xFF000000 | text),
  textSecondary: Color(0xFF000000 | text2),
  textMuted: Color(0xFF000000 | text3),
  border: const Color(0x1CFFFFFF),
  borderStrong: const Color(0x33FFFFFF),
);

final NamaaTheme _namaa = NamaaTheme(
  id: 'namaa',
  materialBrightness: Brightness.dark,
  bases: {
    AppWorld.home: _base(
      background: 0x0D2318,
      surface: 0x162D21,
      surface2: 0x1F382B,
      surface3: 0x294436,
      text: 0xF4F8F5,
      text2: 0xC8D4CD,
      text3: 0xAEBBB3,
    ),
    AppWorld.achieve: _base(
      background: 0x0B212D,
      surface: 0x132B38,
      surface2: 0x1C3543,
      surface3: 0x274150,
      text: 0xF3F7FA,
      text2: 0xC7D3DA,
      text3: 0xADBAC1,
    ),
    AppWorld.serenity: _base(
      background: 0x261829,
      surface: 0x302233,
      surface2: 0x3B2B3E,
      surface3: 0x47364B,
      text: 0xF8F6F9,
      text2: 0xD6CED8,
      text3: 0xBDB4BF,
    ),
    AppWorld.balance: _base(
      background: 0x221E14,
      surface: 0x2C271D,
      surface2: 0x363126,
      surface3: 0x423D31,
      text: 0xF8F7F3,
      text2: 0xD6D0C5,
      text3: 0xBDB7AB,
    ),
    AppWorld.wellbeing: _base(
      background: 0x2D1812,
      surface: 0x38211B,
      surface2: 0x432A24,
      surface3: 0x51352E,
      text: 0xFAF6F4,
      text2: 0xDBCDCA,
      text3: 0xC3B4B0,
    ),
  },
  accents: {
    AppWorld.home: _accent(accent: 0x97CCAE, strong: 0xC5E8D4, text: 0xACDAC0),
    AppWorld.achieve: _accent(
      accent: 0x92C6E5,
      strong: 0xC2E4F8,
      text: 0xA8D5F0,
    ),
    AppWorld.serenity: _accent(
      accent: 0xD2B0DA,
      strong: 0xECD5F1,
      text: 0xE0C2E7,
    ),
    AppWorld.balance: _accent(
      accent: 0xD3BB8A,
      strong: 0xECDCBD,
      text: 0xE0CBA1,
    ),
    AppWorld.wellbeing: _accent(
      accent: 0xE7AEA0,
      strong: 0xFAD4CA,
      text: 0xF2C1B4,
    ),
  },
  semantic: const AppSemanticColors(
    warning: Color(0xFFF59E0B),
    warningText: Color(0xFFFBBF24),
    warningSoft: Color(0x24F59E0B),
    error: Color(0xFFDC2626),
    errorText: Color(0xFFFCA5A5),
    errorSoft: Color(0x24EF4444),
    onError: Color(0xFFFFFFFF),
    info: Color(0xFF94A3B8),
    infoText: Color(0xFFCBD5E1),
    infoSoft: Color(0x2494A3B8),
    scrim: Color(0xA8000000),
    skeleton: Color(0x14FFFFFF),
  ),
  elevations: const AppElevations(
    card: [],
    raised: [
      BoxShadow(color: Color(0x80000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
    overlay: [
      BoxShadow(
        color: Color(0x99000000),
        blurRadius: 32,
        offset: Offset(0, 12),
      ),
    ],
  ),
  mapNodes: const [
    Color(0xFF4DA3FF),
    Color(0xFFA57BFF),
    Color(0xFFFF5C5C),
    Color(0xFFFF9F43),
    Color(0xFFFFD43B),
    Color(0xFF3DDC84),
  ],
  priorities: AppPriorityPalette.fromColors(
    doFirst: const Color(0xFFE7AEA0),
    schedule: const Color(0xFF92C6E5),
    delegate: const Color(0xFFD3BB8A),
    eliminate: const Color(0xFFA9B8C6),
  ),
  atmosphere: const AppAtmosphere(
    symbols: {
      // Achieve: a check, a flag, a calendar, steps.
      AppWorld.achieve: [
        'M10 1.8a8.2 8.2 0 1 0 0 16.4a8.2 8.2 0 1 0 0-16.4Z M6.2 10.2 8.9 12.9 14 7.6',
        'M5 18.5V2 M5 2.8h10l-2.6 3.6L15 10H5',
        'M3 5h14v12H3z M3 8.8h14 M7 3v4 M13 3v4',
        'M2 17h5v-4h5V9h5V5',
      ],
      // Home: a house, a leaf, a sun, a plan.
      AppWorld.home: [
        'M3 9.5 10 3.5l7 6 M5 8v9h10V8',
        'M4 16C4 8 9 4 17 3c0 8-4 13-12 13Z M4 16 11 9',
        'M10 6.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7Z M10 1.5v2 M10 16.5v2 M1.5 10h2 M16.5 10h2',
        'M5 5h10v10H5z M10 5v10 M5 10h10',
      ],
      // Serenity: a crescent, an eight-point star, an arch, a point.
      AppWorld.serenity: [
        'M13 3a7.5 7.5 0 1 0 4 12.5A6 6 0 0 1 13 3Z',
        'M5.5 5.5h9v9h-9z M10 3.6 16.4 10 10 16.4 3.6 10Z',
        'M4 18V9a6 6 0 0 1 12 0v9 M2.5 18h15',
        'M10 8.8a1.2 1.2 0 1 0 0 2.4a1.2 1.2 0 1 0 0-2.4Z',
      ],
      // Balance: a coin, scales, bars, a gem.
      AppWorld.balance: [
        'M10 2a8 8 0 1 0 0 16a8 8 0 1 0 0-16Z M7 10h6',
        'M10 3v14 M5.5 17h9 M3.5 6h13 M3.5 6l-2 5h4Z M16.5 6l-2 5h4Z',
        'M3 17v-4 M8 17V8 M13 17v-6 M18 17V4',
        'M10 2l6 8-6 8-6-8Z',
      ],
      // Wellbeing: a drop, a heart, a pulse, a leaf.
      AppWorld.wellbeing: [
        'M10 2.5C7 7 5 9.5 5 12.5a5 5 0 0 0 10 0C15 9.5 13 7 10 2.5Z',
        'M10 16.5S3 12 3 7.5A3.5 3.5 0 0 1 10 5.5a3.5 3.5 0 0 1 7 2C17 12 10 16.5 10 16.5Z',
        'M1 11c3-4 5-4 8 0s5 4 9 0',
        'M4 16C4 8 9 4 17 3c0 8-4 13-12 13Z',
      ],
    },
    patternPeak: 0.14,
    glowTop: 0.22,
    glowMid: 0.09,
    fadeBelowHeader: 96,
    sceneOpacity: 0.55,
  ),
);
