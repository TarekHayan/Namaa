import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

import '../../application/linked_map_rules.dart';
import '../../application/map_drop_rules.dart';
import '../../application/map_keyboard_nav.dart';
import '../../application/map_repository.dart';
import '../../domain/map_connection.dart';
import '../../domain/map_graph.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_level_look.dart';
import '../../domain/mind_map.dart' show MapLayout;
import '../../domain/mind_map_node.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';
import 'map_color_family.dart';
import 'map_edge_painter.dart';
import 'map_node_metrics.dart';
import 'map_node_view.dart';
import 'map_scene.dart';

part 'map_canvas_gestures.dart';
part 'map_canvas_keyboard.dart';
part 'map_canvas_motion.dart';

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
  final ValueNotifier<double> _zoomNotifier = ValueNotifier<double>(1);

  void fit() => _state?._fit();
  void center() => _state?._center();
  void zoomIn() => _state?._zoom(AppMapSizes.zoomStep);
  void zoomOut() => _state?._zoom(1 / AppMapSizes.zoomStep);

  /// Pans just enough to bring the saved position [point] into view.
  void ensureVisible(Offset point) => _state?._ensureVisible(point);

  double get zoom => _state?._scale ?? 1;

  ValueListenable<double> get zoomListenable => _zoomNotifier;

  /// The measured size of every idea, by id.
  Map<String, Size> get sizes => _state?._nodeSizes ?? const {};

  void dispose() => _zoomNotifier.dispose();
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
    this.rules,
    this.viewPadding = EdgeInsets.zero,
  });

  final MapCanvasController controller;
  final MapGraph graph;
  final MindMapsStrings strings;
  final String? selectedId;

  /// The rules of the project that holds the map; null on a free map.
  final LinkedMapRules? rules;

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

  /// Clearance kept for floating editor chrome (top bar, bottom capsule)
  /// when fitting or ensuring a saved point is visible.
  final EdgeInsets viewPadding;

  @override
  State<MapCanvas> createState() => _MapCanvasState();
}

class _MapCanvasState extends State<MapCanvas> with TickerProviderStateMixin {
  final TransformationController _transform = TransformationController();
  final FocusNode _focus = FocusNode(debugLabel: 'Mind map canvas');
  Size _viewport = Size.zero;
  MapScene _scene = MapScene.empty();
  bool _positioned = false;
  bool _detail = true;
  bool _lowZoom = false;
  String? _hoveredId;
  String? _draggingId;
  Offset _dragDelta = Offset.zero;
  Offset _pointer = Offset.zero;
  Offset? _dropTarget;
  String? _dropTargetId;
  MapDropVerdict _verdict = MapDropVerdict.none;
  String? _lastTapId;
  Timer? _doubleTapTimer;

  /// Plays the motion of a changed map (ideas coming, going or gliding).
  late final AnimationController _motion;
  _MapMotion? _plan;

  /// Glides a dragged idea back to its place when the map arranges itself.
  late final AnimationController _snap;
  Offset _snapFrom = Offset.zero;

  MapGraph? _sizedGraph;
  LinkedMapRules? _sizedRules;
  TextDirection? _sizedDirection;
  TextScaler? _sizedScaler;
  AppColors? _sizedColors;
  TextStyle? _sizedBase;
  Map<String, Size> _nodeSizes = const {};
  Map<String, MapTextMetrics> _textMetrics = const {};
  Map<String, ({int done, int total})> _taskCounts = const {};
  MapGraph? _sceneGraph;
  Map<String, Size>? _sceneSizes;
  bool? _sceneRtl;

  /// A second tap on the same idea within this time renames it.

  /// The zoom. The x scale is read directly: the matrix keeps z at 1, so its
  /// largest axis scale would never drop below 1.
  /// `setState` for the part files' extensions (it is protected).
  void _update(VoidCallback fn) => setState(fn);

  double get _scale => _transform.value.entry(0, 0);

