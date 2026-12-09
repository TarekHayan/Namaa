import 'dart:math' as math;
import 'dart:ui';

import '../../application/map_repository.dart';
import '../../domain/map_level_look.dart';
import '../../domain/mind_map_node.dart';

/// The map laid out on the canvas: the live ideas with their measured sizes,
/// and the offset that turns a saved position (which can be negative) into a
/// position inside the scrolling scene. The scene is always larger than the
/// map, with room around it to pan.
final class MapScene {
  const MapScene._(
    this.nodes,
    this.sizes,
    this.origin,
    this.size,
    this.content,
    this.levels,
    this._positions,
  );

  /// The scene of [graph]. While ideas move, [positions] holds where some of
  /// them are drawn now (saved positions, by id) and [frame] is the scene of
  /// the final map: this scene then keeps its origin, size and bounds, so the
  /// view does not drift while the ideas glide.
  factory MapScene(
    MapGraph graph,
    Map<String, Size> sizes, {
    Map<String, Offset>? positions,
    MapScene? frame,
  }) {
    final nodes = [
      for (final node in graph.nodes)
        if (!node.isDeleted && sizes.containsKey(node.id)) node,
    ];
    if (nodes.isEmpty) return frame ?? MapScene.empty();
    Offset at(MindMapNode node) =>
        positions?[node.id] ?? Offset(node.x, node.y);
    final levels = MapLevelLook.levelsOf(graph);
    if (frame != null) {
      return MapScene._(
        nodes,
        sizes,
        frame.origin,
        frame.size,
        frame.content,
        levels,
        positions ?? const {},
      );
    }
    var bounds = Rect.fromCenter(
      center: at(nodes.first),
      width: sizes[nodes.first.id]!.width,
      height: sizes[nodes.first.id]!.height,
    );
    for (final node in nodes.skip(1)) {
      final size = sizes[node.id]!;
      bounds = bounds.expandToInclude(
        Rect.fromCenter(
          center: at(node),
          width: size.width,
          height: size.height,
        ),
      );
    }
    final width = math.max(_minWidth, bounds.width + 2 * _room);
    final height = math.max(_minHeight, bounds.height + 2 * _room);
    final origin = Offset(
      (width - bounds.width) / 2 - bounds.left,
      (height - bounds.height) / 2 - bounds.top,
    );
    return MapScene._(
      nodes,
      sizes,
      origin,
      Size(width, height),
      bounds.shift(origin),
      levels,
      positions ?? const {},
    );
  }

  factory MapScene.empty() => const MapScene._(
    [],
    {},
    Offset(_minWidth / 2, _minHeight / 2),
    Size(_minWidth, _minHeight),
    Rect.fromLTWH(
      _minWidth / 2 - _emptyHalf,
      _minHeight / 2 - _emptyHalf,
      2 * _emptyHalf,
      2 * _emptyHalf,
    ),
    {},
    {},
  );

  static const double _minWidth = 1200;
  static const double _minHeight = 800;
  static const double _room = 400;
  static const double _emptyHalf = 100;

  final List<MindMapNode> nodes;
  final Map<String, Size> sizes;

  /// Added to a saved position to get a position in the scene.
  final Offset origin;
  final Size size;

  /// The ideas' bounds in the scene.
  final Rect content;

  /// The level of every live idea (0 central, 1 main, 2 and deeper).
  final Map<String, int> levels;

  /// Where some ideas are drawn instead of their saved position, while they
  /// move.
  final Map<String, Offset> _positions;

  int levelOf(MindMapNode node) => levels[node.id] ?? 1;

  Offset center(MindMapNode node) =>
      origin + (_positions[node.id] ?? Offset(node.x, node.y));

  Size sizeOf(MindMapNode node) => sizes[node.id]!;

  Rect rectOf(MindMapNode node) => Rect.fromCenter(
    center: center(node),
    width: sizeOf(node).width,
    height: sizeOf(node).height,
  );

  /// The idea whose box (grown by [slop]) holds [point], other than
  /// [except]; the one drawn last when boxes overlap.
  MindMapNode? hit(Offset point, {String? except, double slop = 0}) {
    MindMapNode? found;
    for (final node in nodes) {
      if (node.id == except) continue;
      if (rectOf(node).inflate(slop).contains(point)) found = node;
    }
    return found;
  }
}
