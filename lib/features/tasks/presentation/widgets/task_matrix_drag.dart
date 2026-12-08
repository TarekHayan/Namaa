import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// The task being dragged in the matrix, or null. The matrix reads it to show
/// the drop hint and to tell a hovered target from a quiet one.
typedef MatrixDragging = ValueNotifier<Task?>;

/// Makes a row or a preview line of the matrix draggable to another quadrant.
///
/// The way a drag starts depends on the pointer: a mouse or a stylus drags as
/// soon as it moves; a finger must rest on the row for
/// [AppMotion.dragLongPress] first (with a light haptic tick), so a short
/// horizontal swipe still completes or deletes the row and a vertical swipe
/// still scrolls the page. While the drag lasts the row is replaced by a
/// dashed gap of the same height, and Esc cancels it.
class MatrixDraggable extends StatefulWidget {
  const MatrixDraggable({
    super.key,
    required this.task,
    required this.dragging,
    required this.child,
    this.gapInset = 0,
  });

  final Task task;
  final MatrixDragging dragging;
  final Widget child;

  /// The space between the gap's outline and the place the row held.
  final double gapInset;

  @override
  State<MatrixDraggable> createState() => _MatrixDraggableState();
}

class _MatrixDraggableState extends State<MatrixDraggable> {
  final GlobalKey _childKey = GlobalKey();
  Size _size = Size.zero;
  _CancellableDrag? _drag;

  @override
  void dispose() {
    _stopListeningForEscape();
    if (widget.dragging.value?.id == widget.task.id) {
      final dragging = widget.dragging;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        dragging.value = null;
      });
    }
    super.dispose();
  }

  void _onStarted() {
    final size = _childKey.currentContext?.size;
    if (size != null) setState(() => _size = size);
    widget.dragging.value = widget.task;
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  void _onEnded() {
    _stopListeningForEscape();
    _drag = null;
    if (widget.dragging.value?.id == widget.task.id) {
      widget.dragging.value = null;
    }
  }

  void _stopListeningForEscape() =>
      HardwareKeyboard.instance.removeHandler(_onKey);

  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      final drag = _drag;
      if (drag != null) {
        drag.cancel();
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    return _MatrixKindDraggable(
      data: widget.task,
      onDrag: (drag) => _drag = drag,
      onDragStarted: _onStarted,
      onDragEnd: (_) => _onEnded(),
      feedback: InheritedTheme.captureAll(
        context,
        _DragFeedback(
          title: widget.task.title,
          widthOf: () => _size.width,
          colors: colors,
        ),
      ),
      childWhenDragging: AppDragGap(
        height: _size.height,
        inset: widget.gapInset,
        color: colors.borderStrong,
      ),
      child: child,
    );
  }
}

/// A draggable whose recognizer picks the start gesture by pointer kind.
class _MatrixKindDraggable extends Draggable<Task> {
  const _MatrixKindDraggable({
    required super.child,
    required super.feedback,
    required super.childWhenDragging,
    required super.data,
    required super.onDragStarted,
    required super.onDragEnd,
    required this.onDrag,
  });

  /// Receives the running drag so the page can cancel it.
  final ValueChanged<_CancellableDrag> onDrag;

  @override
  MultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) {
    return _PointerKindDragRecognizer(delay: AppMotion.dragLongPress)
      ..onStart = (position) {
        final drag = onStart(position);
        if (drag == null) return null;
        final cancellable = _CancellableDrag(drag);
        onDrag(cancellable);
        return cancellable;
      };
  }
}

/// A [Drag] that can be cancelled from outside and then ignores the rest of
/// the pointer's events (the finger or button is still down when Esc is
/// pressed).
class _CancellableDrag extends Drag {
  _CancellableDrag(this._inner);

  final Drag _inner;
  bool _cancelled = false;

  @override
  void update(DragUpdateDetails details) {
    if (!_cancelled) _inner.update(details);
  }

