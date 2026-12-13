import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_rising_points.dart';

/// The end of a focus session, drawn over the timer ring (Claude Design,
/// Achieve motion, 2026-12-09): the ring's last part completes, a soft accent
/// halo swells and fades, and the [points] text rises and fades. The countdown
/// digits underneath never move. It plays once when it is built, so the page
/// builds it only when a session ends now (never for a finished session
/// already in the history), under a new key each time.
///
/// With reduced motion the ring is complete at once, there is no halo, and the
/// points fade out after a pause with no rise. [points] is null when the
/// session earned none.
class FocusEndMoment extends StatefulWidget {
  const FocusEndMoment({
    super.key,
    required this.diameter,
    required this.strokeWidth,
    this.points,
  });

  final double diameter;
  final double strokeWidth;
  final String? points;

  @override
  State<FocusEndMoment> createState() => _FocusEndMomentState();
}

class _FocusEndMomentState extends State<FocusEndMoment>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  bool _reduced = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = AppMotion.reduced(context);
    _controller = AnimationController(
      vsync: this,
      duration: _reduced
          ? AppMotion.completePointsHoldReduced + AppMotion.completeFadeReduced
          : AppMotion.focusEndTotal,
    )..forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// How far [length] has played from [start], 0 to 1.
  double _span(Duration elapsed, Duration start, Duration length) =>
      ((elapsed - start).inMicroseconds / length.inMicroseconds).clamp(
        0.0,
        1.0,
      );

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final points = widget.points;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final total = controller.duration!;
                final elapsed = Duration(
                  microseconds: (controller.value * total.inMicroseconds)
                      .round(),
                );
                final leave =
                    1 -
                    _span(
                      elapsed,
                      total - AppMotion.completeFadeReduced,
                      AppMotion.completeFadeReduced,
                    );
                final finish = _reduced
                    ? 1.0
                    : AppMotion.standard.transform(
                        _span(
                          elapsed,
                          Duration.zero,
                          AppMotion.focusRingFinish,
                        ),
                      );
                final halo = _reduced
                    ? 0.0
                    : _span(
                        elapsed,
                        AppMotion.focusHaloDelay,
                        AppMotion.focusHalo,
                      );
                const peak = AppMotion.focusHaloPeakShare;
                final haloOpacity = halo <= 0
                    ? 0.0
                    : halo < peak
                    ? halo / peak
                    : 1 - (halo - peak) / (1 - peak);
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (haloOpacity > 0)
                      Opacity(
                        opacity: haloOpacity,
                        child: Transform.scale(
                          scale:
                              AppMotion.focusHaloFrom +
                              (AppMotion.focusHaloTo -
                                      AppMotion.focusHaloFrom) *
                                  halo,
                          child: Container(
                            width: widget.diameter,
                            height: widget.diameter,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.primary.withValues(
                                    alpha: AppMotion.focusHaloAlpha,
                                  ),
                                  blurRadius: AppMotion.focusHaloBlur,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Opacity(
                      opacity: leave,
                      child: AppProgressRing(
                        size: widget.diameter,
                        strokeWidth: widget.strokeWidth,
                        strokeCap: StrokeCap.round,
                        progress:
                            AppMotion.focusRingFinishFrom +
                            (1 - AppMotion.focusRingFinishFrom) * finish,
                      ),
                    ),
                  ],
                );
              },
            ),
            if (points != null)
              Align(
                alignment: const Alignment(0, -0.7),
                child: AppRisingPoints(
                  delay: AppMotion.focusPointsDelay,
                  duration: AppMotion.focusPoints,
                  child: Text(
                    points,
                    style: AppTypography.role(
                      AppTextRole.labelStrong,
                      colors.accentText,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
