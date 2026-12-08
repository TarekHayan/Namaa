import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../map_icons.dart';

/// How an idea's text is set, and how big the idea is. The drawing, the hit
/// testing and the lines all use the sizes measured here, so they agree.
final class MapTextMetrics {
  const MapTextMetrics({
    required this.direction,
    required this.scaler,
    required this.titleStyle,
    required this.descriptionStyle,
  });

  final TextDirection direction;
  final TextScaler scaler;
  final TextStyle titleStyle;
  final TextStyle descriptionStyle;

  /// The descriptions show two lines at most.
  static const int descriptionLines = 2;

  /// A circle grows until its text fits inside this share of its width and
  /// height.
  static const double _circleTextShare = 0.72;
  static const int _circleAttempts = 24;
  static const double _circleGrowth = 1.12;

  /// The text of one idea with the metrics of its size.
  static MapTextMetrics forSize({
    required AppMapNodeMetrics spec,
    required TextDirection direction,
    required TextScaler scaler,
    required Color color,
    required TextStyle base,
  }) => MapTextMetrics(
    direction: direction,
    scaler: scaler,
    // The theme's text style is part of it, so the measured text is the text
    // that is drawn (the font family comes from the theme).
    titleStyle: base
        .merge(AppTypography.role(AppTextRole.bodyStrong, color))
        .copyWith(fontSize: spec.titleSize),
    descriptionStyle: base
        .merge(AppTypography.role(AppTextRole.label, color))
        .copyWith(fontSize: spec.descriptionSize),
  );

  Size _text(
    String text,
    TextStyle style,
    double maxWidth, {
    int? maxLines,
    TextDirection? override,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: override ?? AppTypography.directionFor(text, direction),
      textScaler: scaler,
      maxLines: maxLines,
    )..layout(maxWidth: maxWidth);
    final size = painter.size;
    painter.dispose();
    return size;
  }

  /// The size of [node] drawn with [spec]; [hasLink] and [hasMark] say which
  /// of its small marks take room beside the text.
  Size measure(
    MindMapNode node,
    AppMapNodeMetrics spec, {
    required bool central,
    required bool hasMark,
    required bool hasLink,
  }) {
    final description = node.description?.trim() ?? '';
    final shape = central
        ? MapNodeShape.roundedRectangle
        // TODO(T124): use MapLevelLook.effective(node, level).shape once the
        // canvas knows each node's level (MapLevelLook.levelsOf).
        : node.appearance.shape ?? MapNodeShape.roundedRectangle;
    final circle = !central && shape == MapNodeShape.circle;
    final hasIcon =
        !central && !circle && mapIconData(node.appearance.icon) != null;
    final extras =
        (hasMark ? AppMapSizes.statusMark + AppMapSizes.nodeGap : 0) +
        (hasIcon ? spec.iconSize + AppMapSizes.nodeGap : 0) +
        (hasLink ? AppMapSizes.linkMark + AppMapSizes.nodeGap : 0);
    if (circle) {
      var diameter = spec.circleDiameter;
      for (var i = 0; i < _circleAttempts; i++) {
        final width = diameter * _circleTextShare;
        final title = _text(node.title, titleStyle, width).height;
        final body = description.isEmpty
            ? 0.0
            : _text(
                description,
                descriptionStyle,
                width,
                maxLines: descriptionLines,
              ).height;
        final markHeight = hasMark ? AppMapSizes.statusMark : 0;
        if (title + body + markHeight <= diameter * _circleTextShare) break;
        diameter *= _circleGrowth;
      }
      return Size.square(diameter);
    }
    final inner = spec.maxWidth - spec.horizontalPadding * 2 - extras;
    final natural = math.max(
      _text(node.title, titleStyle, double.infinity).width,
      description.isEmpty
          ? 0.0
          : _text(description, descriptionStyle, double.infinity).width,
    );
    final textWidth = math.min(natural, inner);
    final title = _text(node.title, titleStyle, textWidth).height;
    final body = description.isEmpty
        ? 0.0
        : _text(
            description,
            descriptionStyle,
            textWidth,
            maxLines: descriptionLines,
          ).height;
    final width = textWidth + extras + spec.horizontalPadding * 2;
    final height = math.max(
      spec.minHeight,
      title + body + spec.verticalPadding * 2,
    );
    return Size(math.max(width, spec.horizontalPadding * 2 + extras), height);
  }
}

/// The size spec of an idea: the central idea has its own, the others follow
/// the appearance's node size.
AppMapNodeMetrics nodeSpec(MindMapNode node, {required bool central}) => central
    ? AppMapSizes.central
    : AppMapSizes.nodes[node.appearance.nodeSize.index];

/// The size an idea of [appearance] would have before it has a title, used to
/// find a free slot for a new idea.
Size placeholderSize(MapSize size) {
  final spec = AppMapSizes.nodes[size.index];
  return Size(spec.maxWidth, spec.minHeight);
}
