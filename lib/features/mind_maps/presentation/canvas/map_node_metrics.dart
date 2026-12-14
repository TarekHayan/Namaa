import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../../domain/map_level_look.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';

/// How big an idea may get and how its text is set (by kind, not by level).
@immutable
final class MapNodeSpec {
  const MapNodeSpec({
    required this.kind,
    required this.titleSize,
    required this.titleWeight,
    required this.titleMaxLines,
    required this.lineHeight,
    required this.minWidth,
    required this.maxWidth,
    required this.minHeight,
    required this.radius,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.gap,
  });

  final MindMapNodeKind kind;
  final double titleSize;
  final FontWeight titleWeight;
  final int titleMaxLines;
  final double lineHeight;
  final double minWidth;
  final double maxWidth;
  final double minHeight;
  final double radius;
  final double horizontalPadding;
  final double verticalPadding;
  final double gap;

  /// The description's font size: three less than the title, at least 11.
  double get descriptionSize => titleSize - 3 < 11 ? 11 : titleSize - 3;
}

/// What is drawn for one idea: its kind, shape and spec.
final class MapNodeStyle {
  const MapNodeStyle._(this.level, this.shape, this.spec);

  factory MapNodeStyle.of(MindMapNode node, int level) {
    final m = switch (node.kind) {
      MindMapNodeKind.central => AppMapSizes.centralKind,
      MindMapNodeKind.mainIdea => AppMapSizes.mainIdeaKind,
      MindMapNodeKind.branch => AppMapSizes.branchKind,
      MindMapNodeKind.task => AppMapSizes.taskKind,
      MindMapNodeKind.note => AppMapSizes.noteKind,
    };
    final spec = MapNodeSpec(
      kind: node.kind,
      titleSize: m.titleSize,
      titleWeight: m.titleWeight,
      titleMaxLines: AppMapSizes.titleMaxLines,
      lineHeight: m.titleLineHeight,
      minWidth: m.width,
      maxWidth: m.width,
      minHeight: m.height,
      radius: m.radius,
      horizontalPadding: m.horizontalPadding,
      verticalPadding: m.verticalPadding,
      gap: m.gap,
    );
    return MapNodeStyle._(level, MapLevelLook.shapeOfKind(node.kind), spec);
  }

  final int level;
  final MapNodeShape shape;
  final MapNodeSpec spec;

  MindMapNodeKind get kind => spec.kind;
  bool get central => kind == MindMapNodeKind.central;
  bool get mainIdea => kind == MindMapNodeKind.mainIdea;
  bool get branch => kind == MindMapNodeKind.branch;
  bool get task => kind == MindMapNodeKind.task;
  bool get note => kind == MindMapNodeKind.note;
}

/// How an idea's text is set, and how big the idea is. The drawing, the hit
/// testing and the lines all use the sizes measured here, so they agree.
final class MapTextMetrics {
  const MapTextMetrics({
    required this.direction,
    required this.scaler,
    required this.titleStyle,
    required this.descriptionStyle,
    required this.subtitleStyle,
    required this.counterStyle,
  });

  final TextDirection direction;
  final TextScaler scaler;
  final TextStyle titleStyle;
  final TextStyle descriptionStyle;
  final TextStyle subtitleStyle;
  final TextStyle counterStyle;

  /// The descriptions show two lines at most.
  static const int descriptionLines = AppMapSizes.descriptionMaxLines;

