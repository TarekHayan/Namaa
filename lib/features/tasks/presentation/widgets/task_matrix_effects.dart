import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_flight.dart';

/// A ring pulse asked for on [quadrant]; [nonce] tells one ask from the next.
final class MatrixPulse {
  const MatrixPulse(this.quadrant, this.nonce);

  final EisenhowerQuadrant quadrant;
  final int nonce;
}

/// The part effects of the matrix that more than one widget takes part in: the
/// ring on a part that received a row, the reward ring on a part that was just
/// emptied, and which parts are still saying their quiet line.
final class MatrixEffects {
  final ValueNotifier<MatrixPulse?> drop = ValueNotifier<MatrixPulse?>(null);
  final ValueNotifier<MatrixPulse?> reward = ValueNotifier<MatrixPulse?>(null);

  /// The parts whose empty text is in its quiet line (see
  /// [AppMotion.matrixQuietLine]).
  final Set<EisenhowerQuadrant> rewarding = <EisenhowerQuadrant>{};
  int _nonce = 0;

  void pulseDrop(EisenhowerQuadrant quadrant) =>
      drop.value = MatrixPulse(quadrant, ++_nonce);

  void pulseReward(EisenhowerQuadrant quadrant) =>
      reward.value = MatrixPulse(quadrant, ++_nonce);

  void dispose() {
    drop.dispose();
    reward.dispose();
  }
}

/// What the matrix parts need from the view to move: the anchors and flights,
/// the ring effects and the entrance animation (0 to 1 over
/// [AppMotion.matrixEnterTotal]). Outside a view (a bare test of one part) it
/// is absent and nothing moves.
class MatrixMotionScope extends InheritedWidget {
  const MatrixMotionScope({
    super.key,
    required this.flights,
    required this.effects,
    required this.enter,
    required super.child,
  });

  final MatrixFlights flights;
  final MatrixEffects effects;
  final Animation<double> enter;

  static MatrixMotionScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MatrixMotionScope>();

  @override
  bool updateShouldNotify(MatrixMotionScope oldWidget) => false;
}

/// Registers its child as the anchor [id] of the view's flights, and hides it
/// while a flight stands in for it.
class MatrixAnchor extends StatefulWidget {
  const MatrixAnchor({super.key, required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  State<MatrixAnchor> createState() => _MatrixAnchorState();
}

class _MatrixAnchorState extends State<MatrixAnchor> {
  MatrixFlights? _flights;

  @override
  void initState() {
    super.initState();
    _flights = MatrixMotionScope.maybeOf(context)?.flights
      ?..register(widget.id, context);
  }

  @override
  void didUpdateWidget(MatrixAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _flights
        ?..unregister(oldWidget.id, context)
        ..register(widget.id, context);
    }
  }

  @override
  void dispose() {
    _flights?.unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flights = _flights;
    if (flights == null) return widget.child;
    return ValueListenableBuilder<Set<Object>>(
      valueListenable: flights.hidden,
      child: widget.child,
      builder: (context, hidden, child) {
        final away = hidden.contains(widget.id);
        return IgnorePointer(
          ignoring: away,
          child: Opacity(opacity: away ? 0 : 1, child: child),
        );
      },
    );
  }
}

/// A part arriving when the tab opens: it fades in, rises and grows, in the
/// order of its importance [index]. With reduced motion it only fades.
class MatrixEntrance extends StatelessWidget {
  const MatrixEntrance({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enter = MatrixMotionScope.maybeOf(context)?.enter;
    if (enter == null) return child;
    final reduced = AppMotion.reduced(context);
    final total = AppMotion.matrixEnterTotal.inMicroseconds;
    final speed = AppMotion.matrixPartSpeed[index];
    final start =
        (AppMotion.matrixPartDelay + AppMotion.matrixPartStagger * index)
            .inMicroseconds;
    final length = reduced
        ? AppMotion.matrixReducedFade
        : AppMotion.matrixPartEnter * speed;
    final interval = Interval(
      reduced ? 0 : start / total,
      reduced
          ? length.inMicroseconds / total
          : (start + length.inMicroseconds) / total,
      curve: reduced ? Curves.linear : AppMotion.standard,
    );
    return AnimatedBuilder(
      animation: enter,
      child: child,
      builder: (context, child) {
        final t = interval.transform(enter.value);
        final grow =
            AppMotion.matrixPartFrom + (1 - AppMotion.matrixPartFrom) * t;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, reduced ? 0 : AppMotion.matrixPartRise * (1 - t)),
            child: Transform.scale(scale: reduced ? 1 : grow, child: child),
          ),
        );
      },
    );
  }
}

/// A hairline of the matrix's axes: drawn from the start corner when the tab
/// opens (a vertical one downward), a fade with reduced motion.
class MatrixAxisLine extends StatelessWidget {
  const MatrixAxisLine({super.key, required this.vertical});

  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final line = ColoredBox(color: AppColors.of(context).borderStrong);
    final enter = MatrixMotionScope.maybeOf(context)?.enter;
    if (enter == null) return line;
    final reduced = AppMotion.reduced(context);
    final total = AppMotion.matrixEnterTotal.inMicroseconds;
    final interval = Interval(
      0,
      (reduced ? AppMotion.matrixReducedFade : AppMotion.matrixAxisDraw)
              .inMicroseconds /
          total,
      curve: reduced ? Curves.linear : AppMotion.standard,
    );
    return AnimatedBuilder(
      animation: enter,
      child: line,
      builder: (context, child) {
        final t = interval.transform(enter.value);
        if (reduced) return Opacity(opacity: t, child: child);
        return Transform(
          alignment: vertical
              ? AlignmentDirectional.topCenter
              : AlignmentDirectional.centerStart,
          transform: Matrix4.diagonal3Values(
            vertical ? 1 : t,
            vertical ? t : 1,
            1,
          ),
          child: child,
        );
      },
    );
  }
}

