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

  // The moment of achievement (Claude Design, Achieve motion, 2026-12-09).
  // Completing a task or a simple habit: the circle fills, the check is
  // drawn, a glow pulses, the row settles, the label appears and the points
  // chip rises. The whole moment lasts [completeTotal].

  /// The circle fills: scale from [completeCircleFrom] to 1 and opacity 0 to 1
  /// over [completeCircle], at once, on the standard curve.
  static const Duration completeCircle = Duration(milliseconds: 160);
  static const double completeCircleFrom = 0.2;

  /// The check is drawn over [completeCheck], from [completeCheckDelay].
  static const Duration completeCheck = Duration(milliseconds: 160);
  static const Duration completeCheckDelay = Duration(milliseconds: 60);

  /// The accent glow around the circle spreads to [completePulseSpread] while
  /// its alpha goes from [completePulseAlpha] to 0, over [completePulse] from
  /// [completePulseDelay].
  static const Duration completePulse = Duration(milliseconds: 360);
  static const Duration completePulseDelay = Duration(milliseconds: 40);
  static const double completePulseSpread = 10;
  static const double completePulseAlpha = 0.35;

  /// The row's background goes to the second surface over [completeRowSurface]
  /// from [completeRowSurfaceDelay]; its title goes grey over [completeTitle]
  /// from [completeTitleDelay].
  static const Duration completeRowSurface = Duration(milliseconds: 200);
  static const Duration completeRowSurfaceDelay = Duration(milliseconds: 40);
  static const Duration completeTitle = Duration(milliseconds: 160);
  static const Duration completeTitleDelay = Duration(milliseconds: 80);

  /// The «completed» label fades in and rises from [completeLabelRise] px
  /// below over [completeLabel], from [completeLabelDelay].
  static const Duration completeLabel = Duration(milliseconds: 160);
  static const Duration completeLabelDelay = Duration(milliseconds: 120);
  static const double completeLabelRise = 4;

  /// The points chip: [completePoints] from [completePointsDelay]. It is fully
  /// visible at [pointsPeakShare] of that time, then fades out; it moves from
  /// [pointsStartY] to [pointsPeakY] at the peak and to [pointsEndY] at the
  /// end (negative is up).
  static const Duration completePoints = Duration(milliseconds: 640);
  static const Duration completePointsDelay = Duration(milliseconds: 100);
  static const double pointsPeakShare = 0.18;
  static const double pointsStartY = 6;
  static const double pointsPeakY = -4;
  static const double pointsEndY = -30;

  /// The whole moment of completing a task, delays included.
  static const Duration completeTotal = Duration(milliseconds: 740);

  /// The circle's own part of the moment: the end of the pulse.
  static const Duration completeMarkTotal = Duration(milliseconds: 400);

  /// Reduced motion: the circle and label fade over [completeFadeReduced]; the
  /// points show still for [completePointsHoldReduced], then fade out over
  /// [completeFadeReduced], with no rise.
  static const Duration completeFadeReduced = Duration(milliseconds: 100);
  static const Duration completePointsHoldReduced = Duration(milliseconds: 900);

  /// Undoing a completion plays backwards and faster: the circle empties
  /// (scale to [completeCircleFrom], opacity to 0) over [undoCircle] on the
  /// accelerate curve, the check is erased over [undoCheck], the row's
  /// background and title come back over [undoRow], the label fades over
  /// [undoLabel]. There is no points chip.
  static const Duration undoCircle = Duration(milliseconds: 160);
  static const Duration undoCheck = Duration(milliseconds: 100);
  static const Duration undoRow = Duration(milliseconds: 160);
  static const Duration undoLabel = Duration(milliseconds: 100);

  /// A counted habit: each «+1» advances the ring over [counterRingStep]; when
  /// the target is reached the check appears after [counterRingStep], scaling
  /// from [counterCheckFrom] to 1 with opacity over [counterCheck], and a
  /// glow spreads to [counterPulseSpread] over [counterPulse].
  static const Duration counterRingStep = Duration(milliseconds: 200);
  static const Duration counterCheck = Duration(milliseconds: 160);
  static const double counterCheckFrom = 0.6;
  static const Duration counterPulse = Duration(milliseconds: 300);
  static const double counterPulseSpread = 12;

  /// The end of a focus session: the ring's last part completes over
  /// [focusRingFinish]; a soft accent halo (alpha [focusHaloAlpha], blur
  /// [focusHaloBlur], visible at [focusHaloPeakShare] of its time) grows from
  /// [focusHaloFrom] to [focusHaloTo] over [focusHalo] from [focusHaloDelay];
  /// the points text rises over [focusPoints] from [focusPointsDelay]. The
  /// finished ring leaves with the halo. [focusEndTotal] covers it all.
  static const Duration focusRingFinish = Duration(milliseconds: 240);
  static const double focusRingFinishFrom = 0.92;
  static const Duration focusHalo = Duration(milliseconds: 700);
  static const Duration focusHaloDelay = Duration(milliseconds: 240);
  static const double focusHaloAlpha = 0.30;
  static const double focusHaloBlur = 24;
  static const double focusHaloPeakShare = 0.35;
  static const double focusHaloFrom = 0.92;
  static const double focusHaloTo = 1.06;
  static const Duration focusPoints = Duration(milliseconds: 640);
  static const Duration focusPointsDelay = Duration(milliseconds: 300);
  static const Duration focusEndTotal = Duration(milliseconds: 940);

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
