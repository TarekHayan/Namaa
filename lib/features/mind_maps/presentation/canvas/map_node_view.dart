import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/theme/namaa_theme.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

import '../../domain/map_note_attachments.dart';
import '../../domain/mind_map_node.dart';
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

/// The colors of an idea: its family accent, card fill and border, resolved in
/// the active theme. A chosen color wins; otherwise a passed [familyColor]
/// overrides the kind default (stored data is never rewritten).
final class MapNodePalette {
  MapNodePalette(
    AppColors colors,
    MindMapNode node,
    this.level, {
    Color? familyColor,
  }) : accent = _accent(colors, node, familyColor) {
    fill = node.kind == MindMapNodeKind.mainIdea
        ? Color.alphaBlend(
            accent.withValues(alpha: AppMapSizes.mainFillOpacity),
            colors.surface,
          )
        : colors.surface;
    outline = switch (node.kind) {
      MindMapNodeKind.central => Colors.transparent,
      MindMapNodeKind.mainIdea => accent.withValues(
        alpha: AppMapSizes.mainBorderOpacity,
      ),
      _ => colors.border,
    };
    outlineWidth = switch (node.kind) {
      MindMapNodeKind.central => 0,
      MindMapNodeKind.mainIdea => AppMapSizes.mainBorderWidth,
      MindMapNodeKind.branch => AppMapSizes.branchBorderWidth,
      MindMapNodeKind.task => AppMapSizes.taskBorderWidth,
      MindMapNodeKind.note => AppMapSizes.noteBorderWidth,
    };
  }

  static Color _accent(AppColors colors, MindMapNode node, Color? familyColor) {
    if (node.appearance.colorChosen) {
      return AppMapColors.resolve(node.appearance.argb, colors);
    }
    if (familyColor != null) return familyColor;
    final index = mapDefaultColorIndex(node.kind);
    return index == null ? colors.primary : colors.mapNodes[index];
  }

  final int level;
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
    required this.level,
    required this.selected,
    required this.detail,
    required this.semanticsLabel,
    this.dragState = MapNodeDragState.none,
    this.dropLabel,
    this.highlighted = false,
    this.hovered = false,
    this.hoverAmount = 0,
    this.pressed = false,
    this.focused = false,
    this.lowZoom = false,
    this.familyColor,
    this.taskCount,
    this.prevTaskCount,
    this.progressAnim,
    this.checkAnim,
    this.haloAnim,
    this.centralProgressText,
    this.centralNoTasksText,
    this.noteTailSide,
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

  /// What the idea shows: its own status, or a branch's worked-out state on a
  /// map a project holds; null for a note or when [showMark] is false.
  final MindMapNodeStatus? status;

  /// The idea's level in the map: 0 for central, 1 for main ideas, 2+ deeper.
  final int level;
  final bool selected;

  /// Whether the description is drawn (zoomed in enough).
  final bool detail;
  final String semanticsLabel;
  final MapNodeDragState dragState;

  /// The label above a valid drop target, or the short reason below a refused
  /// target.
  final String? dropLabel;

  /// The existing link of a tapped, already linked idea, shown for a moment.
  final bool highlighted;
  final bool hovered;

  /// Animated hover tint fraction (0..1) over 120 ms.
  final double hoverAmount;
  final bool pressed;
  final bool focused;
  final bool lowZoom;

  /// Resolved color-family accent for this subtree.
  final Color? familyColor;

  /// Done/total count of task descendants (or whole map on central).
  final ({int done, int total})? taskCount;
  final ({int done, int total})? prevTaskCount;
  final ValueListenable<double>? progressAnim;
  final ValueListenable<double>? checkAnim;
  final ValueListenable<double>? haloAnim;
  final String? centralProgressText;
  final String? centralNoTasksText;
  final MapNoteTailSide? noteTailSide;
  final String? statusLabel;

  /// Null for central, note, or project-linked branches.
  final VoidCallback? onStatusTap;
  final MapNodeRename? rename;

  /// Whether the status circle is drawn.
  final bool showMark;

  /// Goes on the status circle's tap area so tests can find it.
  final Key? statusKey;

