import 'dart:math' as math;

import '../domain/map_layout.dart';

/// An arrow key's direction on the canvas, in screen terms.
enum MapArrow { left, right, up, down }

abstract final class MapKeyboardNav {
  /// How much an idea off to the side counts against an idea straight ahead.
  static const double _sideWeight = 2;

  /// The idea nearest to [from] in the direction of [arrow], or null when
  /// there is none. [centers] holds every idea's saved position. An idea
  /// straight ahead beats a closer one off to the side.
  static String? nearest({
    required Map<String, MapPoint> centers,
    required String from,
    required MapArrow arrow,
  }) {
    final origin = centers[from];
    if (origin == null) return null;
    String? best;
    var bestScore = double.infinity;
    for (final entry in centers.entries) {
      if (entry.key == from) continue;
      final dx = entry.value.x - origin.x;
      final dy = entry.value.y - origin.y;
      final (along, across) = switch (arrow) {
        MapArrow.right => (dx, dy.abs()),
        MapArrow.left => (-dx, dy.abs()),
        MapArrow.down => (dy, dx.abs()),
        MapArrow.up => (-dy, dx.abs()),
      };
      if (along <= 0) continue;
      final score = math.sqrt(
        along * along + _sideWeight * _sideWeight * across * across,
      );
      if (score < bestScore ||
          (score == bestScore &&
              best != null &&
              entry.key.compareTo(best) < 0)) {
        best = entry.key;
        bestScore = score;
      }
    }
    return best;
  }
}
