import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

import '../../application/map_repository.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import 'map_edge_routes.dart';
import 'map_scene.dart';

/// The dashed line from the parent to the spot a new idea is being typed for.
final class MapPlaceholderLine {
  const MapPlaceholderLine({required this.parentId, required this.to});
  final String parentId;

  /// The new idea's center, in the scene.
  final Offset to;
}

/// How much of a parent line is drawn while its idea comes or goes: [draw] is
/// the share of the line from the parent, [opacity] its strength.
final class MapEdgeMotion {
  const MapEdgeMotion({this.draw = 1, this.opacity = 1});

  final double draw;
  final double opacity;
}

/// The style of the line that leads to an idea of [kind]: a main idea and a
/// branch get a solid line and a task a dashed one (owner, 2026-12-11). A note
/// has no line: it is stuck beside its parent (owner, 2026-12-13). The
/// per-link style a link was saved with is ignored.
MapLinePattern mapLinePatternOfKind(MindMapNodeKind kind) => switch (kind) {
  MindMapNodeKind.task => MapLinePattern.dashed,
  _ => MapLinePattern.solid,
};

/// Paints the lines of the map: from each parent to its children in the map's
/// line style (curved, straight or elbow, routed by [MapEdgeRouter]), and the
/// dashed visual links.
final class MapEdgePainter extends CustomPainter {
  MapEdgePainter({
    required this.graph,
    required this.scene,
    required this.colors,
    required this.rtl,
    this.draggingId,
    this.highlightedLink,
    this.placeholder,
    this.motion = const {},
  });

  final MapGraph graph;
  final MapScene scene;
  final AppColors colors;
  final bool rtl;
  final String? draggingId;

  /// The id of the visual link to draw emphasized for a moment.
  final String? highlightedLink;
  final MapPlaceholderLine? placeholder;

  /// The lines of ideas that come or go, by the child idea's id.
  final Map<String, MapEdgeMotion> motion;

  @override
  void paint(Canvas canvas, Size size) {
    final nodes = {for (final node in scene.nodes) node.id: node};
    final settings = graph.map.settings;
    final router = MapEdgeRouter(
      graph: graph,
      scene: scene,
      layout: settings.layout,
      style: settings.lineStyle,
      rtl: rtl,
    );
    for (final slot in graph.parentSlots) {
      final from = nodes[slot.parentNodeId];
      final to = nodes[slot.childNodeId];
      if (from == null || to == null) continue;
      // A note is stuck beside its parent: no line.
      if (scene.notes.isAttached(slot.childNodeId)) continue;
      final faded = slot.childNodeId == draggingId;
      final moving = motion[slot.childNodeId];
      _stroke(
        canvas,
        router.parentLine(from, to).path,
        color: AppMapColors.resolve(slot.appearance.argb, colors),
        width: AppMapSizes.lineWidth,
        pattern: mapLinePatternOfKind(to.kind),
        opacity:
            (faded ? AppMapSizes.lineMutedOpacity : AppMapSizes.lineOpacity) *
            (moving?.opacity ?? 1),
        draw: moving?.draw ?? 1,
      );
    }
    for (final link in graph.sideLinks) {
      final from = nodes[link.firstNodeId];
      final to = nodes[link.secondNodeId];
      if (from == null || to == null) continue;
      final highlighted = link.id == highlightedLink;
      _stroke(
        canvas,
        router.sideLine(from, to),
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

  void _stroke(
    Canvas canvas,
    Path path, {
    required Color color,
    required double width,
    required MapLinePattern pattern,
    required double opacity,
    bool sideDash = false,
    double draw = 1,
  }) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (pattern == MapLinePattern.solid && draw >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    final (dash, gap) = sideDash
        ? (AppMapSizes.sideDash, AppMapSizes.sideGap)
        : pattern == MapLinePattern.dashed
        ? (AppMapSizes.dashedLine, AppMapSizes.dashedGap)
        : (AppMapSizes.dottedLine, AppMapSizes.dottedGap);
    for (final metric in path.computeMetrics()) {
      // Only the first [draw] of the line, from the parent, is drawn.
      final end = metric.length * draw.clamp(0.0, 1.0);
      if (pattern == MapLinePattern.solid) {
        if (end > 0) canvas.drawPath(metric.extractPath(0, end), paint);
        continue;
      }
      for (var at = 0.0; at < end; at += dash + gap) {
        canvas.drawPath(
          metric.extractPath(at, math.min(at + dash, end)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MapEdgePainter old) =>
      !identical(old.graph, graph) ||
      old.scene.content != scene.content ||
      old.colors != colors ||
      old.rtl != rtl ||
      old.draggingId != draggingId ||
      old.highlightedLink != highlightedLink ||
      old.motion != motion ||
      old.placeholder?.to != placeholder?.to ||
      old.placeholder?.parentId != placeholder?.parentId;
}

/// The page color of a canvas with the given background.
Color mapCanvasBackground(AppColors colors, MapCanvasPattern pattern) =>
    switch (pattern) {
      MapCanvasPattern.dots || MapCanvasPattern.plain => colors.surface,
      MapCanvasPattern.dark => colors.surfaceSecondary,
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
