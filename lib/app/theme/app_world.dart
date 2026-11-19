/// The worlds of Namaa and each world's accent palette.
///
/// This file is the only place a world's colors are defined. Widgets never
/// read these values directly: a world screen is wrapped in `AppWorldTheme`,
/// and `AppColors.of(context)` then returns the palette tinted for that world.
library;

import 'package:flutter/widgets.dart';

/// One area of the app that feels like its own app inside Namaa.
enum AppWorld {
  /// «الرئيسية»: the day across every world. Carries Namaa's own green.
  home,

  /// «إنجاز» (Achieve): tasks, the Eisenhower matrix, habits, mind maps.
  achieve,

  /// «سكينة» (Serenity): prayer, Quran, adhkar, qiyam, counters.
  serenity,

  /// «ميزان» (Balance): personal finance.
  balance,

  /// «عافية» (Wellbeing): body and health. Not built yet.
  wellbeing,
}

/// The accent colors one world owns in one brightness.
@immutable
final class AppWorldPalette {
  const AppWorldPalette({
    required this.accent,
    required this.strong,
    required this.soft,
    required this.track,
    required this.onAccent,
    required this.text,
  });

  /// Filled actions, active navigation, progress, the selected state.
  final Color accent;

  /// A deeper (light) or brighter (dark) accent for pressed states.
  final Color strong;

  /// The tinted background of a selected item, a cover or a soft badge.
  final Color soft;

  /// The unfilled part of a progress ring or bar.
  final Color track;

  /// Text and icons on a filled [accent].
  final Color onAccent;

  /// Accent-colored text and small icons on the page surfaces.
  final Color text;
}

/// The approved world palettes (Claude Design canvas, 2026-11-19). Every
/// accent passes 4.5:1 against its surface and against [AppWorldPalette.onAccent].
abstract final class AppWorldPalettes {
  static AppWorldPalette of(AppWorld world, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return switch (world) {
      AppWorld.home => dark ? homeDark : homeLight,
      AppWorld.achieve => dark ? achieveDark : achieveLight,
      AppWorld.serenity => dark ? serenityDark : serenityLight,
      AppWorld.balance => dark ? balanceDark : balanceLight,
      AppWorld.wellbeing => dark ? wellbeingDark : wellbeingLight,
    };
  }

  // Soft is the accent at 12% (light) or 16% (dark); track at 16% or 20%.

  static const homeLight = AppWorldPalette(
    accent: Color(0xFF397054),
    strong: Color(0xFF224C37),
    soft: Color(0x1F397054),
    track: Color(0x29397054),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF2E6148),
  );
  static const homeDark = AppWorldPalette(
    accent: Color(0xFF97CCAE),
    strong: Color(0xFFC5E8D4),
    soft: Color(0x2997CCAE),
    track: Color(0x3397CCAE),
    onAccent: Color(0xFF050805),
    text: Color(0xFFACDAC0),
  );

  static const achieveLight = AppWorldPalette(
    accent: Color(0xFF336A88),
    strong: Color(0xFF1E475E),
    soft: Color(0x1F336A88),
    track: Color(0x29336A88),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF295B77),
  );
  static const achieveDark = AppWorldPalette(
    accent: Color(0xFF92C6E5),
    strong: Color(0xFFC2E4F8),
    soft: Color(0x2992C6E5),
    track: Color(0x3392C6E5),
    onAccent: Color(0xFF050805),
    text: Color(0xFFA8D5F0),
  );

  static const serenityLight = AppWorldPalette(
    accent: Color(0xFF76557E),
    strong: Color(0xFF513856),
    soft: Color(0x1F76557E),
    track: Color(0x2976557E),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF67486D),
  );
  static const serenityDark = AppWorldPalette(
    accent: Color(0xFFD2B0DA),
    strong: Color(0xFFECD5F1),
    soft: Color(0x29D2B0DA),
    track: Color(0x33D2B0DA),
    onAccent: Color(0xFF050805),
    text: Color(0xFFE0C2E7),
  );

  static const balanceLight = AppWorldPalette(
    accent: Color(0xFF77602D),
    strong: Color(0xFF514019),
    soft: Color(0x1F77602D),
    track: Color(0x2977602D),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF675223),
  );
  static const balanceDark = AppWorldPalette(
    accent: Color(0xFFD3BB8A),
    strong: Color(0xFFECDCBD),
    soft: Color(0x29D3BB8A),
    track: Color(0x33D3BB8A),
    onAccent: Color(0xFF050805),
    text: Color(0xFFE0CBA1),
  );

  static const wellbeingLight = AppWorldPalette(
    accent: Color(0xFF885346),
    strong: Color(0xFF5E362C),
    soft: Color(0x1F885346),
    track: Color(0x29885346),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF77473A),
  );
  static const wellbeingDark = AppWorldPalette(
    accent: Color(0xFFE7AEA0),
    strong: Color(0xFFFAD4CA),
    soft: Color(0x29E7AEA0),
    track: Color(0x33E7AEA0),
    onAccent: Color(0xFF050805),
    text: Color(0xFFF2C1B4),
  );
}
