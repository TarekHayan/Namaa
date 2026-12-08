import 'dart:math' as math;

import 'map_graph.dart';
import 'map_level_look.dart';
import 'map_node_sizing.dart';
import 'mind_map.dart';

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

/// Deterministic parent-only placement. Side links are deliberately ignored.
///
/// The gaps are the approved arrangement spacing (contracts/focus-ui.md,
/// "Arrangement spacing rules"); they are written for the default map spacing
/// of 120 and scale with the map's spacing setting. Every layout is computed
/// for left-to-right and mirrored for Arabic.
abstract final class MapLayoutEngine {
  static const double _defaultSpacing = 120;

  // Tree.
  static const double _treeRowGap = 56;
  static const double _treeSiblingGap = 14;
  static const double _treeMainGap = 36;
  static const double _detachedGap = 90;
  static const double _detachedStackGap = 36;

  // Horizontal.
  static const double _horizontalFirstGap = 70;
  static const double _horizontalColumnGap = 46;
  static const double _horizontalSiblingGap = 10;
  static const double _horizontalMainGap = 22;

  // Vertical.
  static const double _verticalIndent = 44;
  static const double _verticalRowGap = 10;
  static const double _verticalMainGap = 18;
  static const double _verticalCentralGap = 26;

  // Radial.
  static const List<double> _radii = [210, 360, 500];
  static const double _radiusStep = 140;
  static const double _radialXFactor = 1.5;
  static const double _sectorMargin = 0.04;
  static const double _minSectorLeaves = 1.5;
  static const double _radialGrowth = 1.05;
  static const double _radialClearance = 8;
  static const int _radialAttempts = 160;

  static Map<String, MapPoint> place(
    MapGraph graph, {
    required MapLayout layout,
    required double spacing,
    bool rtl = false,
    MapNodeSizeOf sizeOf = MapNodeSizing.estimate,
  }) {
    if (!spacing.isFinite || spacing < 20 || spacing > 1000) {
      throw ArgumentError.value(spacing, 'spacing');
    }
    final nodes = {
      for (final node in graph.nodes.where((n) => !n.isDeleted)) node.id: node,
    };
    if (layout == MapLayout.freeform) {
      return Map.unmodifiable({
        for (final node in nodes.values) node.id: MapPoint(node.x, node.y),
      });
    }
    if (nodes.isEmpty) return const {};
    final raw = <String, List<String>>{
      for (final id in nodes.keys) id: <String>[],
    };
    final parent = <String, String>{};
    for (final slot in graph.parentSlots.where((slot) => !slot.isDeleted)) {
      if (!nodes.containsKey(slot.childNodeId) ||
          !nodes.containsKey(slot.parentNodeId) ||
          parent.containsKey(slot.childNodeId)) {
        continue;
      }
      parent[slot.childNodeId] = slot.parentNodeId;
      raw[slot.parentNodeId]!.add(slot.childNodeId);
    }
    // Siblings keep creation order (then id, so equal times stay stable).
    for (final list in raw.values) {
      list.sort((a, b) {
        final byTime = nodes[a]!.createdAt.compareTo(nodes[b]!.createdAt);
        return byTime != 0 ? byTime : a.compareTo(b);
      });
    }
    final centralId = graph.map.centralNodeId;
    final roots = nodes.keys.where((id) => !parent.containsKey(id)).toList()
      ..sort();
    final mainRoot = nodes.containsKey(centralId)
        ? centralId
        : (roots.isEmpty ? (nodes.keys.toList()..sort()).first : roots.first);
    // A forest: each idea under one parent, so a corrupt cycle still renders
    // every idea.
    final visited = <String>{};
    final kids = <String, List<String>>{};
    void claim(String id) {
      final list = <String>[];
      for (final child in raw[id]!) {
        if (visited.add(child)) list.add(child);
      }
      kids[id] = list;
      list.forEach(claim);
    }

    visited.add(mainRoot);
    claim(mainRoot);
    final detached = <String>[];
    for (final id in [...roots, ...(nodes.keys.toList()..sort())]) {
      if (visited.add(id)) {
        detached.add(id);
        claim(id);
      }
    }
    final levels = MapLevelLook.levelsOf(graph);
    final f = _Forest(
      kids: kids,
      box: {
        for (final node in nodes.values)
          node.id: sizeOf(node, levels[node.id] ?? 1),
      },
      k: spacing / _defaultSpacing,
      mainRoot: mainRoot,
      detached: detached,
    );
    final result = switch (layout) {
      MapLayout.tree => _tree(f),
      MapLayout.horizontal => _horizontal(f),
      MapLayout.vertical => _vertical(f),
      _ => _radial(f),
    };
    return Map.unmodifiable({
      for (final entry in result.entries)
        entry.key: MapPoint(
          rtl ? -entry.value.x : entry.value.x,
          entry.value.y,
        ),
    });
  }

