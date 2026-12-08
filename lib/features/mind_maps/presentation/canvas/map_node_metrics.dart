import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../../domain/map_level_look.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../map_icons.dart';

/// How big an idea may get and how its text is set: the spec of an idea that
/// follows its level (from the level look), or of one with a chosen shape
/// (from its small, medium or large size).
@immutable
final class MapNodeSpec {
  const MapNodeSpec({
    required this.titleSize,
    required this.titleWeight,
    required this.titleMaxLines,
    required this.lineHeight,
    required this.minWidth,
    required this.maxWidth,
    required this.minHeight,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.iconSize,
    required this.roundMin,
    required this.roundMax,
  });

  final double titleSize;

  /// Null keeps the theme's strong body weight.
  final FontWeight? titleWeight;

  /// Null lets a title wrap without a limit.
  final int? titleMaxLines;
  final double? lineHeight;
  final double minWidth;
  final double maxWidth;
  final double minHeight;
  final double horizontalPadding;
  final double verticalPadding;
  final double iconSize;

  /// The side a circle or square starts at, and the largest it grows to
  /// (null: no limit).
  final double roundMin;
  final double? roundMax;

  /// The description's font size: three less than the title, at least 11.
  double get descriptionSize => titleSize - 3 < 11 ? 11 : titleSize - 3;
}

/// What is drawn for one idea: its level, the shape it is drawn in (the
/// stored shape or its level's), whether it follows its level, and its spec.
final class MapNodeStyle {
  const MapNodeStyle._(this.level, this.shape, this.followsLevel, this.spec);

  factory MapNodeStyle.of(MindMapNode node, int level) {
    final look = MapLevelLook.effective(node, level);
    final MapNodeSpec spec;
    if (look.followsLevel) {
      final base = look.look;
      spec = MapNodeSpec(
        titleSize: base.titleSize,
        titleWeight: AppMapLevelLooks.titleWeight(level),
        titleMaxLines: base.titleMaxLines,
        lineHeight: AppMapLevelLooks.lineHeight(level),
        minWidth: base.minWidth,
        maxWidth: base.maxWidth,
        minHeight: base.minHeight,
        horizontalPadding: AppMapLevelLooks.horizontalPadding,
        verticalPadding: AppMapLevelLooks.verticalPadding(level),
        iconSize: AppMapLevelLooks.iconSize(level),
        roundMin: base.squareRange.$1,
        roundMax: base.squareRange.$2,
      );
    } else {
      final sized = level <= 0
          ? AppMapSizes.central
          : AppMapSizes.nodes[node.appearance.nodeSize.index];
      spec = MapNodeSpec(
        titleSize: sized.titleSize,
        titleWeight: null,
        titleMaxLines: null,
        lineHeight: null,
        minWidth: 0,
        maxWidth: sized.maxWidth,
        minHeight: sized.minHeight,
        horizontalPadding: sized.horizontalPadding,
        verticalPadding: sized.verticalPadding,
        iconSize: sized.iconSize,
        roundMin: sized.circleDiameter,
        roundMax: null,
      );
    }
    return MapNodeStyle._(
      level,
      drawnShape(look.shape),
      look.followsLevel,
      spec,
    );
  }

  final int level;
  final MapNodeShape shape;
  final bool followsLevel;
  final MapNodeSpec spec;

  bool get central => level <= 0;

  /// A circle or a square: their marks sit in a small row above the title.
  bool get round =>
      shape == MapNodeShape.circle || shape == MapNodeShape.square;

