import 'map_graph.dart';
import 'mind_map.dart';
import 'mind_map_node.dart';

/// The look a node gets from its place in the hierarchy (FR-034 to FR-037).
///
/// Level 0 is the central idea, level 1 its children, level 2 and deeper share
/// the third look. A node with no parent that is not the central idea counts
/// as level 1 (a detached main idea), and its descendants follow from there.
/// These numbers are the only place the level sizes are defined; the layout
/// engine and the canvas read them from here.
final class MapLevelLook {
  const MapLevelLook._({
    required this.level,
    required this.shape,
    required this.minWidth,
    required this.maxWidth,
    required this.minHeight,
    required this.squareRange,
    required this.titleSize,
    required this.titleWeight,
    required this.titleMaxLines,
  });

  /// 0, 1 or 2 (2 stands for "2 and deeper").
  final int level;
  final MapNodeShape shape;
  final double minWidth;
  final double maxWidth;
  final double minHeight;

  /// Min and max side of a circle or square at this level.
  final (double, double) squareRange;
  final double titleSize;

  /// A font weight value (600 or 700).
  final int titleWeight;
  final int titleMaxLines;

  static const _center = MapLevelLook._(
    level: 0,
    shape: MapNodeShape.circle,
    minWidth: 148,
    maxWidth: 214,
    minHeight: 148,
    squareRange: (148, 214),
    titleSize: 20,
    titleWeight: 700,
    titleMaxLines: 3,
  );
  static const _branch = MapLevelLook._(
    level: 1,
    shape: MapNodeShape.rectangle,
    minWidth: 96,
    maxWidth: 180,
    minHeight: 48,
    squareRange: (96, 156),
    titleSize: 15,
    titleWeight: 700,
    titleMaxLines: 2,
  );
  static const _deep = MapLevelLook._(
    level: 2,
    shape: MapNodeShape.pill,
    minWidth: 72,
    maxWidth: 150,
    minHeight: 36,
    squareRange: (76, 128),
    titleSize: 13,
    titleWeight: 600,
    titleMaxLines: 2,
  );

  static MapLevelLook forLevel(int level) => level <= 0
      ? _center
      : level == 1
      ? _branch
      : _deep;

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

  /// What to draw for [node] at [level]: its chosen shape, or its level's.
  static MapNodeLook effective(MindMapNode node, int level) {
    final chosen = node.appearance.shape;
    final look = forLevel(level);
    return MapNodeLook(
      level: level,
      shape: chosen ?? look.shape,
      followsLevel: chosen == null,
      look: look,
    );
  }
}

/// The effective shape of a node and the level look it may follow.
final class MapNodeLook {
  const MapNodeLook({
    required this.level,
    required this.shape,
    required this.followsLevel,
    required this.look,
  });

  final int level;
  final MapNodeShape shape;

  /// When false the user chose the shape and the size no longer follows the
  /// level.
  final bool followsLevel;
  final MapLevelLook look;
}
