import 'dart:math' as math;

import 'map_layout_core.dart';

/// Radial: the main ideas in sectors around the central idea.
abstract final class MapRadialLayout {
  static const List<double> _radii = [210, 360, 500];
  static const double _radiusStep = 140;
  static const double _radialXFactor = 1.5;
  static const double _sectorMargin = 0.04;
  static const double _minSectorLeaves = 1.5;
  static const double _radialGrowth = 1.1;
  static const double _radialClearance = 8;
  static const int _radialAttempts = 20;

  static double _radius(int level) => level <= _radii.length
      ? _radii[level - 1]
      : _radii.last + _radiusStep * (level - _radii.length);

  static int _leaves(MapLayoutForest f, String id) {
    final children = f.kids[id]!;
    if (children.isEmpty) return 1;
    return children.fold<int>(0, (sum, c) => sum + _leaves(f, c));
  }

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final polar = <String, (int, double)>{};
    void spread(String id, int level, double from, double to) {
      polar[id] = (level, (from + to) / 2);
      final children = f.kids[id]!;
      if (children.isEmpty) return;
      final total = children.fold<int>(0, (s, c) => s + _leaves(f, c));
      final span = (to - from) * (1 - 2 * _sectorMargin);
      var start = from + (to - from) * _sectorMargin;
      for (final child in children) {
        final arc = span * _leaves(f, child) / total;
        spread(child, level + 1, start, start + arc);
        start += arc;
      }
    }

    final mains = f.kids[root]!;
    final weights = [
      for (final c in mains) math.max(_minSectorLeaves, _leaves(f, c) * 1.0),
    ];
    final weightTotal = weights.fold<double>(0, (a, b) => a + b);
    var angle = -math.pi / 2;
    for (var i = 0; i < mains.length; i++) {
      final sweep = 2 * math.pi * weights[i] / weightTotal;
      // The main idea sits at the sector's middle; its descendants stay inside
      // the sector with a margin (handled by [spread] on the main idea).
      spread(mains[i], 1, angle, angle + sweep);
      angle += sweep;
    }

    Map<String, MapPoint> at(double grow) => {
      root: const MapPoint(0, 0),
      for (final entry in polar.entries)
        entry.key: MapPoint(
          math.cos(entry.value.$2) *
              _radius(entry.value.$1) *
              f.k *
              grow *
              _radialXFactor,
          math.sin(entry.value.$2) * _radius(entry.value.$1) * f.k * grow,
        ),
    };

    final edges = <(String, String)>[
      for (final entry in f.kids.entries)
        for (final child in entry.value)
          if (polar.containsKey(child)) (entry.key, child),
    ];
    // Grow the rings a few times; if ideas still touch, keep the attempt with
    // the fewest conflicts rather than a huge, slow layout.
    var placed = at(1);
    var bestCount = _radialConflicts(f, placed, edges);
    var best = placed;
    for (var i = 0; i < _radialAttempts && bestCount > 0; i++) {
      placed = at(math.pow(_radialGrowth, i + 1).toDouble());
      final count = _radialConflicts(f, placed, edges);
      if (count < bestCount) {
        bestCount = count;
        best = placed;
      }
    }
    placed = best;
    MapLayoutCore.detachedTrees(
      f,
      placed,
      shiftOf: (sub) => -(sub.lo + sub.hi) / 2,
    );
    return placed;
  }

  /// How many overlaps and edge-through-idea crossings the placement has.
  static int _radialConflicts(
    MapLayoutForest f,
    Map<String, MapPoint> placed,
    List<(String, String)> edges,
  ) {
    var count = 0;
    final ids = placed.keys.toList();
    const pad = _radialClearance;
    for (var i = 0; i < ids.length; i++) {
      final a = placed[ids[i]]!;
      for (var j = i + 1; j < ids.length; j++) {
        final b = placed[ids[j]]!;
        if ((a.x - b.x).abs() < (f.w(ids[i]) + f.w(ids[j])) / 2 + pad &&
            (a.y - b.y).abs() < (f.h(ids[i]) + f.h(ids[j])) / 2 + pad) {
          count++;
        }
      }
    }
    for (final (from, to) in edges) {
      final a = placed[from]!;
      final b = placed[to]!;
      for (final id in ids) {
        if (id == from || id == to) continue;
        final p = placed[id]!;
        if (MapLayoutCore.segmentCrossesBox(
          a.x,
          a.y,
          b.x,
          b.y,
          p.x - f.w(id) / 2,
          p.y - f.h(id) / 2,
          p.x + f.w(id) / 2,
          p.y + f.h(id) / 2,
        )) {
          count++;
        }
      }
    }
    return count;
  }
}
