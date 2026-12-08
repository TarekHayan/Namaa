import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_swatch_picker.dart';

import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../canvas/map_node_metrics.dart';
import '../canvas/map_node_view.dart';
import '../map_icons.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';

/// The ten idea colors as a swatch picker; [argb] is what is saved (an old or
/// unknown color marks nothing as chosen unless it stands for a swatch).
class MapColorPicker extends StatelessWidget {
  const MapColorPicker({
    super.key,
    required this.strings,
    required this.argb,
    required this.onChanged,
    this.keyPrefix = 'mind_map_color',
  });

  final MindMapsStrings strings;
  final int argb;
  final ValueChanged<int> onChanged;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppSwatchPicker(
      selectedIndex: AppMapColors.indexOf(argb),
      onChanged: (index) => onChanged(AppMapColors.storedArgb(index)),
      swatches: [
        for (var i = 0; i < colors.mapNodes.length; i++)
          AppSwatch(
            key: ValueKey('${keyPrefix}_$i'),
            color: colors.mapNodes[i],
            label: strings.colorName(i),
          ),
      ],
    );
  }
}

/// The shapes as small outlined chips with a sample of the shape: «حسب المستوى»
/// first (selected while the idea has no shape of its own), then the six
/// shapes. [shape] is null while the idea follows its level.
class MapShapePicker extends StatelessWidget {
  const MapShapePicker({
    super.key,
    required this.strings,
    required this.shape,
    required this.onChanged,
  });

  final MindMapsStrings strings;
  final MapNodeShape? shape;

  /// Called with the chosen shape, or null for «حسب المستوى».
  final ValueChanged<MapNodeShape?> onChanged;

  static const List<MapNodeShape> shapes = [
    MapNodeShape.roundedRectangle,
    MapNodeShape.rectangle,
    MapNodeShape.square,
    MapNodeShape.circle,
    MapNodeShape.pill,
    MapNodeShape.glass,
  ];

  static const Key levelDefaultKey = ValueKey('mind_map_shape_level_default');

