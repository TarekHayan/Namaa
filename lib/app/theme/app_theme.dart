/// Shared Foundation theme definitions.
library;

import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_menu_design.dart';
import 'app_motion.dart';
import 'app_shape.dart';
import 'app_typography.dart';
import 'app_world.dart';
import 'namaa_theme.dart';

export 'app_typography.dart' show kProjectFontFamily;

/// Builds [ThemeData] from the active theme. Every value comes from
/// `AppColors`, `AppRadii`, `AppSizes`, `AppMotion` and `AppTypography`; this
/// file only maps them onto Material's themes. Material's own brightness
/// follows the theme's base: this is the only place it is named.
abstract final class AppTheme {
  /// The app's [ThemeData]: the default «نماء» theme on Home's base.
  static ThemeData get namaa => forTheme(NamaaTheme.namaa);

  /// The [ThemeData] of [theme] on Home's base (outside any world).
  static ThemeData forTheme(NamaaTheme theme) =>
      _build(AppColors.forWorld(AppWorld.home, theme), theme, 390);

  /// The theme for a set of (possibly world-based) color tokens.
  static ThemeData forColors(AppColors colors, [NamaaTheme? theme]) =>
      _build(colors, theme ?? NamaaTheme.namaa, 390);

  /// [base] with the base and accent of [world], keeping its active theme.
  /// [width] is the window width the type scale follows; the type is built
  /// from the world's own colors, not copied from [base].
  static ThemeData forWorld(ThemeData base, AppWorld world, {double? width}) {
    final theme = base.extension<NamaaTheme>() ?? NamaaTheme.namaa;
    return forWidth(
      _build(AppColors.forWorld(world, theme), theme, 390),
      width ?? 390,
    );
  }

  /// Re-evaluated by the app root when the window crosses a width breakpoint.
  static ThemeData forWidth(ThemeData base, double width) {
    final colors = base.extension<AppColors>() ?? AppColors.home;
    final type = AppTypography.textTheme(colors, width);
    return base.copyWith(
      textTheme: type,
      appBarTheme: base.appBarTheme.copyWith(titleTextStyle: type.titleLarge),
    );
  }

  static bool _active(Set<WidgetState> states) =>
      states.contains(WidgetState.hovered) ||
      states.contains(WidgetState.focused);

  static ThemeData _build(AppColors colors, NamaaTheme theme, double width) {
    final brightness = theme.materialBrightness;
    final motion = AppMotion.of(colors.world).duration;
    final type = AppTypography.textTheme(colors, width);
    final controlShape = RoundedRectangleBorder(borderRadius: AppRadii.mdAll);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onAccentStrong,
          secondary: colors.secondary,
          surface: colors.surface,
          onSurface: colors.textPrimary,
          error: colors.error,
          onError: colors.onError,
        );
    return ThemeData(
      brightness: brightness,
      fontFamily: kProjectFontFamily,
      textTheme: type,
      colorScheme: scheme,
      extensions: [colors, theme],
      scaffoldBackgroundColor: colors.background,
      canvasColor: colors.surface,
      cardColor: colors.surface,
      hoverColor: colors.accentSoft,
      focusColor: colors.accentSoft,
      highlightColor: colors.accentSoft,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: type.titleLarge,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onAccentStrong,
              minimumSize: const Size(0, AppSizes.touchTarget),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5),
              shape: controlShape,
              textStyle: type.labelLarge,
              elevation: 0,
            ).copyWith(
              animationDuration: motion,
              overlayColor: WidgetStatePropertyAll(colors.glow),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: colors.textPrimary,
              minimumSize: const Size(0, AppSizes.touchTarget),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5),
              shape: controlShape,
              textStyle: type.labelLarge,
            ).copyWith(
              animationDuration: motion,
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => _active(states) ? colors.accentSoft : null,
              ),
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: _active(states) ? colors.primary : colors.borderStrong,
                ),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            TextButton.styleFrom(
              foregroundColor: colors.accentText,
              minimumSize: const Size(0, AppSizes.touchTarget),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              shape: controlShape,
              textStyle: type.labelLarge,
            ).copyWith(
              animationDuration: motion,
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => _active(states) ? colors.accentSoft : null,
              ),
            ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          animationDuration: motion,
          minimumSize: const WidgetStatePropertyAll(
            Size.square(AppSizes.touchTarget),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => _active(states) ? colors.accentSoft : null,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                _active(states) ? colors.accentText : colors.textSecondary,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearTrackColor: colors.track,
        circularTrackColor: colors.track,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.surfaceSecondary,
        contentTextStyle: type.bodyMedium,
        actionTextColor: colors.accentText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadii.lgAll),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.accentSoft,
        selectionHandleColor: colors.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: colors.textMuted),
        labelStyle: TextStyle(color: colors.textSecondary),
        prefixIconColor: colors.textSecondary,
        suffixIconColor: colors.textSecondary,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? colors.primary : null,
        ),
        checkColor: WidgetStatePropertyAll(colors.onAccentStrong),
        side: BorderSide(color: colors.borderStrong, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onAccentStrong
              : colors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.primary
              : colors.track,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : colors.borderStrong,
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.border, thickness: 1),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(colors.borderStrong),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.xlAll,
          side: BorderSide(color: colors.border),
        ),
      ),
      popupMenuTheme: AppMenuDesign.popupTheme(colors),
      menuTheme: MenuThemeData(style: AppMenuDesign.menuStyle(colors)),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: AppMenuDesign.menuStyle(colors),
        textStyle: TextStyle(color: colors.textPrimary),
      ),
    );
  }
}
