import 'map_graph.dart';
import 'mind_map.dart';
import 'mind_map_node.dart';

/// The look of an idea by its kind (v2): sizes and title metrics depend only on
/// [MindMapNodeKind], never on depth level.
///
/// [levelsOf] still computes depth (0 central, 1 main/top branch, 2, 3+) for
/// parent line widths (5 / 3.2 / 2 px) and open motion staggering.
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

  /// 0, 1 or 2 (kept for existing callers/tests).
  final int level;
  final double minWidth;
  final double maxWidth;
  final double minHeight;

  /// Kept for legacy unit-test compatibility; central is now a 252x96 card.
  final (double, double) squareRange;
  final double titleSize;
  final int titleMaxLines;

  static const _central = MapLevelLook._(
    level: 0,
    minWidth: 252,
    maxWidth: 252,
    minHeight: 96,
    squareRange: (96, 252),
    titleSize: 19,
    titleMaxLines: 2,
  );
  static const _mainIdea = MapLevelLook._(
    level: 1,
    minWidth: 188,
    maxWidth: 188,
    minHeight: 56,
    squareRange: (56, 188),
    titleSize: 16,
    titleMaxLines: 2,
  );
  static const _branch = MapLevelLook._(
    level: 2,
    minWidth: 164,
    maxWidth: 164,
    minHeight: 42,
    squareRange: (42, 164),
    titleSize: 14,
    titleMaxLines: 2,
  );
  static const _task = MapLevelLook._(
    level: 2,
    minWidth: 172,
    maxWidth: 172,
    minHeight: 50,
    squareRange: (50, 172),
    titleSize: 13,
    titleMaxLines: 2,
  );
  static const _note = MapLevelLook._(
    level: 2,
    minWidth: 136,
    maxWidth: 136,
    minHeight: 56,
    squareRange: (56, 136),
    titleSize: 12,
    titleMaxLines: 2,
  );

  /// The look of [kind] (independent of level).
  static MapLevelLook forNodeKind(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.central => _central,
    MindMapNodeKind.mainIdea => _mainIdea,
    MindMapNodeKind.branch => _branch,
    MindMapNodeKind.task => _task,
    MindMapNodeKind.note => _note,
  };

  /// Kept for legacy callers; production code uses [forNodeKind].
  static MapLevelLook forLevel(int level) => level <= 0
      ? _central
      : level == 1
      ? _mainIdea
      : _branch;

  /// The look of a [kind] (by kind, not by level).
  static MapLevelLook forKind(MindMapNodeKind kind, [int level = 1]) =>
      forNodeKind(kind);

  /// The depth of every live node, derived from the parent slots (0 for
  /// central, 1 for its children / detached roots, 2, 3+ deeper).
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
        if (parent == null) return level;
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
  /// from the stored `appearance.shape`: central, main idea, task and note
  /// are rounded cards (the note adds a curved tail), and a branch is a
  /// capsule ([MapNodeShape.pill]).
  static MapNodeShape shapeOfKind(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.central => MapNodeShape.roundedRectangle,
    MindMapNodeKind.mainIdea => MapNodeShape.roundedRectangle,
    MindMapNodeKind.branch => MapNodeShape.pill,
    MindMapNodeKind.task => MapNodeShape.roundedRectangle,
    MindMapNodeKind.note => MapNodeShape.roundedRectangle,
  };

  /// What to draw for [node] at [level]: the shape and size of its kind.
  static MapNodeLook effective(MindMapNode node, int level) => MapNodeLook(
    level: level,
    shape: shapeOfKind(node.kind),
    look: forNodeKind(node.kind),
  );
}

/// The shape of a node (by its kind) and the kind look that sizes it.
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
