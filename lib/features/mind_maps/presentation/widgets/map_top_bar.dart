import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_pill.dart';

import '../mind_maps_strings.dart';

const Key kMindMapBackKey = Key('mind_map_back');
const Key kMindMapTitleKey = Key('mind_map_title');
const Key kMindMapUndoKey = Key('mind_map_undo');
const Key kMindMapRedoKey = Key('mind_map_redo');
const Key kMindMapApplyLayoutKey = Key('mind_map_apply_layout');
const Key kMindMapMoreKey = Key('mind_map_more');
const Key kMindMapMenuProjectKey = Key('mind_map_menu_project');
const Key kMindMapProgressKey = Key('mind_map_progress');
const Key kMindMapSyncingKey = Key('mind_map_syncing');

enum _MoreAction { fit, rename, project }

/// The editor's slim floating top bar over the canvas: back, title with task
/// progress (and optional syncing / linked chip), undo, redo, arrange/appearance
/// button and a «more» menu. At 320 px or large text it wraps cleanly into two
/// rows.
class MapTopBar extends StatelessWidget {
  const MapTopBar({
    super.key,
    required this.strings,
    required this.wide,
    required this.title,
    required this.progressText,
    required this.hasTasks,
    required this.progress,
    required this.syncing,
    required this.linked,
    required this.canUndo,
    required this.canRedo,
    required this.arrangeOpen,
    required this.onBack,
    required this.onTitle,
    required this.onUndo,
    required this.onRedo,
    required this.onArrange,
    required this.onFit,
    this.onRenameMap,
    this.projectLabel,
    this.onProject,
  });

  final MindMapsStrings strings;
  final bool wide;
  final String title;
  final String progressText;
  final bool hasTasks;
  final double progress;
  final bool syncing;
  final bool linked;
  final bool canUndo;
  final bool canRedo;
  final bool arrangeOpen;
  final VoidCallback onBack;
  final VoidCallback onTitle;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback onArrange;
  final VoidCallback onFit;
  final VoidCallback? onRenameMap;
  final String? projectLabel;
  final VoidCallback? onProject;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);

    final backButton = IconButton(
      key: kMindMapBackKey,
      tooltip: strings.allMaps,
      onPressed: onBack,
      constraints: const BoxConstraints(
        minWidth: AppMapSizes.tool,
        minHeight: AppMapSizes.tool,
      ),
      icon: Icon(
        AppIcons.back,
        size: AppSizes.icon,
        color: colors.textSecondary,
      ),
    );

    final undoButton = _TopBarIconButton(
      key: kMindMapUndoKey,
      icon: AppIcons.undo,
      label: strings.undo,
      onPressed: canUndo ? onUndo : null,
      colors: colors,
    );

    final redoButton = _TopBarIconButton(
      key: kMindMapRedoKey,
      icon: AppIcons.redo,
      label: strings.redo,
      onPressed: canRedo ? onRedo : null,
      colors: colors,
    );

    final arrangeButton = _TopBarIconButton(
      key: kMindMapApplyLayoutKey,
      icon: AppIcons.preferences,
      label: strings.arrangeAndAppearance,
      active: arrangeOpen,
      onPressed: onArrange,
      colors: colors,
    );

    final moreMenu = AppMenuButton<_MoreAction>(
      key: kMindMapMoreKey,
      tooltip: strings.moreOptions,
      onSelected: (action) {
        switch (action) {
          case _MoreAction.fit:
            onFit();
          case _MoreAction.rename:
            onRenameMap?.call();
          case _MoreAction.project:
            onProject?.call();
        }
      },
      entries: [
        AppMenuEntry(
          value: _MoreAction.fit,
          label: strings.fit,
          icon: AppIcons.fullscreen,
        ),
        if (onRenameMap != null)
          AppMenuEntry(
            value: _MoreAction.rename,
            label: strings.rename,
            icon: AppIcons.edit,
          ),
        if (projectLabel != null && onProject != null)
          AppMenuEntry(
            key: kMindMapMenuProjectKey,
            value: _MoreAction.project,
            label: projectLabel!,
            icon: AppIcons.project,
          ),
      ],
    );

    final titleBlock = Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      onTap: onTitle,
      child: InkWell(
        key: kMindMapTitleKey,
        onTap: onTitle,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMapSizes.tool),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s1 + 2,
              vertical: AppSpacing.s1,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: AppTypography.directionFor(title, direction),
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.textPrimary,
                  ),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.s1 + 2,
                  runSpacing: AppSpacing.s1,
                  children: [
                    Text(
                      progressText,
                      key: kMindMapProgressKey,
                      style: AppTypography.role(
                        AppTextRole.caption,
                        colors.textSecondary,
                      ),
                    ),
                    if (hasTasks)
                      SizedBox(
                        width: AppMapSizes.topBarProgressWidth,
                        child: AppLinearProgress(progress: progress),
                      ),
                    if (syncing)
                      Text(
                        strings.syncing,
                        key: kMindMapSyncingKey,
                        style: AppTypography.role(
                          AppTextRole.captionStrong,
                          colors.accentText,
                        ),
                      ),
                    if (linked)
                      AppPill(label: strings.linkedCardChip, hairline: true),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, limits) {
        final maxWidth = limits.maxWidth;
        final boxWidth = wide
            ? math.min(AppMapSizes.topBarDesktopWidth, maxWidth)
            : maxWidth;
        final wrapToTwoLines =
            boxWidth < AppMapSizes.topBarCompactWrapWidth ||
            scaler.scale(14) > 18;

        return Center(
          widthFactor: 1,
          child: Container(
            width: boxWidth,
            constraints: const BoxConstraints(
              minHeight: AppMapSizes.topBarHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s1,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: AppMapSizes.topBarAlpha),
              borderRadius: BorderRadius.circular(AppMapSizes.topBarRadius),
              border: Border.all(color: colors.borderStrong),
              boxShadow: colors.raisedShadow,
            ),
            child: wrapToTwoLines
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          backButton,
                          Expanded(child: titleBlock),
                          moreMenu,
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [undoButton, redoButton, arrangeButton],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      backButton,
                      Expanded(child: titleBlock),
                      undoButton,
                      redoButton,
                      arrangeButton,
                      moreMenu,
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _TopBarIconButton extends StatelessWidget {
  const _TopBarIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.colors,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final AppColors colors;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = active
        ? colors.accentStrong
        : enabled
        ? colors.textSecondary
        : colors.textSecondary.withValues(alpha: 0.35);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: active ? colors.accentSoft : Colors.transparent,
        borderRadius: AppRadii.mdAll,
      ),
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        constraints: const BoxConstraints(
          minWidth: AppMapSizes.tool,
          minHeight: AppMapSizes.tool,
        ),
        icon: Icon(icon, size: AppSizes.icon, color: fg),
      ),
    );
  }
}