  /// The text of one idea with the metrics of its kind.
  static MapTextMetrics forSize({
    required MapNodeSpec spec,
    required TextDirection direction,
    required TextScaler scaler,
    required Color color,
    required TextStyle base,
  }) => MapTextMetrics(
    direction: direction,
    scaler: scaler,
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
    subtitleStyle: base
        .merge(AppTypography.role(AppTextRole.captionStrong, color))
        .copyWith(
          fontSize: AppMapSizes.centralSubtitleSize,
          fontWeight: FontWeight.w600,
          height: 1.3,
        ),
    counterStyle: base
        .merge(AppTypography.role(AppTextRole.captionStrong, color))
        .copyWith(
          fontSize: AppMapSizes.counterFontSize,
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
  );

  /// How much larger than 100% the system text scale makes this idea's title.
  double textScaleFor(MapNodeSpec spec) {
    final scaled = scaler.scale(spec.titleSize);
    return math.max(1.0, scaled / spec.titleSize);
  }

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

  /// The size of [node] drawn in [style]; grows with text scale and optional
  /// description so text is never clipped at 200%.
  Size measure(
    MindMapNode node,
    MapNodeStyle style, {
    required bool hasMark,
    bool hasCounter = false,
    String counterText = '88/88',
    String? centralSubtitle,
  }) {
    final spec = style.spec;
    final scale = textScaleFor(spec);
    final width = spec.minWidth * scale;
    final padFactor = math.min(scale, 1.5);
    final padH = spec.horizontalPadding * padFactor;
    final padV = spec.verticalPadding * padFactor;
    final gap = spec.gap * padFactor;
    final description = node.description?.trim() ?? '';

    if (style.central) {
      final ringSize = AppMapSizes.centralRingSize * scale;
      final inner = math.max(20.0, width - padH * 2 - ringSize - gap);
      final titleH = _text(
        node.title,
        titleStyle,
        inner,
        maxLines: spec.titleMaxLines,
      ).height;
      final subH = _text(
        centralSubtitle ?? '88 of 88',
        subtitleStyle,
        inner,
        maxLines: 1,
      ).height;
      final bodyH = description.isEmpty
          ? 0.0
          : _text(
              description,
              descriptionStyle,
              inner,
              maxLines: descriptionLines,
            ).height;
      final contentH =
          titleH +
          AppMapSizes.centralSubtitleGap +
          subH +
          (bodyH > 0 ? AppMapSizes.descriptionGap + bodyH : 0);
      final height = math.max(spec.minHeight * scale, contentH + padV * 2);
      return Size(width, height);
    }

    final startPad = style.branch
        ? AppMapSizes.branchStartPadding * padFactor
        : padH;
    final endPad = padH;
    final markW = hasMark && (style.branch || style.task)
        ? AppMapSizes.statusCircle + gap
        : 0.0;
    final counterW = hasCounter && (style.mainIdea || style.branch)
        ? _text(counterText, counterStyle, double.infinity, maxLines: 1).width +
              AppMapSizes.counterHorizontalPadding * 2 +
              gap
        : 0.0;
    final inner = math.max(20.0, width - startPad - endPad - markW - counterW);
    final titleH = _text(
      node.title,
      titleStyle,
      inner,
      maxLines: spec.titleMaxLines,
    ).height;
    final bodyH = description.isEmpty
        ? 0.0
        : _text(
            description,
            descriptionStyle,
            inner,
            maxLines: descriptionLines,
          ).height;
    final contentH =
        titleH + (bodyH > 0 ? AppMapSizes.descriptionGap + bodyH : 0);
    final height = math.max(spec.minHeight * scale, contentH + padV * 2);
    return Size(width, height);
  }
}

/// The size an idea of [kind] has before it has a title, used to find a free
/// slot for quick add.
Size placeholderSizeForKind(MindMapNodeKind kind) => switch (kind) {
  MindMapNodeKind.central => Size(
    AppMapSizes.centralKind.width,
    AppMapSizes.centralKind.height,
  ),
  MindMapNodeKind.mainIdea => Size(
    AppMapSizes.mainIdeaKind.width,
    AppMapSizes.mainIdeaKind.height,
  ),
  MindMapNodeKind.branch => Size(
    AppMapSizes.branchKind.width,
    AppMapSizes.branchKind.height,
  ),
  MindMapNodeKind.task => Size(
    AppMapSizes.taskKind.width,
    AppMapSizes.taskKind.height,
  ),
  MindMapNodeKind.note => Size(
    AppMapSizes.noteKind.width,
    AppMapSizes.noteKind.height,
  ),
};

/// Kept for any caller still passing [MapSize]; returns branch card size.
Size placeholderSize(MapSize size) =>
    Size(AppMapSizes.branchKind.width, AppMapSizes.branchKind.height);