/// A ring that spreads around its child from [from] to [to] px while it
/// fades from [alpha] to 0, each time [trigger] says [quadrant] was asked for
/// one. It paints outside the child's box and takes no taps. Nothing with
/// reduced motion.
class MatrixRingPulse extends StatefulWidget {
  const MatrixRingPulse({
    super.key,
    required this.quadrant,
    required this.trigger,
    required this.color,
    required this.duration,
    required this.child,
    this.radius = BorderRadius.zero,
    this.from = 0,
    this.to = AppMotion.matrixPulseSpread,
    required this.alpha,
  });

  final EisenhowerQuadrant quadrant;
  final ValueListenable<MatrixPulse?> trigger;
  final Color color;
  final Duration duration;
  final BorderRadius radius;
  final double from;
  final double to;
  final double alpha;
  final Widget child;

  @override
  State<MatrixRingPulse> createState() => _MatrixRingPulseState();
}

class _MatrixRingPulseState extends State<MatrixRingPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.trigger.addListener(_onTrigger);
  }

  void _onTrigger() {
    final pulse = widget.trigger.value;
    if (pulse == null || pulse.quadrant != widget.quadrant) return;
    if (!mounted || AppMotion.reduced(context)) return;
    _controller
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    widget.trigger.removeListener(_onTrigger);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              if (t <= 0 || t >= 1) return const SizedBox.shrink();
              return CustomPaint(
                painter: _RingPainter(
                  progress: AppMotion.standard.transform(t),
                  fade: t,
                  color: widget.color,
                  radius: widget.radius,
                  from: widget.from,
                  to: widget.to,
                  alpha: widget.alpha,
                ),
              );
            },
          ),
        ),
      ),
    ],
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.fade,
    required this.color,
    required this.radius,
    required this.from,
    required this.to,
    required this.alpha,
  });

  final double progress;
  final double fade;
  final Color color;
  final BorderRadius radius;
  final double from;
  final double to;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final inner = radius.toRRect(Offset.zero & size);
    final outer = inner.inflate(from + (to - from) * progress);
    canvas.drawDRRect(
      outer,
      inner,
      Paint()..color = color.withValues(alpha: alpha * (1 - fade)),
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.fade != fade;
}

/// Opens and closes [child] (size and fade) over [duration]; with reduced
/// motion it only fades. A closed one is not built. Restarts in place when
/// [show] changes while it plays.
class MatrixReveal extends StatefulWidget {
  const MatrixReveal({
    super.key,
    required this.show,
    required this.child,
    this.duration = AppMotion.matrixReveal,
  });

  final bool show;
  final Widget child;
  final Duration duration;

  @override
  State<MatrixReveal> createState() => _MatrixRevealState();
}

class _MatrixRevealState extends State<MatrixReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.show ? 1 : 0,
  );

  @override
  void didUpdateWidget(MatrixReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.show == widget.show) return;
    _controller.animateTo(
      widget.show ? 1 : 0,
      duration: AppMotion.reduced(context)
          ? AppMotion.matrixReducedFade
          : widget.duration,
      curve: widget.show ? AppMotion.standard : AppMotion.accelerate,
    );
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
      child: widget.child,
      builder: (context, child) {
        final v = _controller.value;
        if (v == 0 && !widget.show) return const SizedBox.shrink();
        final faded = Opacity(opacity: v, child: child);
        if (reduced) return faded;
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: v,
            child: faded,
          ),
        );
      },
    );
  }
}

/// The reveal of a phone page opening: one animation (0 to 1) that the glow,
/// the tabs and the rows each follow for their own part. [staged] is the
/// flight's reveal, lasting [AppMotion.matrixPageRevealTotal]; otherwise it is
/// a plain fade of everything at once.
final class MatrixPageReveal {
  MatrixPageReveal(this.animation);

  final Animation<double> animation;

  /// Set by the view as the page opens, before the animation plays.
  bool staged = false;

  /// How far the part that starts at [start] and lasts [length] has played.
  double at(Duration start, Duration length) {
    if (!staged) return AppMotion.standard.transform(animation.value);
    final total = AppMotion.matrixPageRevealTotal.inMicroseconds;
    final from = start.inMicroseconds / total;
    return Interval(
      from,
      ((start + length).inMicroseconds / total).clamp(from, 1.0),
      curve: AppMotion.standard,
    ).transform(animation.value);
  }
}

/// A row of an opening page: it fades in and rises
/// [AppMotion.itemRise], row [index] after min(index, 8) x 28 ms.
class MatrixPageRise extends StatelessWidget {
  const MatrixPageRise({
    super.key,
    required this.reveal,
    required this.index,
    required this.child,
  });

  final MatrixPageReveal reveal;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    final delay =
        AppMotion.matrixPageRevealDelay +
        AppMotion.itemStagger *
            (index < AppMotion.itemStaggerCap
                ? index
                : AppMotion.itemStaggerCap);
    return AnimatedBuilder(
      animation: reveal.animation,
      child: child,
      builder: (context, child) {
        final t = reveal.at(delay, AppMotion.itemEntrance);
        final rises = reveal.staged && !reduced;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, rises ? AppMotion.itemRise * (1 - t) : 0),
            child: child,
          ),
        );
      },
    );
  }
}
