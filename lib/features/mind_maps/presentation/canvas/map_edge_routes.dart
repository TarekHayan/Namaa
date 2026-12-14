import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

import '../../application/map_repository.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import 'map_node_metrics.dart';
import 'map_scene.dart';

/// The shape of one line: a [path] to stroke and, for the straight and elbow
/// styles, the [points] of its polyline (the curved style has none).
final class MapEdgeRoute {
  MapEdgeRoute.curve(this.path) : points = null;

  MapEdgeRoute.polyline(List<Offset> corners)
    : points = List.unmodifiable(corners),
      path = _polyPath(corners);

  final Path path;
  final List<Offset>? points;

  static Path _polyPath(List<Offset> corners) {
    final path = Path()..moveTo(corners.first.dx, corners.first.dy);
    for (final corner in corners.skip(1)) {
      path.lineTo(corner.dx, corner.dy);
    }
    return path;
  }
}

/// Works out how a parent line runs from a parent idea to its child, for each
/// arrangement and line style. The routes follow the arrangement's own rules
/// (the layout engine keeps rows, columns and the indented column clear), so
/// a line never crosses an idea that is not its end:
///
/// - **Tree:** leaves the parent's bottom, runs along the gap between the two
///   rows and enters the child's top, so siblings share one trunk.
/// - **Horizontal:** leaves the parent's side, runs along the gap between the
///   two columns of that side and enters the child's side.
/// - **Vertical (indented):** leaves a column 22 inside the parent's edge (30
///   from the central idea's center) and runs down, then across to the
///   child's edge.
/// - **Radial and free:** the line between the two ideas; the elbow picks the
///   one of its two corners that crosses fewer ideas.
///
/// The curved style keeps the look the map has always had.
final class MapEdgeRouter {
  MapEdgeRouter({
    required this.graph,
    required this.scene,
    required this.layout,
    required this.style,
    required this.rtl,
  });

  final MapGraph graph;
  final MapScene scene;
  final MapLayout layout;
  final MapLineStyle style;
  final bool rtl;

  /// How far the vertical arrangement's line column sits inside the parent's
  /// edge, and from the central idea's center.
  static const double verticalInset = 22;
  static const double verticalCentralInset = 30;

  /// How much the quiet curves of the radial and free arrangements bend.
  static const double _bend = 0.12;

  late final Set<String> _inTree = _reachable();
  late final Offset _centralCenter = _centerOfCentral();

  Offset _centerOfCentral() {
    for (final node in scene.nodes) {
      if (node.id == graph.map.centralNodeId) return scene.center(node);
    }
    return Offset.zero;
  }

