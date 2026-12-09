import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// Which way the moment of achievement is playing.
enum AppCompletePhase { idle, completing, undoing }

/// A frame of the moment of achievement, handed to the builder of an
/// [AppCompleteTransition].
@immutable
final class AppCompleteFrame {
  const AppCompleteFrame({
    required this.done,
    required this.phase,
    required this.elapsed,
    required this.reduced,
  });

  /// The current state: completed or not.
  final bool done;
  final AppCompletePhase phase;

  /// How long the phase has been playing.
  final Duration elapsed;

  /// The platform asked for reduced motion: play the short fades only.
  final bool reduced;

  bool get completing => phase == AppCompletePhase.completing;
  bool get undoing => phase == AppCompletePhase.undoing;
  bool get playing => phase != AppCompletePhase.idle;

  /// How far a span has played, 0 to 1 and eased by [curve]: 0 before
  /// [start], 1 after [start] plus [length].
  double span(Duration start, Duration length, [Curve curve = Curves.linear]) {
    if (length <= Duration.zero) return elapsed >= start ? 1 : 0;
    final raw = ((elapsed - start).inMicroseconds / length.inMicroseconds)
        .clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  /// How much of the completed look is showing, 0 to 1. At rest it is 1 when
  /// [done] and 0 otherwise; while completing it follows the complete span and
  /// while undoing it goes back along the undo span.
  double amount({
    required Duration completeLength,
    Duration completeStart = Duration.zero,
    Curve completeCurve = Curves.linear,
    required Duration undoLength,
    Duration undoStart = Duration.zero,
    Curve undoCurve = Curves.linear,
  }) => switch (phase) {
    AppCompletePhase.idle => done ? 1 : 0,
    AppCompletePhase.completing => span(
      completeStart,
      completeLength,
      completeCurve,
    ),
    AppCompletePhase.undoing => 1 - span(undoStart, undoLength, undoCurve),
  };
}

/// Plays the moment of achievement when [done] changes after the widget is
/// built: [completeTotal] when it becomes true, [undoTotal] when it becomes
/// false. A widget built already done (or not) just shows that state with no
/// motion. With reduced motion the moment lasts
/// [AppMotion.completeFadeReduced] and the builder shows only fades.
///
/// The [builder] runs on every frame of the moment with an
/// [AppCompleteFrame].
class AppCompleteTransition extends StatefulWidget {
  const AppCompleteTransition({
    super.key,
    required this.done,
    required this.completeTotal,
    required this.undoTotal,
    required this.builder,
  });

  final bool done;
  final Duration completeTotal;
  final Duration undoTotal;
  final Widget Function(BuildContext context, AppCompleteFrame frame) builder;

  @override
  State<AppCompleteTransition> createState() => _AppCompleteTransitionState();
}

class _AppCompleteTransitionState extends State<AppCompleteTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _phase = AppCompletePhase.idle);
      }
    });
  AppCompletePhase _phase = AppCompletePhase.idle;

  @override
  void didUpdateWidget(AppCompleteTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.done == widget.done) return;
    final reduced = AppMotion.reduced(context);
    _phase = widget.done
        ? AppCompletePhase.completing
        : AppCompletePhase.undoing;
    _controller
      ..duration = reduced
          ? AppMotion.completeFadeReduced
          : widget.done
          ? widget.completeTotal
          : widget.undoTotal
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final duration = _controller.duration ?? Duration.zero;
        final elapsed = Duration(
          microseconds: (_controller.value * duration.inMicroseconds).round(),
        );
        return widget.builder(
          context,
          AppCompleteFrame(
            done: widget.done,
            phase: _phase,
            elapsed: elapsed,
            reduced: reduced,
          ),
        );
      },
    );
  }
}
