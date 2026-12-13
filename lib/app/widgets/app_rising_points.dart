import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// A points badge or text that plays once when it is built: after [delay] it
/// fades in by [AppMotion.pointsPeakShare] of [duration], then fades out while
/// it rises from [AppMotion.pointsStartY] through [AppMotion.pointsPeakY] to
/// [AppMotion.pointsEndY]. After it ends it stays invisible; the owner stops
/// building it, or reacts to [onDone].
///
/// With reduced motion it shows still for
/// [AppMotion.completePointsHoldReduced], then fades out over
/// [AppMotion.completeFadeReduced], with no rise.
///
/// Build it only at the moment the user earns the points, never to show a
/// state that was already there.
class AppRisingPoints extends StatefulWidget {
  const AppRisingPoints({
    super.key,
    required this.delay,
    required this.duration,
    required this.child,
    this.onDone,
  });

  final Duration delay;
  final Duration duration;
  final Widget child;
  final VoidCallback? onDone;

  @override
  State<AppRisingPoints> createState() => _AppRisingPointsState();
}

class _AppRisingPointsState extends State<AppRisingPoints>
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
    final total = _reduced
        ? AppMotion.completePointsHoldReduced + AppMotion.completeFadeReduced
        : widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone?.call();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  double _opacity(Duration elapsed) {
    if (_reduced) {
      final fadeStart = AppMotion.completePointsHoldReduced;
      if (elapsed <= fadeStart) return 1;
      return 1 -
          ((elapsed - fadeStart).inMicroseconds /
                  AppMotion.completeFadeReduced.inMicroseconds)
              .clamp(0.0, 1.0);
    }
    final t = _share(elapsed);
    if (t <= 0) return 0;
    const peak = AppMotion.pointsPeakShare;
    if (t < peak) return t / peak;
    return 1 - (t - peak) / (1 - peak);
  }

  double _offset(Duration elapsed) {
    if (_reduced) return 0;
    final t = _share(elapsed);
    const peak = AppMotion.pointsPeakShare;
    if (t < peak) {
      return AppMotion.pointsStartY +
          (AppMotion.pointsPeakY - AppMotion.pointsStartY) * (t / peak);
    }
    return AppMotion.pointsPeakY +
        (AppMotion.pointsEndY - AppMotion.pointsPeakY) *
            ((t - peak) / (1 - peak));
  }

  /// The share, 0 to 1, of the rise that has played by [elapsed].
  double _share(Duration elapsed) =>
      ((elapsed - widget.delay).inMicroseconds / widget.duration.inMicroseconds)
          .clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: controller,
          child: widget.child,
          builder: (context, child) {
            final elapsed = Duration(
              microseconds:
                  (controller.value * controller.duration!.inMicroseconds)
                      .round(),
            );
            return Opacity(
              opacity: _opacity(elapsed),
              child: Transform.translate(
                offset: Offset(0, _offset(elapsed)),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}
