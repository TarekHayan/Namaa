/// Motion tokens: each world's character, and the shared timings.
///
/// All motion is subtle and is skipped when the platform asks for reduced
/// motion ([AppMotion.reduced]).
library;

import 'package:flutter/widgets.dart';

import 'app_world.dart';

/// How one world moves.
@immutable
final class AppWorldMotion {
  const AppWorldMotion({required this.duration, required this.curve});

  final Duration duration;
  final Curve curve;
}

abstract final class AppMotion {
  /// The motion of [world] (Claude Design canvas, 2026-11-19).
  static AppWorldMotion of(AppWorld world) => switch (world) {
    // Calm and neutral.
    AppWorld.home => const AppWorldMotion(
      duration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
    // Crisp and quick.
    AppWorld.achieve => const AppWorldMotion(
      duration: Duration(milliseconds: 160),
      curve: Cubic(0.2, 0, 0, 1),
    ),
    // Slow and soft, symmetric, never bouncing.
    AppWorld.serenity => const AppWorldMotion(
      duration: Duration(milliseconds: 320),
      curve: Curves.easeInOutSine,
    ),
    // Precise, close to linear, no overshoot.
    AppWorld.balance => const AppWorldMotion(
      duration: Duration(milliseconds: 200),
      curve: Cubic(0.25, 0.1, 0.25, 1),
    ),
    // Springy, with a light overshoot.
    AppWorld.wellbeing => const AppWorldMotion(
      duration: Duration(milliseconds: 240),
      curve: Cubic(0.34, 1.3, 0.64, 1),
    ),
  };

  /// The scale a completion mark grows from.
  static const double completeMarkFrom = 0.9;

  /// How far content slides in when a world opens.
  static const double entranceOffset = 8;

  /// The delay between cards entering one after another.
  static const Duration entranceStagger = Duration(milliseconds: 40);

  /// The cover's fade when a world opens.
  static const Duration coverFade = Duration(milliseconds: 160);

  /// How long a toast with an undo action stays.
  static const Duration undoToast = Duration(seconds: 5);

  /// How long a completed row stays in place before it moves down.
  static const Duration completedRowHold = Duration(seconds: 2);

  /// The swipe distance that commits a row action.
  static const double swipeCommitDistance = 112;

  /// Whether the user asked the platform to reduce motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