  @override
  void end(DragEndDetails details) {
    if (!_cancelled) _inner.end(details);
  }

  @override
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _inner.cancel();
  }
}

/// Starts a drag at once for a mouse or a stylus and after a rest for a
/// finger.
class _PointerKindDragRecognizer extends MultiDragGestureRecognizer {
  _PointerKindDragRecognizer({required this.delay}) : super(debugOwner: null);

  final Duration delay;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) =>
      event.kind == PointerDeviceKind.touch
      ? _LongPressPointerState(
          event.position,
          delay,
          event.kind,
          gestureSettings,
        )
      : _ImmediatePointerState(event.position, event.kind, gestureSettings);

  @override
  String get debugDescription => 'matrix drag';
}

class _ImmediatePointerState extends MultiDragPointerState {
  _ImmediatePointerState(
    super.initialPosition,
    super.kind,
    super.gestureSettings,
  );

  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > computeHitSlop(kind, gestureSettings)) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    starter(initialPosition);
  }
}

class _LongPressPointerState extends MultiDragPointerState {
  _LongPressPointerState(
    super.initialPosition,
    Duration delay,
    super.kind,
    super.gestureSettings,
  ) {
    _timer = Timer(delay, _delayPassed);
  }

  Timer? _timer;
  GestureMultiDragStartCallback? _starter;

  void _delayPassed() {
    _timer = null;
    final starter = _starter;
    if (starter != null) {
      _starter = null;
      starter(initialPosition);
    } else {
      resolve(GestureDisposition.accepted);
    }
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    Drag? start(Offset position) {
      final drag = starter(position);
      if (drag != null) HapticFeedback.selectionClick();
      return drag;
    }

    if (_timer == null) {
      start(initialPosition);
    } else {
      _starter = start;
    }
  }

  @override
  void checkForResolutionAfterMove() {
    if (_timer == null) return;
    if (pendingDelta!.distance > computeHitSlop(kind, gestureSettings)) {
      resolve(GestureDisposition.rejected);
      _stopTimer();
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }
}

/// The row as it floats under the pointer: lifted, tilted a little, with the
/// accent outline and the task's title.
class _DragFeedback extends StatelessWidget {
  const _DragFeedback({
    required this.title,
    required this.widthOf,
    required this.colors,
  });

  final String title;

  /// The width of the row it came from; the feedback is as wide.
  final double Function() widthOf;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final ambient = Directionality.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Transform.rotate(
        angle: AppMotion.dragTilt,
        child: Container(
          width: widthOf(),
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s2,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: colors.primary,
              width: AppSizes.dropOutline,
            ),
            boxShadow: colors.overlayShadow,
          ),
          child: Row(
            children: [
              Icon(
                AppIcons.dragHandle,
                size: AppSizes.iconMd,
                color: colors.accentText,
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
          ),
        ),
      ),
    );
  }
}

/// A quadrant that accepts a dragged task. A task of the same quadrant is not
/// accepted (dropping it there changes nothing), so the target stays quiet.
/// [builder] says whether a task that can move here is hovering over it.
class MatrixDropTarget extends StatelessWidget {
  const MatrixDropTarget({
    super.key,
    required this.quadrant,
    required this.dragging,
    required this.onDrop,
    required this.builder,
  });

  final EisenhowerQuadrant quadrant;
  final MatrixDragging dragging;
  final void Function(Task task, EisenhowerQuadrant quadrant) onDrop;
  final Widget Function(BuildContext context, bool hovering) builder;

  @override
  Widget build(BuildContext context) => DragTarget<Task>(
    onWillAcceptWithDetails: (details) => details.data.quadrant != quadrant,
    onAcceptWithDetails: (details) {
      dragging.value = null;
      onDrop(details.data, quadrant);
    },
    builder: (context, candidates, rejected) =>
        builder(context, candidates.isNotEmpty),
  );
}
