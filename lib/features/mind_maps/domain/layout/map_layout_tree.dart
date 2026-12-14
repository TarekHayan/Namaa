import 'dart:math' as math;

import 'map_layout_core.dart';
import 'map_layout_vertical.dart';

/// Tree: one-sided downward from the central idea.
abstract final class MapTreeLayout {
  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{root: const MapPoint(0, 0)};
    var hi = f.w(root) / 2;
    final children = f.kids[root]!;
    if (children.isNotEmpty) {
      final block = MapLayoutCore.block(
        f,
        children,
        (id) => MapVerticalLayout.cross(f, id),
        gapBetween: (_, _) => MapLayoutCore.groupGap * f.k,
        span: (id) => MapVerticalLayout.span(f, id),
      );
      final depth = <String, int>{};
      for (final id in children) {
        MapLayoutCore.depths(f, id, 1, depth);
      }
      final maxDepth = depth.values.fold<int>(0, math.max);
      final thickness = MapLayoutCore.thickness(
        depth,
        (id, d) => MapVerticalLayout.depthSpan(f, id, d, maxDepth),
      );
      final edges = MapLayoutCore.layerEdges(
        thickness,
        MapLayoutCore.levelGap * f.k,
        start: f.h(root) / 2 + MapLayoutCore.rootGap * f.k,
        extraBefore: MapVerticalLayout.overhangBefore(f, depth),
      );
      block.at.forEach((id, x) {
        final d = depth[id]!;
        placed[id] = MapPoint(x, edges[d]! + f.h(id) / 2);
      });
      hi = math.max(hi, block.hi);
    }
    MapLayoutCore.detachedTrees(f, placed, shiftOf: (sub) => hi - sub.hi);
    return placed;
  }
}