  @override
  Widget build(BuildContext context) {
    final style = MapNodeStyle.of(node, level);
    final spec = style.spec;
    final central = style.central;
    final note = style.note;
    final mainIdea = style.mainIdea;
    final branch = style.branch;
    final palette = MapNodePalette(
      colors,
      node,
      level,
      familyColor: familyColor,
    );
    final done = !central && !note && status == MindMapNodeStatus.completed;
    final dropping =
        dragState == MapNodeDragState.dropValid ||
        dragState == MapNodeDragState.dropInvalid;
    final radius = branch ? size.height / 2 : spec.radius;
    final scale = metrics.textScaleFor(spec);
    final padFactor = math.min(scale, 1.5);
    final padH = spec.horizontalPadding * padFactor;
    final padV = spec.verticalPadding * padFactor;
    final gap = spec.gap * padFactor;
    final counts = taskCount;
    final direction = Directionality.of(context);

    final centralFill = palette.accent;
    final centralInk =
        ThemeData.estimateBrightnessForColor(centralFill) == Brightness.light
        ? colors.onAccentStrong
        : colors.textPrimary;

    final mapPalette = colors.mapPalette;
    final noteFill = node.appearance.colorChosen
        ? Color.alphaBlend(
            palette.accent.withValues(alpha: 0.25),
            mapPalette.noteFill,
          )
        : mapPalette.noteFill;
    final noteBorder = node.appearance.colorChosen
        ? palette.accent.withValues(alpha: 0.55)
        : mapPalette.noteBorder;

    final fill = central
        ? centralFill
        : note
        ? noteFill
        : done
        ? palette.fill.withValues(alpha: AppMapSizes.taskDoneSurfaceOpacity)
        : palette.fill;

    final foreground = central
        ? centralInk
        : note
        ? mapPalette.noteText
        : done
        ? colors.textPrimary.withValues(alpha: AppMapSizes.doneStrikeOpacity)
        : colors.textPrimary;
    final muted = central
        ? centralInk.withValues(alpha: AppMapSizes.centralSubtitleOpacity)
        : note
        ? mapPalette.noteText.withValues(alpha: 0.80)
        : colors.textSecondary;

    final titleMaxLines = lowZoom
        ? AppMapSizes.lowZoomTitleMaxLines
        : spec.titleMaxLines;
    final titleStyle = metrics.titleStyle.copyWith(
      color: foreground,
      decoration: done ? TextDecoration.lineThrough : null,
      decorationColor: foreground,
    );
    final descriptionStyle = metrics.descriptionStyle.copyWith(color: muted);
    final description = node.description?.trim() ?? '';

    Widget buildTitle() => Text(
      node.title,
      textAlign: TextAlign.start,
      maxLines: titleMaxLines,
      overflow: TextOverflow.ellipsis,
      textDirection: AppTypography.directionFor(node.title, direction),
      style: titleStyle,
    );

    Widget? buildDescription() =>
        detail && description.isNotEmpty && rename == null
        ? Padding(
            padding: const EdgeInsets.only(top: AppMapSizes.descriptionGap),
            child: Text(
              description,
              maxLines: MapTextMetrics.descriptionLines,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
              textDirection: AppTypography.directionFor(description, direction),
              style: descriptionStyle,
            ),
          )
        : null;

    final canShowMark = (style.task || style.branch) && showMark;
    final tapMinWidth = math.max(
      AppSizes.touchTarget,
      (branch ? AppMapSizes.branchStartPadding * padFactor : padH) +
          AppMapSizes.statusCircle +
          gap / 2,
    );

    Widget buildBody() {
      final renaming = rename;
      if (renaming != null) {
        return Padding(
          padding: const EdgeInsets.all(AppMapSizes.renameInset),
          child: Center(
            child: _RenameField(
              rename: renaming,
              style: titleStyle,
              colors: colors,
            ),
          ),
        );
      }

      if (central) {
        final doneCount = counts?.done ?? 0;
        final totalCount = counts?.total ?? 0;
        final subtitle = totalCount == 0
            ? (centralNoTasksText ?? '')
            : (centralProgressText ?? '$doneCount / $totalCount');
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildTitle(),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: AppMapSizes.centralSubtitleGap),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: AppTypography.directionFor(
                          subtitle,
                          direction,
                        ),
                        style: metrics.subtitleStyle.copyWith(color: muted),
                      ),
                    ],
                    ?buildDescription(),
                  ],
                ),
              ),
              SizedBox(width: gap),
              _CentralProgressRing(
                diameter: AppMapSizes.centralRingSize * scale,
                done: doneCount,
                total: totalCount,
                prevDone: prevTaskCount?.done,
                prevTotal: prevTaskCount?.total,
                progressAnim: progressAnim,
                ink: centralInk,
                scaler: metrics.scaler,
              ),
            ],
          ),
        );
      }

      if (note) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [buildTitle(), ?buildDescription()],
            ),
          ),
        );
      }

      if (mainIdea) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [buildTitle(), ?buildDescription()],
                ),
              ),
              if (counts != null && counts.total > 0) ...[
                SizedBox(width: gap),
                _CounterPill(
                  done: counts.done,
                  total: counts.total,
                  prevDone: prevTaskCount?.done,
                  prevTotal: prevTaskCount?.total,
                  progressAnim: progressAnim,
                  accent: palette.accent,
                  style: metrics.counterStyle,
                ),
              ],
            ],
          ),
        );
      }

      // Branch or task card.
      final textColumn = Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [buildTitle(), ?buildDescription()],
        ),
      );
      final mark = canShowMark
          ? _StatusMark(
              status: status,
              accent: palette.accent,
              colors: colors,
              label: statusLabel,
              onTap: onStatusTap,
              tapKey: statusKey,
              checkAnim: checkAnim,
            )
          : null;
      final startEdge = branch
          ? AppMapSizes.branchStartPadding * padFactor
          : padH;

      final row = Padding(
        padding: EdgeInsetsDirectional.only(
          start: startEdge,
          end: padH,
          top: padV,
          bottom: padV,
        ),
        child: Row(
          children: [
            if (mark != null) ...[mark, SizedBox(width: gap)],
            textColumn,
            if (branch && counts != null && counts.total > 0) ...[
              SizedBox(width: gap),
              _CounterPill(
                done: counts.done,
                total: counts.total,
                prevDone: prevTaskCount?.done,
                prevTotal: prevTaskCount?.total,
                progressAnim: progressAnim,
                accent: palette.accent,
                style: metrics.counterStyle,
              ),
            ],
          ],
        ),
      );

      final Widget content = branch
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: AppMapSizes.branchColorBarWidth,
                    child: ColoredBox(color: palette.accent),
                  ),
                  Positioned.fill(child: row),
                ],
              ),
            )
          : row;

      if (mark == null || onStatusTap == null) return content;

      // Guarantee a tap area of at least 48 px around the status circle without
      // visual overlap onto the card text beyond the status mark column.
      return Stack(
        children: [
          content,
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: tapMinWidth,
            child: Semantics(
              button: true,
              label: statusLabel,
              excludeSemantics: true,
              onTap: onStatusTap,
              child: GestureDetector(
                key: statusKey,
                behavior: HitTestBehavior.opaque,
                onTap: onStatusTap,
              ),
            ),
          ),
        ],
      );
    }

    final Widget cardShell;
    if (note) {
      final tailSide =
          noteTailSide ??
          (direction == TextDirection.rtl
              ? MapNoteTailSide.right
              : MapNoteTailSide.left);
      cardShell = CustomPaint(
        painter: _NoteBubblePainter(
          fill: fill,
          border: dropping || dragState == MapNodeDragState.dragging
              ? Colors.transparent
              : noteBorder,
          borderWidth: palette.outlineWidth,
          radius: radius,
          tailSide: tailSide,
          tailSize: AppMapSizes.noteTailSize,
        ),
        child: buildBody(),
      );
    } else {
      final showRing =
          selected || highlighted || focused || hovered || dropping;
      cardShell = DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
          border: central || dropping || dragState == MapNodeDragState.dragging
              ? (central && !showRing && dragState != MapNodeDragState.dragging
                    ? Border.all(
                        color: fill.withValues(
                          alpha: AppMapSizes.centralHaloOpacity,
                        ),
                        width: AppMapSizes.centralHaloWidth,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : null)
              : Border.all(color: palette.outline, width: palette.outlineWidth),
          boxShadow: dropping || dragState == MapNodeDragState.dragging
              ? null
              : central
              ? colors.raisedShadow
              : colors.cardShadow,
        ),
        child: buildBody(),
      );
    }

    Widget card = cardShell;
    if (dragState == MapNodeDragState.dragging) {
      card = AppDashedBorder(
        color: colors.borderStrong,
        radius: radius,
        child: card,
      );
    }

    // Outside focus / selection / hover rings: stroked outside with no fill,
    // so they never show through a translucent card fill.
    final Color? outerRingColor;
    final double outerRingWidth;
    final hoverFrac = hovered && hoverAmount <= 0
        ? 1.0
        : hoverAmount.clamp(0.0, 1.0);
    if (focused) {
      outerRingColor = mapPalette.focusRing;
      outerRingWidth = AppMapSizes.focusRingWidth;
    } else if (selected || highlighted) {
      outerRingColor = note ? mapPalette.noteSelected : colors.secondary;
      outerRingWidth = AppMapSizes.selectionRingWidth;
    } else if ((hovered || hoverFrac > 0) &&
        dragState == MapNodeDragState.none) {
      outerRingColor = mapPalette.focusRing.withValues(
        alpha: AppMapSizes.hoverRingOpacity * hoverFrac,
      );
      outerRingWidth = AppMapSizes.hoverRingWidth;
    } else {
      outerRingColor = null;
      outerRingWidth = 0;
    }

    final opacity = dragState == MapNodeDragState.dragging
        ? AppMapSizes.dragOpacity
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
              child: Opacity(opacity: opacity, child: card),
            ),
            if (haloAnim != null)
              ListenableBuilder(
                listenable: haloAnim!,
                builder: (context, _) {
                  final raw = haloAnim!.value.clamp(0.0, 1.0);
                  if (raw <= 0 || raw >= 1) return const SizedBox.shrink();
                  final reduced = AppMotion.reduced(context);
                  final t = AppMotion.standard.transform(raw);
                  final alphaShare = t < 0.3 ? t / 0.3 : (1.0 - t) / 0.7;
                  final alpha = (AppMotion.mapBranchHaloAlpha * alphaShare)
                      .clamp(0.0, 1.0);
                  final spread = reduced
                      ? (AppMotion.mapBranchHaloFrom +
                                AppMotion.mapBranchHaloTo) /
                            2
                      : AppMotion.mapBranchHaloFrom +
                            (AppMotion.mapBranchHaloTo -
                                    AppMotion.mapBranchHaloFrom) *
                                t;
                  return Positioned(
                    left: -spread / 2,
                    right: -spread / 2,
                    top: -spread / 2,
                    bottom: -spread / 2,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            radius + spread / 2,
                          ),
                          border: Border.all(
                            color: colors.mapNodes[AppMapColors.green]
                                .withValues(alpha: alpha),
                            width: 3,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            if (!dropping && outerRingColor != null)
              Positioned(
                left: -AppMapSizes.ringOffset,
                right: -AppMapSizes.ringOffset,
                top: -AppMapSizes.ringOffset,
                bottom: -AppMapSizes.ringOffset,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        radius + AppMapSizes.ringOffset,
                      ),
                      border: Border.all(
                        color: outerRingColor,
                        width: outerRingWidth,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      ),
                    ),
                  ),
                ),
              ),
            if (dropping)
              Positioned(
                left: -AppMapSizes.dropOutlineOffset,
                right: -AppMapSizes.dropOutlineOffset,
                top: -AppMapSizes.dropOutlineOffset,
                bottom: -AppMapSizes.dropOutlineOffset,
                child: IgnorePointer(
                  child: AppDashedBorder(
                    color: dragState == MapNodeDragState.dropValid
                        ? mapPalette.dropValid
                        : mapPalette.dropRefusedBorder,
                    radius: radius + AppMapSizes.dropOutlineOffset,
                    width: AppMapSizes.dropOutline,
                    outside: true,
                  ),
                ),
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
            if (dragState == MapNodeDragState.dropValid && dropText != null)
              Positioned(
                bottom: size.height + AppMapSizes.dropLabelGap,
                left: size.width / 2,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, 0),
                  child: _DropLabel(
                    text: dropText,
                    fill: mapPalette.dropValid,
                    ink: colors.onAccentStrong,
                    shadows: colors.raisedShadow,
                  ),
                ),
              ),
            if (dragState == MapNodeDragState.dropInvalid && dropText != null)
              Positioned(
                top: size.height + AppMapSizes.reasonTopGap,
                left: size.width / 2,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, 0),
                  child: _RefusedReasonPill(
                    text: dropText,
                    palette: mapPalette,
                    shadows: colors.raisedShadow,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CounterPill extends StatelessWidget {
  const _CounterPill({
    required this.done,
    required this.total,
    required this.accent,
    required this.style,
    this.prevDone,
    this.prevTotal,
    this.progressAnim,
  });

  final int done;
  final int total;
  final int? prevDone;
  final int? prevTotal;
  final ValueListenable<double>? progressAnim;
  final Color accent;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final label = '$done/$total';
    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppMapSizes.counterHorizontalPadding,
        vertical: AppMapSizes.counterVerticalPadding,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: AppMapSizes.counterFillOpacity),
        borderRadius: AppRadii.fullAll,
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        textDirection: TextDirection.ltr,
        style: style.copyWith(color: accent),
      ),
    );
    final changed =
        progressAnim != null &&
        prevDone != null &&
        prevTotal != null &&
        (prevDone != done || prevTotal != total);
    if (!changed) return pill;
    return ListenableBuilder(
      listenable: progressAnim!,
      builder: (context, child) {
        final t = AppMotion.standard.transform(progressAnim!.value);
        return Opacity(opacity: 0.4 + 0.6 * t, child: child);
      },
      child: pill,
    );
  }
}

