import 'dart:math' as math;

import '../map_node_sizing.dart';
import '../map_note_attachments.dart';
import '../mind_map.dart';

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

/// The pieces every arrangement shares: spacing mapping, leaf-count balancing,
/// subtree blocks along the cross axis, layer extents, and detached trees.
abstract final class MapLayoutCore {
  static const double defaultSpacing = 120;
  static const double maxStoredSpacing = 300;
  static const double minFactor = 0.7;
  static const double maxFactor = 1.6;

  /// Approved v2 gaps (at 100% spacing factor `k = 1.0`).
  static const double siblingGap = 12;
  static const double groupGap = 26;
  static const double levelGap = 58;
  static const double rootGap = 70;
  static const double noteCrossExtra = 12;
  static const double noteVerticalDepthExtra = 24;

  static const double detachedGap = 90;
  static const double detachedStackGap = 36;

  /// Maps stored [spacing] (120..300, default 120) to the 70%..160% factor,
  /// with 120 giving 100%.
  static double spacingFactor(double spacing) => spacing >= defaultSpacing
      ? (1.0 +
                (spacing - defaultSpacing) /
                    (maxStoredSpacing - defaultSpacing) *
                    (maxFactor - 1.0))
            .clamp(1.0, maxFactor)
      : (spacing / defaultSpacing).clamp(minFactor, 1.0);

  /// Leaf count of [id]'s subtree (1 if it has no non-note children).
  static int leaves(MapLayoutForest f, String id) {
    final children = f.kids[id]!;
    if (children.isEmpty) return 1;
    var sum = 0;
    for (final c in children) {
      sum += leaves(f, c);
    }
    return sum;
  }

  /// Splits [children] into two sides balanced by leaf count.
  static (List<String>, List<String>) balancedSplit(
    MapLayoutForest f,
    List<String> children,
  ) {
    final first = <String>[];
    final second = <String>[];
    final tot = [0, 0];
    for (final c in children) {
      final w = leaves(f, c);
      if (tot[0] <= tot[1]) {
        first.add(c);
        tot[0] += w;
      } else {
        second.add(c);
        tot[1] += w;
      }
    }
    return (first, second);
  }

  /// Gap between two siblings [a] and [b]: 26*k if either has children, 12*k
  /// when both are leaves.
  static double pairGap(MapLayoutForest f, String a, String b) =>
      (f.kids[a]!.isNotEmpty || f.kids[b]!.isNotEmpty ? groupGap : siblingGap) *
      f.k;

  /// The subtree of [id] along the cross axis: offsets from its own center.
  static MapLayoutSub sub(
    MapLayoutForest f,
    String id,
    double Function(String) cross, {
    double? fixedGap,
    ({double lo, double hi}) Function(String)? span,
  }) {
    final bounds = span?.call(id);
    final nodeLo = bounds?.lo ?? -cross(id) / 2;
    final nodeHi = bounds?.hi ?? cross(id) / 2;
    final children = f.kids[id]!;
    if (children.isEmpty) return MapLayoutSub({id: 0}, nodeLo, nodeHi);
    final block = MapLayoutCore.block(
      f,
      children,
      cross,
      gapBetween: fixedGap == null
          ? (a, b) => pairGap(f, a, b)
          : (_, _) => fixedGap,
      siblingFixedGap: fixedGap,
      span: span,
    );
    return MapLayoutSub(
      {...block.at, id: 0},
      math.min(nodeLo, block.lo),
      math.max(nodeHi, block.hi),
    );
  }

