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

  /// Sheets (Claude Design, Achieve motion, 2026-12-09): a bottom sheet rises
  /// from its own height over [sheetOpen] on the standard curve and falls over
  /// [sheetClose] on the accelerate curve; a side panel does the same along
  /// the x axis from the end edge. The scrim fades in over [scrimOpen] and out
  /// over [scrimClose]. With reduced motion the panel and the scrim only fade,
  /// over [sheetFadeReduced].
  static const Duration sheetOpen = Duration(milliseconds: 280);
  static const Duration sheetClose = Duration(milliseconds: 200);
  static const Duration scrimOpen = Duration(milliseconds: 200);
  static const Duration scrimClose = Duration(milliseconds: 160);
  static const Duration sheetFadeReduced = Duration(milliseconds: 100);

  /// Dialogs fade and grow from [dialogScale].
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

  // Projects (011): a branch folding on the project page.
  /// A branch opening; closing takes [projectFoldClose].
  static const Duration projectFoldOpen = Duration(milliseconds: 200);
  static const Duration projectFoldClose = Duration(milliseconds: 160);

  /// The «مهام | مشاريع» switch: the old side fades out, then the new one
  /// comes in after a short wait; the tab's indicator slides meanwhile.
  static const Duration sideOut = Duration(milliseconds: 80);
  static const Duration sideIn = Duration(milliseconds: 140);
  static const Duration sideInDelay = Duration(milliseconds: 90);
  static const Duration sideIndicator = Duration(milliseconds: 160);

  /// How far the new side starts from its place (logical pixels).
  static const double sideRise = 12;

  /// A project card growing into its page, and the page going back to the
  /// same card. Reduced motion: a plain fade of [sideReduced].
  static const Duration projectOpen = Duration(milliseconds: 280);
  static const Duration projectBack = Duration(milliseconds: 220);
  static const Duration sideReduced = Duration(milliseconds: 100);

  /// The arrow of a branch turning, both ways.
  static const Duration projectArrow = Duration(milliseconds: 160);

  /// How long a row is pressed before it lifts to be moved.
  static const Duration projectLift = Duration(milliseconds: 380);

  /// The finishing chain: each step waits for the one before.
  static const Duration projectChainStep = Duration(milliseconds: 220);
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

  // Adding and removing rows (Claude Design, Achieve motion, 2026-12-09).

  /// A row added by the user: the gap it takes opens from 0 to the row's own
  /// height over [rowGapOpen], pushing the rows below; the row itself fades in
  /// and drops from [rowEnterRise] px above over [rowEnter] from
  /// [rowEnterDelay]. [rowAddTotal] covers it all.
  static const Duration rowGapOpen = Duration(milliseconds: 200);
  static const Duration rowEnter = Duration(milliseconds: 160);
  static const Duration rowEnterDelay = Duration(milliseconds: 60);
  static const double rowEnterRise = 8;
  static const Duration rowAddTotal = Duration(milliseconds: 220);

  /// A row removed by the user: it fades over [rowFadeOut] on the accelerate
  /// curve, then its gap closes over [rowCollapse] from [rowCollapseDelay].
  /// [rowRemoveTotal] covers it all.
  static const Duration rowFadeOut = Duration(milliseconds: 100);
  static const Duration rowCollapse = Duration(milliseconds: 160);
  static const Duration rowCollapseDelay = Duration(milliseconds: 80);
  static const Duration rowRemoveTotal = Duration(milliseconds: 240);

  /// Reduced motion: an added row fades over [rowEnterReduced] and the gap is
  /// there at once; a removed row fades over [rowFadeOutReduced] and the gap
  /// closes at once.
  static const Duration rowEnterReduced = Duration(milliseconds: 100);
  static const Duration rowFadeOutReduced = Duration(milliseconds: 80);

  /// A toast rises [toastRise] px and fades in over [toastEnter] from
  /// [toastDelay]; with reduced motion it only fades over [toastEnterReduced].
  static const Duration toastEnter = Duration(milliseconds: 200);
  static const Duration toastDelay = Duration(milliseconds: 120);
  static const double toastRise = 24;
  static const Duration toastEnterReduced = Duration(milliseconds: 100);

  // Mind maps v2 (MapsSpec «جدول الحركة», MapsApp).

  /// Reduced-motion fade shared across all map transitions.
  static const Duration mapReducedFade = Duration(milliseconds: 100);

  /// Opening a map: central scales from [mapOpenFromScale] over [mapOpenCentral];
  /// ideas (level >= 1) stagger by min(level, [mapOpenLevelCap]) *
  /// [mapOpenLevelStep] + (sibling % [mapOpenSiblingMod]) *
  /// [mapOpenSiblingStep] over [mapOpenNode]; parent lines draw over
  /// [mapOpenLine] from (level - 1) * [mapOpenLevelStep] + [mapOpenLineDelay].
  /// Total duration stays <= 655 ms even for 45+ ideas.
  static const Duration mapOpenCentral = Duration(milliseconds: 190);
  static const Duration mapOpenNode = Duration(milliseconds: 190);
  static const Duration mapOpenLine = Duration(milliseconds: 260);
  static const Duration mapOpenLevelStep = Duration(milliseconds: 105);
  static const Duration mapOpenSiblingStep = Duration(milliseconds: 9);
  static const Duration mapOpenLineDelay = Duration(milliseconds: 70);
  static const int mapOpenLevelCap = 4;
  static const int mapOpenSiblingMod = 6;
  static const double mapOpenFromScale = 0.88;

  /// Opening from a library card: grows from card rect over [mapOpenFromCard],
  /// opacity [mapOpenCardFromOpacity] -> 1, radius [mapOpenCardFromRadius] -> 0.
  static const Duration mapOpenFromCard = Duration(milliseconds: 240);
  static const double mapOpenCardFromOpacity = 0.4;
  static const double mapOpenCardFromRadius = 24;

  /// Adding an idea: line draws over [mapAddLine]; idea glides from parent
  /// over [mapAddSlide] (scaling [mapAddSlideFromScale] -> 1) while card
  /// grows [mapAddFromScale] -> 1 over [mapAddIdea] from [mapAddIdeaDelay].
  static const Duration mapAddLine = Duration(milliseconds: 240);
  static const Duration mapAddIdea = Duration(milliseconds: 260);
  static const Duration mapAddIdeaDelay = Duration(milliseconds: 120);
  static const Duration mapAddSlide = Duration(milliseconds: 340);
  static const double mapAddFromScale = 0.82;
  static const double mapAddSlideFromScale = 0.7;

  /// Adding a note: drops vertically from [mapNoteDropDistance] px above and
  /// scales [mapNoteFromScale] -> 1 over [mapAddNote] while layout slides over
  /// [mapAddSlide].
  static const Duration mapAddNote = Duration(milliseconds: 220);
  static const double mapNoteFromScale = 1.08;
  static const double mapNoteDropDistance = 14;

  /// Deleting an idea and its subtree: folds toward parent over
  /// [mapDeleteFold] (scaling to [mapDeleteToScale]), then siblings close the
  /// gap over [mapDeleteCloseGap]. Undo restores over [mapUndoRestore].
  static const Duration mapDeleteFold = Duration(milliseconds: 200);
  static const Duration mapDeleteCloseGap = Duration(milliseconds: 260);
  static const Duration mapUndoRestore = Duration(milliseconds: 300);
  static const double mapDeleteToScale = 0.6;

  /// Checking a task & branch celebration: task mark scales
  /// [mapCheckFromScale] -> 1 over [mapCheckMark]; branch counter and central
  /// ring animate over [mapProgressChange]; completing a branch pulses one
  /// green halo once over [mapBranchHalo] (alpha 0 -> [mapBranchHaloAlpha] -> 0,
  /// expanding [mapBranchHaloFrom] -> [mapBranchHaloTo] px).
  static const Duration mapCheckMark = Duration(milliseconds: 240);
  static const double mapCheckFromScale = 0.4;
  static const Duration mapProgressChange = Duration(milliseconds: 320);
  static const Duration mapBranchHalo = Duration(milliseconds: 600);
  static const double mapBranchHaloAlpha = 0.28;
  static const double mapBranchHaloFrom = 6;
  static const double mapBranchHaloTo = 14;

  /// Dragging: lifted card scales to [mapDragLiftScale]; valid settle and
  /// refused return both animate over [mapDragSettle].
  static const double mapDragLiftScale = 1.04;
  static const Duration mapDragSettle = Duration(milliseconds: 240);
  static const double mapDragThreshold = 6;

  /// Arrangement and spacing changes.
  static const Duration mapArrangeMove = Duration(milliseconds: 420);
  static const Duration mapSpacingMove = Duration(milliseconds: 140);

  /// Selecting an idea ([mapSelectFromScale] -> 1) and tools rise.
  static const Duration mapSelect = Duration(milliseconds: 160);
  static const double mapSelectFromScale = 0.96;

  /// Arrange panel, desktop idea popover and quick add open/close transitions.
  static const Duration mapOverlayOpen = Duration(milliseconds: 160);
  static const Duration mapOverlayClose = Duration(milliseconds: 120);
  static const double mapOverlayRise = 8;

  /// Canvas fit, zoom buttons and desktop hover/press.
  static const Duration mapFit = Duration(milliseconds: 320);
  static const Duration mapZoom = Duration(milliseconds: 200);
  static const Duration mapHover = Duration(milliseconds: 120);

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

  /// How long an empty add field that lost the focus waits before it closes.
  static const Duration quickAddClose = Duration(milliseconds: 250);

  /// How long a completed row stays in place before it moves down.
  static const Duration completedRowHold = Duration(milliseconds: 1500);

  /// A downward pull on a sheet's handle closes it when it is this fast
  /// (logical pixels per second) or goes this far.
  static const double sheetPullVelocity = 300;
  static const double sheetPullDistance = 80;

  /// How long a finger rests on a row before the row can be dragged. It is
  /// longer than a tap and shorter than a pause, so a short horizontal swipe
  /// (complete or delete) never turns into a drag.
  static const Duration dragLongPress = Duration(milliseconds: 500);

  /// The tilt of a row being dragged, in radians (-1.5 degrees).
  static const double dragTilt = -0.0262;

  /// The swipe distance that commits a row action.
  static const double swipeCommitDistance = 112;

  // The Eisenhower matrix (Claude Design, matrix motion, 2026-12-14). The
  // curves are [standard] for things arriving and [accelerate] for things
  // leaving; nothing bounces or loops. With reduced motion every one of these
  // is a [matrixReducedFade] fade or a colour change, with no travel, tilt or
  // ring.

  /// A fade or colour change with reduced motion.
  static const Duration matrixReducedFade = Duration(milliseconds: 100);

  /// Entering the tab: the axis lines are drawn from the start corner over
  /// [matrixAxisDraw]; part i fades in, rises [matrixPartRise] and grows from
  /// [matrixPartFrom] over [matrixPartEnter] x its speed from
  /// [matrixPartDelay] + i x [matrixPartStagger]. [matrixEnterTotal] covers it
  /// all, with the slowest part.
  static const Duration matrixAxisDraw = Duration(milliseconds: 160);
  static const Duration matrixPartEnter = Duration(milliseconds: 180);
  static const Duration matrixPartDelay = Duration(milliseconds: 60);
  static const Duration matrixPartStagger = Duration(milliseconds: 40);
  static const Duration matrixEnterTotal = Duration(milliseconds: 382);
  static const double matrixPartRise = 10;
  static const double matrixPartFrom = 0.97;

  /// The speed factor of the part at an importance index (do first,
  /// schedule, delegate, eliminate): it multiplies the entrance and the
  /// pulse durations.
  static const List<double> matrixPartSpeed = [0.9, 1, 1.06, 1.12];

  /// A phone tile growing into its page over [matrixPageOpen] and the page
  /// going back into it over [matrixPageBack]. When a rect cannot be measured
  /// (or for «الكل») the page fades over [matrixPageFade] instead. The glow
  /// fades in over [matrixGlowFade]; the tabs and rows follow the flight: they
  /// start [matrixPageRevealDelay] after it begins and the whole reveal lasts
  /// [matrixPageRevealTotal].
  static const Duration matrixPageOpen = Duration(milliseconds: 280);
  static const Duration matrixPageBack = Duration(milliseconds: 220);
  static const Duration matrixPageFade = Duration(milliseconds: 140);
  static const Duration matrixGlowFade = Duration(milliseconds: 200);
  static const Duration matrixPageRevealDelay = Duration(milliseconds: 100);
  static const Duration matrixPageRevealTotal = Duration(milliseconds: 490);

  /// The open page's tab bar: the indicator slides over [matrixTabIndicator]
  /// and its colour (and the glow's) changes over [matrixTabColor]; the list
  /// slides [matrixTabSlide] px and fades over [matrixTabList].
  static const Duration matrixTabIndicator = Duration(milliseconds: 160);
  static const Duration matrixTabColor = Duration(milliseconds: 200);
  static const Duration matrixTabList = Duration(milliseconds: 140);
  static const double matrixTabSlide = 12;

  /// A row lifted to be dragged: the floating copy grows to [matrixLiftScale]
  /// and tilts by [dragTilt] over [matrixLift]; the gap it leaves fades in over
  /// [matrixDragState] like every other change the drag makes to the parts
  /// (colour, ring, opacity, scale), and a part under it grows to
  /// [matrixOverScale], its icon tile to [matrixOverIcon] and a dock entry
  /// to [matrixOverDock].
  static const Duration matrixLift = Duration(milliseconds: 120);
  static const double matrixLiftScale = 1.03;
  static const Duration matrixDragState = Duration(milliseconds: 160);
  static const double matrixOverScale = 1.015;
  static const double matrixOverIcon = 1.15;
  static const double matrixOverDock = 1.06;

  /// A dropped, cancelled or moved row flies over [matrixFlight] ([matrixFlightDelay]
  /// late when moved from the menu); a target that cannot be found yet is
  /// waited for [matrixFlightWait] frames at most. Then the target part rings:
  /// the ring spreads to [matrixPulseSpread] px while its alpha goes from
  /// [matrixPulseAlpha] to 0 over [matrixPulse] x the part's speed.
  static const Duration matrixFlight = Duration(milliseconds: 160);
  static const Duration matrixFlightDelay = Duration(milliseconds: 40);
  static const int matrixFlightWait = 6;
  static const Duration matrixPulse = Duration(milliseconds: 320);
  static const double matrixPulseSpread = 12;
  static const double matrixPulseAlpha = 0.55;

  /// A part's number rolls over [matrixCountRoll]: the new one slides
  /// [matrixCountSlide] px and fades in.
  static const Duration matrixCountRoll = Duration(milliseconds: 200);
  static const double matrixCountSlide = 8;

  /// A finished row waits for the end of its completion moment, then folds
  /// over [matrixFold] (and a row shown or hidden by «عرض الكل» opens or
  /// folds the same way).
  static const Duration matrixFold = Duration(milliseconds: 200);

  /// A part that has just been emptied: after the fold its reward ring spreads
  /// from [matrixRewardFrom] to [matrixRewardTo] px, alpha [matrixRewardAlpha]
  /// to 0, over [matrixRewardRing] ([matrixRewardRingFirst] for «do first»),
  /// and its empty text first says a quiet line for [matrixQuietLine] and then
  /// crossfades over [matrixQuietFade].
  static const Duration matrixRewardRing = Duration(milliseconds: 560);
  static const Duration matrixRewardRingFirst = Duration(milliseconds: 900);
  static const double matrixRewardFrom = 12;
  static const double matrixRewardTo = 22;
  static const double matrixRewardAlpha = 0.55;
  static const Duration matrixQuietLine = Duration(milliseconds: 2400);
  static const Duration matrixQuietFade = Duration(milliseconds: 200);

  /// The «عرض الكل» chevron turning, and the inline add field and the drop
  /// message opening or closing (size and fade).
  static const Duration matrixChevron = Duration(milliseconds: 160);
  static const Duration matrixReveal = Duration(milliseconds: 160);

  /// Hover on a part (border to its full colour) and the press of a phone
  /// tile, which shrinks to [matrixPressScale].
  static const Duration matrixHover = Duration(milliseconds: 120);
  static const double matrixPressScale = 0.985;

  /// A pressed row card shrinks to this.
  static const double matrixRowPressScale = 0.99;

  // Habits tab (HabitsSpec.dc.html, step 2). Reuses [standard],
  // [accelerate], [itemEntrance] (160 ms), [itemRise] (8 px),
  // [itemEntranceReduced] (100 ms), [completeCircle] (160 ms),
  // [sheetFadeReduced] (100 ms), [tabSlide] (24 px), and [matrixHover] (120 ms).

  /// Tab entrance: Today bar fills over [habitEnterBar], cards enter over
  /// [itemEntrance] staggered by [habitEnterStagger] capped at
  /// [habitEnterStaggerCap] items.
  static const Duration habitEnterBar = Duration(milliseconds: 300);
  static const Duration habitEnterStagger = Duration(milliseconds: 36);
  static const int habitEnterStaggerCap = 4;

  /// Check-in (target 1): filled circle scales from [habitFillFrom] over
  /// [completeCircle]; check draws over [habitCheckDraw] after
  /// [habitCheckDelay]; streak rolls [habitStreakRollDistance] px over
  /// [habitStreakRoll] after [habitStreakDelay]; Today bar moves over
  /// [habitTodayProgress] after [habitTodayDelay]. Total [habitCheckDoneTotal].
  static const double habitFillFrom = 0.82;
  static const Duration habitCheckDraw = Duration(milliseconds: 140);
  static const Duration habitCheckDelay = Duration(milliseconds: 40);
  static const Duration habitStreakRoll = Duration(milliseconds: 200);
  static const Duration habitStreakDelay = Duration(milliseconds: 220);
  static const double habitStreakRollDistance = 10;
  static const Duration habitTodayProgress = Duration(milliseconds: 240);
  static const Duration habitTodayDelay = Duration(milliseconds: 360);
  static const Duration habitCheckDoneTotal = Duration(milliseconds: 600);

  /// Counter +1: ring advances over [habitRingStep] and the number rolls
  /// [habitCountDistance] px over [habitCountRoll]. Reaching the target delays
  /// the check-in chain by [habitCounterDoneDelay] for [habitCounterDoneTotal].
  static const Duration habitRingStep = Duration(milliseconds: 160);
  static const Duration habitCountRoll = Duration(milliseconds: 120);
  static const double habitCountDistance = 8;
  static const Duration habitCounterDoneDelay = Duration(milliseconds: 140);
  static const Duration habitCounterDoneTotal = Duration(milliseconds: 740);

  /// Streak milestone (7 / 30 / 100): badge scales to [habitMilestoneScale]
  /// and an expanding green ring grows from [habitMilestoneRingFrom] to
  /// [habitMilestoneRingTo] with peak alpha [habitMilestoneRingAlpha] over
  /// [habitMilestone].
  static const Duration habitMilestone = Duration(milliseconds: 900);
  static const double habitMilestoneScale = 1.14;
  static const double habitMilestoneRingFrom = 0.9;
  static const double habitMilestoneRingTo = 1.5;
  static const double habitMilestoneRingAlpha = 0.6;

  /// All habits of the day done: Today card border transitions over
  /// [habitAllDoneBorder], checkmark draws over [habitAllDoneCheck], and the
  /// card gently settles via [habitAllDoneScale] over [habitAllDoneCard] after
  /// [habitAllDoneDelay].
  static const Duration habitAllDoneCard = Duration(milliseconds: 480);
  static const Duration habitAllDoneDelay = Duration(milliseconds: 420);
  static const Duration habitAllDoneBorder = Duration(milliseconds: 200);
  static const Duration habitAllDoneCheck = Duration(milliseconds: 240);
  static const double habitAllDoneScale = 1.015;

  /// Undo / −1 / reset (silent, no haptic): fill empties over
  /// [habitUndoCircle] to [habitUndoCircleScale] on [accelerate], streak rolls
  /// down over [habitUndoStreak], Today bar drops over [habitUndoProgress].
  static const Duration habitUndoCircle = Duration(milliseconds: 100);
  static const double habitUndoCircleScale = 0.9;
  static const Duration habitUndoStreak = Duration(milliseconds: 140);
  static const Duration habitUndoProgress = Duration(milliseconds: 160);

  /// Opening a habit sheet / side panel: rises [habitSheetContentRise] px on
  /// phones (plus local ring/name transition bounded to
  /// [habitSheetFlightMinScale]..[habitSheetFlightMaxScale]) or slides
  /// [tabSlide] px from the end edge on desktop over [habitSheetOpen].
  static const Duration habitSheetOpen = Duration(milliseconds: 200);
  static const double habitSheetContentRise = 28;
  static const double habitSheetFadeFrom = 0.4;
  static const double habitSheetFlightMinScale = 0.4;
  static const double habitSheetFlightMaxScale = 1.4;
  static const double habitSheetFlightMinAlpha = 0.7;

  /// Five-week calendar in the sheet: each cell opens from
  /// [habitCalendarScaleFrom] over [habitCalendarCell], staggered by
  /// [habitCalendarStagger] per day (<= 340 ms); live today updates take
  /// [habitCalendarTodayChange].
  static const Duration habitCalendarCell = Duration(milliseconds: 90);
  static const Duration habitCalendarStagger = Duration(milliseconds: 7);
  static const double habitCalendarScaleFrom = 0.7;
  static const Duration habitCalendarTodayChange = Duration(milliseconds: 160);

  /// Weekdays and goal stepper: tap compresses to [habitToggleScale] over
  /// [habitTapCompress], toggle color transitions over [habitToggleColor],
  /// target number rolls over [habitGoalRoll].
  static const Duration habitTapCompress = Duration(milliseconds: 80);
  static const double habitToggleScale = 0.94;
  static const Duration habitToggleColor = Duration(milliseconds: 120);
  static const Duration habitGoalRoll = Duration(milliseconds: 140);

  /// Failed save field flash: peaks softly at [habitFieldFlashPeakShare] then
  /// settles back over [habitFieldFlash].
  static const Duration habitFieldFlash = Duration(milliseconds: 240);
  static const double habitFieldFlashPeakShare = 0.4;

  /// Hover and press: card scales to [habitCardPressScale] and primary button
  /// to [habitButtonPressScale] over [habitTapCompress]; desktop hover tint
  /// glides over [matrixHover].
  static const double habitCardPressScale = 0.995;
  static const double habitButtonPressScale = 0.98;

  // Achieve overview v2 (OverviewSpec.dc.html «جدول الحركة»). Reuses [standard]
  // and [accelerate]. Nothing loops or bounces while reading; with reduced
  // motion every transition is a fade <= [overviewReducedFade] and final
  // numbers appear at once.

  /// Reduced-motion fade shared across overview v2 transitions.
  static const Duration overviewReducedFade = Duration(milliseconds: 100);

  /// Page entrance once per visit: the brief and each section rise
  /// [overviewEnterRise] px and fade in over [overviewEnterSection], staggered
  /// by [overviewEnterDelayStep] up to [overviewEnterMaxDelay]; total <= 520 ms.
  static const Duration overviewEnterSection = Duration(milliseconds: 200);
  static const Duration overviewEnterDelayStep = Duration(milliseconds: 80);
  static const Duration overviewEnterMaxDelay = Duration(milliseconds: 320);
  static const Duration overviewEnterTotal = Duration(milliseconds: 520);
  static const double overviewEnterRise = 8;

  /// Number count-up on first appearance ([overviewCountUp]) and on later value
  /// changes ([overviewCountUpdate]).
  static const Duration overviewCountUp = Duration(milliseconds: 420);
  static const Duration overviewCountUpdate = Duration(milliseconds: 300);

  /// 7-day bars grow vertically over [overviewBarGrow], staggered by
  /// [overviewBarDelayBase] + bar * [overviewBarDelayStep] + card *
  /// [overviewBarCardDelayStep]; later value changes resize over [overviewBarChange].
  static const Duration overviewBarGrow = Duration(milliseconds: 360);
  static const Duration overviewBarDelayBase = Duration(milliseconds: 120);
  static const Duration overviewBarDelayStep = Duration(milliseconds: 30);
  static const Duration overviewBarCardDelayStep = Duration(milliseconds: 40);
  static const Duration overviewBarChange = Duration(milliseconds: 240);

  /// Brief progress ring on first appearance and updates.
  static const Duration overviewRing = Duration(milliseconds: 320);

  /// Returning after finishing a task: the finished row slides
  /// [overviewReturnRowSlide] px toward the line end and fades over
  /// [overviewReturnRowFade], its gap closes over [overviewReturnCollapse],
  /// and at [overviewReturnNumbersDelay] the numbers and ring update over
  /// [overviewReturnNumbers] (total [overviewReturnTotal]).
  static const Duration overviewReturnRowFade = Duration(milliseconds: 160);
  static const double overviewReturnRowSlide = 8;
  static const Duration overviewReturnCollapse = Duration(milliseconds: 200);
  static const Duration overviewReturnNumbersDelay = Duration(
    milliseconds: 380,
  );
  static const Duration overviewReturnNumbers = Duration(milliseconds: 320);
  static const Duration overviewReturnTotal = Duration(milliseconds: 700);

  /// Selecting a day bar and crossfading its readout, plus desktop hover.
  static const Duration overviewDaySelect = Duration(milliseconds: 120);
  static const Duration overviewHover = Duration(milliseconds: 120);

  /// Whether the user asked the platform to reduce motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
