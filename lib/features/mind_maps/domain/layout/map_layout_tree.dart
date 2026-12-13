import 'dart:math' as math;

import 'map_layout_core.dart';

/// Tree: the main ideas in a row under the central idea.
abstract final class MapTreeLayout {
  static const double _treeMainGap = 36;

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{};
    var hi = f.w(root) / 2;
    final children = f.kids[root]!;
    final xs = <String, double>{root: 0};
    if (children.isNotEmpty) {
      final block = MapLayoutCore.block(
        f,
        children,
        f.w,
        MapLayoutCore.treeSiblingGap * f.k,
        _treeMainGap * f.k,
      );
      xs.addAll(block.at);
      hi = math.max(hi, block.hi);
    }
    final depth = <String, int>{};
    MapLayoutCore.depths(f, root, 0, depth);
    final centers = MapLayoutCore.centers(
      MapLayoutCore.thickness(depth, f.h),
      MapLayoutCore.treeRowGap * f.k,
    );
    xs.forEach((id, x) => placed[id] = MapPoint(x, centers[depth[id]]!));
    MapLayoutCore.detachedTrees(f, placed, shiftOf: (sub) => hi - sub.hi);
    return placed;
  }
}
