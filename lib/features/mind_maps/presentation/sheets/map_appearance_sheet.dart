import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';

import '../../domain/mind_map.dart';
import '../canvas/map_edge_painter.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';
import 'map_appearance_pickers.dart';

const Key kMapAppearanceSheetKey = Key('mind_map_appearance_sheet');
const Key kMapAppearanceCloseKey = Key('mind_map_appearance_close');
const Key kMapAppearanceSaveKey = Key('mind_map_appearance_save');
const Key kMapAppearanceCancelKey = Key('mind_map_appearance_cancel');
const Key kMapAppearanceDiscardKey = Key('mind_map_appearance_discard');
const Key kMapAppearanceKeepKey = Key('mind_map_appearance_keep');
const Key kMapAppearanceFailureKey = Key('mind_map_appearance_failure');
const Key kMapSpacingSliderKey = Key('mind_map_spacing_slider');

/// The «مظهر الخريطة» sheet: the background, the color of new ideas, the style
/// and width of new links and the spacing. What it chooses applies to new
/// ideas and links only. The arrangement is chosen from «ترتيب», not here.
/// [onSave] saves the settings and says whether it worked.
class MapAppearanceSheet extends StatefulWidget {
  const MapAppearanceSheet({
    super.key,
    required this.strings,
    required this.settings,
    required this.placement,
    required this.onClose,
    required this.onSave,
    required this.onLineStyle,
    this.handle,
  });

  final MindMapsStrings strings;
  final MindMapSettings settings;
  final AppSheetPlacement placement;
  final VoidCallback onClose;
  final Future<bool> Function(MindMapSettings settings) onSave;

  /// Restyles every parent line of the map at once and says whether it
  /// worked; unlike the rest of the sheet it does not wait for «حفظ».
  final Future<bool> Function(MapLineStyle style) onLineStyle;
  final AppSheetController? handle;

  @override
  State<MapAppearanceSheet> createState() => _MapAppearanceSheetState();
}

