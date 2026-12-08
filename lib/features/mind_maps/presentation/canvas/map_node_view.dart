import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../map_icons.dart';
import 'map_node_metrics.dart';

/// What an idea looks like while an idea is being dragged.
enum MapNodeDragState {
  none,

  /// This idea is the one being dragged: it stays as a faded, dashed place.
  dragging,

  /// The dragged idea would become a child of this one.
  dropValid,

  /// The dragged idea cannot move under this one.
  dropInvalid,
}

/// The link of an idea to a Task.
enum MapNodeLink { none, linked, unavailable }

/// The colors of an idea: its accent, its fill and its outline, resolved in
/// the active theme.
final class MapNodePalette {
  MapNodePalette(AppColors colors, int argb, MapNodeShape shape)
    : accent = AppMapColors.resolve(argb, colors),
      glass = shape == MapNodeShape.glass {
    final base = glass ? colors.background : colors.surface;
    final tint = glass ? AppMapSizes.glassTint : AppMapSizes.tint;
    fill = Color.alphaBlend(accent.withValues(alpha: tint), base);
    outline = glass ? colors.borderStrong : accent;
  }

  final Color accent;
  final bool glass;
  late final Color fill;
  late final Color outline;
}

/// One idea as drawn on the canvas, at the exact [size] the metrics measured.
/// It does not know about gestures: the canvas wraps it.
class MapNodeView extends StatelessWidget {
  const MapNodeView({
    super.key,
    required this.node,
    required this.size,
    required this.colors,
    required this.metrics,
    required this.status,
    required this.link,
    required this.central,
    required this.selected,
    required this.detail,
    required this.semanticsLabel,
    this.dragState = MapNodeDragState.none,
    this.dropLabel,
    this.highlighted = false,
    this.statusLabel,
    this.onStatusTap,
    this.rename,
    this.showMark = true,
    this.statusKey,
  });

  final MindMapNode node;
  final Size size;
  final AppColors colors;
  final MapTextMetrics metrics;

  /// What the idea shows: its own status, the Task's for a linked idea, or
  /// null when the Task is not available.
  final MindMapNodeStatus? status;
  final MapNodeLink link;
  final bool central;
  final bool selected;

  /// Whether the description and the icon are drawn (zoomed in enough).
  final bool detail;
  final String semanticsLabel;
  final MapNodeDragState dragState;

  /// The label above a drop target: where the idea would go, or why not.
  final String? dropLabel;

  /// The existing link of a tapped, already linked idea, shown for a moment.
  final bool highlighted;
  final String? statusLabel;

  /// Null for the central idea, which has no mark.
  final VoidCallback? onStatusTap;
  final MapNodeRename? rename;

  /// Whether the status mark is drawn (not in the appearance preview).
  final bool showMark;

  /// Goes on the status mark's tap area so tests can find it.
  final Key? statusKey;

  @override
  Widget build(BuildContext context) {
    final spec = nodeSpec(node, central: central);
    final shape = central
        ? MapNodeShape.roundedRectangle
        // TODO(T124): use MapLevelLook.effective(node, level).shape once the
        // canvas knows each node's level (MapLevelLook.levelsOf).
        : node.appearance.shape ?? MapNodeShape.roundedRectangle;
    final palette = MapNodePalette(colors, node.appearance.argb, shape);
    final circle = !central && shape == MapNodeShape.circle;
    final done = status == MindMapNodeStatus.completed;
    final dropping =
        dragState == MapNodeDragState.dropValid ||
        dragState == MapNodeDragState.dropInvalid;
    final radius = central
        ? AppMapSizes.centralRadius
        : switch (shape) {
            // TODO(T124): square gets its own radius 6 and size growth.
            MapNodeShape.rectangle ||
            MapNodeShape.square => AppMapSizes.rectangleRadius,
            MapNodeShape.pill => size.height / 2,
            MapNodeShape.circle ||
            MapNodeShape.ellipse => size.shortestSide / 2,
            _ => AppMapSizes.roundedRadius,
          };
    final fill = central
        ? colors.primary
        : dropping && dragState == MapNodeDragState.dropValid
        ? colors.accentSoft
        : palette.fill;
    final foreground = central ? colors.onAccentStrong : colors.textPrimary;
    final muted = central ? colors.onAccentStrong : colors.textSecondary;
    final ring = selected || highlighted;
    final decoration = BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      border: central || dropping || dragState == MapNodeDragState.dragging
          ? null
          : Border.all(
              color: palette.outline,
              width: palette.glass
                  ? AppMapSizes.glassOutline
                  : AppMapSizes.nodeOutline,
            ),
      boxShadow: [
        if (ring) ...[
          BoxShadow(
            color: colors.background,
            spreadRadius: AppMapSizes.selectionGap,
          ),
          BoxShadow(
            color: colors.primary,
            spreadRadius: AppMapSizes.selectionGap + AppMapSizes.selectionRing,
          ),
          ...colors.overlayShadow,
        ] else if (central)
          ...colors.raisedShadow
        else
          ...colors.cardShadow,
      ],
    );