  Set<String> _reachable() {
    final kids = <String, List<String>>{};
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      (kids[slot.parentNodeId] ??= []).add(slot.childNodeId);
    }
    final seen = <String>{graph.map.centralNodeId};
    final stack = [graph.map.centralNodeId];
    while (stack.isNotEmpty) {
      for (final child in kids[stack.removeLast()] ?? const <String>[]) {
        if (seen.add(child)) stack.add(child);
      }
    }
    return seen;
  }

  /// The line of a parent slot, from [from] (the parent) to [to] (the child).
  MapEdgeRoute parentLine(MindMapNode from, MindMapNode to) {
    switch (style) {
      case MapLineStyle.curved:
        return MapEdgeRoute.curve(_curve(from, to));
      case MapLineStyle.straight:
        return MapEdgeRoute.polyline(_polyline(from, to, elbow: false));
      case MapLineStyle.elbow:
        return MapEdgeRoute.polyline(_polyline(from, to, elbow: true));
    }
  }

  /// A side link: a dashed bow, whatever the line style.
  Path sideLine(MindMapNode from, MindMapNode to) {
    final fromCenter = scene.center(from);
    final toCenter = scene.center(to);
    final start = _boundary(fromCenter, toCenter, from);
    final end = _boundary(toCenter, fromCenter, to);
    final control = Offset(
      (start.dx + end.dx) / 2 + AppMapSizes.sideBow * (rtl ? 1 : -1),
      (start.dy + end.dy) / 2,
    );
    return Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
  }

  // Curved --------------------------------------------------------------------

  Path _curve(MindMapNode from, MindMapNode to) {
    final a = scene.rectOf(from);
    final b = scene.rectOf(to);
    final path = Path();
    switch (layout) {
      case MapLayout.horizontal:
        final outward = b.center.dx >= a.center.dx;
        final start = Offset(outward ? a.right : a.left, a.center.dy);
        final end = Offset(outward ? b.left : b.right, b.center.dy);
        final mid = (start.dx + end.dx) / 2;
        path
          ..moveTo(start.dx, start.dy)
          ..cubicTo(mid, start.dy, mid, end.dy, end.dx, end.dy);
      case MapLayout.tree:
      case MapLayout.vertical:
        final down = b.center.dy >= a.center.dy;
        final start = Offset(a.center.dx, down ? a.bottom : a.top);
        final end = Offset(b.center.dx, down ? b.top : b.bottom);
        final mid = (start.dy + end.dy) / 2;
        path
          ..moveTo(start.dx, start.dy)
          ..cubicTo(start.dx, mid, end.dx, mid, end.dx, end.dy);
      case MapLayout.radial:
      case MapLayout.freeform:
        final start = _boundary(a.center, b.center, from);
        final end = _boundary(b.center, a.center, to);
        final control = Offset(
          (start.dx + end.dx) / 2 - (end.dy - start.dy) * _bend,
          (start.dy + end.dy) / 2 + (end.dx - start.dx) * _bend,
        );
        path
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    }
    return path;
  }

  // Straight and elbow --------------------------------------------------------

  List<Offset> _polyline(
    MindMapNode from,
    MindMapNode to, {
    required bool elbow,
  }) {
    final a = scene.rectOf(from);
    final b = scene.rectOf(to);
    switch (layout) {
      case MapLayout.tree:
      case MapLayout.vertical:
        return _tree(from, to, a, b, elbow: elbow);
      case MapLayout.horizontal:
        return _horizontal(from, to, a, b, elbow: elbow);
      case MapLayout.radial:
      case MapLayout.freeform:
        return _free(from, to, a, b, elbow: elbow);
    }
  }

  List<Offset> _tree(
    MindMapNode from,
    MindMapNode to,
    Rect a,
    Rect b, {
    required bool elbow,
  }) {
    final down = b.center.dy >= a.center.dy;
    final start = Offset(a.center.dx, down ? a.bottom : a.top);
    final end = Offset(b.center.dx, down ? b.top : b.bottom);
    if (!elbow) return [start, end];
    var mid = (start.dy + end.dy) / 2;
    if (_inTree.contains(from.id) && _inTree.contains(to.id) && down) {
      final here = _rows(scene.levelOf(from));
      final next = _rows(scene.levelOf(to));
      if (here != null && next != null && here.bottom <= next.top) {
        mid = (here.bottom + next.top) / 2;
      }
    }
    return [start, Offset(start.dx, mid), Offset(end.dx, mid), end];
  }

  List<Offset> _horizontal(
    MindMapNode from,
    MindMapNode to,
    Rect a,
    Rect b, {
    required bool elbow,
  }) {
    final outward = b.center.dx > a.center.dx;
    final start = Offset(outward ? a.right : a.left, a.center.dy);
    final end = Offset(outward ? b.left : b.right, b.center.dy);
    if (!elbow) return [start, end];
    var mid = (start.dx + end.dx) / 2;
    if (_inTree.contains(from.id) && _inTree.contains(to.id)) {
      final side = (b.center.dx - _centralCenter.dx).sign;
      final here = _columns(scene.levelOf(from), side);
      final next = _columns(scene.levelOf(to), side);
      if (here != null && next != null) {
        final fromEdge = outward ? here.right : here.left;
        final toEdge = outward ? next.left : next.right;
        if (outward ? fromEdge <= toEdge : fromEdge >= toEdge) {
          mid = (fromEdge + toEdge) / 2;
        }
      }
    }
    return [start, Offset(mid, start.dy), Offset(mid, end.dy), end];
  }

  List<Offset> _free(
    MindMapNode from,
    MindMapNode to,
    Rect a,
    Rect b, {
    required bool elbow,
  }) {
    if (!elbow) {
      return [
        _boundary(a.center, b.center, from),
        _boundary(b.center, a.center, to),
      ];
    }
    final dx = b.center.dx - a.center.dx;
    final dy = b.center.dy - a.center.dy;
    final horizontalFirst = [
      a.center,
      Offset(b.center.dx, a.center.dy),
      b.center,
    ];
    final verticalFirst = [
      a.center,
      Offset(a.center.dx, b.center.dy),
      b.center,
    ];
    final preferred = dx.abs() >= dy.abs() ? horizontalFirst : verticalFirst;
    final other = identical(preferred, horizontalFirst)
        ? verticalFirst
        : horizontalFirst;
    final chosen =
        _crossings(preferred, from, to) <= _crossings(other, from, to)
        ? preferred
        : other;
    return _trimmed(chosen, from, to, a, b);
  }

  /// The polyline [corners] (center to center) cut where it leaves the first
  /// idea's card edge and enters the last's.
  List<Offset> _trimmed(
    List<Offset> corners,
    MindMapNode from,
    MindMapNode to,
    Rect a,
    Rect b,
  ) {
    final first = _boundary(a.center, corners[1], from);
    final last = _boundary(b.center, corners[corners.length - 2], to);
    return [first, ...corners.sublist(1, corners.length - 1), last];
  }

  int _crossings(List<Offset> corners, MindMapNode from, MindMapNode to) {
    var hits = 0;
    for (final node in scene.nodes) {
      if (node.id == from.id || node.id == to.id) continue;
      final box = scene.rectOf(node).deflate(0.5);
      for (var i = 0; i + 1 < corners.length; i++) {
        if (_segmentHits(corners[i], corners[i + 1], box)) {
          hits++;
          break;
        }
      }
    }
    return hits;
  }

  /// Whether the axis-aligned segment [p] to [q] passes through [box].
  bool _segmentHits(Offset p, Offset q, Rect box) {
    final low = Offset(math.min(p.dx, q.dx), math.min(p.dy, q.dy));
    final high = Offset(math.max(p.dx, q.dx), math.max(p.dy, q.dy));
    return low.dx < box.right &&
        high.dx > box.left &&
        low.dy < box.bottom &&
        high.dy > box.top;
  }

  // Rows and columns ----------------------------------------------------------

  /// The vertical extent of the ideas of one level (a tree row).
  ({double top, double bottom})? _rows(int level) {
    double? top;
    double? bottom;
    for (final node in scene.nodes) {
      if (!_inTree.contains(node.id) || scene.levelOf(node) != level) continue;
      final box = scene.rectOf(node);
      top = top == null ? box.top : math.min(top, box.top);
      bottom = bottom == null ? box.bottom : math.max(bottom, box.bottom);
    }
    return top == null || bottom == null ? null : (top: top, bottom: bottom);
  }

  /// The horizontal extent of the ideas of one level on one side of the
  /// central idea (a column); the central idea belongs to every side.
  ({double left, double right})? _columns(int level, double side) {
    double? left;
    double? right;
    for (final node in scene.nodes) {
      if (!_inTree.contains(node.id) || scene.levelOf(node) != level) continue;
      final box = scene.rectOf(node);
      final onSide =
          level == 0 || (box.center.dx - _centralCenter.dx).sign == side;
      if (!onSide) continue;
      left = left == null ? box.left : math.min(left, box.left);
      right = right == null ? box.right : math.max(right, box.right);
    }
    return left == null || right == null ? null : (left: left, right: right);
  }

  // Outline -------------------------------------------------------------------

  /// Where the line from [center] toward [target] leaves [node]'s rounded card
  /// outline (exact RRect / capsule boundary intersection).
  Offset _boundary(Offset center, Offset target, MindMapNode node) {
    final delta = target - center;
    if (delta.distanceSquared < 0.01) return center;
    final size = scene.sizeOf(node);
    final hw = size.width / 2;
    final hh = size.height / 2;
    final rawRadius = MapNodeStyle.of(node, scene.levelOf(node)).spec.radius;
    final r = math.min(rawRadius, math.min(hw, hh));
    final dx = delta.dx.abs();
    final dy = delta.dy.abs();
    final ix = hw - r;
    final iy = hh - r;

    double? t;
    if (dx > 1e-6) {
      final tx = hw / dx;
      if (tx * dy <= iy) t = tx;
    }
    if (t == null && dy > 1e-6) {
      final ty = hh / dy;
      if (ty * dx <= ix) t = ty;
    }
    if (t == null) {
      if (r <= 1e-6) {
        final tx = dx < 1e-6 ? double.infinity : hw / dx;
        final ty = dy < 1e-6 ? double.infinity : hh / dy;
        t = math.min(tx, ty);
      } else {
        final a = dx * dx + dy * dy;
        final b = ix * dx + iy * dy;
        final c = ix * ix + iy * iy - r * r;
        final disc = math.max(0.0, b * b - a * c);
        t = (b + math.sqrt(disc)) / a;
      }
    }
    return Offset(
      center.dx + (delta.dx >= 0 ? 1 : -1) * dx * t,
      center.dy + (delta.dy >= 0 ? 1 : -1) * dy * t,
    );
  }
}