  @override
  void initState() {
    super.initState();
    // Reduced motion times its own fades; the framework must not shorten them.
    _motion =
        AnimationController(
            vsync: this,
            animationBehavior: AnimationBehavior.preserve,
          )
          ..addListener(_onMotionTick)
          ..addStatusListener(_onMotionStatus);
    _snap = AnimationController(
      vsync: this,
      duration: AppMotion.mapMove,
      animationBehavior: AnimationBehavior.preserve,
    )..addListener(_onSnapTick);
    widget.controller._state = this;
    _transform.addListener(_onTransform);
    _focus.addListener(_onFocus);
  }

  @override
  void dispose() {
    if (widget.controller._state == this) widget.controller._state = null;
    _doubleTapTimer?.cancel();
    _motion.dispose();
    _snap.dispose();
    _transform.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  void _onFocus() {
    if (mounted) setState(() {});
  }

  void _onMotionTick() {
    if (mounted) setState(() {});
  }

  void _onTransform() {
    widget.controller._zoomNotifier.value = _scale;
    final detail = _scale >= AppMapSizes.detailZoom;
    final lowZoom = _scale < AppMapSizes.lowZoom;
    if ((detail != _detail || lowZoom != _lowZoom) && mounted) {
      setState(() {
        _detail = detail;
        _lowZoom = lowZoom;
      });
    }
  }

  // Sizes -------------------------------------------------------------------

  static Map<String, ({int done, int total})> _computeTaskCounts(
    MapGraph graph,
    LinkedMapRules? rules,
  ) {
    final live = <String, MindMapNode>{};
    for (final node in graph.nodes) {
      if (!node.isDeleted) live[node.id] = node;
    }
    final children = <String, List<String>>{};
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      if (live.containsKey(slot.parentNodeId) &&
          live.containsKey(slot.childNodeId)) {
        (children[slot.parentNodeId] ??= []).add(slot.childNodeId);
      }
    }
    final memo = <String, ({int done, int total})>{};
    final visiting = <String>{};

    ({int done, int total}) subtreeTasks(String id) {
      final cached = memo[id];
      if (cached != null) return cached;
      if (!visiting.add(id)) return (done: 0, total: 0);
      var done = 0;
      var total = 0;
      for (final childId in children[id] ?? const <String>[]) {
        final child = live[childId];
        if (child == null) continue;
        if (child.kind == MindMapNodeKind.task) {
          total += 1;
          final status = rules != null
              ? rules.visibleStatus(child)
              : child.status;
          if (status == MindMapNodeStatus.completed) done += 1;
        }
        final sub = subtreeTasks(childId);
        done += sub.done;
        total += sub.total;
      }
      visiting.remove(id);
      final result = (done: done, total: total);
      memo[id] = result;
      return result;
    }

    for (final id in live.keys) {
      subtreeTasks(id);
    }
    return memo;
  }