class _CentralProgressRing extends StatelessWidget {
  const _CentralProgressRing({
    required this.diameter,
    required this.done,
    required this.total,
    required this.ink,
    required this.scaler,
    this.prevDone,
    this.prevTotal,
    this.progressAnim,
  });

  final double diameter;
  final int done;
  final int total;
  final int? prevDone;
  final int? prevTotal;
  final ValueListenable<double>? progressAnim;
  final Color ink;
  final TextScaler scaler;

  @override
  Widget build(BuildContext context) {
    final targetRatio = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    final prevRatio = (prevTotal == null || prevTotal! <= 0)
        ? targetRatio
        : ((prevDone ?? 0) / prevTotal!).clamp(0.0, 1.0);
    final stroke = diameter * AppMapSizes.centralRingStrokeRatio;

    Widget buildRing(double ratio) {
      final percent = total <= 0 ? 0 : (ratio * 100).round();
      final label = total <= 0 ? '' : '$percent%';
      return SizedBox(
        width: diameter,
        height: diameter,
        child: CustomPaint(
          painter: _RingPainter(
            progress: ratio,
            strokeWidth: stroke,
            trackColor: ink.withValues(
              alpha: AppMapSizes.centralRingTrackOpacity,
            ),
            progressColor: ink,
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              textScaler: scaler,
              textDirection: TextDirection.ltr,
              style: AppTypography.role(AppTextRole.captionStrong, ink)
                  .copyWith(
                    fontSize: AppMapSizes.centralRingTextSize,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                  ),
            ),
          ),
        ),
      );
    }

