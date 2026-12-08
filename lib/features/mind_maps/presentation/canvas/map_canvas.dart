import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

import '../../application/map_drop_rules.dart';
import '../../application/map_keyboard_nav.dart';
import '../../application/map_queries.dart';
import '../../application/map_repository.dart';
import '../../application/map_task_link_port.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_level_look.dart';
import '../../domain/mind_map_node.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';
import 'map_edge_painter.dart';
import 'map_node_metrics.dart';
import 'map_node_view.dart';
import 'map_scene.dart';

const Key kMindMapCanvasKey = Key('mind_map_canvas');
const Key kMindMapEdgesKey = Key('mind_map_edges');
const Key kMindMapPlaceholderKey = Key('mind_map_placeholder');
const Key kMindMapGhostKey = Key('mind_map_drag_ghost');

/// A command the canvas passes on from the keyboard; the screen runs it.
enum MapKeyCommand {
  addChild,
  addSibling,
  rename,
  openSheet,
  delete,
  undo,
  redo,
  escape,
}

/// Where the ideas are on the viewport right now, for the pieces drawn over
/// the canvas (the floating toolbar, the quick-add field).
final class MapCanvasGeometry {
  const MapCanvasGeometry({
    required this.viewport,
    required this.zoom,
    required Map<String, Rect> rects,
    required this.origin,
    required this.transform,
  }) : _rects = rects;

  final Size viewport;
  final double zoom;
  final Offset origin;
  final Matrix4 transform;
  final Map<String, Rect> _rects;

  /// The box of an idea on the viewport, or null for an unknown id.
  Rect? rectOf(String id) => _rects[id];

  /// The viewport position of a saved map position.
  Offset viewportOf(Offset saved) {
    final scene = origin + saved;
    final point = MatrixUtils.transformPoint(transform, scene);
    return point;
  }
}

/// Moves the view of a [MapCanvas] from outside.
final class MapCanvasController {
  _MapCanvasState? _state;

  void fit() => _state?._fit();
  void center() => _state?._center();
  void zoomIn() => _state?._zoom(AppMapSizes.zoomStep);
  void zoomOut() => _state?._zoom(1 / AppMapSizes.zoomStep);

  /// Pans just enough to bring the saved position [point] into view.
  void ensureVisible(Offset point) => _state?._ensureVisible(point);

  double get zoom => _state?._scale ?? 1;

  /// The measured size of every idea, by id.
  Map<String, Size> get sizes => _state?._nodeSizes ?? const {};
}

/// The map's canvas: the lines and ideas on a pan-and-zoom surface, with the
/// gestures (select, rename, drag to move or to change parent) and the
/// keyboard. It is one Tab stop; inside it the arrows move the selection.
class MapCanvas extends StatefulWidget {
  const MapCanvas({
    super.key,
    required this.controller,
    required this.graph,
    required this.strings,
    required this.selectedId,
    required this.linkedTasks,
    required this.onSelect,
    required this.onMove,
    required this.onReparent,
    required this.onStatusTap,
    required this.onRename,
    required this.onCommand,
    required this.onNudge,
    this.rename,
    this.renamingId,
    this.placeholder,
    this.highlightedLink,
    this.highlightedNode,
    this.overlayBuilder,
  });

  final MapCanvasController controller;
  final MapGraph graph;
  final MindMapsStrings strings;
  final String? selectedId;
  final Map<String, MapLinkedTask> linkedTasks;

  /// A tap on an idea, or null for a tap on empty canvas.
  final ValueChanged<String?> onSelect;
  final Future<bool> Function(String id, double x, double y) onMove;
  final void Function(String id, String parentId) onReparent;
  final ValueChanged<MindMapNode> onStatusTap;

  /// A double tap on an idea.
  final ValueChanged<String> onRename;
  final ValueChanged<MapKeyCommand> onCommand;
  final void Function(String id, double dx, double dy) onNudge;
  final MapNodeRename? rename;
  final String? renamingId;

  /// The saved position of the idea being typed in quick add.
  final ({String parentId, Offset position})? placeholder;
  final String? highlightedLink;
  final String? highlightedNode;

  /// Drawn over the canvas in viewport coordinates; rebuilt as it moves.
  final Widget Function(BuildContext context, MapCanvasGeometry geometry)?
  overlayBuilder;

