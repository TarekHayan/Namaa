import 'dart:math' as math;

import '../map_note_attachments.dart';
import '../mind_map.dart';
import 'map_layout_core.dart';

/// Horizontal: ideas balanced on both sides of the center by leaf count,
/// siblings aligned on their starting edge.
abstract final class MapHorizontalLayout {
  static ({double lo, double hi}) _span(MapLayoutForest f, String id) {
    final h = f.h(id);
    final ns = f.notes[id] ?? const [];
    if (ns.isEmpty) return (lo: -h / 2, hi: h / 2);
    final stackH = MapNoteAttachments.stackHeight(ns);
    if (f.kids[id]!.isNotEmpty) {
      return (
        lo: -h / 2,
        hi:
            h / 2 +
            MapNoteAttachments.gap +
            stackH +
            MapLayoutCore.noteCrossExtra,
      );
    }
    final maxHalf = ns.length == 1
        ? math.max(
            h / 2,
            stackH + MapNoteAttachments.horizontalBottomInset - h / 2,
          )
        : math.max(h / 2, stackH / 2);
    final pad = math.max(h, 2 * maxHalf) + MapLayoutCore.noteCrossExtra;
    return (lo: -pad / 2, hi: pad / 2);
  }

  static double _cross(MapLayoutForest f, String id) {
    final s = _span(f, id);
    return s.hi - s.lo;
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
      final sign = g == 0 ? 1.0 : -1.0;
      final block = MapLayoutCore.block(
        f,
        group,
        (id) => _cross(f, id),
        gapBetween: (_, _) => MapLayoutCore.groupGap * f.k,
        span: (id) => _span(f, id),
      );
      final depth = <String, int>{};
      for (final id in group) {
        MapLayoutCore.depths(f, id, 1, depth);
      }
      final maxDepth = depth.values.fold<int>(0, math.max);
      final thickness = MapLayoutCore.thickness(depth, (id, d) {
        final w = f.w(id);
        final ns = f.notes[id] ?? const [];
        if (ns.isEmpty || f.kids[id]!.isNotEmpty) return w;
        if (d < maxDepth) {
          return w + MapNoteAttachments.gap + MapNoteAttachments.widestNote(ns);
        }
        return w;
      });
      final edges = MapLayoutCore.layerEdges(
        thickness,
        MapLayoutCore.levelGap * f.k,
        start: f.w(root) / 2 + MapLayoutCore.rootGap * f.k,
      );
      block.at.forEach((id, y) {
        final d = depth[id]!;
        placed[id] = MapPoint(sign * (edges[d]! + f.w(id) / 2), y);
      });
    }
    var top =
        MapLayoutCore.bottom(f, placed, layout: MapLayout.horizontal) +
        MapLayoutCore.detachedGap * f.k;
    for (final detachedRoot in f.detached) {
      final sub = MapLayoutCore.sub(
        f,
        detachedRoot,
        (id) => _cross(f, id),
        span: (id) => _span(f, id),
      );
      final depth = <String, int>{};
      MapLayoutCore.depths(f, detachedRoot, 0, depth);
      final maxDepth = depth.values.fold<int>(0, math.max);
      final thickness = MapLayoutCore.thickness(depth, (id, d) {
        final w = f.w(id);
        final ns = f.notes[id] ?? const [];
        if (ns.isEmpty || f.kids[id]!.isNotEmpty) return w;
        if (d < maxDepth) {
          return w + MapNoteAttachments.gap + MapNoteAttachments.widestNote(ns);
        }
        return w;
      });
      final edges = MapLayoutCore.layerEdges(
        thickness,
        MapLayoutCore.levelGap * f.k,
        start: 0,
      );
      final shift = top - sub.lo;
      sub.at.forEach((id, y) {
        final d = depth[id]!;
        placed[id] = MapPoint(edges[d]! + f.w(id) / 2, y + shift);
      });
      top = shift + sub.hi + MapLayoutCore.detachedStackGap * f.k;
    }
    return placed;
  }
}
