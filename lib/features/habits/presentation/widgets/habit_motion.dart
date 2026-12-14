import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_motion.dart';

/// Describes a user-initiated action that drives habit motion and timing.
@immutable
final class HabitMotionEvent {
  const HabitMotionEvent({
    required this.nonce,
    required this.fromCount,
    required this.toCount,
    required this.target,
    required this.completedAllDue,
    required this.reachedMilestone,
    this.isRevert = false,
  });

  final int nonce;
  final int fromCount;
  final int toCount;
  final int target;
  final bool completedAllDue;
  final bool reachedMilestone;
  final bool isRevert;

  bool get isCounter => target > 1;
  bool get completedHabit => fromCount < target && toCount >= target;
  bool get undoneHabit => fromCount >= target && toCount < target;
  bool get forward => toCount > fromCount && !isRevert;

  Duration get chainBaseDelay => isCounter && completedHabit
      ? AppMotion.habitCounterDoneDelay
      : Duration.zero;
}

/// Coordinates a single tab-entrance animation per visit to the Habits tab.
/// Any user interaction snaps the entrance to done so taps never wait.
final class HabitEntranceController {
  HabitEntranceController({required TickerProvider vsync})
    : _controller = AnimationController(
        vsync: vsync,
        duration: _totalEntranceDuration,
      );

  static final Duration _totalEntranceDuration = Duration(
    microseconds: math.max(
      AppMotion.habitEnterBar.inMicroseconds,
      AppMotion.itemEntrance.inMicroseconds +
          AppMotion.habitEnterStagger.inMicroseconds *
              AppMotion.habitEnterStaggerCap,
    ),
  );

  final AnimationController _controller;
  bool _started = false;
  bool _interrupted = false;

  Duration get totalDuration => _totalEntranceDuration;

  Animation<double> get animation => _controller;

  void startOnce({required bool reduced}) {
    if (_started) return;
    _started = true;
    if (_interrupted) {
      _controller.value = 1;
      return;
    }
    _controller
      ..duration = reduced
          ? AppMotion.itemEntranceReduced
          : _totalEntranceDuration
      ..forward(from: 0);
  }

  void interrupt() {
    _interrupted = true;
    if (_controller.isAnimating) {
      _controller.value = 1;
    }
  }

  void dispose() => _controller.dispose();
}

/// Supplies [HabitEntranceController] to the Today card and initial list cards.
class HabitEntranceScope extends InheritedWidget {
  const HabitEntranceScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final HabitEntranceController? controller;

  static HabitEntranceController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HabitEntranceScope>()?.controller;

  @override
  bool updateShouldNotify(HabitEntranceScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Animates one card entering on the tab's first frame (160 ms + staggered by
/// 36 ms capped at 4 items, 8 px upward rise). Reduced motion fades over 100 ms.
class HabitEntranceItem extends StatelessWidget {
  const HabitEntranceItem({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final controller = HabitEntranceScope.maybeOf(context);
    if (controller == null) return child;
    final reduced = AppMotion.reduced(context);
    final animation = controller.animation;
    final total =
        (animation is AnimationController ? animation.duration : null) ??
        HabitEntranceController._totalEntranceDuration;
    if (total <= Duration.zero) return child;

    final clampedIndex = index < AppMotion.habitEnterStaggerCap
        ? index
        : AppMotion.habitEnterStaggerCap;
    final startUs = reduced
        ? 0
        : AppMotion.habitEnterStagger.inMicroseconds * clampedIndex;
    final lenUs =
        (reduced ? AppMotion.itemEntranceReduced : AppMotion.itemEntrance)
            .inMicroseconds;
    final totalUs = total.inMicroseconds;
    final begin = (startUs / totalUs).clamp(0.0, 1.0);
    final end = ((startUs + lenUs) / totalUs).clamp(begin, 1.0);
    final interval = Interval(
      begin,
      end,
      curve: reduced ? Curves.linear : AppMotion.standard,
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (animation.value >= 1) return child!;
        final t = interval.transform(animation.value);
        final dy = reduced ? 0.0 : AppMotion.itemRise * (1 - t);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, dy), child: child),
        );
      },
    );
  }
}

