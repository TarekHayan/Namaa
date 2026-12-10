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
import 'map_node_metrics.dart';
import 'map_sticky_border.dart';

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

/// The idea color a kind draws when no color was chosen (central: the
/// theme's accent, which is not one of the six): a main idea is blue, a branch
/// purple, a task green and a note yellow. Position in the six idea colors.
int? mapDefaultColorIndex(MindMapNodeKind kind) => switch (kind) {
  MindMapNodeKind.central => null,
  MindMapNodeKind.mainIdea => AppMapColors.blue,
  MindMapNodeKind.branch => AppMapColors.purple,
  MindMapNodeKind.task => AppMapColors.green,
  MindMapNodeKind.note => AppMapColors.yellow,
};

/// The colors of an idea: its accent, its fill and its outline, resolved in
/// the active theme. A chosen color wins; with none chosen the idea draws the
/// default of its kind (stored colors are never rewritten).
final class MapNodePalette {
  MapNodePalette(AppColors colors, MindMapNode node, int level)
    : accent = _accent(colors, node) {
    fill = Color.alphaBlend(
      accent.withValues(alpha: AppMapLevelLooks.fillShare(level)),
      colors.surface,
    );
    outline = accent;
    outlineWidth = AppMapLevelLooks.borderWidth(level);
  }

  static Color _accent(AppColors colors, MindMapNode node) {
    if (node.appearance.colorChosen) {
      return AppMapColors.resolve(node.appearance.argb, colors);
    }
    final index = mapDefaultColorIndex(node.kind);
    return index == null ? colors.primary : colors.mapNodes[index];
  }

  final Color accent;
  late final Color fill;
  late final Color outline;
  late final double outlineWidth;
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
    required this.level,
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

  /// The idea's level in the map: 0 for the central idea, 1 for a main idea,
  /// 2 and deeper below (from `MapLevelLook.levelsOf`).
  final int level;
  final bool selected;

  /// Whether the description is drawn (zoomed in enough).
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
    final style = MapNodeStyle.of(node, level);
    final spec = style.spec;
    final shape = style.shape;
    final central = style.central;
    final palette = MapNodePalette(colors, node, level);
    final round = style.stacked;
    final sticky = style.sticky;
    final done = status == MindMapNodeStatus.completed;
    final dropping =
        dragState == MapNodeDragState.dropValid ||
        dragState == MapNodeDragState.dropInvalid;
    final radius = switch (shape) {
      MapNodeShape.rectangle => AppMapSizes.rectangleRadius,
      MapNodeShape.pill => size.height / 2,
      MapNodeShape.circle => size.shortestSide / 2,
      MapNodeShape.square => AppMapSizes.noteRadius,
      _ => AppMapSizes.kindRoundedRadius,
    };
    // The default color keeps the central idea on the theme's primary; any
    // chosen color fills it at full strength, with dark ink (the idea colors
    // are light).
    final centralChosen = central && node.appearance.colorChosen;
    final fill = central
        ? palette.accent
        : dropping && dragState == MapNodeDragState.dropValid
        ? colors.accentSoft
        : sticky
        ? Color.alphaBlend(
            palette.accent.withValues(alpha: AppMapSizes.noteFillShare),
            colors.surface,
          )
        : palette.fill;
    final centralInk = centralChosen
        ? colors.textPrimary
        : colors.onAccentStrong;
    final foreground = central ? centralInk : colors.textPrimary;
    final muted = central ? centralInk : colors.textSecondary;
    final ring = selected || highlighted;
    final shadows = [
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
    ];
    // A sticky note is drawn as its own outline (the folded corner); every
    // other idea is a box with its corners and its border.
    final Decoration decoration = sticky
        ? ShapeDecoration(
            color: fill,
            shadows: shadows,
            shape: MapStickyBorder(
              radius: AppMapSizes.noteRadius,
              fold: AppMapSizes.noteFold,
              foldColor: Color.alphaBlend(
                palette.accent.withValues(alpha: AppMapSizes.noteFoldShare),
                colors.surface,
              ),
            ),
          )
        : BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border:
                central || dropping || dragState == MapNodeDragState.dragging
                ? null
                : Border.all(
                    color: palette.outline,
                    width: palette.outlineWidth,
                  ),
            boxShadow: shadows,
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
        textAlign: round || central ? TextAlign.center : TextAlign.start,
        maxLines: spec.titleMaxLines,
        overflow: spec.titleMaxLines == null ? null : TextOverflow.ellipsis,
        textDirection: AppTypography.directionFor(node.title, direction),
        style: titleStyle,
      );
    }

    Widget? body() => detail && description.isNotEmpty && rename == null
        ? Text(
            description,
            maxLines: MapTextMetrics.descriptionLines,
            overflow: TextOverflow.ellipsis,
            textAlign: round ? TextAlign.center : TextAlign.start,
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
            cell: !round,
          );
    final linkIcon = link == MapNodeLink.none
        ? null
        : Icon(
            link == MapNodeLink.linked ? AppIcons.link : AppIcons.unlink,
            size: AppMapSizes.linkMark,
            color: muted,
          );
    final Widget content;
    if (central) {
      content = Padding(
        padding: round
            ? const EdgeInsets.all(AppMapLevelLooks.roundPadding)
            : EdgeInsets.symmetric(
                horizontal: spec.horizontalPadding,
                vertical: spec.verticalPadding,
              ),
        child: Center(child: title()),
      );
    } else if (round) {
      final marks = [?mark, ?linkIcon];
      content = Padding(
        padding: sticky
            ? EdgeInsets.symmetric(
                horizontal: spec.horizontalPadding,
                vertical: spec.verticalPadding,
              )
            : const EdgeInsets.all(AppMapLevelLooks.roundPadding),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (marks.isNotEmpty) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < marks.length; i++) ...[
                      if (i > 0)
                        const SizedBox(width: AppMapLevelLooks.roundRowGap),
                      marks[i],
                    ],
                  ],
                ),
                const SizedBox(height: AppMapLevelLooks.roundRowBottom),
              ],
              title(),
              ?body(),
            ],
          ),
        ),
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
