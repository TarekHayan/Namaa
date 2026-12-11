import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import 'app_complete_transition.dart';
import 'app_pulse_glow.dart';

/// The round completion circle of a list row, in its 52 px tap area. Tapping
/// it completes the row; tapping a checked circle undoes it. An open circle is
/// outlined in the accent when [emphasized] and in the muted color otherwise;
/// a checked one is muted when [quiet] (a row that already settled).
///
/// When [done] changes after the circle is built it plays the moment of
/// achievement (Claude Design, 2026-12-09): the fill grows, the check is drawn
/// and an accent glow pulses; undoing empties it faster. Built already done or
/// open it shows that state with no motion. With reduced motion the circle
/// only fades over 100 ms.
///
/// The caller passes the translated [label] (what a tap does: «إنجاز اليوم» or
/// «التراجع…»); a screen reader hears it with the checked state. [inkKey] goes
/// on the tappable area so tests can find it.
class AppCheckMark extends StatelessWidget {
  const AppCheckMark({
    super.key,
    required this.done,
    required this.label,
    required this.onTap,
    this.inkKey,
    this.emphasized = false,
    this.quiet = false,
    this.small = false,
  });

  final bool done;
  final String label;
  final VoidCallback onTap;
  final Key? inkKey;
  final bool emphasized;
  final bool quiet;

  /// A small mark in a 32 px tap area, for a step inside a task row.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final area = small ? AppSizes.markAreaSmall : AppSizes.completeButton;
    final colors = AppColors.of(context);
    final motion = AppMotion.of(colors.world);
    final ring = emphasized ? colors.primary : colors.textMuted;
    final reduceMotion = AppMotion.reduced(context);
    // The transition sits above the tappable area: the area's key changes
    // with [done], and the moment must outlive that.
    return AppCompleteTransition(
      done: done,
      completeTotal: AppMotion.completeMarkTotal,
      undoTotal: AppMotion.undoCircle,
      builder: (context, frame) => Semantics(
        button: true,
        toggled: done,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Focus(
          canRequestFocus: false,
          descendantsAreFocusable: false,
          child: InkResponse(
            key: inkKey,
            onTap: onTap,
            radius: area / 2,
            child: SizedBox(
              width: area,
              height: area,
              child: Center(
                child: _Circle(
                  frame: frame,
                  small: small,
                  ring: ring,
                  fill: quiet ? colors.textMuted : colors.primary,
                  fillDuration: reduceMotion ? Duration.zero : motion.duration,
                  check: colors.onAccentStrong,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The circle at one frame of the moment.
class _Circle extends StatelessWidget {
  const _Circle({
    required this.frame,
    required this.small,
    required this.ring,
    required this.fill,
    required this.fillDuration,
    required this.check,
  });

  final AppCompleteFrame frame;
  final bool small;
  final Color ring;
  final Color fill;
  final Duration fillDuration;
  final Color check;

  @override
  Widget build(BuildContext context) {
    final reduced = frame.reduced;
    final shown = frame.amount(
      completeLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.completeCircle,
      completeCurve: reduced ? Curves.linear : AppMotion.standard,
      undoLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.undoCircle,
      undoCurve: reduced ? Curves.linear : AppMotion.accelerate,
    );
    final drawn = reduced
        ? shown
        : frame.amount(
            completeStart: AppMotion.completeCheckDelay,
            completeLength: AppMotion.completeCheck,
            completeCurve: AppMotion.standard,
            undoLength: AppMotion.undoCheck,
          );
    final pulse = frame.completing && !reduced
        ? frame.span(
            AppMotion.completePulseDelay,
            AppMotion.completePulse,
            AppMotion.standard,
          )
        : 0.0;
    final size = small ? AppSizes.markCircleSmall : AppSizes.markCircle;
    final iconSize = small ? AppSizes.markIconSmall : AppSizes.markIcon;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (pulse > 0)
            AppPulseGlow(
              progress: pulse,
              size: size,
              spread: AppMotion.completePulseSpread,
            ),
          if (frame.playing || !frame.done)
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: AppSizes.dotRing),
              ),
            ),
          if (shown > 0)
            Opacity(
              opacity: shown,
              child: Transform.scale(
                scale: reduced
                    ? 1
                    : AppMotion.completeCircleFrom +
                          (1 - AppMotion.completeCircleFrom) * shown,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: fill),
                  duration: fillDuration,
                  builder: (context, color, child) => Container(
                    width: size,
                    height: size,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                    ),
                    child: child,
                  ),
                  child: ClipRect(
                    clipper: _Reveal(drawn),
                    child: Icon(AppIcons.check, size: iconSize, color: check),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reveals the left [share] of a box: the check is drawn from its start to
/// its end, whatever the reading direction.
class _Reveal extends CustomClipper<Rect> {
  const _Reveal(this.share);

  final double share;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * share.clamp(0.0, 1.0), size.height);

  @override
  bool shouldReclip(_Reveal oldClipper) => oldClipper.share != share;
}