/// Paints Lucide's checkmark (`M5 12.5 L9.5 17 L19 7.5`) drawn incrementally
/// from 0 to [progress].
class HabitDrawnCheck extends StatelessWidget {
  const HabitDrawnCheck({
    super.key,
    required this.size,
    required this.color,
    required this.strokeWidth,
    this.progress = 1.0,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _HabitCheckPainter(
        color: color,
        strokeWidth: strokeWidth,
        progress: progress.clamp(0.0, 1.0),
      ),
    );
  }
}

final class _HabitCheckPainter extends CustomPainter {
  const _HabitCheckPainter({
    required this.color,
    required this.strokeWidth,
    required this.progress,
  });

  final Color color;
  final double strokeWidth;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final p0 = Offset(size.width * (5 / 24), size.height * (12.5 / 24));
    final p1 = Offset(size.width * (9.5 / 24), size.height * (17 / 24));
    final p2 = Offset(size.width * (19 / 24), size.height * (7.5 / 24));
    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (progress >= 1.0) {
      canvas.drawPath(path, paint);
      return;
    }

    final metric = path.computeMetrics().first;
    final extract = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(extract, paint);
  }

  @override
  bool shouldRepaint(_HabitCheckPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Rolls between the previous and next text vertically over [duration] after
/// [delay] whenever [eventNonce] increases. Respects reduced motion cleanly.
class HabitRollText extends StatefulWidget {
  const HabitRollText({
    super.key,
    required this.text,
    required this.eventNonce,
    required this.direction,
    required this.duration,
    required this.distance,
    required this.builder,
    this.delay = Duration.zero,
  });

  final String text;

  /// Increasing counter supplied on user actions; initial build and non-tap
  /// updates jump directly without rolling.
  final int eventNonce;

  /// `+1` rolls upward (new enters from below); `-1` rolls downward (undo).
  final int direction;
  final Duration duration;
  final Duration delay;
  final double distance;
  final Widget Function(BuildContext context, String value) builder;

  @override
  State<HabitRollText> createState() => _HabitRollTextState();
}

class _HabitRollTextState extends State<HabitRollText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  String? _previous;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _previous = null);
        }
      });
  }

  @override
  void didUpdateWidget(HabitRollText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text == oldWidget.text) return;
    final triggered = widget.eventNonce != oldWidget.eventNonce;
    if (!triggered || AppMotion.reduced(context)) {
      _controller.stop();
      _previous = null;
      return;
    }
    _previous = oldWidget.text;
    final total = widget.delay + widget.duration;
    _controller
      ..duration = total
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    if (previous == null) return widget.builder(context, widget.text);
    final totalUs = (_controller.duration ?? widget.duration).inMicroseconds;
    final start = totalUs <= 0 ? 0.0 : widget.delay.inMicroseconds / totalUs;
    final interval = Interval(
      start.clamp(0.0, 1.0),
      1.0,
      curve: AppMotion.standard,
    );
    final dir = widget.direction >= 0 ? 1.0 : -1.0;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = interval.transform(_controller.value);
        if (t <= 0) return widget.builder(context, previous);
        if (t >= 1) return widget.builder(context, widget.text);
        return ClipRect(
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Opacity(
                opacity: 1 - t,
                child: Transform.translate(
                  offset: Offset(0, -dir * widget.distance * t),
                  child: widget.builder(context, previous),
                ),
              ),
              Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, dir * widget.distance * (1 - t)),
                  child: widget.builder(context, widget.text),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Scales its child softly while pressed (over [AppMotion.habitTapCompress])
/// and restores cleanly on release or cancel. Skipped with reduced motion.
class HabitPressScale extends StatefulWidget {
  const HabitPressScale({
    super.key,
    required this.scale,
    required this.child,
    this.enabled = true,
  });

  final double scale;
  final Widget child;
  final bool enabled;

  @override
  State<HabitPressScale> createState() => _HabitPressScaleState();
}

class _HabitPressScaleState extends State<HabitPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final targetScale = widget.enabled && _pressed && !reduced
        ? widget.scale
        : 1.0;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: targetScale,
        duration: reduced ? Duration.zero : AppMotion.habitTapCompress,
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