  /// Subtrees side by side, offsets relative to the middle between the first
  /// and the last center (so a parent over them sits there).
  static MapLayoutSub block(
    MapLayoutForest f,
    List<String> ids,
    double Function(String) cross, {
    required double Function(String a, String b) gapBetween,
    double? siblingFixedGap,
    ({double lo, double hi}) Function(String)? span,
  }) {
    final subs = [
      for (final id in ids)
        MapLayoutCore.sub(f, id, cross, fixedGap: siblingFixedGap, span: span),
    ];
    final offsets = <double>[];
    for (var i = 0; i < subs.length; i++) {
      final gap = i == 0 ? 0.0 : gapBetween(ids[i - 1], ids[i]);
      offsets.add(
        i == 0 ? 0.0 : offsets[i - 1] + subs[i - 1].hi + gap - subs[i].lo,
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

  /// The thickness of each depth along the main axis.
  static Map<int, double> thickness(
    Map<String, int> depth,
    double Function(String id, int d) main,
  ) {
    final out = <int, double>{};
    depth.forEach((id, d) => out[d] = math.max(out[d] ?? 0, main(id, d)));
    return out;
  }

  /// Inner edges of consecutive layers (facing the parent), starting at
  /// [start] for depth 1 (or [depth.keys.first]). Optional [extraBefore] adds
  /// extra room in front of a layer (when side notes overhang past a parent's
  /// edge).
  static Map<int, double> layerEdges(
    Map<int, double> thickness,
    double gap, {
    required double start,
    Map<int, double> extraBefore = const {},
  }) {
    final out = <int, double>{};
    final keys = thickness.keys.toList()..sort();
    var cursor = start;
    for (final key in keys) {
      cursor += extraBefore[key] ?? 0;
      out[key] = cursor;
      cursor += thickness[key]! + gap;
    }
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

  static double bottom(
    MapLayoutForest f,
    Map<String, MapPoint> placed, {
    MapLayout layout = MapLayout.tree,
  }) {
    var bottom = double.negativeInfinity;
    placed.forEach((id, p) {
      bottom = math.max(bottom, p.y + f.h(id) / 2);
      final ns = f.notes[id] ?? const [];
      if (ns.isNotEmpty) {
        final pid = f.parentOf[id];
        final gp = pid == null ? null : placed[pid];
        final placements = MapNoteAttachments.placeForParent(
          parentSize: f.box[id]!,
          parentCenter: p,
          grandParentCenter: gp,
          notes: ns,
          layout: layout,
          rtl: false,
          hasChildren: f.kids[id]!.isNotEmpty,
        );
        for (var i = 0; i < placements.length; i++) {
          bottom = math.max(bottom, placements[i].center.y + ns[i].height / 2);
        }
      }
    });
    return bottom.isFinite ? bottom : 0;
  }

  /// Detached ideas (and what hangs from them) as small trees in rows below
  /// the arrangement. [shiftOf] positions each block across.
  static void detachedTrees(
    MapLayoutForest f,
    Map<String, MapPoint> placed, {
    required double Function(MapLayoutSub) shiftOf,
    MapLayout layout = MapLayout.tree,
  }) {
    var top = bottom(f, placed, layout: layout) + detachedGap * f.k;
    for (final root in f.detached) {
      final sub = MapLayoutCore.sub(
        f,
        root,
        (id) => f.w(id),
        span: (id) {
          final w = f.w(id);
          final ns = f.notes[id] ?? const [];
          if (ns.isEmpty) return (lo: -w / 2, hi: w / 2);
          final widest = MapNoteAttachments.widestNote(ns);
          if (f.kids[id]!.isNotEmpty) {
            return (
              lo: -w / 2,
              hi: w / 2 + MapNoteAttachments.gap + widest + noteCrossExtra,
            );
          }
          final rightNeed = math.max(
            w / 2,
            -w / 2 + MapNoteAttachments.verticalInset + widest,
          );
          return (lo: -w / 2, hi: rightNeed + noteCrossExtra);
        },
      );
      final depth = <String, int>{};
      MapLayoutCore.depths(f, root, 0, depth);
      final maxD = depth.values.fold<int>(0, math.max);
      final extraBefore = <int, double>{};
      final thick = MapLayoutCore.thickness(depth, (id, d) {
        final ns = f.notes[id] ?? const [];
        if (ns.isEmpty) return f.h(id);
        final stackH = MapNoteAttachments.stackHeight(ns);
        if (f.kids[id]!.isNotEmpty) {
          final overhang = math.max(
            0.0,
            stackH + MapNoteAttachments.horizontalBottomInset - f.h(id),
          );
          if (d > 0) {
            final need = math.max(
              0.0,
              overhang + noteCrossExtra - levelGap * f.k,
            );
            extraBefore[d] = math.max(extraBefore[d] ?? 0, need);
          }
          return f.h(id);
        }
        return d < maxD
            ? f.h(id) +
                  math.max(
                    noteVerticalDepthExtra,
                    MapNoteAttachments.gap + stackH + 12 - levelGap * f.k,
                  )
            : f.h(id) + MapNoteAttachments.gap + stackH;
      });
      final edges = MapLayoutCore.layerEdges(
        thick,
        levelGap * f.k,
        start: top,
        extraBefore: extraBefore,
      );
      final shift = shiftOf(sub);
      var maxBottom = top;
      sub.at.forEach((id, x) {
        final d = depth[id]!;
        final y = edges[d]! + f.h(id) / 2;
        placed[id] = MapPoint(x + shift, y);
        maxBottom = math.max(maxBottom, edges[d]! + thick[d]!);
      });
      top = maxBottom + detachedStackGap * f.k;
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

/// The ideas as one forest: the main root, its descendants, detached trees and
/// each node's attached notes.
final class MapLayoutForest {
  const MapLayoutForest({
    required this.kids,
    required this.box,
    required this.k,
    required this.mainRoot,
    required this.detached,
    this.notes = const {},
    this.parentOf = const {},
  });

  final Map<String, List<String>> kids;
  final Map<String, MapNodeBox> box;
  final double k;
  final String mainRoot;
  final List<String> detached;
  final Map<String, List<MapNodeBox>> notes;
  final Map<String, String> parentOf;

  double w(String id) => box[id]!.width;
  double h(String id) => box[id]!.height;

  int noteCount(String id) => notes[id]?.length ?? 0;

  double widestNote(String id) =>
      MapNoteAttachments.widestNote(notes[id] ?? const []);

  double noteStackHeight(String id) =>
      MapNoteAttachments.stackHeight(notes[id] ?? const []);
}

/// A laid-out subtree along one axis.
final class MapLayoutSub {
  const MapLayoutSub(this.at, this.lo, this.hi);

  final Map<String, double> at;
  final double lo;
  final double hi;
}
