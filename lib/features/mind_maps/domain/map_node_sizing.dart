import 'dart:math' as math;

import 'map_level_look.dart';
import 'mind_map.dart';
import 'mind_map_node.dart';

/// The width and height an idea takes on the canvas.
final class MapNodeBox {
  const MapNodeBox(this.width, this.height);

  final double width;
  final double height;
}

/// Tells the layout how big an idea is. The canvas passes its real text
/// measurement; [MapNodeSizing.estimate] is the pure default.
typedef MapNodeSizeOf = MapNodeBox Function(MindMapNode node, int level);

/// A text-free size estimate from the level look, so the layout engine stays
/// pure and testable. Long titles grow the idea within its level's maximum
/// width, then wrap up to the title line limit.
abstract final class MapNodeSizing {
  static const double _padding = 14;
  static const double _glyphWidth = 0.56;
  static const double _lineHeight = 1.35;

  static MapNodeBox estimate(MindMapNode node, int level) {
    final effective = MapLevelLook.effective(node, level);
    final look = effective.look;
    final text = node.title.trim().length * look.titleSize * _glyphWidth;
    switch (effective.shape) {
      case MapNodeShape.circle:
      case MapNodeShape.square:
      case MapNodeShape.ellipse:
      case MapNodeShape.diamond:
      case MapNodeShape.hexagon:
        final (low, high) = look.squareRange;
        final side = (text * 0.6 + _padding * 2).clamp(low, high).toDouble();
        return MapNodeBox(side, side);
      case MapNodeShape.rectangle:
      case MapNodeShape.roundedRectangle:
      case MapNodeShape.pill:
      case MapNodeShape.glass:
        final width = (text + _padding * 2)
            .clamp(look.minWidth, look.maxWidth)
            .toDouble();
        final lines = math.min(
          look.titleMaxLines,
          math.max(1, (text / (width - _padding * 2)).ceil()),
        );
        final height = math.max(
          look.minHeight,
          lines * look.titleSize * _lineHeight + 16,
        );
        return MapNodeBox(width, height);
    }
  }
}