    if (progressAnim == null || (prevRatio - targetRatio).abs() < 0.001) {
      return buildRing(targetRatio);
    }
    return ListenableBuilder(
      listenable: progressAnim!,
      builder: (context, _) {
        final t = AppMotion.reduced(context)
            ? 1.0
            : AppMotion.standard.transform(progressAnim!.value);
        final ratio = prevRatio + (targetRatio - prevRatio) * t;
        return buildRing(ratio);
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.trackColor != trackColor ||
      old.progressColor != progressColor;
}

class _NoteBubblePainter extends CustomPainter {
  const _NoteBubblePainter({
    required this.fill,
    required this.border,
    required this.borderWidth,
    required this.radius,
    required this.tailSide,
    required this.tailSize,
  });

  final Color fill;
  final Color border;
  final double borderWidth;
  final double radius;
  final MapNoteTailSide tailSide;
  final double tailSize;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final body = Path()..addRRect(rrect);
    final tail = _tailPath(size);
    final unified = Path.combine(PathOperation.union, body, tail);

    canvas.drawPath(
      unified,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    if (borderWidth > 0 && border.a > 0) {
      canvas.drawPath(
        unified,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth,
      );
    }
  }

  Path _tailPath(Size size) {
    final t = tailSize;
    final h = size.height;
    final w = size.width;
    return switch (tailSide) {
      MapNoteTailSide.left =>
        Path()
          ..moveTo(2, h - 22)
          ..quadraticBezierTo(-t * 0.45, h - 14, -t, h - 10)
          ..quadraticBezierTo(-t * 0.4, h - 5, 2, h - 8)
          ..close(),
      MapNoteTailSide.right =>
        Path()
          ..moveTo(w - 2, h - 22)
          ..quadraticBezierTo(w + t * 0.45, h - 14, w + t, h - 10)
          ..quadraticBezierTo(w + t * 0.4, h - 5, w - 2, h - 8)
          ..close(),
      MapNoteTailSide.top =>
        Path()
          ..moveTo(w / 2 - 7, 2)
          ..quadraticBezierTo(w / 2 - 4, -t * 0.45, w / 2, -t)
          ..quadraticBezierTo(w / 2 + 4, -t * 0.45, w / 2 + 7, 2)
          ..close(),
      MapNoteTailSide.bottom =>
        Path()
          ..moveTo(w / 2 - 7, h - 2)
          ..quadraticBezierTo(w / 2 - 4, h + t * 0.45, w / 2, h + t)
          ..quadraticBezierTo(w / 2 + 4, h + t * 0.45, w / 2 + 7, h - 2)
          ..close(),
    };
  }

  @override
  bool shouldRepaint(_NoteBubblePainter old) =>
      old.fill != fill ||
      old.border != border ||
      old.borderWidth != borderWidth ||
      old.radius != radius ||
      old.tailSide != tailSide ||
      old.tailSize != tailSize;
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
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppMapSizes.renameRadius),
      borderSide: BorderSide(
        color: colors.secondary,
        width: AppMapSizes.renameBorderWidth,
      ),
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
          style: style.copyWith(
            color: colors.textPrimary,
            fontSize: AppMapSizes.renameFontSize,
            decoration: TextDecoration.none,
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => rename.onSubmit(),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: true,
            fillColor: colors.background.withValues(
              alpha: AppMapSizes.renameFillOpacity,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppMapSizes.renameHorizontalPadding,
              vertical: AppSpacing.s1,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
      ),
    );
  }
}

