import 'map_graph.dart';
import 'mind_map.dart';
import 'mind_map_node.dart';

/// The look a node gets from its place in the hierarchy (FR-034 to FR-037).
///
/// Level 0 is the central idea, level 1 its children, level 2 and deeper share
/// the third look. A node with no parent that is not the central idea counts
/// as level 1 (a detached main idea), and its descendants follow from there.
/// Only the sizes the layout engine needs live here (the box limits, the title
/// size and line limit); the canvas reads them from here too. Every other
/// visual number (weights, fills, borders, radii) is a token in
/// `lib/app/theme/app_map_tokens.dart`.
final class MapLevelLook {
  const MapLevelLook._({
    required this.level,
    required this.minWidth,
    required this.maxWidth,
    required this.minHeight,
    required this.squareRange,
    required this.titleSize,
    required this.titleMaxLines,
  });

  /// 0, 1 or 2 (2 stands for "2 and deeper").
  final int level;
  final double minWidth;
  final double maxWidth;
  final double minHeight;

  /// Min and max side of the central circle at this level.
  final (double, double) squareRange;
  final double titleSize;

  final int titleMaxLines;

  static const _center = MapLevelLook._(
    level: 0,
    minWidth: 148,
    maxWidth: 214,
    minHeight: 148,
    squareRange: (148, 214),
    titleSize: 20,
    titleMaxLines: 3,
  );
  static const _branch = MapLevelLook._(
    level: 1,
    minWidth: 96,
    maxWidth: 180,
    minHeight: 48,
    squareRange: (96, 156),
    titleSize: 15,
    titleMaxLines: 2,
  );
  static const _deep = MapLevelLook._(
    level: 2,
    minWidth: 72,
    maxWidth: 150,
    minHeight: 36,
    squareRange: (76, 128),
    titleSize: 13,
    titleMaxLines: 2,
  );

  /// The sticky note: a small, square-ish card at every level (its title size
  /// still follows the level). It grows downward, not wider, so a long title
  /// takes more lines (up to four) before it ellipsizes.
  static const _noteBranch = MapLevelLook._(
    level: 1,
    minWidth: 84,
    maxWidth: 132,
    minHeight: 84,
    squareRange: (84, 132),
    titleSize: 15,
    titleMaxLines: 4,
  );
  static const _noteDeep = MapLevelLook._(
    level: 2,
    minWidth: 80,
    maxWidth: 124,
    minHeight: 80,
    squareRange: (80, 124),
    titleSize: 13,
    titleMaxLines: 4,
  );

  static MapLevelLook forLevel(int level) => level <= 0
      ? _center
      : level == 1
      ? _branch
      : _deep;

  /// The look of a [kind] at [level]: the level's, except that a note keeps
  /// its own small card size.
  static MapLevelLook forKind(MindMapNodeKind kind, int level) =>
      kind == MindMapNodeKind.note && level >= 1
      ? (level == 1 ? _noteBranch : _noteDeep)
      : forLevel(level);

  /// The level of every live node, derived from the parent slots.
  static Map<String, int> levelsOf(MapGraph graph) {
    final parents = <String, String>{
      for (final slot in graph.parentSlots)
        if (!slot.isDeleted) slot.childNodeId: slot.parentNodeId,
    };
    final centralId = graph.map.centralNodeId;
    int depth(String id) {
      var level = 0;
      var current = id;
      final seen = <String>{};
      while (current != centralId) {
        if (!seen.add(current)) return level < 1 ? 1 : level;
        final parent = parents[current];
        level++;
        if (parent == null) return level; // detached: counts as level 1 root
        current = parent;
      }
      return level;
    }

    return {
      for (final node in graph.nodes)
        if (!node.isDeleted)
          node.id: node.id == centralId || node.kind == MindMapNodeKind.central
              ? 0
              : depth(node.id).clamp(1, 1 << 20),
    };
  }

  /// The shape of an idea comes from its kind and never from the level or
  /// from the stored `appearance.shape` (owner, 2026-12-09): the central idea
  /// is a circle, a main idea a sharp rectangle, a branch a pill, a task a
  /// rounded rectangle and a note a sticky note: a small square-ish card with
  /// one folded corner ([MapNodeShape.square]).
  static MapNodeShape shapeOfKind(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.central => MapNodeShape.circle,
    MindMapNodeKind.mainIdea => MapNodeShape.rectangle,
    MindMapNodeKind.branch => MapNodeShape.pill,
    MindMapNodeKind.task => MapNodeShape.roundedRectangle,
    MindMapNodeKind.note => MapNodeShape.square,
  };

  /// What to draw for [node] at [level]: the shape of its kind and the size
  /// limits of its level.
  static MapNodeLook effective(MindMapNode node, int level) => MapNodeLook(
    level: level,
    shape: shapeOfKind(node.kind),
    look: forKind(node.kind, level),
  );
}

/// The shape of a node (by its kind) and the level look that sizes it.
final class MapNodeLook {
  const MapNodeLook({
    required this.level,
    required this.shape,
    required this.look,
  });

  final int level;
  final MapNodeShape shape;
  final MapLevelLook look;
}