  /// The shapes older maps stored and the picker no longer offers draw as the
  /// shape they stood for.
  static MapNodeShape drawnShape(MapNodeShape stored) => switch (stored) {
    MapNodeShape.ellipse => MapNodeShape.circle,
    MapNodeShape.diamond ||
    MapNodeShape.hexagon => MapNodeShape.roundedRectangle,
    _ => stored,
  };
}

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

  /// The text of one idea with the metrics of its size.
  static MapTextMetrics forSize({
    required MapNodeSpec spec,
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
        .copyWith(
          fontSize: spec.titleSize,
          fontWeight: spec.titleWeight,
          height: spec.lineHeight,
        ),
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
      ellipsis: maxLines == null ? null : '…',
    )..layout(maxWidth: maxWidth);
    final size = painter.size;
    painter.dispose();
    return size;
  }

  /// The size of [node] drawn in [style]; [hasLink] and [hasMark] say which
  /// of its small marks take room beside (or above) the text.
  Size measure(
    MindMapNode node,
    MapNodeStyle style, {
    required bool hasMark,
    required bool hasLink,
  }) {
    final spec = style.spec;
    final central = style.central;
    final description = central ? '' : node.description?.trim() ?? '';
    final hasMarkNow = hasMark && !central;
    final hasLinkNow = hasLink && !central;
    final hasIcon = !central && mapIconData(node.appearance.icon) != null;
    if (style.round) {
      return Size.square(
        _roundSide(
          node.title,
          description,
          style,
          hasRow: hasMarkNow || hasIcon || hasLinkNow,
        ),
      );
    }
    final extras =
        (hasMarkNow ? AppMapSizes.statusMark + AppMapSizes.nodeGap : 0) +
        (hasIcon ? spec.iconSize + AppMapSizes.nodeGap : 0) +
        (hasLinkNow ? AppMapSizes.linkMark + AppMapSizes.nodeGap : 0);
    final inner = math.max(
      0.0,
      spec.maxWidth - spec.horizontalPadding * 2 - extras,
    );
    final natural = math.max(
      _text(node.title, titleStyle, double.infinity).width,
      description.isEmpty
          ? 0.0
          : _text(description, descriptionStyle, double.infinity).width,
    );
    final textWidth = math.min(natural, inner);
    final title = _text(
      node.title,
      titleStyle,
      textWidth,
      maxLines: spec.titleMaxLines,
    ).height;
    final body = description.isEmpty
        ? 0.0
        : _text(
            description,
            descriptionStyle,
            textWidth,
            maxLines: descriptionLines,
          ).height;
    final width = math.max(
      spec.minWidth,
      textWidth + extras + spec.horizontalPadding * 2,
    );
    final height = math.max(
      spec.minHeight,
      title + body + spec.verticalPadding * 2,
    );
    return Size(width, height);
  }

  /// A circle or square grows until its text fits, up to its largest side;
  /// past that the title ellipsizes at the line limit.
  double _roundSide(
    String title,
    String description,
    MapNodeStyle style, {
    required bool hasRow,
  }) {
    final spec = style.spec;
    final share = style.shape == MapNodeShape.square
        ? AppMapLevelLooks.squareTextShare
        : AppMapLevelLooks.circleTextShare;
    final rowHeight = hasRow
        ? AppMapSizes.statusMark + AppMapLevelLooks.roundRowBottom
        : 0.0;
    var side = spec.roundMin;
    for (var i = 0; i < AppMapLevelLooks.growthAttempts; i++) {
      final max = spec.roundMax;
      if (max != null && side >= max) return max;
      final width = side * share;
      final text = _text(title, titleStyle, width).height;
      final body = description.isEmpty
          ? 0.0
          : _text(
              description,
              descriptionStyle,
              width,
              maxLines: descriptionLines,
            ).height;
      if (text + body + rowHeight <= side * share) break;
      side *= AppMapLevelLooks.growth;
    }
    final max = spec.roundMax;
    return max == null ? side : math.min(side, max);
  }
}

/// The size an idea of [size] would have before it has a title, used to find
/// a free slot for a new idea.
Size placeholderSize(MapSize size) {
  final spec = AppMapSizes.nodes[size.index];
  return Size(spec.maxWidth, spec.minHeight);
}
