import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../mind_maps_strings.dart';

const Key kMindMapBackKey = Key('mind_map_back');
const Key kMindMapTitleKey = Key('mind_map_title');
const Key kMindMapUndoKey = Key('mind_map_undo');
const Key kMindMapRedoKey = Key('mind_map_redo');
const Key kMindMapApplyLayoutKey = Key('mind_map_apply_layout');
const Key kMindMapSettingsKey = Key('mind_map_settings');
const Key kMindMapMoreKey = Key('mind_map_more');
const Key kMindMapProgressKey = Key('mind_map_progress');
const Key kMindMapSyncingKey = Key('mind_map_syncing');
const Key kMindMapTurnIntoTaskKey = Key('mind_map_turn_into_task');
const Key kMindMapLinkedToTaskKey = Key('mind_map_linked_to_task');

/// The editor's one top bar: back, the map's title with its progress line,
/// undo and redo, and (wide) «ترتيب» and «مظهر الخريطة» or (phone) a «⋮» that
/// holds them. A map with no Task shows «حوّلها لمهمة»; once it has one, a
/// small mark says it is linked.
class MapTopBar extends StatelessWidget {
  const MapTopBar({
    super.key,
    required this.strings,
    required this.wide,
    required this.title,
    required this.progressText,
    required this.progress,
    required this.syncing,
    required this.canUndo,
    required this.canRedo,
    required this.arrangeName,
    required this.arrangeOpen,
    required this.onBack,
    required this.onTitle,
    required this.onUndo,
    required this.onRedo,
    required this.onArrange,
    required this.onAppearance,
    this.onTurnIntoTask,
    this.linkedToTask = false,
  });

  final MindMapsStrings strings;
  final bool wide;
  final String title;
  final String progressText;
  final double progress;
  final bool syncing;
  final bool canUndo;
  final bool canRedo;
  final String arrangeName;
  final bool arrangeOpen;
  final VoidCallback onBack;
  final VoidCallback onTitle;
  final VoidCallback? onUndo;
  final VoidCallback? onRedo;
  final VoidCallback onArrange;
  final VoidCallback onAppearance;

