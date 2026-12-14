import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_switch_tile.dart';

import '../../domain/layout/map_layout_core.dart';
import '../../domain/map_node_sizing.dart';
import '../../domain/mind_map.dart';
import '../map_editor_cubit.dart';
import '../map_editor_state.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';

const Key kMindMapArrangePanelKey = Key('mind_map_arrange_panel');
const Key kMindMapArrangeMenuKey = kMindMapArrangePanelKey;
const Key kMapAppearanceSheetKey = kMindMapArrangePanelKey;
const Key kMindMapAutoArrangeKey = Key('mind_map_auto_arrange');
const Key kMapSpacingSliderKey = Key('mind_map_spacing_slider');

/// Kept only for existing test compile references to removed separate menu
/// controls until tests are updated.
const Key kMindMapSettingsKey = Key('mind_map_settings');
const Key kMindMapMenuAppearanceKey = Key('mind_map_menu_appearance');
const Key kMapAppearanceSaveKey = Key('mind_map_appearance_save');
const Key kMapAppearanceCancelKey = Key('mind_map_appearance_cancel');
const Key kMapAppearanceDiscardKey = Key('mind_map_appearance_discard');

/// The four structured arrangements shown as thumbnails.
const List<MapLayout> kMapPanelArrangements = [
  MapLayout.horizontal,
  MapLayout.radial,
  MapLayout.tree,
  MapLayout.vertical,
];

/// Converts stored spacing (`84..300`) to the slider factor (`0.70..1.60`).
double mapSpacingToFactor(double spacing) => MapLayoutCore.spacingFactor(
  spacing,
).clamp(AppMapSizes.spacingFactorMin, AppMapSizes.spacingFactorMax);

/// Converts slider factor (`0.70..1.60`) back to stored spacing (`84..300`),
/// keeping the `120` default at `1.0` (`100%`).
double mapFactorToSpacing(double factor) => factor >= 1.0
    ? MapLayoutCore.defaultSpacing +
          ((factor - 1.0) / (AppMapSizes.spacingFactorMax - 1.0)) *
              (AppMapSizes.spacingMax - MapLayoutCore.defaultSpacing)
    : factor * MapLayoutCore.defaultSpacing;

/// Unified arrange and appearance panel replacing both the old arrange menu
/// and the separate appearance sheet. Desktop renders it as a 300 px floating
/// card under the top bar; phone opens it as a bottom sheet.
class MapArrangePanel extends StatefulWidget {
  const MapArrangePanel({
    super.key,
    required this.cubit,
    required this.strings,
    required this.rtl,
    required this.sizeOf,
    required this.onClose,
    this.onSpacingPreview,
    this.onLayoutApplied,
    this.maxHeight,
    this.sheetPlacement,
    this.includeKey = true,
  });

  final MapEditorCubit cubit;
  final MindMapsStrings strings;
  final bool rtl;
  final MapNodeSizeOf sizeOf;
  final VoidCallback onClose;
  final ValueChanged<double?>? onSpacingPreview;
  final VoidCallback? onLayoutApplied;
  final double? maxHeight;
  final AppSheetPlacement? sheetPlacement;
  final bool includeKey;

  @override
  State<MapArrangePanel> createState() => _MapArrangePanelState();
}

class _MapArrangePanelState extends State<MapArrangePanel> {
  double? _draggingFactor;

  @override
  void dispose() {
    widget.onSpacingPreview?.call(null);
    super.dispose();
  }

  Future<void> _selectLayout(MapLayout layout) async {
    final ok = await widget.cubit.applyLayout(
      layout,
      rtl: widget.rtl,
      sizeOf: widget.sizeOf,
    );
    if (ok) widget.onLayoutApplied?.call();
  }

  Future<void> _selectBackground(
    MindMapSettings current,
    MapCanvasPattern pattern,
  ) async {
    if (pattern == current.backgroundPattern) return;
    final next = MindMapSettings(
      layout: current.layout,
      backgroundArgb: current.backgroundArgb,
      backgroundPattern: pattern,
      defaultNode: current.defaultNode,
      defaultConnection: current.defaultConnection,
      spacing: current.spacing,
      lineStyle: current.lineStyle,
      autoArrange: current.autoArrange,
    );
    await widget.cubit.saveSettings(
      next,
      rtl: widget.rtl,
      sizeOf: widget.sizeOf,
    );
  }

