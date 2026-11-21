import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

import '../../application/map_repository.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import 'map_scene.dart';

/// The dashed line from the parent to the spot a new idea is being typed for.
final class MapPlaceholderLine {
  const MapPlaceholderLine({required this.parentId, required this.to});
  final String parentId;

  /// The new idea's center, in the scene.
  final Offset to;
}

/// Paints the lines of the map: a curve from each parent to its children in
/// the style of the arrangement, and the dashed visual links.
final class MapEdgePainter extends CustomPainter {
  MapEdgePainter({
    required this.graph,
    required this.scene,
    required this.colors,
    required this.rtl,
    this.draggingId,
    this.highlightedLink,
    this.placeholder,
  });

  final MapGraph graph;
  final MapScene scene;
  final AppColors colors;
  final bool rtl;
  final String? draggingId;

  /// The id of the visual link to draw emphasized for a moment.
  final String? highlightedLink;
  final MapPlaceholderLine? placeholder;

  @override
  void paint(Canvas canvas, Size size) {
    final nodes = {for (final node in scene.nodes) node.id: node};
    final layout = graph.map.settings.layout;
    for (final slot in graph.parentSlots) {
      final from = nodes[slot.parentNodeId];
      final to = nodes[slot.childNodeId];
      if (from == null || to == null) continue;
      final faded = slot.childNodeId == draggingId;
      _stroke(
        canvas,
        _curve(from, to, layout, side: false),
        color: AppMapColors.resolve(slot.appearance.argb, colors.brightness),
        width: slot.appearance.width,
        pattern: slot.appearance.pattern,
        opacity: faded ? AppMapSizes.lineMutedOpacity : AppMapSizes.lineOpacity,
      );
    }
    for (final link in graph.sideLinks) {
      final from = nodes[link.firstNodeId];
      final to = nodes[link.secondNodeId];
      if (from == null || to == null) continue;
      final highlighted = link.id == highlightedLink;
      _stroke(
        canvas,
        _curve(from, to, layout, side: true),
        color: highlighted ? colors.primary : colors.textMuted,
        width: highlighted
            ? AppMapSizes.sideLineHighlight
            : AppMapSizes.sideLineWidth,
        pattern: MapLinePattern.dashed,
        opacity: highlighted ? 1 : AppMapSizes.sideLineOpacity,
        sideDash: true,
      );
    }
    final pending = placeholder;
    final parent = pending == null ? null : nodes[pending.parentId];
    if (pending != null && parent != null) {
      final start = scene.center(parent);
      _stroke(
        canvas,
        Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(pending.to.dx, pending.to.dy),
        color: colors.primary,
        width: AppMapSizes.dropOutline,
        pattern: MapLinePattern.dashed,
        opacity: AppMapSizes.sideLineOpacity,
      );
    }
  }

  Path _curve(
    MindMapNode from,
    MindMapNode to,
    MapLayout layout, {
    required bool side,
  }) {
    final fromCenter = scene.center(from);
    final toCenter = scene.center(to);
    final start = _boundary(fromCenter, toCenter, from);
    final end = _boundary(toCenter, fromCenter, to);
    final path = Path()..moveTo(start.dx, start.dy);
    if (side) {
      final control = Offset(
        (start.dx + end.dx) / 2 + AppMapSizes.sideBow * (rtl ? 1 : -1),
        (start.dy + end.dy) / 2,
      );
      return path..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    }
    switch (layout) {
      case MapLayout.horizontal:
        final mid = (start.dx + end.dx) / 2;
        path.cubicTo(mid, start.dy, mid, end.dy, end.dx, end.dy);
      case MapLayout.tree:
      case MapLayout.vertical:
        final mid = (start.dy + end.dy) / 2;
        path.cubicTo(start.dx, mid, end.dx, mid, end.dx, end.dy);
      case MapLayout.radial:
      case MapLayout.freeform:
        final control = Offset(
          (start.dx + end.dx) / 2 - (end.dy - start.dy) * _bend,
          (start.dy + end.dy) / 2 + (end.dx - start.dx) * _bend,
        );
        path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    }
    return path;
  }

  /// How much the quiet curves of the radial and free arrangements bend.
  static const double _bend = 0.12;

  void _stroke(
    Canvas canvas,
    Path path, {
    required Color color,
    required double width,
    required MapLinePattern pattern,
    required double opacity,
    bool sideDash = false,
  }) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (pattern == MapLinePattern.solid) {
      canvas.drawPath(path, paint);
      return;
    }
    final (dash, gap) = sideDash
        ? (AppMapSizes.sideDash, AppMapSizes.sideGap)
        : pattern == MapLinePattern.dashed
        ? (AppMapSizes.dashedLine, AppMapSizes.dashedGap)
        : (AppMapSizes.dottedLine, AppMapSizes.dottedGap);
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += dash + gap) {
        canvas.drawPath(
          metric.extractPath(at, math.min(at + dash, metric.length)),
          paint,
        );
      }
    }
  }

  /// Where the line from [center] toward [target] leaves [node]'s outline.
  Offset _boundary(Offset center, Offset target, MindMapNode node) {
    final delta = target - center;
    if (delta.distanceSquared < 0.01) return center;
    final size = scene.sizeOf(node);
    final hw = size.width / 2;
    final hh = size.height / 2;
    final shape = node.appearance.shape;
    if (node.kind != MindMapNodeKind.central &&
        (shape == MapNodeShape.circle || shape == MapNodeShape.ellipse)) {
      final ratio = math.sqrt(
        delta.dx * delta.dx / (hw * hw) + delta.dy * delta.dy / (hh * hh),
      );
      return center + delta / ratio;
    }
    final factor = math.min(
      delta.dx.abs() < 0.001 ? double.infinity : hw / delta.dx.abs(),
      delta.dy.abs() < 0.001 ? double.infinity : hh / delta.dy.abs(),
    );
    return center + delta * factor;
  }

  @override
  bool shouldRepaint(covariant MapEdgePainter old) =>
      !identical(old.graph, graph) ||
      old.scene.content != scene.content ||
      old.colors != colors ||
      old.draggingId != draggingId ||
      old.highlightedLink != highlightedLink ||
      old.placeholder?.to != placeholder?.to ||
      old.placeholder?.parentId != placeholder?.parentId;
}

/// The page color of a canvas with the given background.
Color mapCanvasBackground(AppColors colors, MapCanvasPattern pattern) =>
    switch (pattern) {
      MapCanvasPattern.dots || MapCanvasPattern.plain => colors.surface,
      MapCanvasPattern.dark => AppColors.dark.surfaceSecondary,
      _ => colors.background,
    };

/// The dots or grid behind the map, fixed to the viewport.
final class MapPatternPainter extends CustomPainter {
  const MapPatternPainter({
    required this.pattern,
    required this.color,
    this.gap = AppMapSizes.patternGap,
  });

  final MapCanvasPattern pattern;
  final Color color;

  /// The distance between dots or grid lines.
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    if (pattern == MapCanvasPattern.plain || pattern == MapCanvasPattern.dark) {
      return;
    }
    final paint = Paint()..color = color;
    if (pattern == MapCanvasPattern.grid) {
      paint.strokeWidth = AppMapSizes.patternDot;
      for (var x = gap; x < size.width; x += gap) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = gap; y < size.height; y += gap) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
      return;
    }
    for (var x = gap / 2; x < size.width; x += gap) {
      for (var y = gap / 2; y < size.height; y += gap) {
        canvas.drawCircle(Offset(x, y), AppMapSizes.patternDot, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MapPatternPainter old) =>
      old.color != color || old.pattern != pattern || old.gap != gap;
}