  // ---- shared pieces -------------------------------------------------------

  /// The subtree of [id] along the cross axis: offsets from its own center.
  static _Sub _sub(
    _Forest f,
    String id,
    double Function(String) cross,
    double siblingGap,
  ) {
    final c = cross(id);
    final children = f.kids[id]!;
    if (children.isEmpty) return _Sub({id: 0}, -c / 2, c / 2);
    final block = _block(f, children, cross, siblingGap, siblingGap);
    return _Sub(
      {...block.at, id: 0},
      math.min(-c / 2, block.lo),
      math.max(c / 2, block.hi),
    );
  }

  /// Subtrees side by side, offsets relative to the middle between the first
  /// and the last center (so a parent over them sits there).
  static _Sub _block(
    _Forest f,
    List<String> ids,
    double Function(String) cross,
    double siblingGap,
    double blockGap,
  ) {
    final subs = [for (final id in ids) _sub(f, id, cross, siblingGap)];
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
    return _Sub(at, lo, hi);
  }

  static void _depths(_Forest f, String id, int depth, Map<String, int> out) {
    out[id] = depth;
    for (final child in f.kids[id]!) {
      _depths(f, child, depth + 1, out);
    }
  }

  /// The thickness of each depth (from [from]) along the main axis.
  static Map<int, double> _thickness(
    Map<String, int> depth,
    double Function(String) main,
  ) {
    final out = <int, double>{};
    depth.forEach((id, d) => out[d] = math.max(out[d] ?? 0, main(id)));
    return out;
  }

  /// Centers of consecutive layers, each [gap] from the previous edge to edge.
  static Map<int, double> _centers(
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

  static double _bottom(_Forest f, Map<String, MapPoint> placed) {
    var bottom = double.negativeInfinity;
    placed.forEach((id, p) => bottom = math.max(bottom, p.y + f.h(id) / 2));
    return bottom.isFinite ? bottom : 0;
  }

  /// Detached ideas (and what hangs from them) as small trees in rows below
  /// the arrangement. [shiftOf] positions each block across.
  static void _detachedTrees(
    _Forest f,
    Map<String, MapPoint> placed, {
    required double Function(_Sub) shiftOf,
  }) {
    var top = _bottom(f, placed) + _detachedGap * f.k;
    for (final root in f.detached) {
      final sub = _sub(f, root, f.w, _treeSiblingGap * f.k);
      final depth = <String, int>{};
      _depths(f, root, 0, depth);
      final thickness = _thickness(depth, f.h);
      final centers = _centers(thickness, _treeRowGap * f.k);
      final shift = shiftOf(sub);
      final base = top + thickness[0]! / 2;
      sub.at.forEach((id, x) {
        placed[id] = MapPoint(x + shift, base + centers[depth[id]]!);
      });
      top =
          base +
          centers[centers.length - 1]! +
          thickness[centers.length - 1]! / 2 +
          _detachedStackGap * f.k;
    }
  }

  // ---- tree ----------------------------------------------------------------

  static Map<String, MapPoint> _tree(_Forest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{};
    var hi = f.w(root) / 2;
    final children = f.kids[root]!;
    final xs = <String, double>{root: 0};
    if (children.isNotEmpty) {
      final block = _block(
        f,
        children,
        f.w,
        _treeSiblingGap * f.k,
        _treeMainGap * f.k,
      );
      xs.addAll(block.at);
      hi = math.max(hi, block.hi);
    }
    final depth = <String, int>{};
    _depths(f, root, 0, depth);
    final centers = _centers(_thickness(depth, f.h), _treeRowGap * f.k);
    xs.forEach((id, x) => placed[id] = MapPoint(x, centers[depth[id]]!));
    _detachedTrees(f, placed, shiftOf: (sub) => hi - sub.hi);
    return placed;
  }

  // ---- horizontal ----------------------------------------------------------

  static int _size(_Forest f, String id) =>
      1 + f.kids[id]!.fold<int>(0, (sum, c) => sum + _size(f, c));

  static Map<String, MapPoint> _horizontal(_Forest f) {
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
      final block = _block(
        f,
        group,
        f.h,
        _horizontalSiblingGap * f.k,
        _horizontalMainGap * f.k,
      );
      final depth = <String, int>{};
      for (final id in group) {
        _depths(f, id, 1, depth);
      }
      final thickness = _thickness(depth, f.w);
      final first = thickness[1]!;
      final centers = _centers(
        thickness,
        _horizontalColumnGap * f.k,
        start: f.w(root) / 2 + _horizontalFirstGap * f.k + first / 2,
      );
      block.at.forEach((id, y) {
        placed[id] = MapPoint(sign * centers[depth[id]]!, y);
      });
    }
    var top = _bottom(f, placed) + _detachedGap * f.k;
    for (final detachedRoot in f.detached) {
      final sub = _sub(f, detachedRoot, f.h, _horizontalSiblingGap * f.k);
      final depth = <String, int>{};
      _depths(f, detachedRoot, 0, depth);
      final thickness = _thickness(depth, f.w);
      final centers = _centers(thickness, _horizontalColumnGap * f.k);
      final shift = top - sub.lo;
      sub.at.forEach((id, y) {
        placed[id] = MapPoint(centers[depth[id]]!, y + shift);
      });
      top = shift + sub.hi + _detachedStackGap * f.k;
    }
    return placed;
  }

