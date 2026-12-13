import 'dart:math' as math;

import '../map_node_sizing.dart';

/// Saved canvas coordinates; viewport transformations never alter these values.
/// A point is the center of an idea.
final class MapPoint {
  const MapPoint(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is MapPoint && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// The pieces every arrangement shares: subtree blocks along the cross axis,
/// layer thickness and centers, and the rows of detached ideas.
abstract final class MapLayoutCore {
  static const double defaultSpacing = 120;
  static const double treeRowGap = 56;
  static const double treeSiblingGap = 14;
  static const double detachedGap = 90;
  static const double detachedStackGap = 36;

  /// The subtree of [id] along the cross axis: offsets from its own center.
  static MapLayoutSub sub(
    MapLayoutForest f,
    String id,
    double Function(String) cross,
    double siblingGap,
  ) {
    final c = cross(id);
    final children = f.kids[id]!;
    if (children.isEmpty) return MapLayoutSub({id: 0}, -c / 2, c / 2);
    final block = MapLayoutCore.block(
      f,
      children,
      cross,
      siblingGap,
      siblingGap,
    );
    return MapLayoutSub(
      {...block.at, id: 0},
      math.min(-c / 2, block.lo),
      math.max(c / 2, block.hi),
    );
  }

  /// Subtrees side by side, offsets relative to the middle between the first
  /// and the last center (so a parent over them sits there).
  static MapLayoutSub block(
    MapLayoutForest f,
    List<String> ids,
    double Function(String) cross,
    double siblingGap,
    double blockGap,
  ) {
    final subs = [
      for (final id in ids) MapLayoutCore.sub(f, id, cross, siblingGap),
    ];
    final offsets = <double>[];
    for (var i = 0; i < subs.length; i++) {
      offsets.add(
        i == 0 ? 0.0 : offsets[i - 1] + subs[i - 1].hi + blockGap - subs[i].lo,
      );
    }
    final mid = (offsets.first + offsets.last) / 2;
    final at = <String, double>{};
    var lo = double.infinity;
    var hi = double.negativeInfinity;
    for (var i = 0; i < subs.length; i++) {
      final shift = offsets[i] - mid;
      subs[i].at.forEach((id, v) => at[id] = v + shift);
      lo = math.min(lo, subs[i].lo + shift);
      hi = math.max(hi, subs[i].hi + shift);
    }
    return MapLayoutSub(at, lo, hi);
  }

  static void depths(
    MapLayoutForest f,
    String id,
    int depth,
    Map<String, int> out,
  ) {
    out[id] = depth;
    for (final child in f.kids[id]!) {
      MapLayoutCore.depths(f, child, depth + 1, out);
    }
  }

  /// The thickness of each depth (from [from]) along the main axis.
  static Map<int, double> thickness(
    Map<String, int> depth,
    double Function(String) main,
  ) {
    final out = <int, double>{};
    depth.forEach((id, d) => out[d] = math.max(out[d] ?? 0, main(id)));
    return out;
  }

  /// Centers of consecutive layers, each [gap] from the previous edge to edge.
  static Map<int, double> centers(
    Map<int, double> thickness,
    double gap, {
    double start = 0,
  }) {
    final out = <int, double>{};
    final keys = thickness.keys.toList()..sort();
    double? previous;
    int? previousKey;
    for (final key in keys) {
      out[key] = previous == null
          ? start
          : previous + thickness[previousKey]! / 2 + gap + thickness[key]! / 2;
      previous = out[key];
      previousKey = key;
    }
    return out;
  }

  static double bottom(MapLayoutForest f, Map<String, MapPoint> placed) {
    var bottom = double.negativeInfinity;
    placed.forEach((id, p) => bottom = math.max(bottom, p.y + f.h(id) / 2));
    return bottom.isFinite ? bottom : 0;
  }

  /// Detached ideas (and what hangs from them) as small trees in rows below
  /// the arrangement. [shiftOf] positions each block across.
  static void detachedTrees(
    MapLayoutForest f,
    Map<String, MapPoint> placed, {
    required double Function(MapLayoutSub) shiftOf,
  }) {
    var top = MapLayoutCore.bottom(f, placed) + detachedGap * f.k;
    for (final root in f.detached) {
      final sub = MapLayoutCore.sub(f, root, f.w, treeSiblingGap * f.k);
      final depth = <String, int>{};
      MapLayoutCore.depths(f, root, 0, depth);
      final thickness = MapLayoutCore.thickness(depth, f.h);
      final centers = MapLayoutCore.centers(thickness, treeRowGap * f.k);
      final shift = shiftOf(sub);
      final base = top + thickness[0]! / 2;
      sub.at.forEach((id, x) {
        placed[id] = MapPoint(x + shift, base + centers[depth[id]]!);
      });
      top =
          base +
          centers[centers.length - 1]! +
          thickness[centers.length - 1]! / 2 +
          detachedStackGap * f.k;
    }
  }

  /// Whether the segment passes through the inside of a box.
  static bool segmentCrossesBox(
    double ax,
    double ay,
    double bx,
    double by,
    double left,
    double top,
    double right,
    double bottom,
  ) {
    var t0 = 0.0;
    var t1 = 1.0;
    final dx = bx - ax;
    final dy = by - ay;
    bool clip(double p, double q) {
      if (p == 0) return q > 0;
      final r = q / p;
      if (p < 0) {
        if (r > t1) return false;
        if (r > t0) t0 = r;
      } else {
        if (r < t0) return false;
        if (r < t1) t1 = r;
      }
      return true;
    }

    return clip(-dx, ax - left) &&
        clip(dx, right - ax) &&
        clip(-dy, ay - top) &&
        clip(dy, bottom - ay) &&
        t1 - t0 > 1e-9;
  }
}

/// The ideas as one forest: the main root, its descendants and detached trees.
final class MapLayoutForest {
  const MapLayoutForest({
    required this.kids,
    required this.box,
    required this.k,
    required this.mainRoot,
    required this.detached,
  });

  final Map<String, List<String>> kids;
  final Map<String, MapNodeBox> box;
  final double k;
  final String mainRoot;
  final List<String> detached;

  double w(String id) => box[id]!.width;
  double h(String id) => box[id]!.height;
}

/// A laid-out subtree along one axis.
final class MapLayoutSub {
  const MapLayoutSub(this.at, this.lo, this.hi);

  final Map<String, double> at;
  final double lo;
  final double hi;
}
