/// Namaa's color tokens: the shared neutral base, tinted by the active world.
///
/// The neutral values below and the world palettes in `app_world.dart` are the
/// only places colors are defined. Widgets read `AppColors.of(context)` and use
/// a token by name; a redesign changes a value here, once.
library;

import 'package:flutter/material.dart';

import 'app_world.dart';

/// The color tokens of one brightness tinted for one world. It travels in the
/// [ThemeData] as an extension, so a world screen wrapped in `AppWorldTheme`
/// gets its world's accent everywhere without any widget naming a world.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.brightness,
    required this.world,
    required this.primary,
    required this.secondary,
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.surfaceTertiary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.borderStrong,
    required this.accentSoft,
    required this.inputBackground,
    required this.inputBorder,
    required this.navigationBackground,
    required this.cardGlow,
    required this.success,
    required this.warning,
    required this.warningText,
    required this.error,
    required this.info,
    required this.accentStrong,
    required this.accentText,
    required this.onAccentStrong,
    required this.track,
    required this.warningSoft,
    required this.errorSoft,
    required this.errorText,
    required this.onError,
    required this.scrim,
    required this.glow,
    required this.cardShadow,
    required this.raisedShadow,
    required this.overlayShadow,
  });

  /// The tokens of the surrounding theme: its brightness and, inside an
  /// `AppWorldTheme`, its world. Shared widgets and feature views read their
  /// colors through this.
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ?? forBrightness(theme.brightness);
  }

  /// The untinted (Home) tokens of a brightness.
  static AppColors forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  /// The tokens of [brightness] tinted for [world].
  static AppColors forWorld(AppWorld world, Brightness brightness) =>
      forBrightness(brightness).withWorld(world);

  /// Namaa's light tokens (the Home world).
  static final AppColors light = _lightBase._tinted(AppWorld.home);

  /// Namaa's dark tokens (the Home world).
  static final AppColors dark = _darkBase._tinted(AppWorld.home);

  static const _lightBase = AppColors(
    brightness: Brightness.light,
    world: AppWorld.home,
    primary: Color(0xFF397054),
    secondary: Color(0xFF224C37),
    background: Color(0xFFF8FAF8),
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF0F4F1),
    surfaceTertiary: Color(0xFFE7EDE9),
    textPrimary: Color(0xFF0D1410),
    textSecondary: Color(0xFF374151),
    textMuted: Color(0xFF4B5563),
    border: Color(0x14000000),
    borderStrong: Color(0x29000000),
    accentSoft: Color(0x1F397054),
    inputBackground: Color(0xFFF0F4F1),
    inputBorder: Color(0x1F000000),
    navigationBackground: Color(0xF0FFFFFF),
    cardGlow: Color(0x1F397054),
    success: Color(0xFF397054),
    warning: Color(0xFFD97706),
    warningText: Color(0xFFB45309),
    error: Color(0xFFDC2626),
    info: Color(0xFF475569),
    accentStrong: Color(0xFF397054),
    accentText: Color(0xFF2E6148),
    onAccentStrong: Color(0xFFFFFFFF),
    track: Color(0x29397054),
    warningSoft: Color(0x1FD97706),
    errorSoft: Color(0x14DC2626),
    errorText: Color(0xFFB91C1C),
    onError: Color(0xFFFFFFFF),
    scrim: Color(0x6B0D1410),
    glow: Color(0x1F397054),
    cardShadow: [
      BoxShadow(color: Color(0x0F0D1410), blurRadius: 2, offset: Offset(0, 1)),
    ],
    raisedShadow: [
      BoxShadow(color: Color(0x1A0D1410), blurRadius: 16, offset: Offset(0, 4)),
    ],
    overlayShadow: [
      BoxShadow(
        color: Color(0x290D1410),
        blurRadius: 32,
        offset: Offset(0, 12),
      ),
    ],
  );

  static const _darkBase = AppColors(
    brightness: Brightness.dark,
    world: AppWorld.home,
    primary: Color(0xFF97CCAE),
    secondary: Color(0xFFC5E8D4),
    background: Color(0xFF050805),
    surface: Color(0xFF0A0F0C),
    surfaceSecondary: Color(0xFF111A14),
    surfaceTertiary: Color(0xFF16211A),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xB8FFFFFF),
    textMuted: Color(0x8FFFFFFF),
    border: Color(0x1AFFFFFF),
    borderStrong: Color(0x2EFFFFFF),
    accentSoft: Color(0x2997CCAE),
    inputBackground: Color(0xFF111A14),
    inputBorder: Color(0x1AFFFFFF),
    navigationBackground: Color(0xEB0A0F0C),
    cardGlow: Color(0x2997CCAE),
    success: Color(0xFF97CCAE),
    warning: Color(0xFFF59E0B),
    warningText: Color(0xFFFBBF24),
    error: Color(0xFFEF4444),
    info: Color(0xFF94A3B8),
    accentStrong: Color(0xFF97CCAE),
    accentText: Color(0xFFACDAC0),
    onAccentStrong: Color(0xFF050805),
    track: Color(0x3397CCAE),
    warningSoft: Color(0x24F59E0B),
    errorSoft: Color(0x24EF4444),
    errorText: Color(0xFFF87171),
    onError: Color(0xFF050805),
    scrim: Color(0xA8000000),
    glow: Color(0x2997CCAE),
    cardShadow: [],
    raisedShadow: [
      BoxShadow(color: Color(0x80000000), blurRadius: 16, offset: Offset(0, 4)),
    ],
    overlayShadow: [
      BoxShadow(
        color: Color(0x99000000),
        blurRadius: 32,
        offset: Offset(0, 12),
      ),
    ],
  );

  static final Map<(Brightness, AppWorld), AppColors> _cache = {};

  /// The brightness these tokens belong to.
  final Brightness brightness;

  /// The world these tokens are tinted for.
  final AppWorld world;

  /// The world accent: filled actions, active navigation, progress.
  final Color primary;

  /// The world's pressed accent (deeper in light, brighter in dark).
  final Color secondary;

  final Color background;
  final Color surface;
  final Color surfaceSecondary;

  /// A third neutral step: hover on a secondary surface, skeletons.
  final Color surfaceTertiary;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Hairline 1 px borders.
  final Color border;

  /// Borders that must be seen: inputs, outlined controls.
  final Color borderStrong;

  /// The world accent's soft fill (a selected item, a cover, a soft badge).
  final Color accentSoft;

  final Color inputBackground;
  final Color inputBorder;
  final Color navigationBackground;

  /// Legacy: older screens' glow tint. Now the world's soft accent.
  final Color cardGlow;

  /// A finished state (a completed task or habit): the world accent.
  final Color success;

  final Color warning;

  /// Warning text on the page surfaces.
  final Color warningText;

  final Color error;

  /// Neutral information (slate, so it never reads as a world accent).
  final Color info;

  /// Accent for icons and filled actions; the same as [primary].
  final Color accentStrong;

  /// Accent-colored text on the page surfaces.
  final Color accentText;

  /// Text and icons on a filled [accentStrong] surface.
  final Color onAccentStrong;

  /// The unfilled part of a progress ring or bar.
  final Color track;

  /// Soft fills for warning and error notices.
  final Color warningSoft;
  final Color errorSoft;

  /// Error text and icons on the page surface (stronger than [error] in light).
  final Color errorText;

  /// Text and icons on a filled [error] surface.
  final Color onError;

  /// The dimmed layer behind sheets and dialogs.
  final Color scrim;

  /// The soft accent glow (focus halos, menu tints).
  final Color glow;

  /// Elevation 1 (resting cards and bars). Empty in dark: the border carries it.
  final List<BoxShadow> cardShadow;

  /// Elevation 2 (menus, tooltips, a dragged card).
  final List<BoxShadow> raisedShadow;

  /// Elevation 3 (sheets, dialogs, drawers).
  final List<BoxShadow> overlayShadow;

  /// The visible keyboard focus ring: a surface gap, then the world accent.
  List<BoxShadow> get focusRing => [
    BoxShadow(color: surface, spreadRadius: 2),
    BoxShadow(color: primary, spreadRadius: 4),
  ];

  /// These tokens tinted for [target] (cached).
  AppColors withWorld(AppWorld target) {
    if (target == world) return this;
    final base = brightness == Brightness.dark ? _darkBase : _lightBase;
    return base._tinted(target);
  }

  AppColors _tinted(AppWorld target) {
    return _cache.putIfAbsent((brightness, target), () {
      final p = AppWorldPalettes.of(target, brightness);
      return _copy(
        world: target,
        primary: p.accent,
        secondary: p.strong,
        accentStrong: p.accent,
        accentText: p.text,
        onAccentStrong: p.onAccent,
        accentSoft: p.soft,
        cardGlow: p.soft,
        glow: p.soft,
        track: p.track,
        success: p.accent,
      );
    });
  }

  AppColors _copy({
    required AppWorld world,
    required Color primary,
    required Color secondary,
    required Color accentStrong,
    required Color accentText,
    required Color onAccentStrong,
    required Color accentSoft,
    required Color cardGlow,
    required Color glow,
    required Color track,
    required Color success,
  }) => AppColors(
    brightness: brightness,
    world: world,
    primary: primary,
    secondary: secondary,
    background: background,
    surface: surface,
    surfaceSecondary: surfaceSecondary,
    surfaceTertiary: surfaceTertiary,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    textMuted: textMuted,
    border: border,
    borderStrong: borderStrong,
    accentSoft: accentSoft,
    inputBackground: inputBackground,
    inputBorder: inputBorder,
    navigationBackground: navigationBackground,
    cardGlow: cardGlow,
    success: success,
    warning: warning,
    warningText: warningText,
    error: error,
    info: info,
    accentStrong: accentStrong,
    accentText: accentText,
    onAccentStrong: onAccentStrong,
    track: track,
    warningSoft: warningSoft,
    errorSoft: errorSoft,
    errorText: errorText,
    onError: onError,
    scrim: scrim,
    glow: glow,
    cardShadow: cardShadow,
    raisedShadow: raisedShadow,
    overlayShadow: overlayShadow,
  );

  /// Tokens are switched, not blended: a world or brightness change swaps the
  /// whole set. [copyWith] only re-tints for another world.
  @override
  AppColors copyWith({AppWorld? world}) =>
      world == null ? this : withWorld(world);

  @override
  AppColors lerp(covariant AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
