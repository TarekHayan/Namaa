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
  /// The motion of [world] (Claude Design transitions board, 2026-11-19).
  static AppWorldMotion of(AppWorld world) => switch (world) {
    // Calm and neutral.
    AppWorld.home => const AppWorldMotion(
      duration: Duration(milliseconds: 200),
      curve: standard,
    ),
    // Crisp and quick.
    AppWorld.achieve => const AppWorldMotion(
      duration: Duration(milliseconds: 160),
      curve: standard,
    ),
    // Slow and soft, never bouncing.
    AppWorld.serenity => const AppWorldMotion(
      duration: Duration(milliseconds: 320),
      curve: Cubic(0.4, 0, 0.2, 1),
    ),
    // Precise, no overshoot.
    AppWorld.balance => const AppWorldMotion(
      duration: Duration(milliseconds: 200),
      curve: Cubic(0.3, 0, 0.3, 1),
    ),
    // Springy, with a light overshoot.
    AppWorld.wellbeing => const AppWorldMotion(
      duration: Duration(milliseconds: 240),
      curve: Cubic(0.34, 1.4, 0.64, 1),
    ),
  };

  /// The standard curve (navigation pill, collapse, scroll to top).
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  /// Switching worlds fades the old content out for this share of the
  /// destination world's duration, then fades the new content in.
  static const double worldSwitchOutShare = 0.35;
  static const Curve worldSwitchOut = Cubic(0.4, 0, 1, 1);
  static const Curve worldSwitchIn = Cubic(0, 0, 0.2, 1);

  /// The new content's scale as it fades in after a world switch.
  static const double worldSwitchInScale = 0.98;

  /// A world's base glides from the previous world's over this long.
  static const Duration worldBase = Duration(milliseconds: 300);

  /// The scene's entrance when a world opens: the sky and hills at once
  /// (0 ms), the steps showing and rising by [sceneStepsRise] from
  /// [sceneStepsDelay], the flag and cards at their full strength by
  /// [sceneEntrance].
  static const Duration sceneEntrance = Duration(milliseconds: 420);
  static const Duration sceneStepsDelay = Duration(milliseconds: 160);

  /// How far the steps rise during the entrance.
  static const double sceneStepsRise = 8;

  /// The small celebration: the sparkle peaks at [celebrationPeak] and the
  /// scene settles by [celebration].
  static const Duration celebrationPeak = Duration(milliseconds: 300);
  static const Duration celebration = Duration(milliseconds: 900);

  /// How far a tab's content slides in the reading direction.
  static const double tabSlide = 24;

  /// The accelerate curve for things leaving.
  static const Curve accelerate = Cubic(0.4, 0, 1, 1);

  /// Tab switching (Claude Design, Achieve motion, 2026-12-09): the old page
  /// fades out over [tabOut], a 20 ms gap, then the new page fades in and
  /// slides over [tabIn] starting at [tabInDelay]; [tabTotal] in all.
  static const Duration tabOut = Duration(milliseconds: 100);
  static const Duration tabIn = Duration(milliseconds: 160);
  static const Duration tabInDelay = Duration(milliseconds: 120);
  static const Duration tabTotal = Duration(milliseconds: 280);

  /// Tab switching with reduced motion: no slide, shorter fades.
  static const Duration tabOutReduced = Duration(milliseconds: 80);
  static const Duration tabInReduced = Duration(milliseconds: 100);
  static const Duration tabInDelayReduced = Duration(milliseconds: 80);
  static const Duration tabTotalReduced = Duration(milliseconds: 180);

  /// The tab strip's indicator slides to the new tab over [tabIndicator]; a
  /// tab's label colour changes over [tabColor] after [tabColorDelay].
  static const Duration tabIndicator = Duration(milliseconds: 200);
  static const Duration tabColor = Duration(milliseconds: 120);
  static const Duration tabColorDelay = Duration(milliseconds: 60);

  /// A card or row appearing when its page first opens in a session: it
  /// fades in and rises [itemRise] over [itemEntrance].
  static const Duration itemEntrance = Duration(milliseconds: 160);
  static const double itemRise = 8;

  /// Item i starts after min(i, [itemStaggerCap]) x [itemStagger].
  static const Duration itemStagger = Duration(milliseconds: 28);
  static const int itemStaggerCap = 8;

  /// An item's fade with reduced motion: all together, no rise.
  static const Duration itemEntranceReduced = Duration(milliseconds: 100);

  /// Sheets rise and fall; dialogs fade and grow from [dialogScale].
  static const Duration sheetOpen = Duration(milliseconds: 280);
  static const Duration sheetClose = Duration(milliseconds: 200);
  static const Curve sheetOpenCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const Curve sheetCloseCurve = Cubic(0.3, 0, 0.8, 0.15);
  static const Duration dialog = Duration(milliseconds: 200);
  static const double dialogScale = 0.96;

  /// An intro pop-up rises from [introRise] px below and fades in over
  /// [introEnter].
  static const Duration introEnter = Duration(milliseconds: 360);
  static const Curve introCurve = Cubic(0.05, 0.7, 0.1, 1);
  static const double introRise = 28;

  /// The active navigation pill growing from the icon's centre.
  static const Duration navPill = Duration(milliseconds: 200);

  /// The side bar collapsing to the rail and back.
  static const Duration sideBarCollapse = Duration(milliseconds: 200);

  /// Scrolling back to the top on re-tapping the active slot: at most this
  /// long, faster for short distances.
  static const Duration scrollToTopMax = Duration(milliseconds: 320);

  /// The scroll-to-top duration for a [distance] in logical pixels.
  static Duration scrollToTop(double distance) => Duration(
    milliseconds: (distance / 4)
        .clamp(0, scrollToTopMax.inMilliseconds)
        .round(),
  );

  /// The scale a completion mark grows from.
  static const double completeMarkFrom = 0.9;

  /// How far content slides in when a world opens.
  static const double entranceOffset = 8;

  /// The delay between cards entering one after another.
  static const Duration entranceStagger = Duration(milliseconds: 40);

  /// The cover's fade when a world opens.
  static const Duration coverFade = Duration(milliseconds: 160);

  /// A second tap on the same item within this time is a double tap (the
  /// maps' rename in place).
  static const Duration doubleTap = Duration(milliseconds: 300);

  /// How long a toast with an undo action stays.
  static const Duration undoToast = Duration(seconds: 5);

  /// A sync must last this long before its «جارٍ المزامنة…» note appears.
  static const Duration syncNoteDelay = Duration(seconds: 2);

  /// How long a completed row stays in place before it moves down.
  static const Duration completedRowHold = Duration(milliseconds: 1500);

  /// A downward pull on a sheet's handle closes it when it is this fast
  /// (logical pixels per second) or goes this far.
  static const double sheetPullVelocity = 300;
  static const double sheetPullDistance = 80;

  /// How long a finger rests on a row before the row can be dragged. It is
  /// longer than a tap and shorter than a pause, so a short horizontal swipe
  /// (complete or delete) never turns into a drag.
  static const Duration dragLongPress = Duration(milliseconds: 400);

  /// The tilt of a row being dragged, in radians (about two degrees).
  static const double dragTilt = -0.035;

  /// The swipe distance that commits a row action.
  static const double swipeCommitDistance = 112;

  /// Whether the user asked the platform to reduce motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
