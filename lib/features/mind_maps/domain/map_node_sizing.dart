import 'dart:math' as math;

import 'map_level_look.dart';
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

/// A text-free size estimate from the idea kind look, so the layout engine
/// stays pure and testable. Each kind has a fixed base width and grows in
/// height if a description is present.
abstract final class MapNodeSizing {
  static const double _padding = 14;
  static const double _glyphWidth = 0.56;
  static const double _lineHeight = 1.3;

  static MapNodeBox estimate(MindMapNode node, int level) {
    final look = MapLevelLook.forNodeKind(node.kind);
    final width = look.minWidth;
    final description = node.description?.trim() ?? '';
    if (description.isEmpty) {
      return MapNodeBox(width, look.minHeight);
    }
    final descSize = look.titleSize - 3 < 11 ? 11.0 : look.titleSize - 3;
    final descWidth = description.length * descSize * _glyphWidth;
    final inner = math.max(20.0, width - _padding * 2);
    final lines = math.min(2, math.max(1, (descWidth / inner).ceil()));
    final extraHeight = lines * descSize * _lineHeight + 4;
    return MapNodeBox(width, look.minHeight + extraHeight);
  }
}
