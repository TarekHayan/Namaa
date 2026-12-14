import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_priority_palette.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

/// Where a flight lands: the [rect] (global) and whether it is the row itself
/// ([row]) or something that stands for it (an icon tile, a tab), where the
/// flying copy shrinks and fades.
final class MatrixFlightTarget {
  const MatrixFlightTarget(this.rect, {required this.row});

  final Rect rect;
  final bool row;
}

/// One thing in flight over the matrix: a copy of a row (or a tile's surface)
/// that travels from one place to another. It is drawn by
/// [MatrixFlightLayer] from [builder], given the progress, the target and the
/// layer's global origin.
final class MatrixFlight {
  MatrixFlight({
    required this.builder,
    this.slot,
    this.delay = Duration.zero,
    this.duration = AppMotion.matrixFlight,
    this.curve = AppMotion.standard,
    this.hide = const <Object>{},
    this.resolve,
    this.fallback,
    this.onDone,
  });

  /// Only one flight of a slot plays at a time: a new one replaces the old.
  final Object? slot;
  final Duration delay;
  final Duration duration;
  final Curve curve;

  /// Anchors that stay hidden while this flight plays.
  final Set<Object> hide;

  /// Looked up each frame (up to [AppMotion.matrixFlightWait]) until it
  /// finds the target; then [fallback] is used. With no [resolve] the flight
  /// starts at once.
  final MatrixFlightTarget? Function()? resolve;
  final MatrixFlightTarget? Function()? fallback;
  final VoidCallback? onDone;
  final Widget Function(
    BuildContext context,
    double t,
    MatrixFlightTarget? to,
    Offset origin,
  )
  builder;
}

/// The anchors (named places on screen) and the flights of one matrix view.
/// Widgets register as [MatrixAnchor]s; a flight asks where an anchor is when
/// it needs to know. Everything is released with [dispose].
final class MatrixFlights {
  final GlobalKey layerKey = GlobalKey();
  final Map<Object, BuildContext> _anchors = <Object, BuildContext>{};

  /// The anchors that are hidden right now (a flight stands in for them).
  final ValueNotifier<Set<Object>> hidden = ValueNotifier<Set<Object>>(
    const <Object>{},
  );
  final ValueNotifier<List<MatrixFlight>> active =
      ValueNotifier<List<MatrixFlight>>(const <MatrixFlight>[]);
  bool _disposed = false;

  void register(Object id, BuildContext context) => _anchors[id] = context;

  void unregister(Object id, BuildContext context) {
    if (identical(_anchors[id], context)) _anchors.remove(id);
  }

  /// The global rect of anchor [id], or null when it is not on screen.
  Rect? rectOf(Object id) {
    final context = _anchors[id];
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// The global position of the layer the flights are drawn in.
  Offset get origin {
    final box = layerKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.attached) return box.localToGlobal(Offset.zero);
    return Offset.zero;
  }

  void _setHidden(Set<Object> ids, {required bool hide}) {
    if (_disposed || ids.isEmpty) return;
    final next = <Object>{...hidden.value};
    hide ? next.addAll(ids) : next.removeAll(ids);
    hidden.value = next;
  }

  void hide(Iterable<Object> ids) => _setHidden(ids.toSet(), hide: true);

  void show(Iterable<Object> ids) => _setHidden(ids.toSet(), hide: false);

  /// Starts [flight]; one of the same slot already playing is dropped.
  void spawn(MatrixFlight flight) {
    if (_disposed) return;
    final slot = flight.slot;
    final keep = <MatrixFlight>[];
    for (final other in active.value) {
      if (slot != null && other.slot == slot) {
        _setHidden(other.hide, hide: false);
      } else {
        keep.add(other);
      }
    }
    _setHidden(flight.hide, hide: true);
    active.value = [...keep, flight];
  }

  /// Removes [flight] (it landed or was cut short) and shows what it hid.
  void finish(MatrixFlight flight, {bool landed = true}) {
    if (_disposed || !active.value.contains(flight)) return;
    _setHidden(flight.hide, hide: false);
    active.value = [
      for (final other in active.value)
        if (other != flight) other,
    ];
    if (landed) flight.onDone?.call();
  }

  /// Cuts short every flight of [slot].
  void cancelSlot(Object slot) {
    for (final flight in [...active.value]) {
      if (flight.slot == slot) finish(flight, landed: false);
    }
  }

  void dispose() {
    _disposed = true;
    hidden.dispose();
    active.dispose();
  }
}