  /// Turns the map into a Task; null when the map cannot (it has one).
  final VoidCallback? onTurnIntoTask;
  final bool linkedToTask;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    return Container(
      constraints: BoxConstraints(
        minHeight: wide ? AppMapSizes.topBarWide : AppMapSizes.topBarPhone,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          _BackButton(
            label: strings.allMaps,
            showLabel: wide,
            onTap: onBack,
            color: colors.accentText,
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: title,
              excludeSemantics: true,
              onTap: onTitle,
              child: InkWell(
                key: kMindMapTitleKey,
                onTap: onTitle,
                borderRadius: AppRadii.mdAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s2,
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
                          textDirection: AppTypography.directionFor(
                            title,
                            direction,
                          ),
                          style: AppTypography.role(
                            AppTextRole.bodyStrong,
                            colors.textPrimary,
                          ),
                        ),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.s2,
                          children: [
                            SizedBox(
                              width: AppMapSizes.progressWidth,
                              height: AppMapSizes.progressHeight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.surfaceTertiary,
                                  borderRadius: AppRadii.fullAll,
                                ),
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: progress.clamp(0.0, 1.0),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: colors.primary,
                                        borderRadius: AppRadii.fullAll,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              progressText,
                              key: kMindMapProgressKey,
                              style: AppTypography.role(
                                AppTextRole.caption,
                                colors.textSecondary,
                              ),
                            ),
                            if (syncing)
                              Row(
                                key: kMindMapSyncingKey,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.sync,
                                    size: AppSizes.iconSm,
                                    color: colors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.s1),
                                  Text(
                                    strings.syncing,
                                    style: AppTypography.role(
                                      AppTextRole.caption,
                                      colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _ToolButton(
            key: kMindMapUndoKey,
            icon: AppIcons.undo,
            label: strings.undo,
            onTap: onUndo,
          ),
          _ToolButton(
            key: kMindMapRedoKey,
            icon: AppIcons.redo,
            label: strings.redo,
            onTap: onRedo,
          ),
          if (wide) ...[
            const SizedBox(width: AppSpacing.s1),
            Flexible(
              child: _TextTool(
                key: kMindMapApplyLayoutKey,
                icon: AppIcons.mindMaps,
                label: strings.arrangeCurrent(arrangeName),
                open: arrangeOpen,
                onTap: onArrange,
                showCaret: true,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Flexible(
              child: _TextTool(
                key: kMindMapSettingsKey,
                icon: AppIcons.theme,
                label: strings.mapAppearance,
                open: false,
                onTap: onAppearance,
                showCaret: false,
              ),
            ),
            if (onTurnIntoTask != null) ...[
              const SizedBox(width: AppSpacing.s2),
              Flexible(
                child: _TextTool(
                  key: kMindMapTurnIntoTaskKey,
                  icon: AppIcons.tasks,
                  label: strings.turnIntoTask,
                  open: false,
                  onTap: onTurnIntoTask!,
                  showCaret: false,
                ),
              ),
            ] else if (linkedToTask) ...[
              const SizedBox(width: AppSpacing.s2),
              _LinkedMark(label: strings.linkedToTask, showLabel: true),
            ],
            const SizedBox(width: AppSpacing.s1),
          ] else ...[
            if (onTurnIntoTask != null)
              _ToolButton(
                key: kMindMapTurnIntoTaskKey,
                icon: AppIcons.tasks,
                label: strings.turnIntoTask,
                onTap: onTurnIntoTask,
              )
            else if (linkedToTask)
              _LinkedMark(label: strings.linkedToTask, showLabel: false),
            _ToolButton(
              key: kMindMapMoreKey,
              icon: AppIcons.menu,
              label: strings.moreOptions,
              onTap: onArrange,
              selected: arrangeOpen,
            ),
          ],
        ],
      ),
    );
  }
}

/// «مرتبطة بمهمة»: the map already has its Task, so there is nothing to turn.
class _LinkedMark extends StatelessWidget {
  const _LinkedMark({required this.label, required this.showLabel});

  final String label;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Padding(
          key: kMindMapLinkedToTaskKey,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                AppIcons.link,
                size: AppSizes.iconMd,
                color: colors.accentText,
              ),
              if (showLabel) ...[
                const SizedBox(width: AppSpacing.s1),
                Text(
                  label,
                  style: AppTypography.role(
                    AppTextRole.captionStrong,
                    colors.accentText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({
    required this.label,
    required this.showLabel,
    required this.onTap,
    required this.color,
  });

  final String label;
  final bool showLabel;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      key: kMindMapBackKey,
      onTap: onTap,
      borderRadius: AppRadii.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.touchTarget,
          minHeight: AppSizes.touchTarget,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: showLabel ? AppSpacing.s3 : 0,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(AppIcons.back, size: AppSizes.iconMd, color: color),
              if (showLabel) ...[
                const SizedBox(width: AppSpacing.s2),
                Text(
                  label,
                  style: AppTypography.role(AppTextRole.labelStrong, color),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return IconButton(
      tooltip: label,
      onPressed: onTap,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppMapSizes.tool),
        backgroundColor: selected ? colors.surfaceTertiary : null,
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
      ),
      icon: Icon(
        icon,
        size: AppSizes.iconMd,
        color: onTap == null ? colors.textMuted : colors.textPrimary,
      ),
    );
  }
}

class _TextTool extends StatelessWidget {
  const _TextTool({
    super.key,
    required this.icon,
    required this.label,
    required this.open,
    required this.onTap,
    required this.showCaret,
  });

  final IconData icon;
  final String label;
  final bool open;
  final VoidCallback onTap;
  final bool showCaret;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      expanded: showCaret ? open : null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppMapSizes.toolSmall),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            color: open ? colors.accentSoft : null,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: open ? colors.primary : colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppSizes.iconMd, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.s2),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.textPrimary,
                  ),
                ),
              ),
              if (showCaret) ...[
                const SizedBox(width: AppSpacing.s2),
                Icon(
                  AppIcons.expand,
                  size: AppSizes.iconSm,
                  color: colors.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
