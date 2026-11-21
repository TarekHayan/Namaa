/// The worlds of Namaa and the shape of a world's accent palette.
///
/// The palette values live in the active theme (`namaa_theme.dart`). Widgets
/// never read them directly: a world screen is wrapped in `AppWorldTheme`, and
/// `AppColors.of(context)` then returns the tokens of that world.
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

/// The accent colors one world owns in a theme.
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

  /// A brighter accent for pressed states.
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