  @override
  Widget build(BuildContext context) {
    final stored = shape == null ? null : MapNodeStyle.drawnShape(shape!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShapeChoice(
          choiceKey: levelDefaultKey,
          label: strings.shapeLevelDefault,
          subtitle: strings.shapeLevelDefaultSub,
          sample: null,
          selected: shape == null,
          onTap: () => onChanged(null),
        ),
        const SizedBox(height: AppSpacing.s2),
        Wrap(
          spacing: AppSpacing.s2,
          runSpacing: AppSpacing.s2,
          children: [
            for (final option in shapes)
              _ShapeChoice(
                choiceKey: ValueKey('mind_map_shape_${option.name}'),
                label: strings.shapeName(option),
                sample: option,
                selected: option == stored,
                onTap: () => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}

class _ShapeChoice extends StatelessWidget {
  const _ShapeChoice({
    required this.choiceKey,
    required this.label,
    required this.sample,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final Key choiceKey;
  final String label;
  final String? subtitle;

  /// The shape drawn small in the chip; null for «حسب المستوى», which draws
  /// the three level looks instead.
  final MapNodeShape? sample;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = selected ? colors.accentText : colors.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      label: subtitle == null ? label : '$label. $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: choiceKey,
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s2,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : null,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: selected ? colors.primary : colors.borderStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sample == null) _levelSamples(ink) else _sample(sample!, ink),
              const SizedBox(width: AppSpacing.s2),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.role(AppTextRole.captionStrong, ink),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: AppTypography.role(
                          AppTextRole.caption,
                          colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The three level shapes side by side: circle, rectangle and pill.
  Widget _levelSamples(Color ink) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final shape in const [
        MapNodeShape.circle,
        MapNodeShape.rectangle,
        MapNodeShape.pill,
      ]) ...[
        _sample(shape, ink),
        if (shape != MapNodeShape.pill)
          const SizedBox(width: AppMapSizes.sampleGap),
      ],
    ],
  );

  Widget _sample(MapNodeShape shape, Color ink) => Container(
    width: shape == MapNodeShape.circle || shape == MapNodeShape.square
        ? AppMapSizes.shapeSampleHeight
        : AppMapSizes.shapeSample,
    height: AppMapSizes.shapeSampleHeight,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(switch (shape) {
        MapNodeShape.rectangle => AppMapSizes.sampleRectangleRadius,
        MapNodeShape.square => AppMapSizes.sampleSquareRadius,
        MapNodeShape.circle || MapNodeShape.pill => AppRadii.full,
        _ => AppMapSizes.rectangleRadius,
      }),
      border: Border.all(
        color: ink,
        width: shape == MapNodeShape.glass
            ? AppMapSizes.glassOutline
            : AppMapSizes.nodeOutline,
      ),
    ),
  );
}

/// Small, medium and large as a segmented control.
class MapSizePicker extends StatelessWidget {
  const MapSizePicker({
    super.key,
    required this.strings,
    required this.size,
    required this.onChanged,
  });

  final MindMapsStrings strings;
  final MapSize size;
  final ValueChanged<MapSize> onChanged;

  @override
  Widget build(BuildContext context) => AppSegmentedControl(
    selectedIndex: size.index,
    onChanged: (index) => onChanged(MapSize.values[index]),
    segments: [
      for (final value in MapSize.values)
        AppSegment(
          key: ValueKey('mind_map_size_${value.name}'),
          label: strings.sizeName(value),
        ),
    ],
  );
}

/// The sixteen icons and «بدون» as a grid of square choices.
class MapIconPicker extends StatelessWidget {
  const MapIconPicker({
    super.key,
    required this.strings,
    required this.icon,
    required this.onChanged,
  });

  final MindMapsStrings strings;
  final String icon;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final current = canonicalMapIcon(icon);
    Widget choice(String id) {
      final selected = id == current;
      final glyph = mapIconData(id);
      return Semantics(
        button: true,
        selected: selected,
        label: strings.iconName(id),
        excludeSemantics: true,
        onTap: () => onChanged(id),
        child: InkWell(
          key: ValueKey('mind_map_icon_$id'),
          onTap: () => onChanged(id),
          borderRadius: AppRadii.mdAll,
          child: Container(
            width: AppMapSizes.iconChoice,
            height: AppMapSizes.iconChoice,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.accentSoft : colors.surfaceSecondary,
              borderRadius: AppRadii.mdAll,
              border: Border.all(
                color: selected ? colors.primary : colors.border,
                width: selected ? AppSizes.outline : 1,
              ),
            ),
            child: glyph == null
                ? Text(
                    strings.iconNone,
                    textAlign: TextAlign.center,
                    style: AppTypography.role(
                      AppTextRole.captionStrong,
                      colors.textSecondary,
                    ),
                  )
                : Icon(
                    glyph,
                    size: AppSizes.iconMd,
                    color: selected ? colors.accentText : colors.textSecondary,
                  ),
          ),
        ),
      );
    }

    return Wrap(
      spacing: AppSpacing.s1,
      runSpacing: AppSpacing.s1,
      children: [
        choice(mapIconNone),
        for (final id in kMapIconChoices) choice(id),
      ],
    );
  }
}

/// The three line shapes of a map as small cards, each with a tiny preview of
/// a parent and two children, and the hint that the choice restyles every line.
class MapLineStylePicker extends StatelessWidget {
  const MapLineStylePicker({
    super.key,
    required this.strings,
    required this.style,
    required this.onChanged,
  });