class _DropLabel extends StatelessWidget {
  const _DropLabel({
    required this.text,
    required this.fill,
    required this.ink,
    required this.shadows,
  });

  final String text;
  final Color fill;
  final Color ink;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: AppRadii.fullAll,
      boxShadow: shadows,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.mindMaps, size: AppSizes.iconSm, color: ink),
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

class _RefusedReasonPill extends StatelessWidget {
  const _RefusedReasonPill({
    required this.text,
    required this.palette,
    required this.shadows,
  });

  final String text;
  final AppMapPalette palette;
  final List<BoxShadow> shadows;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: AppMapSizes.reasonMaxWidth),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: palette.dropRefusedBackground,
        borderRadius: BorderRadius.circular(AppMapSizes.reasonRadius),
        border: Border.all(color: palette.dropRefusedBorder),
        boxShadow: shadows,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppMapSizes.reasonHorizontalPadding,
          vertical: AppMapSizes.reasonVerticalPadding,
        ),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style:
              AppTypography.role(
                AppTextRole.captionStrong,
                palette.dropRefusedText,
              ).copyWith(
                fontSize: AppMapSizes.reasonFontSize,
                height: AppMapSizes.reasonLineHeight,
              ),
        ),
      ),
    ),
  );
}

/// The round 22 px status mark: empty, half filled or a check.
class _StatusMark extends StatelessWidget {
  const _StatusMark({
    required this.status,
    required this.accent,
    required this.colors,
    required this.label,
    required this.onTap,
    this.tapKey,
    this.checkAnim,
  });

