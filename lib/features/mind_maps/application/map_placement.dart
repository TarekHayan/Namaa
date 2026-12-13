import 'dart:math' as math;

import '../domain/map_graph.dart';
import '../domain/map_layout.dart';
import '../domain/mind_map.dart';

/// The space an idea takes on the canvas: its center and its size, in the
/// same canvas units as the saved positions.
final class MapBox {
  const MapBox(this.x, this.y, this.width, this.height);

  final double x;
  final double y;
  final double width;
  final double height;

  double get left => x - width / 2;
  double get right => x + width / 2;
  double get top => y - height / 2;
  double get bottom => y + height / 2;

  /// Whether the two boxes come closer than [margin] to each other.
  bool overlaps(MapBox other, {double margin = 0}) =>
      left - margin < other.right &&
      right + margin > other.left &&
      top - margin < other.bottom &&
      bottom + margin > other.top;
}

/// Where a new idea goes. It sits beside its parent in the direction the
/// arrangement grows, at the map's spacing, in the first free slot that does
/// not overlap an existing idea. No other idea moves.
abstract final class MapPlacement {
  /// The gap kept between the new idea and its neighbours.
  static const double margin = 16;

  /// How many steps along the growth direction and across it are tried.
  static const int _rings = 12;
  static const int _lanes = 10;

  /// How much farther each further ring reaches, as a share of the first.
  static const double _ringGrowth = 0.35;

  /// The directions tried around the central idea, in order: the reading
  /// side first, then the opposite side, below, above and the diagonals.
  static const List<(double, double)> _around = [
    (1, 0),
    (-1, 0),
    (0, 1),
    (0, -1),
    (1, 1),
    (-1, -1),
    (1, -1),
    (-1, 1),
  ];

  /// The saved position for a new child of [parentId].
  ///
  /// [boxes] holds the box of every live idea at its saved position, [size]
  /// is the new idea's size, and [rtl] mirrors horizontal growth.
  static MapPoint childSlot({
    required MapGraph graph,
    required Map<String, MapBox> boxes,
    required String parentId,
    required MapLayout layout,
    required double spacing,
    required ({double width, double height}) size,
    bool rtl = false,
  }) {
    final parent = boxes[parentId];
    if (parent == null) return const MapPoint(0, 0);
    final central = boxes[graph.map.centralNodeId];
    final siblings = graph.parentSlots
        .where((slot) => !slot.isDeleted && slot.parentNodeId == parentId)
        .length;
    final reading = rtl ? -1.0 : 1.0;
    final onCentral = parentId == graph.map.centralNodeId;

    List<(double, double)> directions() {
      switch (layout) {
        case MapLayout.horizontal:
          return [(reading, 0)];
        case MapLayout.vertical:
          return [(0, 1)];
        case MapLayout.tree:
          if (onCentral) {
            // The arrangement alternates the first level between two sides.
            return [(siblings.isEven ? reading : -reading, 0)];
          }
          final away = central == null ? 0.0 : parent.x - central.x;
          return [(away == 0 ? reading : away.sign, 0)];
        case MapLayout.radial:
        case MapLayout.freeform:
          if (!onCentral && central != null) {
            final dx = parent.x - central.x;
            final dy = parent.y - central.y;
            final length = math.sqrt(dx * dx + dy * dy);
            if (length > 0.001) return [(dx / length, dy / length)];
          }
          return [for (final d in _around) (d.$1 * reading, d.$2)];
      }
    }

    final obstacles = [
      for (final entry in boxes.entries)
        if (entry.key != parentId) entry.value,
      parent,
    ];

    MapPoint? search((double, double) direction, {bool exact = false}) {
      final length = math.sqrt(
        direction.$1 * direction.$1 + direction.$2 * direction.$2,
      );
      final ux = direction.$1 / length;
      final uy = direction.$2 / length;
      // Across the growth direction, ideas fan out on both sides.
      final px = -uy;
      final py = ux;
      final across =
          px.abs() * size.width + py.abs() * size.height + margin * 2;
      final halfParent =
          (ux.abs() * parent.width + uy.abs() * parent.height) / 2;
      final halfNew = (ux.abs() * size.width + uy.abs() * size.height) / 2;
      final reach = math.max(spacing, halfParent + halfNew + margin);
      for (var ring = 0; ring < (exact ? 1 : _rings); ring++) {
        final distance = reach * (1 + ring * _ringGrowth);
        for (var lane = 0; lane < (exact ? 1 : _lanes); lane++) {
          final offset = lane == 0
              ? 0.0
              : (lane.isOdd ? 1 : -1) * ((lane + 1) ~/ 2) * across;
          final x = parent.x + ux * distance + px * offset;
          final y = parent.y + uy * distance + py * offset;
          final box = MapBox(x, y, size.width, size.height);
          if (!obstacles.any((other) => other.overlaps(box, margin: margin))) {
            return MapPoint(x, y);
          }
        }
      }
      return null;
    }

    final candidates = directions();
    if (candidates.length > 1) {
      // Around the central idea, spread the first level: take the first
      // direction whose spot beside it is free before looking farther out.
      for (final direction in candidates) {
        final found = search(direction, exact: true);
        if (found != null) return found;
      }
    }
    for (final direction in candidates) {
      final found = search(direction);
      if (found != null) return found;
    }
    final first = candidates.first;
    final length = math.sqrt(first.$1 * first.$1 + first.$2 * first.$2);
    return MapPoint(
      parent.x + first.$1 / length * spacing * (_rings + 1),
      parent.y + first.$2 / length * spacing * (_rings + 1),
    );
  }
}