    final titleStyle = metrics.titleStyle.copyWith(
      color: foreground,
      decoration: done ? TextDecoration.lineThrough : null,
    );
    final descriptionStyle = metrics.descriptionStyle.copyWith(color: muted);
    final description = node.description?.trim() ?? '';
    final direction = Directionality.of(context);

    Widget title() {
      final renaming = rename;
      if (renaming != null) {
        return _RenameField(
          rename: renaming,
          style: titleStyle,
          colors: colors,
        );
      }
      return Text(
        node.title,
        textAlign: circle || central ? TextAlign.center : TextAlign.start,
        textDirection: AppTypography.directionFor(node.title, direction),
        style: titleStyle,
      );
    }

    Widget? body() => detail && description.isNotEmpty && rename == null
        ? Text(
            description,
            maxLines: MapTextMetrics.descriptionLines,
            overflow: TextOverflow.ellipsis,
            textAlign: circle ? TextAlign.center : TextAlign.start,
            textDirection: AppTypography.directionFor(description, direction),
            style: descriptionStyle,
          )
        : null;

    final mark = central || !showMark
        ? null
        : _StatusMark(
            status: status,
            accent: palette.accent,
            colors: colors,
            label: statusLabel,
            onTap: onStatusTap,
            tapKey: statusKey,
            cell: !circle,
          );
    final linkIcon = link == MapNodeLink.none
        ? null
        : Icon(
            link == MapNodeLink.linked ? AppIcons.link : AppIcons.unlink,
            size: AppMapSizes.linkMark,
            color: muted,
          );
    final icon = central || circle ? null : mapIconData(node.appearance.icon);

    final Widget content;
    if (circle) {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.s2),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (mark != null) ...[
                mark,
                const SizedBox(height: AppSpacing.s1),
              ],
              title(),
              ?body(),
            ],
          ),
        ),
      );
    } else if (central) {
      content = Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spec.horizontalPadding,
          vertical: spec.verticalPadding,
        ),
        child: Center(child: title()),
      );
    } else {
      content = Padding(
        padding: EdgeInsets.symmetric(
          horizontal: spec.horizontalPadding,
          vertical: spec.verticalPadding,
        ),
        child: Row(
          children: [
            ?mark,
            if (icon != null && detail) ...[
              Icon(icon, size: spec.iconSize, color: palette.accent),
              const SizedBox(width: AppMapSizes.nodeGap),
            ] else if (icon != null) ...[
              SizedBox(width: spec.iconSize),
              const SizedBox(width: AppMapSizes.nodeGap),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title(), ?body()],
              ),
            ),
            if (linkIcon != null) ...[
              const SizedBox(width: AppMapSizes.nodeGap),
              linkIcon,
            ],
          ],
        ),
      );
    }

    Widget node0 = DecoratedBox(decoration: decoration, child: content);
    if (dragState == MapNodeDragState.dragging) {
      node0 = AppDashedBorder(
        color: colors.borderStrong,
        radius: radius,
        child: node0,
      );
    } else if (dropping) {
      node0 = AppDashedBorder(
        color: dragState == MapNodeDragState.dropValid
            ? colors.primary
            : colors.textMuted,
        radius: radius,
        width: AppMapSizes.dropOutline,
        child: node0,
      );
    }
    final opacity = dragState == MapNodeDragState.dragging
        ? AppMapSizes.dragOpacity
        : done
        ? AppMapSizes.doneOpacity
        : 1.0;
    final dropText = dropLabel;
    return Semantics(
      container: true,
      label: semanticsLabel,
      button: true,
      selected: selected,
      excludeSemantics: true,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Opacity(opacity: opacity, child: node0),
            ),
            if (rename?.error case final error?)
              Positioned(
                top: size.height + AppMapSizes.dropLabelGap,
                left: 0,
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    softWrap: false,
                    style: AppTypography.role(
                      AppTextRole.captionStrong,
                      colors.errorText,
                    ),
                  ),
                ),
              ),
            if (dropping && dropText != null)
              Positioned(
                bottom: size.height + AppMapSizes.dropLabelGap,
                left: size.width / 2,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, 0),
                  child: _DropLabel(
                    text: dropText,
                    valid: dragState == MapNodeDragState.dropValid,
                    colors: colors,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The in-place rename field of an idea: its text controller, what Enter and
/// Esc do, and the line shown under the field when the title is blank.
final class MapNodeRename {
  const MapNodeRename({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.onCancel,
    required this.label,
    this.error,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  /// What a screen reader calls the field.
  final String label;
  final String? error;
}

class _RenameField extends StatelessWidget {
  const _RenameField({
    required this.rename,
    required this.style,
    required this.colors,
  });

  final MapNodeRename rename;
  final TextStyle style;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: AppRadii.smAll,
      borderSide: BorderSide(color: color, width: AppSizes.outline),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): rename.onCancel,
      },
      child: Semantics(
        label: rename.label,
        textField: true,
        child: TextField(
          controller: rename.controller,
          focusNode: rename.focusNode,
          autofocus: true,
          style: style.copyWith(decoration: TextDecoration.none),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => rename.onSubmit(),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: true,
            fillColor: colors.surface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s2,
            ),
            border: border(colors.primary),
            enabledBorder: border(colors.primary),
            focusedBorder: border(colors.primary),
          ),
        ),
      ),
    );
  }
}

