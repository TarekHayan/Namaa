/// Namaa's color tokens: the active theme's base and accent family for one
/// world.
///
/// The values are defined once, in the theme object (`namaa_theme.dart`).
/// Widgets read `AppColors.of(context)` and use a token by name; a redesign
/// (or a second theme) changes a value there, once.
library;

import 'package:flutter/material.dart';

import 'app_priority_palette.dart';
import 'app_world.dart';
import 'namaa_theme.dart';

/// The color tokens of the active theme for one world. They travel in the
/// [ThemeData] as an extension, so a world screen wrapped in `AppWorldTheme`
/// gets its world's base and accent everywhere without any widget naming a
/// world or a color.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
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
    required this.streak,
    required this.streakSoft,
    required this.streakBorder,
    required this.habitDoneSurface,
    required this.habitDoneBorder,
    required this.accentBorderStrong,
    required this.habitSelectedSurface,
    required this.habitHoverSurface,
    required this.success,
    required this.warning,
    required this.warningText,
    required this.error,
    required this.info,
    required this.infoText,
    required this.accentStrong,
    required this.accentText,
    required this.onAccentStrong,
    required this.track,
    required this.warningSoft,
    required this.errorSoft,
    required this.errorText,
    required this.onError,
    required this.scrim,
    required this.skeleton,
    required this.glow,
    required this.cardShadow,
    required this.raisedShadow,
    required this.overlayShadow,
    required this.mapNodes,
    required this.mapPalette,
    required this.priorities,
    required this.atmosphere,
  });

  /// The tokens of the surrounding theme: the active theme and, inside an
  /// `AppWorldTheme`, its world. Shared widgets and feature views read their
  /// colors through this.
  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>() ?? home;

  /// The tokens of the surrounding theme for another [world]: a navigation
  /// item takes its own world's accent whatever world the page is in.
  static AppColors inWorld(BuildContext context, AppWorld world) =>
      forWorld(world, Theme.of(context).extension<NamaaTheme>());

  /// The tokens of the default theme for Home (outside any world: boot,
  /// sign-in, checking the account).
  static final AppColors home = forWorld(AppWorld.home);

  /// The tokens of [theme] (the default «نماء» when null) for [world].
  static AppColors forWorld(AppWorld world, [NamaaTheme? theme]) {
    final active = theme ?? NamaaTheme.namaa;
    return _cache.putIfAbsent((active.id, world), () => _build(active, world));
  }

  static final Map<(String, AppWorld), AppColors> _cache = {};

  static AppColors _build(NamaaTheme theme, AppWorld world) {
    final base = theme.baseOf(world);
    final accent = theme.accentOf(world);
    final streak = theme.accentOf(AppWorld.home).accent;
    final semantic = theme.semantic;
    final elevations = theme.elevations;
    return AppColors(
      world: world,
      primary: accent.accent,
      secondary: accent.strong,
      background: base.background,
      surface: base.surface,
      surfaceSecondary: base.surfaceSecondary,
      surfaceTertiary: base.surfaceTertiary,
      textPrimary: base.textPrimary,
      textSecondary: base.textSecondary,
      textMuted: base.textMuted,
      border: base.border,
      borderStrong: base.borderStrong,
      accentSoft: accent.soft,
      inputBackground: base.surfaceSecondary,
      inputBorder: base.border,
      navigationBackground: base.surface.withValues(alpha: 0.92),
      cardGlow: accent.soft,
      streak: streak,
      streakSoft: streak.withValues(alpha: 0.14),
      streakBorder: streak.withValues(alpha: 0.50),
      habitDoneSurface: Color.alphaBlend(
        accent.accent.withValues(alpha: 0.03),
        base.surface,
      ),
      habitDoneBorder: accent.accent.withValues(alpha: 0.28),
      accentBorderStrong: accent.accent.withValues(alpha: 0.35),
      habitSelectedSurface: accent.accent.withValues(alpha: 0.08),
      habitHoverSurface: base.textPrimary.withValues(alpha: 0.03),
      success: accent.accent,
      warning: semantic.warning,
      warningText: semantic.warningText,
      error: semantic.error,
      info: semantic.info,
      infoText: semantic.infoText,
      accentStrong: accent.accent,
      accentText: accent.text,
      onAccentStrong: accent.onAccent,
      track: accent.track,
      warningSoft: semantic.warningSoft,
      errorSoft: semantic.errorSoft,
      errorText: semantic.errorText,
      onError: semantic.onError,
      scrim: semantic.scrim,
      skeleton: semantic.skeleton,
      glow: accent.soft,
      cardShadow: elevations.card,
      raisedShadow: elevations.raised,
      overlayShadow: elevations.overlay,
      mapNodes: theme.mapNodes,
      mapPalette: theme.mapPalette,
      priorities: theme.priorities,
      atmosphere: theme.atmosphere,
    );
  }

  /// The world these tokens belong to.
  final AppWorld world;

  /// The world accent: filled actions, active navigation, progress.
  final Color primary;

  /// The world's pressed accent (the brighter step).
  final Color secondary;

  /// The page.
  final Color background;

  /// Surface 1: cards.
  final Color surface;

  /// Surface 2: raised parts.
  final Color surfaceSecondary;

  /// Surface 3: hover on a secondary surface, tracks, sheets.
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

  /// The green streak accent, reserved exclusively for streaks and the
  /// all-done progress bar on Today's habits card.
  final Color streak;

  /// Streak badge fill (14% opacity) and border (50% opacity).
  final Color streakSoft;
  final Color streakBorder;

  /// Surfaces and borders for completed, selected, and hovered habit cards.
  final Color habitDoneSurface;
  final Color habitDoneBorder;
  final Color accentBorderStrong;
  final Color habitSelectedSurface;
  final Color habitHoverSurface;

  /// A finished state (a completed task or habit): the world accent.
  final Color success;

  final Color warning;

  /// Warning text on the page surfaces.
  final Color warningText;

  /// A filled error surface (a destructive button).
  final Color error;

  /// Neutral information (slate, so it never reads as a world accent).
  final Color info;

  /// Neutral information text on the page surfaces.
  final Color infoText;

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

  /// Error text and icons on the page surface.
  final Color errorText;

  /// Text and icons on a filled [error] surface.
  final Color onError;

  /// The dimmed layer behind sheets and dialogs.
  final Color scrim;

  /// A skeleton block (a loading placeholder).
  final Color skeleton;

  /// The soft accent glow (focus halos, menu tints).
  final Color glow;

  /// Elevation 1 (resting cards and bars). Empty in «نماء»: the border
  /// carries it.
  final List<BoxShadow> cardShadow;

  /// Elevation 2 (menus, tooltips, a dragged card).
  final List<BoxShadow> raisedShadow;

  /// Elevation 3 (sheets, dialogs, drawers).
  final List<BoxShadow> overlayShadow;

  /// The six idea colors of a mind map, in their fixed order: blue, purple,
  /// red, orange, yellow, green.
  final List<Color> mapNodes;

  /// Mind-map canvas surface and semantic ring colors for this theme.
  final AppMapPalette mapPalette;

  /// The four priority colors with their tints and edges.
  final AppPriorityPalette priorities;

  /// The tone of one priority.
  AppPriorityTone priority(AppPriority priority) => priorities.of(priority);

  /// The theme's atmosphere parameters (symbols, strengths, reach).
  final AppAtmosphere atmosphere;

  /// The visible keyboard focus ring: a surface gap, then the world accent.
  List<BoxShadow> get focusRing => [
    BoxShadow(color: surface, spreadRadius: 2),
    BoxShadow(color: primary, spreadRadius: 4),
  ];

  /// A page that lets the world's atmosphere show through it.
  Color get clear => const Color(0x00000000);

  /// These tokens for [target] in the same theme. A theme change never goes
  /// through here: the theme object itself is swapped.
  @override
  AppColors copyWith({AppWorld? world}) =>
      world == null || world == this.world ? this : forWorld(world);

  /// The base and accent glide between two worlds' tokens; the theme-level
  /// values that cannot blend (lists, the atmosphere) switch half-way.
  @override
  AppColors lerp(covariant AppColors? other, double t) {
    if (other == null) return this;
    if (t <= 0) return this;
    if (t >= 1) return other;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final late = t < 0.5 ? this : other;
    return AppColors(
      world: late.world,
      primary: c(primary, other.primary),
      secondary: c(secondary, other.secondary),
      background: c(background, other.background),
      surface: c(surface, other.surface),
      surfaceSecondary: c(surfaceSecondary, other.surfaceSecondary),
      surfaceTertiary: c(surfaceTertiary, other.surfaceTertiary),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      accentSoft: c(accentSoft, other.accentSoft),
      inputBackground: c(inputBackground, other.inputBackground),
      inputBorder: c(inputBorder, other.inputBorder),
      navigationBackground: c(navigationBackground, other.navigationBackground),
      cardGlow: c(cardGlow, other.cardGlow),
      streak: c(streak, other.streak),
      streakSoft: c(streakSoft, other.streakSoft),
      streakBorder: c(streakBorder, other.streakBorder),
      habitDoneSurface: c(habitDoneSurface, other.habitDoneSurface),
      habitDoneBorder: c(habitDoneBorder, other.habitDoneBorder),
      accentBorderStrong: c(accentBorderStrong, other.accentBorderStrong),
      habitSelectedSurface: c(habitSelectedSurface, other.habitSelectedSurface),
      habitHoverSurface: c(habitHoverSurface, other.habitHoverSurface),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      warningText: c(warningText, other.warningText),
      error: c(error, other.error),
      info: c(info, other.info),
      infoText: c(infoText, other.infoText),
      accentStrong: c(accentStrong, other.accentStrong),
      accentText: c(accentText, other.accentText),
      onAccentStrong: c(onAccentStrong, other.onAccentStrong),
      track: c(track, other.track),
      warningSoft: c(warningSoft, other.warningSoft),
      errorSoft: c(errorSoft, other.errorSoft),
      errorText: c(errorText, other.errorText),
      onError: c(onError, other.onError),
      scrim: c(scrim, other.scrim),
      skeleton: c(skeleton, other.skeleton),
      glow: c(glow, other.glow),
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t)!,
      raisedShadow: BoxShadow.lerpList(raisedShadow, other.raisedShadow, t)!,
      overlayShadow: BoxShadow.lerpList(overlayShadow, other.overlayShadow, t)!,
      mapNodes: late.mapNodes,
      mapPalette: AppMapPalette.lerp(mapPalette, other.mapPalette, t),
      priorities: late.priorities,
      atmosphere: late.atmosphere,
    );
  }
}
