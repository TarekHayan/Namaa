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
    final brightness = AppColors.of(context).brightness;
    return AppSwatchPicker(
      selectedIndex: AppMapColors.indexOf(argb),
      onChanged: (index) => onChanged(AppMapColors.storedArgb(index)),
      swatches: [
        for (var i = 0; i < AppMapColors.swatches.length; i++)
          AppSwatch(
            key: ValueKey('${keyPrefix}_$i'),
            color: AppMapColors.swatches[i].of(brightness),
            label: strings.colorName(i),
          ),
      ],
    );
  }
}

/// The five shapes as small outlined chips with a sample of the shape.
class MapShapePicker extends StatelessWidget {
  const MapShapePicker({
    super.key,
    required this.strings,
    required this.shape,
    required this.onChanged,
  });

  final MindMapsStrings strings;
  final MapNodeShape shape;
  final ValueChanged<MapNodeShape> onChanged;

  static const List<MapNodeShape> shapes = [
    MapNodeShape.roundedRectangle,
    MapNodeShape.rectangle,
    MapNodeShape.circle,
    MapNodeShape.pill,
    MapNodeShape.glass,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: AppSpacing.s2,
      runSpacing: AppSpacing.s2,
      children: [
        for (final option in shapes)
          Builder(
            builder: (context) {
              final selected = _same(option, shape);
              final ink = selected ? colors.accentText : colors.textPrimary;
              return Semantics(
                button: true,
                selected: selected,
                label: strings.shapeName(option),
                excludeSemantics: true,
                onTap: () => onChanged(option),
                child: InkWell(
                  key: ValueKey('mind_map_shape_${option.name}'),
                  onTap: () => onChanged(option),
                  borderRadius: AppRadii.mdAll,
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s3,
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
                        Container(
                          width: option == MapNodeShape.circle
                              ? AppMapSizes.shapeSampleHeight
                              : AppMapSizes.shapeSample,
                          height: AppMapSizes.shapeSampleHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              switch (option) {
                                MapNodeShape.rectangle =>
                                  AppMapSizes.sampleRectangleRadius,
                                MapNodeShape.circle ||
                                MapNodeShape.pill => AppRadii.full,
                                _ => AppMapSizes.rectangleRadius,
                              },
                            ),
                            border: Border.all(
                              color: ink,
                              width: AppMapSizes.nodeOutline,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s2),
                        Text(
                          strings.shapeName(option),
                          style: AppTypography.role(
                            AppTextRole.captionStrong,
                            ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  /// The shapes the picker does not offer (older maps) stand for the rounded
  /// or circle option they draw as.
  bool _same(MapNodeShape option, MapNodeShape stored) =>
      option == stored ||
      (option == MapNodeShape.circle && stored == MapNodeShape.ellipse) ||
      (option == MapNodeShape.roundedRectangle &&
          (stored == MapNodeShape.diamond || stored == MapNodeShape.hexagon));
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

/// A live preview of an idea with the appearance being chosen, drawn by the
/// same view the canvas uses.
class MapNodePreview extends StatelessWidget {
  const MapNodePreview({
    super.key,
    required this.title,
    required this.appearance,
  });

  final String title;
  final MapNodeAppearance appearance;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final stamp = DateTime.utc(2000);
    final node = MindMapNode(
      ownerId: 'preview',
      mapId: 'preview',
      id: 'preview',
      kind: MindMapNodeKind.branch,
      title: title.trim().isEmpty ? ' ' : title.trim(),
      x: 0,
      y: 0,
      appearance: appearance,
      revisionId: 'preview',
      createdAt: stamp,
      updatedAt: stamp,
    );
    final spec = nodeSpec(node, central: false);
    final metrics = MapTextMetrics.forSize(
      spec: spec,
      direction: Directionality.of(context),
      scaler: MediaQuery.textScalerOf(context),
      color: colors.textPrimary,
      base:
          Theme.of(context).textTheme.bodyMedium ??
          DefaultTextStyle.of(context).style,
    );
    final size = metrics.measure(
      node,
      spec,
      central: false,
      hasMark: false,
      hasLink: false,
    );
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
            central: false,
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