class _MapAppearanceSheetState extends State<MapAppearanceSheet> {
  late MapCanvasPattern _pattern = widget.settings.backgroundPattern;
  late int _argb = widget.settings.defaultNode.argb;
  late MapLinePattern _line = widget.settings.defaultConnection.pattern;
  late double _width = widget.settings.defaultConnection.width;
  late double _spacing = widget.settings.spacing.clamp(
    AppMapSizes.spacingMin,
    AppMapSizes.spacingMax,
  );
  late MapLineStyle _lineStyle = widget.settings.lineStyle;
  bool _spacingTouched = false;
  bool _saving = false;
  bool _confirmDiscard = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    widget.handle?.attach(isDirty: () => _dirty, requestClose: _requestClose);
  }

  bool get _dirty =>
      _pattern != widget.settings.backgroundPattern ||
      _argb != widget.settings.defaultNode.argb ||
      _line != widget.settings.defaultConnection.pattern ||
      _width != widget.settings.defaultConnection.width ||
      _spacingTouched && _spacing != widget.settings.spacing;

  void _requestClose() {
    if (_saving) return;
    if (_confirmDiscard) {
      setState(() => _confirmDiscard = false);
    } else if (_dirty) {
      setState(() => _confirmDiscard = true);
    } else {
      widget.onClose();
    }
  }

  Future<void> _chooseLineStyle(MapLineStyle style) async {
    if (style == _lineStyle) return;
    final before = _lineStyle;
    setState(() => _lineStyle = style);
    final ok = await widget.onLineStyle(style);
    if (!mounted || ok) return;
    setState(() => _lineStyle = before);
  }

  Future<void> _save() async {
    if (_saving) return;
    final old = widget.settings;
    final node = old.defaultNode;
    final connection = old.defaultConnection;
    final next = MindMapSettings(
      layout: old.layout,
      backgroundArgb: old.backgroundArgb,
      backgroundPattern: _pattern,
      defaultNode: MapNodeAppearance(
        argb: _argb,
        icon: node.icon,
        shape: node.shape,
        nodeSize: node.nodeSize,
        textSize: node.textSize,
      ),
      defaultConnection: MapConnectionAppearance(
        argb: connection.argb,
        width: _width,
        pattern: _line,
      ),
      spacing: _spacingTouched ? _spacing : old.spacing,
      lineStyle: _lineStyle,
      autoArrange: old.autoArrange,
    );
    setState(() {
      _saving = true;
      _failed = false;
      _confirmDiscard = false;
    });
    final saved = await widget.onSave(next);
    if (!mounted) return;
    if (saved) {
      widget.onClose();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final colors = AppColors.of(context);
    return AppSheetFrame(
      sheetKey: kMapAppearanceSheetKey,
      closeKey: kMapAppearanceCloseKey,
      title: strings.mapAppearance,
      closeLabel: strings.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: !_dirty && !_saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(strings.backgroundLabel),
          const SizedBox(height: AppSpacing.s2),
          _backgrounds(strings, colors),
          const SizedBox(height: AppSpacing.s5),
          AppFieldLabel(strings.lineShape),
          const SizedBox(height: AppSpacing.s2),
          MapLineStylePicker(
            strings: strings,
            style: _lineStyle,
            onChanged: _chooseLineStyle,
          ),
          const SizedBox(height: AppSpacing.s5),
          AppFieldLabel(strings.newIdeaColor),
          const SizedBox(height: AppSpacing.s2),
          MapColorPicker(
            strings: strings,
            argb: _argb,
            keyPrefix: 'mind_map_new_color',
            onChanged: (value) => setState(() => _argb = value),
          ),
          const SizedBox(height: AppSpacing.s5),
          AppFieldLabel(strings.newLinks),
          const SizedBox(height: AppSpacing.s2),
          AppSegmentedControl(
            selectedIndex: MapLinePattern.values.indexOf(_line),
            onChanged: (index) =>
                setState(() => _line = MapLinePattern.values[index]),
            segments: [
              for (final pattern in MapLinePattern.values)
                AppSegment(
                  key: ValueKey('mind_map_line_${pattern.name}'),
                  label: strings.lineName(pattern),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          AppSegmentedControl(
            selectedIndex: _widthIndex,
            onChanged: (index) =>
                setState(() => _width = AppMapSizes.lineWidths[index]),
            segments: [
              for (final width in AppMapSizes.lineWidths)
                AppSegment(
                  key: ValueKey('mind_map_width_$width'),
                  label: '$width',
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          _curveSample(colors),
          const SizedBox(height: AppSpacing.s5),
          _spacingField(strings, colors),
          const SizedBox(height: AppSpacing.s4),
          Container(
            padding: const EdgeInsets.all(AppSpacing.s3),
            decoration: BoxDecoration(
              color: colors.surfaceSecondary,
              borderRadius: AppRadii.mdAll,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(AppIcons.info, size: AppSizes.iconSm, color: colors.info),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: Text(
                    strings.styleNote,
                    style: AppTypography.role(
                      AppTextRole.caption,
                      colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      footer: AppSheetFooter(
        confirmingDiscard: _confirmDiscard,
        discardQuestion: strings.discardQuestion,
        discardLabel: strings.discard,
        keepEditingLabel: strings.keepEditing,
        saveLabel: _saving ? strings.saving : strings.save,
        cancelLabel: strings.cancel,
        onSave: _saving ? null : _save,
        onCancel: _saving ? null : _requestClose,
        onDiscard: widget.onClose,
        onKeepEditing: () => setState(() => _confirmDiscard = false),
        failure: _failed ? strings.saveFailed : null,
        saveKey: kMapAppearanceSaveKey,
        cancelKey: kMapAppearanceCancelKey,
        discardKey: kMapAppearanceDiscardKey,
        keepEditingKey: kMapAppearanceKeepKey,
        failureKey: kMapAppearanceFailureKey,
      ),
    );
  }

  int get _widthIndex {
    final index = AppMapSizes.lineWidths.indexOf(_width);
    return index < 0 ? 1 : index;
  }

  Widget _backgrounds(MindMapsStrings strings, AppColors colors) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < MapCanvasPattern.values.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.s2),
        Expanded(
          child: Builder(
            builder: (context) {
              final pattern = MapCanvasPattern.values[i];
              final selected = pattern == _pattern;
              return Semantics(
                button: true,
                selected: selected,
                label: strings.backgroundName(pattern),
                excludeSemantics: true,
                onTap: () => setState(() => _pattern = pattern),
                child: InkWell(
                  key: ValueKey('mind_map_background_${pattern.name}'),
                  onTap: () => setState(() => _pattern = pattern),
                  borderRadius: AppRadii.mdAll,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.s1),
                    decoration: BoxDecoration(
                      borderRadius: AppRadii.mdAll,
                      border: Border.all(
                        color: selected ? colors.primary : Colors.transparent,
                        width: selected ? AppSizes.outline : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: AppMapSizes.backgroundPreview,
                          decoration: BoxDecoration(
                            color: mapCanvasBackground(colors, pattern),
                            borderRadius: AppRadii.smAll,
                            border: Border.all(color: colors.border),
                          ),
                          child: ClipRRect(
                            borderRadius: AppRadii.smAll,
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: MapPatternPainter(
                                pattern: pattern,
                                gap: AppMapSizes.patternPreviewGap,
                                color: colors.textPrimary.withValues(
                                  alpha: AppMapSizes.patternPreviewAlpha,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s1),
                        Text(
                          strings.backgroundName(pattern),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.role(
                            selected
                                ? AppTextRole.captionStrong
                                : AppTextRole.caption,
                            colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ],
  );

  Widget _curveSample(AppColors colors) => Container(
    padding: const EdgeInsets.all(AppSpacing.s3),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: colors.background,
      borderRadius: AppRadii.mdAll,
    ),
    child: ExcludeSemantics(
      child: CustomPaint(
        size: const Size(
          AppMapSizes.curveSampleWidth,
          AppMapSizes.curveSampleHeight,
        ),
        painter: _CurveSamplePainter(
          color: AppMapColors.resolve(_argb, colors),
          width: _width,
          pattern: _line,
        ),
      ),
    ),
  );

  Widget _spacingField(MindMapsStrings strings, AppColors colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: AppFieldLabel(strings.spacingLabel)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${_spacing.round()}',
              style: AppTypography.role(
                AppTextRole.labelStrong,
                colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
      Slider(
        key: kMapSpacingSliderKey,
        value: _spacing,
        min: AppMapSizes.spacingMin,
        max: AppMapSizes.spacingMax,
        label: '${_spacing.round()}',
        onChanged: (value) => setState(() {
          _spacing = value.roundToDouble();
          _spacingTouched = true;
        }),
      ),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${AppMapSizes.spacingMin.round()}',
              style: AppTypography.role(
                AppTextRole.caption,
                colors.textSecondary,
              ),
            ),
            Text(
              '${AppMapSizes.spacingMax.round()}',
              style: AppTypography.role(
                AppTextRole.caption,
                colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CurveSamplePainter extends CustomPainter {
  const _CurveSamplePainter({
    required this.color,
    required this.width,
    required this.pattern,
  });

  final Color color;
  final double width;
  final MapLinePattern pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * 0.1, size.height * 0.75);
    final end = Offset(size.width * 0.9, size.height * 0.25);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.4,
        start.dy,
        size.width * 0.6,
        end.dy,
        end.dx,
        end.dy,
      );
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (pattern == MapLinePattern.solid) {
      canvas.drawPath(path, paint);
    } else {
      final (dash, gap) = pattern == MapLinePattern.dashed
          ? (AppMapSizes.dashedLine, AppMapSizes.dashedGap)
          : (AppMapSizes.dottedLine, AppMapSizes.dottedGap);
      for (final metric in path.computeMetrics()) {
        for (var at = 0.0; at < metric.length; at += dash + gap) {
          canvas.drawPath(metric.extractPath(at, at + dash), paint);
        }
      }
    }
    final dot = Paint()..color = color;
    canvas.drawCircle(start, AppMapSizes.sampleDot, dot);
    canvas.drawCircle(end, AppMapSizes.sampleDot, dot);
  }

  @override
  bool shouldRepaint(covariant _CurveSamplePainter old) =>
      old.color != color || old.width != width || old.pattern != pattern;
}