  Map<String, Size> _sizesFor(AppColors colors) {
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final base =
        Theme.of(context).textTheme.bodyMedium ??
        DefaultTextStyle.of(context).style;
    if (!identical(_sizedGraph, widget.graph) ||
        !identical(_sizedRules, widget.rules) ||
        _sizedDirection != direction ||
        _sizedScaler != scaler ||
        _sizedColors != colors ||
        _sizedBase != base) {
      _sizedGraph = widget.graph;
      _sizedRules = widget.rules;
      _sizedDirection = direction;
      _sizedScaler = scaler;
      _sizedColors = colors;
      _sizedBase = base;
      _taskCounts = _computeTaskCounts(widget.graph, widget.rules);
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
        final count = _taskCounts[node.id];
        final hasMark =
            node.kind == MindMapNodeKind.task ||
            (node.kind == MindMapNodeKind.branch &&
                (widget.rules == null || widget.rules!.canTick(node.id)));
        final hasCounter =
            count != null &&
            count.total > 0 &&
            (style.mainIdea || style.branch);
        final counterText = hasCounter ? '${count.done}/${count.total}' : '';
        final centralSubtitle = style.central
            ? (count == null || count.total == 0
                  ? widget.strings.centralNoTasks
                  : widget.strings.centralProgress(count.done, count.total))
            : null;
        sizes[node.id] = text.measure(
          node,
          style,
          hasMark: hasMark,
          hasCounter: hasCounter,
          counterText: counterText,
          centralSubtitle: centralSubtitle,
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
    _planMotion(
      oldWidget,
      movedByHand: draggingId,
      oldSizes: _nodeSizes,
      oldMetrics: _textMetrics,
    );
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
    final next = MapScene(widget.graph, _sizesFor(colors), rtl: _rtl);
    final shift = oldOrigin - next.origin;
    if (_positioned && shift != Offset.zero) _pan(shift * _scale);
    _scene = next;
    final before = oldWidget.graph.map.settings;
    final after = widget.graph.map.settings;
    if (before.layout != after.layout) {
      _positioned = false;
    }
  }

  // The view ----------------------------------------------------------------

  Matrix4 _matrix(double scale, double tx, double ty) =>
      Matrix4.diagonal3Values(scale, scale, 1)..setTranslationRaw(tx, ty, 0);

  void _fit() {
    if (_viewport.isEmpty) return;
    final safe = widget.viewPadding.deflateRect(Offset.zero & _viewport);
    final usable = safe.width > 40 && safe.height > 40
        ? safe
        : (Offset.zero & _viewport);
    final content = _scene.content.inflate(AppMapSizes.fitMargin);
    final scale = math
        .min(usable.width / content.width, usable.height / content.height)
        .clamp(AppMapSizes.minZoom, AppMapSizes.fitMaxZoom)
        .toDouble();
    _transform.value = _matrix(
      scale,
      usable.center.dx - content.center.dx * scale,
      usable.center.dy - content.center.dy * scale,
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
    final safe = widget.viewPadding;
    var dx = 0.0;
    var dy = 0.0;
    if (at.dx < safe.left + edge) dx = safe.left + edge - at.dx;
    if (at.dx > _viewport.width - safe.right - edge) {
      dx = _viewport.width - safe.right - edge - at.dx;
    }
    if (at.dy < safe.top + edge / 2) dy = safe.top + edge / 2 - at.dy;
    if (at.dy > _viewport.height - safe.bottom - edge / 2) {
      dy = _viewport.height - safe.bottom - edge / 2 - at.dy;
    }
    if (dx != 0 || dy != 0) _pan(Offset(dx, dy));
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
    final kind = strings.kindName(node.kind);
    if (node.kind == MindMapNodeKind.note) {
      // A reminder has no status to announce.
      return [node.title, kind, parent].join(' - ');
    }
    final state = strings.statusName(status ?? MindMapNodeStatus.notStarted);
    return strings.nodeAnnouncement(node.title, kind, state, parent);
  }

  Widget _nodeWidget(
    MindMapNode node,
    AppColors colors,
    MapScene scene,
    MapColorFamily family,
    bool canvasFocused,
  ) {
    final level = scene.levelOf(node);
    final central = node.kind == MindMapNodeKind.central;
    final note = node.kind == MindMapNodeKind.note;
    // A note is a reminder: its stored status is ignored.
    final rules = widget.rules;
    final status = note
        ? null
        : rules != null
        ? rules.visibleStatus(node)
        : node.status;
    final showMark =
        node.kind == MindMapNodeKind.task ||
        (node.kind == MindMapNodeKind.branch &&
            (rules == null || rules.canTick(node.id)));
    final taskCount = _taskCounts[node.id];
    final familyColor = family.of(node);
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
        MapDropVerdict.invalidNote => strings.dropInvalidNote,
        MapDropVerdict.invalidNoteLimit => strings.dropInvalidNoteLimit,
        MapDropVerdict.invalidProject => strings.dropInvalidProject,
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
    final motion = _plan;
    final leaving = motion?.exits.containsKey(node.id) ?? false;
    final visual = motion?.visualOf(node.id, _elapsed);
    Widget animated(Widget view) => visual == null
        ? view
        : Opacity(
            opacity: visual.opacity,
            child: Transform.scale(scale: visual.scale, child: view),
          );
    // A note follows its parent and is not dragged by itself.
    final draggable = renaming == null && !scene.notes.isAttached(node.id);
    final selected = node.id == widget.selectedId;
    final detector = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(node),
      onPanStart: draggable ? (d) => _dragStart(node, d) : null,
      onPanUpdate: draggable ? (d) => _dragUpdate(node, d) : null,
      onPanEnd: draggable ? (_) => unawaited(_dragEnd(node)) : null,
      onPanCancel: draggable ? () => setState(_clearDrag) : null,
      child: Center(
        child: animated(
          MapNodeView(
            node: node,
            size: size,
            colors: colors,
            metrics: _textMetrics[node.id] ?? motion!.exits[node.id]!.metrics,
            status: status,
            level: level,
            selected: selected,
            highlighted: node.id == widget.highlightedNode,
            hovered: !leaving && _hoveredId == node.id,
            focused: canvasFocused && selected,
            lowZoom: _lowZoom,
            detail: _detail,
            familyColor: familyColor,
            taskCount: taskCount,
            centralProgressText:
                central && taskCount != null && taskCount.total > 0
                ? strings.centralProgress(taskCount.done, taskCount.total)
                : null,
            centralNoTasksText: central ? strings.centralNoTasks : null,
            noteTailSide: note ? scene.noteTailOf(node.id, rtl: _rtl) : null,
            showMark: showMark,
            semanticsLabel: _announcement(node, status),
            statusLabel: strings.statusName(
              status ?? MindMapNodeStatus.notStarted,
            ),
            statusKey: ValueKey('mind-map-node-status-badge-${node.id}'),
            dragState: dragState,
            dropLabel: dropLabel,
            rename: renaming,
            // On a map a project holds, a branch's state is worked out: only a
            // task idea has a tick.
            onStatusTap:
                central || note || (rules != null && !rules.canTick(node.id))
                ? null
                : () => widget.onStatusTap(node),
          ),
        ),
      ),
    );
    return Positioned(
      key: ValueKey('mind-map-canvas-node-${node.id}'),
      left: rect.center.dx - hitWidth / 2,
      top: rect.center.dy - hitHeight / 2,
      width: hitWidth,
      height: hitHeight,
      // A deleted idea on its way out takes no touches and says nothing.
      child: leaving
          ? IgnorePointer(child: ExcludeSemantics(child: detector))
          : MouseRegion(
              onEnter: (_) {
                if (_hoveredId != node.id) {
                  setState(() => _hoveredId = node.id);
                }
              },
              onExit: (_) {
                if (_hoveredId == node.id) {
                  setState(() => _hoveredId = null);
                }
              },
              child: detector,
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
        final sizes = _sizesFor(colors);
        if (!identical(_sceneGraph, widget.graph) ||
            !identical(_sceneSizes, sizes) ||
            _sceneRtl != _rtl) {
          _sceneGraph = widget.graph;
          _sceneSizes = sizes;
          _sceneRtl = _rtl;
          _scene = MapScene(widget.graph, sizes, rtl: _rtl);
        }
        if (!_positioned &&
            constraints.maxWidth.isFinite &&
            constraints.maxHeight.isFinite) {
          _positioned = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fit();
          });
        }
        // While ideas move, the lines and ideas are laid out from where they
        // are drawn now; the view keeps the final map's frame.
        final motion = _plan;
        final displayGraph = motion?.displayGraph(widget.graph) ?? widget.graph;
        final scene = motion == null
            ? _scene
            : MapScene(
                displayGraph,
                {..._nodeSizes, ...motion.exitSizes},
                positions: motion.positionsAt(_elapsed, widget.graph),
                frame: _scene,
                rtl: _rtl,
              );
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
        final rtl = _rtl;
        final family = MapColorFamily(displayGraph, colors);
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
                                            graph: displayGraph,
                                            scene: scene,
                                            motion:
                                                motion?.edgesAt(_elapsed) ??
                                                const {},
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
                                    _nodeWidget(
                                      node,
                                      colors,
                                      scene,
                                      family,
                                      focused,
                                    ),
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
