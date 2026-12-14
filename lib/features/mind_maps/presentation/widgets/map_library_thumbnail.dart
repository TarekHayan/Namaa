import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';

import '../../application/map_repository.dart';
import '../../domain/map_graph.dart';
import '../../domain/map_layout.dart';
import '../../domain/map_level_look.dart';
import '../../domain/map_node_sizing.dart';
import '../../domain/map_note_attachments.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../canvas/map_color_family.dart';
import '../canvas/map_edge_painter.dart';

/// Cached, text-free miniature preview of a mind map's real arrangement,
/// shapes, lines, and family colours for the library grid.
final class MapLibraryThumbnail extends StatefulWidget {
  const MapLibraryThumbnail({
    super.key,
    required this.graph,
    required this.colors,
    required this.rtl,
  });

  final MapGraph? graph;
  final AppColors colors;
  final bool rtl;

  @override
  State<MapLibraryThumbnail> createState() => _MapLibraryThumbnailState();
}

class _MapLibraryThumbnailState extends State<MapLibraryThumbnail> {
  _ThumbScene? _scene;

  @override
  void initState() {
    super.initState();
    _rebuildScene();
  }

  @override
  void didUpdateWidget(MapLibraryThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.graph, widget.graph) ||
        oldWidget.rtl != widget.rtl ||
        oldWidget.colors != widget.colors) {
      _rebuildScene();
    }
  }

  void _rebuildScene() {
    final graph = widget.graph;
    _scene = graph == null
        ? null
        : _ThumbScene.build(graph, widget.colors, widget.rtl);
  }

  @override
  Widget build(BuildContext context) {
    final graph = widget.graph;
    final bg = graph == null
        ? widget.colors.surfaceSecondary
        : mapCanvasBackground(
            widget.colors,
            graph.map.settings.backgroundPattern,
          );

    return AspectRatio(
      aspectRatio: AppMapSizes.thumbAspect,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppMapSizes.thumbRadius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppMapSizes.thumbRadius),
            border: Border.all(color: widget.colors.border),
          ),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ThumbPainter(
                scene: _scene,
                colors: widget.colors,
                rtl: widget.rtl,
              ),
              isComplex: true,
            ),
          ),
        ),
      ),
    );
  }
}

final class _ThumbLine {
  const _ThumbLine({
    required this.from,
    required this.to,
    required this.color,
    required this.width,
  });

  final Offset from;
  final Offset to;
  final Color color;
  final double width;
}

final class _ThumbShape {
  const _ThumbShape({
    required this.rect,
    required this.kind,
    required this.color,
    required this.done,
  });

  final Rect rect;
  final MindMapNodeKind kind;
  final Color color;
  final bool done;
}

final class _ThumbScene {
  const _ThumbScene({
    required this.bounds,
    required this.lineStyle,
    required this.layout,
    required this.lines,
    required this.shapes,
  });

  final Rect bounds;
  final MapLineStyle lineStyle;
  final MapLayout layout;
  final List<_ThumbLine> lines;
  final List<_ThumbShape> shapes;