  final MindMapNodeStatus? status;
  final Color accent;
  final AppColors colors;
  final String? label;
  final VoidCallback? onTap;
  final Key? tapKey;
  final ValueListenable<double>? checkAnim;

  @override
  Widget build(BuildContext context) {
    final done = status == MindMapNodeStatus.completed;
    final started = status == MindMapNodeStatus.inProgress;
    final checkIcon = Icon(
      AppIcons.check,
      size: AppMapSizes.statusCheckIcon,
      color: colors.onAccentStrong,
    );
    final Widget? animatedCheck;
    if (!done) {
      animatedCheck = null;
    } else if (checkAnim == null) {
      animatedCheck = checkIcon;
    } else {
      animatedCheck = ListenableBuilder(
        listenable: checkAnim!,
        builder: (context, child) {
          final reduced = AppMotion.reduced(context);
          final t = reduced
              ? checkAnim!.value
              : AppMotion.standard.transform(checkAnim!.value);
          return Opacity(
            opacity: t,
            child: reduced
                ? child
                : Transform.scale(
                    scale:
                        AppMotion.mapCheckFromScale +
                        (1 - AppMotion.mapCheckFromScale) * t,
                    child: child,
                  ),
          );
        },
        child: checkIcon,
      );
    }

    final mark = Container(
      width: AppMapSizes.statusCircle,
      height: AppMapSizes.statusCircle,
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
                width: AppMapSizes.statusCircleStroke,
              ),
      ),
      child: animatedCheck,
    );
    if (onTap == null) return mark;
    // Semantics/tap overlay on branch/task covers >= 48 px; when mark itself is
    // rendered inside an unlocked tap container without overlay, keep tapKey on
    // the parent stack overlay to avoid duplicate GlobalKeys.
    return mark;
  }
}