class _DropLabel extends StatelessWidget {
  const _DropLabel({
    required this.text,
    required this.valid,
    required this.colors,
  });

  final String text;
  final bool valid;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final fill = valid ? colors.primary : colors.surface;
    final ink = valid ? colors.onAccentStrong : colors.textSecondary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadii.fullAll,
        boxShadow: colors.raisedShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s3,
          vertical: AppSpacing.s2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              valid ? AppIcons.mindMaps : AppIcons.close,
              size: AppSizes.iconSm,
              color: ink,
            ),
            const SizedBox(width: AppSpacing.s2),
            Text(
              text,
              maxLines: 1,
              softWrap: false,
              style: AppTypography.role(AppTextRole.captionStrong, ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round status mark: empty, half filled or a check. Its tap area is the
/// whole strip at the start of the idea.
class _StatusMark extends StatelessWidget {
  const _StatusMark({
    required this.status,
    required this.accent,
    required this.colors,
    required this.label,
    required this.onTap,
    required this.cell,
    this.tapKey,
  });

  final MindMapNodeStatus? status;
  final Color accent;
  final AppColors colors;
  final String? label;
  final VoidCallback? onTap;

  /// Takes the mark's gap too and the idea's whole height, so the tap area is
  /// larger than the mark.
  final bool cell;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    final done = status == MindMapNodeStatus.completed;
    final started = status == MindMapNodeStatus.inProgress;
    final mark = Container(
      width: AppMapSizes.statusMark,
      height: AppMapSizes.statusMark,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? accent : null,
        gradient: started
            ? SweepGradient(
                transform: const GradientRotation(-math.pi / 2),
                colors: [
                  accent,
                  accent,
                  Colors.transparent,
                  Colors.transparent,
                ],
                stops: const [0, 0.5, 0.5, 1],
              )
            : null,
        border: done
            ? null
            : Border.all(
                color: started ? accent : colors.textMuted,
                width: AppMapSizes.statusRing,
              ),
      ),
      child: done
          ? Icon(
              AppIcons.check,
              size: AppMapSizes.statusCheck,
              color: colors.onAccentStrong,
            )
          : null,
    );
    final Widget target = cell
        ? SizedBox(
            width: AppMapSizes.statusMark + AppMapSizes.nodeGap,
            height: double.infinity,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: mark,
            ),
          )
        : mark;
    if (onTap == null) return target;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: tapKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: target,
      ),
    );
  }
}