  factory _ThumbScene.build(MapGraph graph, AppColors colors, bool rtl) {
    final live = <String, MindMapNode>{
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    final notes = MapNoteAttachments.of(graph);
    final levels = MapLevelLook.levelsOf(graph);
    final family = MapColorFamily(graph, colors);
    final layout = graph.map.settings.autoArrange
        ? graph.map.settings.layout
        : MapLayout.freeform;
    final positions = MapLayoutEngine.place(
      graph,
      layout: layout,
      spacing: graph.map.settings.spacing,
      rtl: rtl,
    );

    final parentOf = <String, String>{};
    final hasWorkChildren = <String>{};
    final edgeSegments = <(MapPoint, MapPoint)>[];
    final obstacles = <(MapPoint, MapNodeBox)>[];
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      final child = live[slot.childNodeId];
      if (child == null || !live.containsKey(slot.parentNodeId)) continue;
      parentOf.putIfAbsent(slot.childNodeId, () => slot.parentNodeId);
      if (child.kind != MindMapNodeKind.note) {
        hasWorkChildren.add(slot.parentNodeId);
        final p = positions[slot.parentNodeId] ?? const MapPoint(0, 0);
        final c = positions[slot.childNodeId] ?? const MapPoint(0, 0);
        edgeSegments.add((p, c));
      }
    }

    final rects = <String, Rect>{};
    final shapes = <_ThumbShape>[];
    for (final node in live.values) {
      if (notes.isAttached(node.id)) continue;
      final center = positions[node.id] ?? MapPoint(node.x, node.y);
      final box = MapNodeSizing.estimate(node, levels[node.id] ?? 1);
      obstacles.add((center, box));
      final rect = Rect.fromCenter(
        center: Offset(center.x, center.y),
        width: box.width,
        height: box.height,
      );
      rects[node.id] = rect;
      shapes.add(
        _ThumbShape(
          rect: rect,
          kind: node.kind,
          color: family.of(node),
          done: node.status == MindMapNodeStatus.completed,
        ),
      );
    }

    for (final parent in live.values) {
      final attachedIds = notes.notesOf(parent.id);
      final parentRect = rects[parent.id];
      final parentCenter = positions[parent.id];
      if (attachedIds.isEmpty || parentRect == null || parentCenter == null) {
        continue;
      }
      final grandParentId = parentOf[parent.id];
      final noteBoxes = [
        for (final noteId in attachedIds)
          MapNodeSizing.estimate(live[noteId]!, 2),
      ];
      final placements = MapNoteAttachments.placeForParent(
        parentSize: MapNodeBox(parentRect.width, parentRect.height),
        parentCenter: parentCenter,
        grandParentCenter: grandParentId == null
            ? null
            : positions[grandParentId],
        notes: noteBoxes,
        layout: layout,
        rtl: rtl,
        hasChildren: hasWorkChildren.contains(parent.id),
        edges: edgeSegments,
        obstacles: obstacles,
      );
      for (var i = 0; i < attachedIds.length; i++) {
        final box = noteBoxes[i];
        obstacles.add((placements[i].center, box));
        final rect = Rect.fromCenter(
          center: Offset(placements[i].center.x, placements[i].center.y),
          width: box.width,
          height: box.height,
        );
        shapes.add(
          _ThumbShape(
            rect: rect,
            kind: MindMapNodeKind.note,
            color: colors.mapPalette.noteFill,
            done: false,
          ),
        );
      }
    }

    final lines = <_ThumbLine>[];
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted || notes.isAttached(slot.childNodeId)) continue;
      final parentRect = rects[slot.parentNodeId];
      final childRect = rects[slot.childNodeId];
      final child = live[slot.childNodeId];
      if (parentRect == null || childRect == null || child == null) continue;
      final level = levels[child.id] ?? 1;
      final strokeWidth = AppMapSizes.lineWidthForLevel(level);
      lines.add(
        _ThumbLine(
          from: _anchorToward(parentRect, childRect.center),
          to: _anchorToward(childRect, parentRect.center),
          color: family
              .of(child)
              .withValues(alpha: AppMapSizes.parentLineOpacity),
          width: strokeWidth,
        ),
      );
    }

    var bounds = shapes.isEmpty
        ? const Rect.fromLTWH(-120, -60, 240, 120)
        : shapes.first.rect;
    for (final shape in shapes.skip(1)) {
      bounds = bounds.expandToInclude(shape.rect);
    }

    return _ThumbScene(
      bounds: bounds,
      lineStyle: graph.map.settings.lineStyle,
      layout: layout,
      lines: lines,
      shapes: shapes,
    );
  }

  static Offset _anchorToward(Rect box, Offset target) {
    final center = box.center;
    final dx = target.dx - center.dx;
    final dy = target.dy - center.dy;
    if (dx == 0 && dy == 0) return center;
    final halfW = box.width / 2;
    final halfH = box.height / 2;
    final scaleX = dx == 0 ? double.infinity : halfW / dx.abs();
    final scaleY = dy == 0 ? double.infinity : halfH / dy.abs();
    final t = math.min(scaleX, scaleY);
    return Offset(center.dx + dx * t, center.dy + dy * t);
  }
}

final class _ThumbPainter extends CustomPainter {
  const _ThumbPainter({
    required this.scene,
    required this.colors,
    required this.rtl,
  });

  final _ThumbScene? scene;
  final AppColors colors;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final data = scene;
    if (data == null || data.shapes.isEmpty) {
      _paintPlaceholder(canvas, size);
      return;
    }

    final pad = 10.0;
    final availW = math.max(1.0, size.width - pad * 2);
    final availH = math.max(1.0, size.height - pad * 2);
    final b = data.bounds;
    final bw = math.max(1.0, b.width);
    final bh = math.max(1.0, b.height);
    final maxScale =
        AppMapSizes.thumbMaxScale *
        (size.width / AppMapSizes.thumbReferenceWidth);
    final scale = math.min(maxScale, math.min(availW / bw, availH / bh));

    final tx = size.width / 2 - b.center.dx * scale;
    final ty = size.height / 2 - b.center.dy * scale;

    canvas.save();
    canvas.translate(tx, ty);
    canvas.scale(scale);

    for (final line in data.lines) {
      final paint = Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(line.width, 1.1 / scale)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final path = _linePath(line.from, line.to, data.lineStyle, data.layout);
      canvas.drawPath(path, paint);
    }