  @override
  State<MapCanvas> createState() => _MapCanvasState();
}

class _MapCanvasState extends State<MapCanvas> {
  final TransformationController _transform = TransformationController();
  final FocusNode _focus = FocusNode(debugLabel: 'Mind map canvas');
  Size _viewport = Size.zero;
  MapScene _scene = MapScene.empty();
  bool _positioned = false;
  bool _detail = true;
  String? _draggingId;
  Offset _dragDelta = Offset.zero;
  Offset _pointer = Offset.zero;
  Offset? _dropTarget;
  String? _dropTargetId;
  MapDropVerdict _verdict = MapDropVerdict.none;
  String? _lastTapId;
  Timer? _doubleTapTimer;

  MapGraph? _sizedGraph;
  TextDirection? _sizedDirection;
  TextScaler? _sizedScaler;
  AppColors? _sizedColors;
  TextStyle? _sizedBase;
  Map<String, Size> _nodeSizes = const {};
  Map<String, MapTextMetrics> _textMetrics = const {};

  /// A second tap on the same idea within this time renames it.

  /// The zoom. The x scale is read directly: the matrix keeps z at 1, so its
  /// largest axis scale would never drop below 1.
  double get _scale => _transform.value.entry(0, 0);

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
    _transform.addListener(_onTransform);
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _doubleTapTimer?.cancel();
    _transform.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() {});
  }

  void _onTransform() {
    final detail = _scale >= AppMapSizes.detailZoom;
    if (detail != _detail && mounted) setState(() => _detail = detail);
  }

  // Sizes -------------------------------------------------------------------

  Map<String, Size> _sizesFor(AppColors colors) {
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final base =
        Theme.of(context).textTheme.bodyMedium ??
        DefaultTextStyle.of(context).style;
    if (!identical(_sizedGraph, widget.graph) ||
        _sizedDirection != direction ||
        _sizedScaler != scaler ||
        _sizedColors != colors ||
        _sizedBase != base) {
      _sizedGraph = widget.graph;
      _sizedDirection = direction;
      _sizedScaler = scaler;
      _sizedColors = colors;
      _sizedBase = base;
      final sizes = <String, Size>{};
      final metrics = <String, MapTextMetrics>{};
      final levels = MapLevelLook.levelsOf(widget.graph);
      for (final node in widget.graph.nodes) {
        if (node.isDeleted) continue;
        final level = levels[node.id] ?? 1;
        final style = MapNodeStyle.of(node, level);
        final text = MapTextMetrics.forSize(
          spec: style.spec,
          direction: direction,
          scaler: scaler,
          color: colors.textPrimary,
          base: base,
        );
        metrics[node.id] = text;
        sizes[node.id] = text.measure(
          node,
          style,
          hasMark: !style.central,
          hasLink: node.taskId != null,
        );
      }
      _nodeSizes = sizes;
      _textMetrics = metrics;
    }
    return _nodeSizes;
  }

  @override
  void didUpdateWidget(covariant MapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller._state = null;
      widget.controller._state = this;
    }
    final draggingId = _draggingId;
    final dropTarget = _dropTarget;
    if (draggingId != null && dropTarget != null) {
      for (final node in widget.graph.nodes) {
        if (node.id == draggingId &&
            (Offset(node.x, node.y) - dropTarget).distanceSquared < 0.01) {
          // The saved position replaces the temporary drag offset in a frame.
          _clearDrag();
          break;
        }
      }
    }
    final oldOrigin = _scene.origin;
    final colors = AppColors.of(context);
    final next = MapScene(widget.graph, _sizesFor(colors));
    final shift = oldOrigin - next.origin;
    if (_positioned && shift != Offset.zero) _pan(shift * _scale);
    _scene = next;
    final before = oldWidget.graph.map.settings;
    final after = widget.graph.map.settings;
    if (before.layout != after.layout || before.spacing != after.spacing) {
      _positioned = false;
    }
  }

  // The view ----------------------------------------------------------------

  Matrix4 _matrix(double scale, double tx, double ty) =>
      Matrix4.diagonal3Values(scale, scale, 1)..setTranslationRaw(tx, ty, 0);

  void _fit() {
    if (_viewport.isEmpty) return;
    final content = _scene.content.inflate(AppMapSizes.fitMargin);
    final scale = math
        .min(_viewport.width / content.width, _viewport.height / content.height)
        .clamp(AppMapSizes.minZoom, AppMapSizes.fitMaxZoom)
        .toDouble();
    _transform.value = _matrix(
      scale,
      _viewport.width / 2 - content.center.dx * scale,
      _viewport.height / 2 - content.center.dy * scale,
    );
  }

  void _center() {
    final center = _scene.content.center;
    _transform.value = _matrix(
      _scale,
      _viewport.width / 2 - center.dx * _scale,
      _viewport.height / 2 - center.dy * _scale,
    );
  }

  void _zoom(double factor) {
    final next = (_scale * factor)
        .clamp(AppMapSizes.minZoom, AppMapSizes.maxZoom)
        .toDouble();
    final focal = Offset(_viewport.width / 2, _viewport.height / 2);
    final world = _transform.toScene(focal);
    _transform.value = _matrix(
      next,
      focal.dx - world.dx * next,
      focal.dy - world.dy * next,
    );
  }

  void _pan(Offset delta) {
    final matrix = _transform.value.clone();
    matrix.setTranslationRaw(
      matrix.entry(0, 3) + delta.dx,
      matrix.entry(1, 3) + delta.dy,
      0,
    );
    _transform.value = matrix;
  }

  void _ensureVisible(Offset saved) {
    if (_viewport.isEmpty) return;
    final at = MatrixUtils.transformPoint(
      _transform.value,
      _scene.origin + saved,
    );
    const edge = AppMapSizes.placeholderWidth;
    var dx = 0.0;
    var dy = 0.0;
    if (at.dx < edge) dx = edge - at.dx;
    if (at.dx > _viewport.width - edge) dx = _viewport.width - edge - at.dx;
    if (at.dy < edge / 2) dy = edge / 2 - at.dy;
    if (at.dy > _viewport.height - edge / 2) {
      dy = _viewport.height - edge / 2 - at.dy;
    }
    if (dx != 0 || dy != 0) _pan(Offset(dx, dy));
  }

  // Gestures ----------------------------------------------------------------

  void _clearDrag() {
    _draggingId = null;
    _dragDelta = Offset.zero;
    _dropTarget = null;
    _dropTargetId = null;
    _verdict = MapDropVerdict.none;
  }

  void _tap(MindMapNode node) {
    _focus.requestFocus();
    if (_lastTapId == node.id && node.id != widget.renamingId) {
      _doubleTapTimer?.cancel();
      _lastTapId = null;
      widget.onRename(node.id);
      return;
    }
    _lastTapId = node.id;
    _doubleTapTimer?.cancel();
    _doubleTapTimer = Timer(AppMotion.doubleTap, () => _lastTapId = null);
    widget.onSelect(node.id);
  }

  void _dragStart(MindMapNode node, DragStartDetails details) {
    _focus.requestFocus();
    widget.onSelect(node.id);
    setState(() {
      _draggingId = node.id;
      _dragDelta = Offset.zero;
      _dropTarget = null;
      _dropTargetId = null;
      _verdict = MapDropVerdict.none;
      _pointer = _scene.rectOf(node).topLeft + details.localPosition;
    });
  }

  void _dragUpdate(MindMapNode node, DragUpdateDetails details) {
    final change = details.delta / _scale;
    final pointer = _pointer + change;
    final target = _scene.hit(
      pointer,
      except: node.id,
      slop: AppMapSizes.dropSlop,
    );
    final verdict = MapDropRules.evaluate(
      widget.graph,
      draggedId: node.id,
      targetId: target?.id,
    );
    setState(() {
      _pointer = pointer;
      _dragDelta += change;
      _dropTargetId = verdict == MapDropVerdict.none ? null : target?.id;
      _verdict = verdict;
    });
  }

  Future<void> _dragEnd(MindMapNode node) async {
    final delta = _dragDelta;
    final verdict = _verdict;
    final targetId = _dropTargetId;
    if (verdict == MapDropVerdict.valid && targetId != null) {
      setState(_clearDrag);
      widget.onReparent(node.id, targetId);
      return;
    }
    if (verdict != MapDropVerdict.none || delta.distanceSquared <= 1) {
      setState(_clearDrag);
      return;
    }
    _dropTarget = Offset(node.x + delta.dx, node.y + delta.dy);
    try {
      await widget.onMove(node.id, _dropTarget!.dx, _dropTarget!.dy);
    } finally {
      if (mounted && _draggingId == node.id && _dropTarget != null) {
        setState(_clearDrag);
      }
    }
  }

  // Keyboard ----------------------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    // Only the canvas itself reacts: a field inside an idea keeps its keys.
    if (!_focus.hasPrimaryFocus) return KeyEventResult.ignored;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final keyboard = HardwareKeyboard.instance;
    final command = keyboard.isControlPressed || keyboard.isMetaPressed;
    final shift = keyboard.isShiftPressed;
    final alt = keyboard.isAltPressed;
    final arrow = switch (key) {
      LogicalKeyboardKey.arrowLeft => MapArrow.left,
      LogicalKeyboardKey.arrowRight => MapArrow.right,
      LogicalKeyboardKey.arrowUp => MapArrow.up,
      LogicalKeyboardKey.arrowDown => MapArrow.down,
      _ => null,
    };
    final selected = widget.selectedId;
    if (arrow != null && !command) {
      if (alt) {
        if (selected != null) {
          final (dx, dy) = switch (arrow) {
            MapArrow.left => (-AppMapSizes.nudge, 0.0),
            MapArrow.right => (AppMapSizes.nudge, 0.0),
            MapArrow.up => (0.0, -AppMapSizes.nudge),
            MapArrow.down => (0.0, AppMapSizes.nudge),
          };
          widget.onNudge(selected, dx, dy);
        }
      } else if (selected == null) {
        _pan(switch (arrow) {
          MapArrow.left => const Offset(AppMapSizes.keyPan, 0),
          MapArrow.right => const Offset(-AppMapSizes.keyPan, 0),
          MapArrow.up => const Offset(0, AppMapSizes.keyPan),
          MapArrow.down => const Offset(0, -AppMapSizes.keyPan),
        });
      } else {
        final next = MapKeyboardNav.nearest(
          centers: {for (final n in _scene.nodes) n.id: MapPoint(n.x, n.y)},
          from: selected,
          arrow: arrow,
        );
        if (next != null) widget.onSelect(next);
      }
      return KeyEventResult.handled;
    }
    if (command) {
      if (key == LogicalKeyboardKey.keyZ) {
        widget.onCommand(shift ? MapKeyCommand.redo : MapKeyCommand.undo);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyY) {
        widget.onCommand(MapKeyCommand.redo);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    switch (key) {
      case LogicalKeyboardKey.equal:
      case LogicalKeyboardKey.add:
      case LogicalKeyboardKey.numpadAdd:
        _zoom(AppMapSizes.zoomStep);
      case LogicalKeyboardKey.minus:
      case LogicalKeyboardKey.numpadSubtract:
        _zoom(1 / AppMapSizes.zoomStep);
      case LogicalKeyboardKey.keyF:
        _fit();
      case LogicalKeyboardKey.keyC:
        _center();
      case LogicalKeyboardKey.tab when !shift:
        widget.onCommand(MapKeyCommand.addChild);
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
        widget.onCommand(MapKeyCommand.addSibling);
      case LogicalKeyboardKey.f2:
        widget.onCommand(MapKeyCommand.rename);
      case LogicalKeyboardKey.space:
        widget.onCommand(MapKeyCommand.openSheet);
      case LogicalKeyboardKey.delete:
      case LogicalKeyboardKey.backspace:
        widget.onCommand(MapKeyCommand.delete);
      case LogicalKeyboardKey.escape:
        widget.onCommand(MapKeyCommand.escape);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // Building ----------------------------------------------------------------

  String _announcement(MindMapNode node, MindMapNodeStatus? status) {
    final strings = widget.strings;
    final slots = widget.graph.parentSlots.where(
      (slot) => !slot.isDeleted && slot.childNodeId == node.id,
    );
    String? parentTitle;
    for (final slot in slots) {
      for (final candidate in widget.graph.nodes) {
        if (candidate.id == slot.parentNodeId && !candidate.isDeleted) {
          parentTitle = candidate.title;
        }
      }
    }
    final parent = parentTitle == null
        ? strings.nodeIndependent
        : strings.nodeParent(parentTitle);
    final linked = node.taskId != null;
    final state = strings.statusName(
      status ?? MindMapNodeStatus.notStarted,
      linked: linked,
    );
    final kind = strings.kindName(node.kind);
    if (!linked) {
      return strings.nodeAnnouncement(node.title, kind, state, parent);
    }
    final available = widget.linkedTasks[node.taskId]?.available ?? false;
    return strings.nodeAnnouncementLinked(
      node.title,
      kind,
      state,
      parent,
      available ? strings.nodeLinkedTask : strings.taskUnavailable,
    );
  }

  Widget _nodeWidget(MindMapNode node, AppColors colors, MapScene scene) {
    final level = scene.levelOf(node);
    final central = level == 0;
    final status = MapQueries.visibleStatus(node, widget.linkedTasks);
    final task = node.taskId == null ? null : widget.linkedTasks[node.taskId];
    final link = node.taskId == null
        ? MapNodeLink.none
        : (task?.available ?? false)
        ? MapNodeLink.linked
        : MapNodeLink.unavailable;
    final dragState = node.id == _draggingId
        ? MapNodeDragState.dragging
        : node.id == _dropTargetId
        ? (_verdict == MapDropVerdict.valid
              ? MapNodeDragState.dropValid
              : MapNodeDragState.dropInvalid)
        : MapNodeDragState.none;
    final strings = widget.strings;
    String? dropLabel;
    if (dragState != MapNodeDragState.none) {
      dropLabel = switch (_verdict) {
        MapDropVerdict.valid => strings.dropUnder(node.title),
        MapDropVerdict.invalidCentral => strings.dropInvalidCentral,
        MapDropVerdict.invalidLinked => strings.dropInvalidLinked,
        _ => strings.dropInvalidBranch,
      };
    }
    final renaming = node.id == widget.renamingId ? widget.rename : null;
    final size = scene.sizeOf(node);
    final rect = scene.rectOf(node);
    // A thin idea (the pill) takes touches in a transparent 48 px area around
    // it, without growing what is drawn.
    final hitWidth = math.max(size.width, AppMapLevelLooks.touchTarget);
    final hitHeight = math.max(size.height, AppMapLevelLooks.touchTarget);
    return Positioned(
      key: ValueKey('mind-map-canvas-node-${node.id}'),
      left: rect.center.dx - hitWidth / 2,
      top: rect.center.dy - hitHeight / 2,
      width: hitWidth,
      height: hitHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(node),
        onPanStart: renaming != null ? null : (d) => _dragStart(node, d),
        onPanUpdate: renaming != null ? null : (d) => _dragUpdate(node, d),
        onPanEnd: renaming != null ? null : (_) => unawaited(_dragEnd(node)),
        onPanCancel: () => setState(_clearDrag),
        child: Center(
          child: MapNodeView(
            node: node,
            size: size,
            colors: colors,
            metrics: _textMetrics[node.id]!,
            status: status,
            link: link,
            level: level,
            selected: node.id == widget.selectedId,
            highlighted: node.id == widget.highlightedNode,
            detail: _detail,
            semanticsLabel: _announcement(node, status),
            statusLabel: strings.statusName(
              status ?? MindMapNodeStatus.notStarted,
              linked: node.taskId != null,
            ),
            statusKey: ValueKey('mind-map-node-status-badge-${node.id}'),
            dragState: dragState,
            dropLabel: dropLabel,
            rename: renaming,
            onStatusTap: central ? null : () => widget.onStatusTap(node),
          ),
        ),
      ),
    );
  }

  Widget _ghost(AppColors colors) {
    final id = _draggingId;
    if (id == null || _dragDelta == Offset.zero) return const SizedBox.shrink();
    MindMapNode? node;
    for (final candidate in _scene.nodes) {
      if (candidate.id == id) node = candidate;
    }
    if (node == null) return const SizedBox.shrink();
    final at = _scene.center(node) + _dragDelta;
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: IgnorePointer(
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: Transform.rotate(
            angle: AppMapSizes.dropTilt,
            child: DecoratedBox(
              key: kMindMapGhostKey,
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.fullAll,
                border: Border.all(
                  color: colors.primary,
                  width: AppSizes.outline,
                ),
                boxShadow: colors.overlayShadow,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s3,
                ),
                child: Text(
                  node.title,
                  maxLines: 1,
                  softWrap: false,
                  textDirection: AppTypography.directionFor(
                    node.title,
                    Directionality.of(context),
                  ),
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The page colors of the canvas: the theme's, whatever the background.
  AppColors _canvasColors(BuildContext context) => AppColors.of(context);

  @override
  Widget build(BuildContext context) {
    final colors = _canvasColors(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _scene = MapScene(widget.graph, _sizesFor(colors));
        if (!_positioned &&
            constraints.maxWidth.isFinite &&
            constraints.maxHeight.isFinite) {
          _positioned = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fit();
          });
        }
        final scene = _scene;
        final pattern = widget.graph.map.settings.backgroundPattern;
        final selected = widget.selectedId;
        final nodes = [
          for (final node in scene.nodes)
            if (node.id != selected && node.id != _draggingId) node,
          for (final node in scene.nodes)
            if (node.id == _draggingId && node.id != selected) node,
          for (final node in scene.nodes)
            if (node.id == selected) node,
        ];
        final placeholder = widget.placeholder;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final focused =
            _focus.hasFocus &&
            FocusManager.instance.highlightMode ==
                FocusHighlightMode.traditional;
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.strings.canvasLabel,
          child: SizedBox(
            key: kMindMapCanvasKey,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: mapCanvasBackground(colors, pattern),
                    child: CustomPaint(
                      painter: MapPatternPainter(
                        pattern: pattern,
                        color: colors.textPrimary.withValues(
                          alpha: AppMapSizes.patternAlpha,
                        ),
                      ),
                      child: GestureDetector(
                        // A tap on empty canvas, anywhere in the viewport,
                        // clears the selection; an idea's own tap wins.
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          _focus.requestFocus();
                          widget.onSelect(null);
                        },
                        child: Focus(
                          focusNode: _focus,
                          onKeyEvent: _onKey,
                          child: InteractiveViewer(
                            transformationController: _transform,
                            constrained: false,
                            boundaryMargin: const EdgeInsets.all(100000),
                            minScale: AppMapSizes.minZoom,
                            maxScale: AppMapSizes.maxZoom,
                            child: SizedBox(
                              width: scene.size.width,
                              height: scene.size.height,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: RepaintBoundary(
                                        child: CustomPaint(
                                          key: kMindMapEdgesKey,
                                          painter: MapEdgePainter(
                                            graph: widget.graph,
                                            scene: scene,
                                            colors: colors,
                                            rtl: rtl,
                                            draggingId: _draggingId,
                                            highlightedLink:
                                                widget.highlightedLink,
                                            placeholder: placeholder == null
                                                ? null
                                                : MapPlaceholderLine(
                                                    parentId:
                                                        placeholder.parentId,
                                                    to:
                                                        scene.origin +
                                                        placeholder.position,
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (placeholder != null)
                                    Positioned(
                                      key: kMindMapPlaceholderKey,
                                      left:
                                          scene.origin.dx +
                                          placeholder.position.dx -
                                          AppMapSizes.placeholderWidth / 2,
                                      top:
                                          scene.origin.dy +
                                          placeholder.position.dy -
                                          AppMapSizes.placeholderHeight / 2,
                                      width: AppMapSizes.placeholderWidth,
                                      height: AppMapSizes.placeholderHeight,
                                      child: IgnorePointer(
                                        child: AppDashedBorder(
                                          color: colors.primary,
                                          radius: AppMapSizes.placeholderRadius,
                                          width: AppMapSizes.dropOutline,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: colors.accentSoft,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppMapSizes
                                                        .placeholderRadius,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  for (final node in nodes)
                                    _nodeWidget(node, colors, scene),
                                  _ghost(colors),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (focused)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: colors.primary,
                            width: AppSizes.outline,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.overlayBuilder case final builder?)
                  Positioned.fill(
                    child: ListenableBuilder(
                      listenable: _transform,
                      builder: (context, _) {
                        final matrix = _transform.value;
                        return builder(
                          context,
                          MapCanvasGeometry(
                            viewport: _viewport,
                            zoom: _scale,
                            origin: scene.origin,
                            transform: matrix,
                            rects: {
                              for (final node in scene.nodes)
                                node.id: MatrixUtils.transformRect(
                                  matrix,
                                  scene.rectOf(node),
                                ),
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
