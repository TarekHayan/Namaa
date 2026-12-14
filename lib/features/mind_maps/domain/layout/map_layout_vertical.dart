import 'dart:math' as math;

import '../map_note_attachments.dart';
import '../mind_map.dart';
import 'map_layout_core.dart';

/// Vertical: ideas balanced above and below the central idea by leaf count,
/// siblings aligned on their starting edge.
abstract final class MapVerticalLayout {
  static ({double lo, double hi}) span(MapLayoutForest f, String id) {
    final w = f.w(id);
    final ns = f.notes[id] ?? const [];
    if (ns.isEmpty) return (lo: -w / 2, hi: w / 2);
    final widest = MapNoteAttachments.widestNote(ns);
    if (f.kids[id]!.isNotEmpty) {
      return (
        lo: -w / 2,
        hi:
            w / 2 +
            MapNoteAttachments.gap +
            widest +
            MapLayoutCore.noteCrossExtra,
      );
    }
    final noteRight = -w / 2 + MapNoteAttachments.verticalInset + widest;
    return (
      lo: -w / 2,
      hi: math.max(w / 2, noteRight) + MapLayoutCore.noteCrossExtra,
    );
  }

  static double cross(MapLayoutForest f, String id) {
    final s = span(f, id);
    return s.hi - s.lo;
  }

  static double depthSpan(MapLayoutForest f, String id, int d, int maxDepth) {
    final h = f.h(id);
    final ns = f.notes[id] ?? const [];
    if (ns.isEmpty || f.kids[id]!.isNotEmpty) return h;
    final stackH = MapNoteAttachments.stackHeight(ns);
    if (d < maxDepth) {
      final clearNext =
          MapNoteAttachments.gap + stackH + 12.0 - MapLayoutCore.levelGap * f.k;
      return h + math.max(MapLayoutCore.noteVerticalDepthExtra, clearNext);
    }
    return h + MapNoteAttachments.gap + stackH;
  }

  /// Extra clearance before each depth layer when a parent with children has
  /// a side note whose stack overhangs past its incoming edge.
  static Map<int, double> overhangBefore(
    MapLayoutForest f,
    Map<String, int> depth,
  ) {
    final out = <int, double>{};
    final levelGap = MapLayoutCore.levelGap * f.k;
    final rootGap = MapLayoutCore.rootGap * f.k;
    depth.forEach((id, d) {
      if (f.kids[id]!.isEmpty) return;
      final ns = f.notes[id] ?? const [];
      if (ns.isEmpty) return;
      final overhang = math.max(
        0.0,
        MapNoteAttachments.stackHeight(ns) +
            MapNoteAttachments.horizontalBottomInset -
            f.h(id),
      );
      if (overhang <= 0) return;
      final gapBefore = d <= 1 ? rootGap : levelGap;
      final need = math.max(
        0.0,
        overhang + MapLayoutCore.noteCrossExtra - gapBefore,
      );
      if (need > 0) out[d] = math.max(out[d] ?? 0, need);
    });
    return out;
  }

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{root: const MapPoint(0, 0)};
    final children = f.kids[root]!;
    final (first, second) = MapLayoutCore.balancedSplit(f, children);
    final groups = [first, second];
    for (var g = 0; g < 2; g++) {
      final group = groups[g];
      if (group.isEmpty) continue;
      // First group goes below central (+1), second goes above (-1).
      final sign = g == 0 ? 1.0 : -1.0;
      final block = MapLayoutCore.block(
        f,
        group,
        (id) => cross(f, id),
        gapBetween: (_, _) => MapLayoutCore.groupGap * f.k,
        span: (id) => span(f, id),
      );
      final depth = <String, int>{};
      for (final id in group) {
        MapLayoutCore.depths(f, id, 1, depth);
      }
      final maxDepth = depth.values.fold<int>(0, math.max);
      final thickness = MapLayoutCore.thickness(
        depth,
        (id, d) => depthSpan(f, id, d, maxDepth),
      );
      final edges = MapLayoutCore.layerEdges(
        thickness,
        MapLayoutCore.levelGap * f.k,
        start: f.h(root) / 2 + MapLayoutCore.rootGap * f.k,
        extraBefore: overhangBefore(f, depth),
      );
      block.at.forEach((id, x) {
        final d = depth[id]!;
        placed[id] = MapPoint(x, sign * (edges[d]! + f.h(id) / 2));
      });
    }
    var hi = f.w(root) / 2;
    placed.forEach((id, p) => hi = math.max(hi, p.x + f.w(id) / 2));
    MapLayoutCore.detachedTrees(
      f,
      placed,
      shiftOf: (sub) => hi - sub.hi,
      layout: MapLayout.vertical,
    );
    return placed;
  }
}
