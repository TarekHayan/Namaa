import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_switch_tile.dart';

import '../../domain/mind_map.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';

const Key kMindMapArrangeMenuKey = Key('mind_map_arrange_menu');
const Key kMindMapMenuAppearanceKey = Key('mind_map_menu_appearance');
const Key kMindMapAutoArrangeKey = Key('mind_map_auto_arrange');
const Key kMindMapMenuProjectKey = Key('mind_map_menu_project');

/// The order of the arrangements in the menu.
const List<MapLayout> kMapArrangements = [
  MapLayout.radial,
  MapLayout.tree,
  MapLayout.horizontal,
  MapLayout.vertical,
  MapLayout.freeform,
];

/// The «ترتيب» menu: the five arrangements, each with a tiny diagram of how it
/// grows and the current one marked, and the «ترتيب تلقائي» switch (the map
/// arranges itself again after each add or delete). On a phone it also holds
/// «مظهر الخريطة».
class MapArrangeMenu extends StatelessWidget {
  const MapArrangeMenu({
    super.key,
    required this.strings,
    required this.current,
    required this.phone,
    required this.onSelect,
    required this.onAppearance,
    required this.autoArrange,
    required this.onAutoArrange,
    this.projectLabel,
    this.onProject,
    this.maxHeight,
  });

  final MindMapsStrings strings;
  final MapLayout current;
  final bool phone;
  final ValueChanged<MapLayout> onSelect;
  final VoidCallback onAppearance;
  final bool autoArrange;
  final ValueChanged<bool> onAutoArrange;

  /// The project entry: «تحويل لمشروع» on a free map, «فتح المشروع» on a
  /// linked one. Hidden when the app gives no way to a project.
  final String? projectLabel;
  final VoidCallback? onProject;