  Future<void> _commitSpacing(MindMapSettings current, double factor) async {
    final nextSpacing = mapFactorToSpacing(factor);
    final next = MindMapSettings(
      layout: current.layout,
      backgroundArgb: current.backgroundArgb,
      backgroundPattern: current.backgroundPattern,
      defaultNode: current.defaultNode,
      defaultConnection: current.defaultConnection,
      spacing: nextSpacing,
      lineStyle: current.lineStyle,
      autoArrange: current.autoArrange,
    );
    await widget.cubit.saveSettings(
      next,
      rtl: widget.rtl,
      sizeOf: widget.sizeOf,
    );
    if (mounted) {
      setState(() => _draggingFactor = null);
      widget.onSpacingPreview?.call(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = widget.strings;
    return BlocBuilder<MapEditorCubit, MapEditorState>(
      bloc: widget.cubit,
      builder: (context, state) {
        if (state is! MapEditorReady) return const SizedBox.shrink();
        final settings = state.graph.map.settings;
        final factor = _draggingFactor ?? mapSpacingToFactor(settings.spacing);
        final factorPercent = (factor * 100).round();

        final body = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LayoutThumbGrid(
              strings: strings,
              current: settings.layout,
              rtl: widget.rtl,
              onSelect: (layout) => unawaited(_selectLayout(layout)),
            ),
            const SizedBox(height: AppSpacing.s2),
            AppSwitchTile(
              label: strings.autoArrange,
              value: settings.autoArrange,
              onChanged: (value) =>
                  unawaited(widget.cubit.setAutoArrange(value)),
              switchKey: kMindMapAutoArrangeKey,
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              strings.backgroundLabel,
              style: AppTypography.role(
                AppTextRole.captionStrong,
                colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Wrap(
              spacing: AppSpacing.s1 + 2,
              runSpacing: AppSpacing.s1 + 2,
              children: [
                for (final pattern in MapCanvasPattern.values)
                  AppChipButton(
                    key: ValueKey('mind_map_background_${pattern.name}'),
                    label: strings.backgroundName(pattern),
                    selected: settings.backgroundPattern == pattern,
                    onTap: () =>
                        unawaited(_selectBackground(settings, pattern)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              strings.lineShape,
              style: AppTypography.role(
                AppTextRole.captionStrong,
                colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Wrap(
              spacing: AppSpacing.s1 + 2,
              runSpacing: AppSpacing.s1 + 2,
              children: [
                for (final line in MapLineStyle.values)
                  AppChipButton(
                    key: ValueKey('mind_map_line_shape_${line.name}'),
                    label: strings.lineShapeName(line),
                    selected: settings.lineStyle == line,
                    onTap: () => unawaited(widget.cubit.setLineStyle(line)),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s4),
            Row(
              children: [
                Text(
                  strings.spacingLabel,
                  style: AppTypography.role(
                    AppTextRole.captionStrong,
                    colors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Text(
                  '$factorPercent%',
                  textDirection: TextDirection.ltr,
                  style: AppTypography.role(
                    AppTextRole.captionStrong,
                    colors.accentText,
                  ),
                ),
              ],
            ),
            Slider(
              key: kMapSpacingSliderKey,
              value: factor,
              min: AppMapSizes.spacingFactorMin,
              max: AppMapSizes.spacingFactorMax,
              divisions:
                  ((AppMapSizes.spacingFactorMax -
                              AppMapSizes.spacingFactorMin) /
                          AppMapSizes.spacingFactorStep)
                      .round(),
              activeColor: colors.primary,
              onChanged: (nextFactor) {
                setState(() => _draggingFactor = nextFactor);
                widget.onSpacingPreview?.call(mapFactorToSpacing(nextFactor));
              },
              onChangeEnd: (nextFactor) =>
                  unawaited(_commitSpacing(settings, nextFactor)),
            ),
          ],
        );

        if (widget.sheetPlacement case final placement?) {
          return AppSheetFrame(
            sheetKey: kMindMapArrangePanelKey,
            title: strings.arrangeAndAppearance,
            closeLabel: strings.close,
            placement: placement,
            onRequestClose: widget.onClose,
            canPop: true,
            sizeToContent: true,
            body: body,
          );
        }

        return Container(
          key: widget.includeKey ? kMindMapArrangePanelKey : null,
          width: AppMapSizes.arrangePanelWidth,
          constraints: widget.maxHeight == null
              ? null
              : BoxConstraints(maxHeight: widget.maxHeight!),
          decoration: BoxDecoration(
            color: colors.surfaceTertiary,
            borderRadius: BorderRadius.circular(AppMapSizes.topBarRadius),
            border: Border.all(color: colors.borderStrong),
            boxShadow: colors.overlayShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.s4,
                  end: AppSpacing.s1,
                  top: AppSpacing.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.arrangeAndAppearance,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          colors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: strings.close,
                      onPressed: widget.onClose,
                      constraints: const BoxConstraints(
                        minWidth: AppMapSizes.tool,
                        minHeight: AppMapSizes.tool,
                      ),
                      icon: Icon(
                        AppIcons.close,
                        size: AppSizes.iconSm,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s3 + 2,
                    AppSpacing.s1,
                    AppSpacing.s3 + 2,
                    AppSpacing.s3 + 2,
                  ),
                  child: body,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LayoutThumbGrid extends StatelessWidget {
  const _LayoutThumbGrid({
    required this.strings,
    required this.current,
    required this.rtl,
    required this.onSelect,
  });

  final MindMapsStrings strings;
  final MapLayout current;
  final bool rtl;
  final ValueChanged<MapLayout> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeScale = MediaQuery.textScalerOf(context).scale(11) > 15;
    if (largeScale) {
      return Wrap(
        spacing: AppSpacing.s1 + 2,
        runSpacing: AppSpacing.s1 + 2,
        children: [
          for (final layout in kMapPanelArrangements)
            SizedBox(width: 124, child: _thumb(colors, layout)),
        ],
      );
    }
    return Row(
      children: [
        for (var i = 0; i < kMapPanelArrangements.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s1 + 2),
          Expanded(child: _thumb(colors, kMapPanelArrangements[i])),
        ],
      ],
    );
  }

  Widget _thumb(AppColors colors, MapLayout layout) {
    final selected = layout == current;
    final tint = selected ? colors.accentStrong : colors.textMuted;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: strings.layoutName(layout),
      excludeSemantics: true,
      onTap: () => onSelect(layout),
      child: InkWell(
        key: ValueKey('mind_map_arrange_${layout.name}'),
        onTap: () => onSelect(layout),
        borderRadius: AppRadii.mdAll,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppMapSizes.arrangeThumbMinHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 2,
            vertical: AppSpacing.s1 + 2,
          ),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : colors.surface,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: selected ? colors.primary : colors.borderStrong,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: AppMapSizes.diagramWidth,
                height: AppMapSizes.diagramHeight,
                child: CustomPaint(
                  painter: _ArrangementThumbPainter(
                    layout: layout,
                    color: tint,
                    rtl: rtl,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                strings.layoutName(layout),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.role(
                  AppTextRole.captionStrong,
                  selected ? colors.accentStrong : colors.textSecondary,
                ).copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArrangementThumbPainter extends CustomPainter {
  const _ArrangementThumbPainter({
    required this.layout,
    required this.color,
    required this.rtl,
  });

  final MapLayout layout;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = AppMapSizes.diagramLine
      ..style = PaintingStyle.stroke;
    final boxStroke = Paint()
      ..color = color
      ..strokeWidth = AppMapSizes.diagramLine
      ..style = PaintingStyle.stroke;
    final fillNode = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final fillCentral = Paint()
      ..color = color.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    void rect(double x, double y, double w, double h, double r, bool central) {
      final rx = rtl && (layout == MapLayout.tree) ? size.width - x - w : x;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(rx, y, w, h),
        Radius.circular(r),
      );
      canvas.drawRRect(rrect, central ? fillCentral : fillNode);
      canvas.drawRRect(rrect, boxStroke);
    }

    void seg(double x1, double y1, double x2, double y2) {
      final ax = rtl && (layout == MapLayout.tree) ? size.width - x1 : x1;
      final bx = rtl && (layout == MapLayout.tree) ? size.width - x2 : x2;
      canvas.drawLine(Offset(ax, y1), Offset(bx, y2), line);
    }

    final sx = size.width / 48;
    final sy = size.height / 32;
    switch (layout) {
      case MapLayout.horizontal:
      case MapLayout.freeform:
        seg(24 * sx, 16 * sy, 14 * sx, 16 * sy);
        seg(24 * sx, 16 * sy, 34 * sx, 16 * sy);
        seg(14 * sx, 16 * sy, 14 * sx, 8 * sy);
        seg(14 * sx, 16 * sy, 14 * sx, 24 * sy);
        seg(34 * sx, 16 * sy, 34 * sx, 8 * sy);
        seg(34 * sx, 16 * sy, 34 * sx, 24 * sy);
        rect(20 * sx, 13 * sy, 8 * sx, 6 * sy, 2, true);
        rect(6 * sx, 5 * sy, 8 * sx, 5 * sy, 2, false);
        rect(6 * sx, 22 * sy, 8 * sx, 5 * sy, 2, false);
        rect(34 * sx, 5 * sy, 8 * sx, 5 * sy, 2, false);
        rect(34 * sx, 22 * sy, 8 * sx, 5 * sy, 2, false);
      case MapLayout.radial:
        seg(24 * sx, 16 * sy, 10 * sx, 7 * sy);
        seg(24 * sx, 16 * sy, 38 * sx, 7 * sy);
        seg(24 * sx, 16 * sy, 10 * sx, 25 * sy);
        seg(24 * sx, 16 * sy, 38 * sx, 25 * sy);
        rect(19 * sx, 13 * sy, 10 * sx, 6 * sy, 3, true);
        rect(4 * sx, 4 * sy, 8 * sx, 5 * sy, 2, false);
        rect(36 * sx, 4 * sy, 8 * sx, 5 * sy, 2, false);
        rect(4 * sx, 23 * sy, 8 * sx, 5 * sy, 2, false);
        rect(36 * sx, 23 * sy, 8 * sx, 5 * sy, 2, false);
      case MapLayout.tree:
        seg(24 * sx, 8 * sy, 24 * sx, 13 * sy);
        seg(10 * sx, 13 * sy, 38 * sx, 13 * sy);
        seg(10 * sx, 13 * sy, 10 * sx, 21 * sy);
        seg(24 * sx, 13 * sy, 24 * sx, 21 * sy);
        seg(38 * sx, 13 * sy, 38 * sx, 21 * sy);
        rect(19 * sx, 3 * sy, 10 * sx, 5 * sy, 2, true);
        rect(6 * sx, 21 * sy, 8 * sx, 6 * sy, 2, false);
        rect(20 * sx, 21 * sy, 8 * sx, 6 * sy, 2, false);
        rect(34 * sx, 21 * sy, 8 * sx, 6 * sy, 2, false);
      case MapLayout.vertical:
        seg(24 * sx, 16 * sy, 24 * sx, 7 * sy);
        seg(24 * sx, 16 * sy, 24 * sx, 25 * sy);
        seg(10 * sx, 7 * sy, 38 * sx, 7 * sy);
        seg(10 * sx, 25 * sy, 38 * sx, 25 * sy);
        rect(18 * sx, 13 * sy, 12 * sx, 6 * sy, 2, true);
        rect(6 * sx, 2 * sy, 8 * sx, 5 * sy, 2, false);
        rect(34 * sx, 2 * sy, 8 * sx, 5 * sy, 2, false);
        rect(6 * sx, 25 * sy, 8 * sx, 5 * sy, 2, false);
        rect(34 * sx, 25 * sy, 8 * sx, 5 * sy, 2, false);
    }
    math.max(0, 0);
  }

  @override
  bool shouldRepaint(_ArrangementThumbPainter old) =>
      old.layout != layout || old.color != color || old.rtl != rtl;
}
