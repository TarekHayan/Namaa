import 'map_layout_core.dart';

/// Horizontal: ideas split into two groups left and right of the center.
abstract final class MapHorizontalLayout {
  static const double _horizontalFirstGap = 70;
  static const double _horizontalColumnGap = 46;
  static const double _horizontalSiblingGap = 10;
  static const double _horizontalMainGap = 22;

  static int _size(MapLayoutForest f, String id) =>
      1 + f.kids[id]!.fold<int>(0, (sum, c) => sum + _size(f, c));

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{root: const MapPoint(0, 0)};
    final children = f.kids[root]!;
    final weights = [for (final c in children) _size(f, c)];
    final total = weights.fold<int>(0, (a, b) => a + b);
    var split = children.length;
    var best = double.infinity;
    var prefix = 0;
    for (var i = 0; i < children.length; i++) {
      prefix += weights[i];
      final diff = (2 * prefix - total).abs().toDouble();
      if (diff < best) {
        best = diff;
        split = i + 1;
      }
    }
    final groups = [children.sublist(0, split), children.sublist(split)];
    for (var g = 0; g < 2; g++) {
      final group = groups[g];
      if (group.isEmpty) continue;
      final sign = g == 0 ? 1.0 : -1.0;
      final block = MapLayoutCore.block(
        f,
        group,
        f.h,
        _horizontalSiblingGap * f.k,
        _horizontalMainGap * f.k,
      );
      final depth = <String, int>{};
      for (final id in group) {
        MapLayoutCore.depths(f, id, 1, depth);
      }
      final thickness = MapLayoutCore.thickness(depth, f.w);
      final first = thickness[1]!;
      final centers = MapLayoutCore.centers(
        thickness,
        _horizontalColumnGap * f.k,
        start: f.w(root) / 2 + _horizontalFirstGap * f.k + first / 2,
      );
      block.at.forEach((id, y) {
        placed[id] = MapPoint(sign * centers[depth[id]]!, y);
      });
    }
    var top = MapLayoutCore.bottom(f, placed) + MapLayoutCore.detachedGap * f.k;
    for (final detachedRoot in f.detached) {
      final sub = MapLayoutCore.sub(
        f,
        detachedRoot,
        f.h,
        _horizontalSiblingGap * f.k,
      );
      final depth = <String, int>{};
      MapLayoutCore.depths(f, detachedRoot, 0, depth);
      final thickness = MapLayoutCore.thickness(depth, f.w);
      final centers = MapLayoutCore.centers(
        thickness,
        _horizontalColumnGap * f.k,
      );
      final shift = top - sub.lo;
      sub.at.forEach((id, y) {
        placed[id] = MapPoint(centers[depth[id]]!, y + shift);
      });
      top = shift + sub.hi + MapLayoutCore.detachedStackGap * f.k;
    }
    return placed;
  }
}
