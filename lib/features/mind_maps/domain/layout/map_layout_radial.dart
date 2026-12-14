import 'dart:math' as math;

import '../map_node_sizing.dart';
import '../map_note_attachments.dart';
import '../mind_map.dart';
import 'map_layout_core.dart';

/// Radial: elliptical rings (horizontal x1.25), radius 250 then +190 per
/// level (or more if needed for 86 px per item), growing further if any idea,
/// note or edge still collides.
abstract final class MapRadialLayout {
  static const double _baseRadius = 250;
  static const double _radiusStep = 190;
  static const double _circumferencePerItem = 86;
  static const double _radialXFactor = 1.25;
  static const double _sectorMargin = 0.04;
  static const double _minSectorLeaves = 1.5;
  static const double _radialGrowth = 1.1;
  static const double _radialClearance = 8;
  static const int _radialAttempts = 20;

  static int _leaves(MapLayoutForest f, String id) {
    final children = f.kids[id]!;
    if (children.isEmpty) return 1;
    return children.fold<int>(0, (sum, c) => sum + _leaves(f, c));
  }

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final polar = <String, (int, double)>{};
    final levelCount = <int, int>{};
    void countLevels(String id, int d) {
      levelCount[d] = (levelCount[d] ?? 0) + 1;
      for (final child in f.kids[id]!) {
        countLevels(child, d + 1);
      }
    }

    countLevels(root, 0);
    final maxD = levelCount.keys.fold<int>(0, math.max);
    final radii = <int, double>{0: 0};
    var prev = 0.0;
    for (var d = 1; d <= maxD; d++) {
      final need =
          ((levelCount[d] ?? 0) * _circumferencePerItem * f.k) / (2 * math.pi);
      final base = d == 1 ? _baseRadius * f.k : prev + _radiusStep * f.k;
      radii[d] = math.max(base, need);
      prev = radii[d]!;
    }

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
      spread(mains[i], 1, angle, angle + sweep);
      angle += sweep;
    }

    Map<String, MapPoint> at(double grow) => {
      root: const MapPoint(0, 0),
      for (final entry in polar.entries)
        entry.key: MapPoint(
          math.cos(entry.value.$2) *
              radii[entry.value.$1]! *
              grow *
              _radialXFactor,
          math.sin(entry.value.$2) * radii[entry.value.$1]! * grow,
        ),
    };

    final edges = <(String, String)>[
      for (final entry in f.kids.entries)
        for (final child in entry.value)
          if (polar.containsKey(child)) (entry.key, child),
    ];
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
      layout: MapLayout.radial,
    );
    return placed;
  }

  /// How many overlaps (including attached notes) and edge-through-idea
  /// crossings the placement has.
  static int _radialConflicts(
    MapLayoutForest f,
    Map<String, MapPoint> placed,
    List<(String, String)> edges,
  ) {
    var count = 0;
    final rects = <(String ownerId, MapPoint center, MapNodeBox box)>[];
    final obstacles = <(MapPoint center, MapNodeBox box)>[
      for (final entry in placed.entries) (entry.value, f.box[entry.key]!),
    ];
    final edgeSegments = <(MapPoint, MapPoint)>[
      for (final (from, to) in edges) (placed[from]!, placed[to]!),
    ];
    final orderedIds = placed.keys.toList()..sort();
    for (final id in orderedIds) {
      final center = placed[id]!;
      rects.add((id, center, f.box[id]!));
      final ns = f.notes[id] ?? const [];
      if (ns.isNotEmpty) {
        final pid = f.parentOf[id];
        final gp = pid == null ? null : placed[pid];
        final placements = MapNoteAttachments.placeForParent(
          parentSize: f.box[id]!,
          parentCenter: center,
          grandParentCenter: gp,
          notes: ns,
          layout: MapLayout.radial,
          rtl: false,
          hasChildren: f.kids[id]!.isNotEmpty,
          edges: edgeSegments,
          obstacles: obstacles,
        );
        for (var i = 0; i < placements.length; i++) {
          rects.add((id, placements[i].center, ns[i]));
          obstacles.add((placements[i].center, ns[i]));
        }
      }
    }

    const pad = _radialClearance;
    for (var i = 0; i < rects.length; i++) {
      final (idA, a, boxA) = rects[i];
      for (var j = i + 1; j < rects.length; j++) {
        final (idB, b, boxB) = rects[j];
        // Stacked legacy notes on the same parent intentionally stay stackGap apart.
        if (idA == idB && boxA != f.box[idA] && boxB != f.box[idB]) continue;
        if ((a.x - b.x).abs() < (boxA.width + boxB.width) / 2 + pad &&
            (a.y - b.y).abs() < (boxA.height + boxB.height) / 2 + pad) {
          count++;
        }
      }
    }
    for (final (from, to) in edges) {
      final a = placed[from]!;
      final b = placed[to]!;
      for (final (ownerId, p, box) in rects) {
        if (ownerId == from || ownerId == to) continue;
        if (MapLayoutCore.segmentCrossesBox(
          a.x,
          a.y,
          b.x,
          b.y,
          p.x - box.width / 2,
          p.y - box.height / 2,
          p.x + box.width / 2,
          p.y + box.height / 2,
        )) {
          count++;
        }
      }
    }
    return count;
  }
}