  /// The room under the top bar: the menu scrolls inside it when large text
  /// or the project entry make it taller.
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      key: kMindMapArrangeMenuKey,
      width: AppMapSizes.arrangeMenuWidth,
      constraints: maxHeight == null
          ? null
          : BoxConstraints(maxHeight: maxHeight!),
      padding: const EdgeInsets.all(AppSpacing.s2),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.borderStrong),
        boxShadow: colors.overlayShadow,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (phone)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s3,
                  AppSpacing.s2,
                  AppSpacing.s3,
                  AppSpacing.s1,
                ),
                child: Text(
                  strings.arrange,
                  style: AppTypography.role(
                    AppTextRole.captionStrong,
                    colors.textSecondary,
                  ),
                ),
              ),
            for (final layout in kMapArrangements)
              Semantics(
                inMutuallyExclusiveGroup: true,
                checked: layout == current,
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
                      minHeight: AppMapSizes.arrangeRow,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s3,
                    ),
                    decoration: BoxDecoration(
                      color: layout == current ? colors.accentSoft : null,
                      borderRadius: AppRadii.mdAll,
                    ),
                    child: Row(
                      children: [
                        _Diagram(
                          layout: layout,
                          colors: colors,
                          selected: layout == current,
                          flip: rtl,
                        ),
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          child: Text(
                            strings.layoutName(layout),
                            style: AppTypography.role(
                              layout == current
                                  ? AppTextRole.bodyStrong
                                  : AppTextRole.body,
                              colors.textPrimary,
                            ),
                          ),
                        ),
                        if (layout == current)
                          Icon(
                            AppIcons.check,
                            size: AppSizes.iconMd,
                            color: colors.accentText,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s1,
                vertical: AppSpacing.s2,
              ),
              child: Divider(height: 1, color: colors.border),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
              child: AppSwitchTile(
                label: strings.autoArrange,
                value: autoArrange,
                onChanged: onAutoArrange,
                switchKey: kMindMapAutoArrangeKey,
              ),
            ),
            if (projectLabel != null && onProject != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s1,
                  vertical: AppSpacing.s2,
                ),
                child: Divider(height: 1, color: colors.border),
              ),
              _MenuRow(
                key: kMindMapMenuProjectKey,
                icon: AppIcons.project,
                label: projectLabel!,
                onTap: onProject!,
              ),
            ],
            if (phone) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s1,
                  vertical: AppSpacing.s2,
                ),
                child: Divider(height: 1, color: colors.border),
              ),
              InkWell(
                key: kMindMapMenuAppearanceKey,
                onTap: onAppearance,
                borderRadius: AppRadii.mdAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s3,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.theme,
                          size: AppSizes.iconMd,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          child: Text(
                            strings.mapAppearance,
                            style: AppTypography.role(
                              AppTextRole.bodyStrong,
                              colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Row(
              children: [
                Icon(icon, size: AppSizes.iconMd, color: colors.textSecondary),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tiny drawing of an arrangement: lines from the root to its ideas.
class _Diagram extends StatelessWidget {
  const _Diagram({
    required this.layout,
    required this.colors,
    required this.selected,
    required this.flip,
  });

  final MapLayout layout;
  final AppColors colors;
  final bool selected;
  final bool flip;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.smAll,
      ),
      child: CustomPaint(
        size: const Size(AppMapSizes.diagramWidth, AppMapSizes.diagramHeight),
        painter: _DiagramPainter(
          layout: layout,
          line: colors.textMuted,
          dot: selected ? colors.primary : colors.textSecondary,
          flip: flip,
        ),
      ),
    ),
  );
}

class _DiagramPainter extends CustomPainter {
  const _DiagramPainter({
    required this.layout,
    required this.line,
    required this.dot,
    required this.flip,
  });

  final MapLayout layout;
  final Color line;
  final Color dot;
  final bool flip;

  /// Lines as (x1, y1, x2, y2) and dots as (x, y, isRoot), drawn on a
  /// 44 by 30 grid.
  static const Map<MapLayout, (List<List<double>>, List<List<double>>)>
  _shapes = {
    MapLayout.radial: (
      [
        [22, 15, 10, 7],
        [22, 15, 34, 7],
        [22, 15, 10, 23],
        [22, 15, 34, 23],
      ],
      [
        [22, 15, 1],
        [10, 7, 0],
        [34, 7, 0],
        [10, 23, 0],
        [34, 23, 0],
      ],
    ),
    MapLayout.tree: (
      [
        [22, 7, 10, 22],
        [22, 7, 22, 22],
        [22, 7, 34, 22],
      ],
      [
        [22, 7, 1],
        [10, 22, 0],
        [22, 22, 0],
        [34, 22, 0],
      ],
    ),
    MapLayout.horizontal: (
      [
        [9, 15, 22, 7],
        [9, 15, 22, 15],
        [9, 15, 22, 23],
        [22, 7, 35, 7],
      ],
      [
        [9, 15, 1],
        [22, 7, 0],
        [22, 15, 0],
        [22, 23, 0],
        [35, 7, 0],
      ],
    ),
    MapLayout.vertical: (
      [
        [12, 6, 12, 24],
        [12, 12, 24, 12],
        [12, 18, 24, 18],
        [12, 24, 24, 24],
      ],
      [
        [12, 6, 1],
        [24, 12, 0],
        [24, 18, 0],
        [24, 24, 0],
      ],
    ),
    MapLayout.freeform: (
      [
        [14, 12, 30, 8],
        [14, 12, 26, 22],
      ],
      [
        [14, 12, 1],
        [30, 8, 0],
        [26, 22, 0],
        [8, 22, 0],
      ],
    ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final (lines, dots) = _shapes[layout]!;
    double x(double value) => flip ? size.width - value : value;
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = AppMapSizes.diagramLine
      ..style = PaintingStyle.stroke;
    for (final l in lines) {
      canvas.drawLine(Offset(x(l[0]), l[1]), Offset(x(l[2]), l[3]), linePaint);
    }
    final dotPaint = Paint()..color = dot;
    for (final d in dots) {
      canvas.drawCircle(
        Offset(x(d[0]), d[1]),
        d[2] == 1 ? AppMapSizes.diagramRoot : AppMapSizes.diagramDot,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter old) =>
      old.layout != layout ||
      old.line != line ||
      old.dot != dot ||
      old.flip != flip;
}