  // ---- vertical ------------------------------------------------------------

  static Map<String, MapPoint> _vertical(_Forest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{root: const MapPoint(0, 0)};
    var cursor = f.h(root) / 2;
    void row(String id, int depth, double gap) {
      final top = cursor + gap;
      placed[id] = MapPoint(
        depth * _verticalIndent * f.k + f.w(id) / 2,
        top + f.h(id) / 2,
      );
      cursor = top + f.h(id);
      for (final child in f.kids[id]!) {
        row(child, depth + 1, _verticalRowGap * f.k);
      }
    }

    var firstMain = true;
    for (final child in f.kids[root]!) {
      final gap = firstMain ? _verticalCentralGap : _verticalMainGap;
      firstMain = false;
      row(child, 1, gap * f.k);
    }
    var firstDetached = true;
    for (final detachedRoot in f.detached) {
      row(
        detachedRoot,
        0,
        (firstDetached ? _detachedGap : _detachedStackGap) * f.k,
      );
      firstDetached = false;
    }
    return placed;
  }

  // ---- radial --------------------------------------------------------------

  static double _radius(int level) => level <= _radii.length
      ? _radii[level - 1]
      : _radii.last + _radiusStep * (level - _radii.length);

  static int _leaves(_Forest f, String id) {
    final children = f.kids[id]!;
    if (children.isEmpty) return 1;
    return children.fold<int>(0, (sum, c) => sum + _leaves(f, c));
  }

  static Map<String, MapPoint> _radial(_Forest f) {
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
    var placed = at(1);
    for (var i = 0; i < _radialAttempts; i++) {
      if (!_radialConflicts(f, placed, edges)) break;
      placed = at(math.pow(_radialGrowth, i + 1).toDouble());
    }
    _detachedTrees(f, placed, shiftOf: (sub) => -(sub.lo + sub.hi) / 2);
    return placed;
  }

  static bool _radialConflicts(
    _Forest f,
    Map<String, MapPoint> placed,
    List<(String, String)> edges,
  ) {
    final ids = placed.keys.toList();
    const pad = _radialClearance;
    for (var i = 0; i < ids.length; i++) {
      final a = placed[ids[i]]!;
      for (var j = i + 1; j < ids.length; j++) {
        final b = placed[ids[j]]!;
        if ((a.x - b.x).abs() < (f.w(ids[i]) + f.w(ids[j])) / 2 + pad &&
            (a.y - b.y).abs() < (f.h(ids[i]) + f.h(ids[j])) / 2 + pad) {
          return true;
        }
      }
    }
    for (final (from, to) in edges) {
      final a = placed[from]!;
      final b = placed[to]!;
      for (final id in ids) {
        if (id == from || id == to) continue;
        final p = placed[id]!;
        if (segmentCrossesBox(
          a.x,
          a.y,
          b.x,
          b.y,
          p.x - f.w(id) / 2,
          p.y - f.h(id) / 2,
          p.x + f.w(id) / 2,
          p.y + f.h(id) / 2,
        )) {
          return true;
        }
      }
    }
    return false;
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

final class _Forest {
  const _Forest({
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

final class _Sub {
  const _Sub(this.at, this.lo, this.hi);

  final Map<String, double> at;
  final double lo;
  final double hi;
}