  final MindMapsStrings strings;
  final MapLineStyle style;
  final ValueChanged<MapLineStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final option in MapLineStyle.values) ...[
              if (option != MapLineStyle.values.first)
                const SizedBox(width: AppSpacing.s2),
              Expanded(child: _choice(colors, option)),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        Text(
          strings.lineShapeHint,
          style: AppTypography.role(AppTextRole.caption, colors.textSecondary),
        ),
      ],
    );
  }

  Widget _choice(AppColors colors, MapLineStyle option) {
    final selected = option == style;
    final ink = selected ? colors.primary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: selected,
      label: '${strings.lineShape}: ${strings.lineShapeName(option)}',
      excludeSemantics: true,
      onTap: () => onChanged(option),
      child: InkWell(
        key: ValueKey('mind_map_line_shape_${option.name}'),
        onTap: () => onChanged(option),
        borderRadius: AppRadii.mdAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.all(AppSpacing.s1),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : null,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: selected ? colors.primary : colors.borderStrong,
              width: selected ? AppSizes.outline : 1,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: AppMapSizes.lineShapePreviewHeight,
                width: double.infinity,
                child: CustomPaint(
                  painter: _LineShapePreviewPainter(option, ink),
                ),
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                strings.lineShapeName(option),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.role(
                  selected ? AppTextRole.captionStrong : AppTextRole.caption,
                  colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A parent dot with two child dots and the two lines in one line shape.
class _LineShapePreviewPainter extends CustomPainter {
  const _LineShapePreviewPainter(this.style, this.color);

  final MapLineStyle style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = AppMapSizes.sampleDot;
    final from = Offset(inset * 2, size.height / 2);
    final targets = [
      Offset(size.width - inset * 2, size.height * 0.2),
      Offset(size.width - inset * 2, size.height * 0.8),
    ];
    final line = Paint()
      ..color = color
      ..strokeWidth = AppMapSizes.diagramLine * 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final to in targets) {
      final path = Path()..moveTo(from.dx, from.dy);
      switch (style) {
        case MapLineStyle.curved:
          final mid = (from.dx + to.dx) / 2;
          path.cubicTo(mid, from.dy, mid, to.dy, to.dx, to.dy);
        case MapLineStyle.straight:
          path.lineTo(to.dx, to.dy);
        case MapLineStyle.elbow:
          final mid = (from.dx + to.dx) / 2;
          path
            ..lineTo(mid, from.dy)
            ..lineTo(mid, to.dy)
            ..lineTo(to.dx, to.dy);
      }
      canvas.drawPath(path, line);
    }
    final dot = Paint()..color = color;
    canvas.drawCircle(from, AppMapSizes.diagramRoot * 1.5, dot);
    for (final to in targets) {
      canvas.drawCircle(to, AppMapSizes.diagramDot * 1.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _LineShapePreviewPainter old) =>
      old.style != style || old.color != color;
}

/// A live preview of an idea with the appearance being chosen, drawn by the
/// same view the canvas uses.
class MapNodePreview extends StatelessWidget {
  const MapNodePreview({
    super.key,
    required this.title,
    required this.appearance,
    this.level = 1,
  });

  final String title;
  final MapNodeAppearance appearance;

  /// The level the idea sits at, which decides its look while it follows its
  /// level.
  final int level;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stamp = DateTime.utc(2000);
    final node = MindMapNode(
      ownerId: 'preview',
      mapId: 'preview',
      id: 'preview',
      kind: level == 0 ? MindMapNodeKind.central : MindMapNodeKind.branch,
      title: title.trim().isEmpty ? ' ' : title.trim(),
      x: 0,
      y: 0,
      appearance: appearance,
      revisionId: 'preview',
      createdAt: stamp,
      updatedAt: stamp,
    );
    final style = MapNodeStyle.of(node, level);
    final metrics = MapTextMetrics.forSize(
      spec: style.spec,
      direction: Directionality.of(context),
      scaler: MediaQuery.textScalerOf(context),
      color: colors.textPrimary,
      base:
          Theme.of(context).textTheme.bodyMedium ??
          DefaultTextStyle.of(context).style,
    );
    final size = metrics.measure(node, style, hasMark: false, hasLink: false);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: AppRadii.mdAll,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppMapSizes.previewMaxWidth,
        ),
        child: FittedBox(
          child: MapNodeView(
            node: node,
            size: size,
            colors: colors,
            metrics: metrics,
            status: null,
            link: MapNodeLink.none,
            level: level,
            selected: false,
            detail: true,
            showMark: false,
            semanticsLabel: title,
          ),
        ),
      ),
    );
  }
}