/// Draws the flights of [flights] above the matrix. It takes no taps; put it
/// last in the view's own Stack.
class MatrixFlightLayer extends StatelessWidget {
  const MatrixFlightLayer({super.key, required this.flights});

  final MatrixFlights flights;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.expand(
      key: flights.layerKey,
      child: Material(
        type: MaterialType.transparency,
        child: ValueListenableBuilder<List<MatrixFlight>>(
          valueListenable: flights.active,
          builder: (context, list, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              for (final flight in list)
                _FlightView(
                  key: ObjectKey(flight),
                  flight: flight,
                  flights: flights,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _FlightView extends StatefulWidget {
  const _FlightView({super.key, required this.flight, required this.flights});

  final MatrixFlight flight;
  final MatrixFlights flights;

  @override
  State<_FlightView> createState() => _FlightViewState();
}

class _FlightViewState extends State<_FlightView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  MatrixFlightTarget? _to;
  int _frames = 0;
  bool _alive = true;

  @override
  void initState() {
    super.initState();
    final flight = widget.flight;
    _controller =
        AnimationController(
          vsync: this,
          duration: flight.delay + flight.duration,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && _alive) {
            widget.flights.finish(flight);
          }
        });
    WidgetsBinding.instance.addPostFrameCallback((_) => _attempt());
  }

  /// Looks for the target; keeps looking for a few frames, then settles for
  /// the fallback.
  void _attempt() {
    if (!mounted) return;
    final flight = widget.flight;
    final found = flight.resolve?.call();
    if (found != null) return _start(found);
    if (flight.resolve == null || _frames++ >= AppMotion.matrixFlightWait) {
      return _start(flight.fallback?.call());
    }
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _attempt())
      ..ensureVisualUpdate();
  }

  void _start(MatrixFlightTarget? to) {
    _to = to;
    _controller.forward();
  }

  @override
  void dispose() {
    _alive = false;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flight = widget.flight;
    final total = _controller.duration!.inMicroseconds;
    final curve = Interval(
      flight.delay.inMicroseconds / total,
      1,
      curve: flight.curve,
    );
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => flight.builder(
          context,
          curve.transform(_controller.value),
          _to,
          widget.flights.origin,
        ),
      ),
    );
  }
}

/// The look of the copy of a row that floats under the pointer (and flies):
/// the raised surface, tinted by the part it is over.
BoxDecoration matrixFeedbackDecoration(
  AppColors colors,
  AppPriorityTone? tone,
) => BoxDecoration(
  color: tone == null
      ? colors.surfaceSecondary
      : Color.alphaBlend(tone.iconFill, colors.surfaceSecondary),
  borderRadius: AppRadii.lgAll,
  border: Border.all(color: tone?.color ?? colors.borderStrong),
  boxShadow: colors.raisedShadow,
);

/// The content of the floating copy: a drag handle and the title.
class MatrixFeedbackBody extends StatelessWidget {
  const MatrixFeedbackBody({
    super.key,
    required this.title,
    required this.colors,
  });

  final String title;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final ambient = Directionality.of(context);
    return Row(
      children: [
        Icon(
          AppIcons.dragHandle,
          size: AppSizes.iconMd,
          color: colors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.s2),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: AppTypography.directionFor(title, ambient),
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// A flight of a row's copy from [from] (global) to its target: into the row
/// it becomes, or, for another target, shrinking into it and fading.
Widget Function(BuildContext, double, MatrixFlightTarget?, Offset)
matrixRowFlightBuilder({
  required String title,
  required Rect from,
  required AppColors colors,
  required AppPriorityTone? tone,
}) => (context, t, to, origin) {
  final start = from.shift(-origin);
  final row = to?.row ?? false;
  final end = to == null ? start : to.rect.shift(-origin);
  final rect = row
      ? Rect.lerp(start, end, t)!
      : Rect.fromCenter(
          center: Offset.lerp(start.center, end.center, t)!,
          width: start.width,
          height: start.height,
        );
  final scale = row
      ? AppMotion.matrixLiftScale + (1 - AppMotion.matrixLiftScale) * t
      : AppMotion.matrixLiftScale + (0.3 - AppMotion.matrixLiftScale) * t;
  final angle = AppMotion.dragTilt * (1 - t);
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fromRect(
        rect: rect,
        child: Opacity(
          opacity: row ? 1 : 1 - t,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.rotationZ(angle)
              ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
            child: Material(
              type: MaterialType.transparency,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s2,
                ),
                decoration: matrixFeedbackDecoration(colors, tone),
                child: MatrixFeedbackBody(title: title, colors: colors),
              ),
            ),
          ),
        ),
      ),
    ],
  );
};