    for (final shape in data.shapes) {
      _paintShape(canvas, shape, scale);
    }

    canvas.restore();
  }

  Path _linePath(Offset a, Offset b, MapLineStyle shape, MapLayout layout) {
    final path = Path()..moveTo(a.dx, a.dy);
    if (shape == MapLineStyle.straight) {
      return path..lineTo(b.dx, b.dy);
    }
    final horizontal =
        layout == MapLayout.horizontal ||
        (layout != MapLayout.vertical &&
            layout != MapLayout.tree &&
            (b.dx - a.dx).abs() >= (b.dy - a.dy).abs());
    if (shape == MapLineStyle.elbow) {
      if (horizontal) {
        final midX = (a.dx + b.dx) / 2;
        return path
          ..lineTo(midX, a.dy)
          ..lineTo(midX, b.dy)
          ..lineTo(b.dx, b.dy);
      } else {
        final midY = (a.dy + b.dy) / 2;
        return path
          ..lineTo(a.dx, midY)
          ..lineTo(b.dx, midY)
          ..lineTo(b.dx, b.dy);
      }
    }
    if (horizontal) {
      final midX = (a.dx + b.dx) / 2;
      return path..cubicTo(midX, a.dy, midX, b.dy, b.dx, b.dy);
    }
    final midY = (a.dy + b.dy) / 2;
    return path..cubicTo(a.dx, midY, b.dx, midY, b.dx, b.dy);
  }

  void _paintShape(Canvas canvas, _ThumbShape shape, double scale) {
    final rect = shape.rect;
    final strokeW = math.max(1.5, 1.0 / scale);
    switch (shape.kind) {
      case MindMapNodeKind.central:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(28));
        canvas.drawRRect(rr, Paint()..color = shape.color);
      case MindMapNodeKind.mainIdea:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(16));
        canvas.drawRRect(
          rr,
          Paint()..color = shape.color.withValues(alpha: 0.24),
        );
        canvas.drawRRect(
          rr,
          Paint()
            ..color = shape.color.withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, 1.2 / scale),
        );
      case MindMapNodeKind.branch:
        final rr = RRect.fromRectAndRadius(
          rect,
          Radius.circular(rect.height / 2),
        );
        canvas.drawRRect(rr, Paint()..color = colors.surface);
        canvas.drawRRect(
          rr,
          Paint()
            ..color = colors.borderStrong
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW,
        );
        final barW = math.min(10.0, rect.width * 0.12);
        final barRect = rtl
            ? Rect.fromLTWH(
                rect.right - barW - 10,
                rect.top + 8,
                barW,
                rect.height - 16,
              )
            : Rect.fromLTWH(
                rect.left + 10,
                rect.top + 8,
                barW,
                rect.height - 16,
              );
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect, Radius.circular(barW / 2)),
          Paint()..color = shape.color,
        );
      case MindMapNodeKind.task:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
        canvas.drawRRect(rr, Paint()..color = colors.surface);
        canvas.drawRRect(
          rr,
          Paint()
            ..color = colors.border
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW,
        );
        final dotR = math.min(10.0, rect.height * 0.22);
        final dotCenter = Offset(
          rtl ? rect.right - dotR - 12 : rect.left + dotR + 12,
          rect.center.dy,
        );
        canvas.drawCircle(
          dotCenter,
          dotR,
          shape.done
              ? (Paint()..color = shape.color)
              : (Paint()
                  ..color = shape.color
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = strokeW),
        );
      case MindMapNodeKind.note:
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(16));
        canvas.drawRRect(rr, Paint()..color = colors.mapPalette.noteFill);
        canvas.drawRRect(
          rr,
          Paint()
            ..color = colors.mapPalette.noteBorder
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW,
        );
    }
  }

  void _paintPlaceholder(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final linePaint = Paint()
      ..color = colors.borderStrong
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, c + const Offset(-38, -16), linePaint);
    canvas.drawLine(c, c + const Offset(-38, 16), linePaint);
    canvas.drawLine(c, c + const Offset(38, 0), linePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 32, height: 16),
        const Radius.circular(6),
      ),
      Paint()..color = colors.primary,
    );
    for (final entry in [
      (c + const Offset(-38, -16), colors.mapNodes[AppMapColors.blue]),
      (c + const Offset(-38, 16), colors.mapNodes[AppMapColors.purple]),
      (c + const Offset(38, 0), colors.mapNodes[AppMapColors.green]),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: entry.$1, width: 22, height: 10),
          const Radius.circular(4),
        ),
        Paint()..color = entry.$2.withValues(alpha: 0.72),
      );
    }
  }

  @override
  bool shouldRepaint(_ThumbPainter old) =>
      old.scene != scene || old.colors != colors || old.rtl != rtl;
}
