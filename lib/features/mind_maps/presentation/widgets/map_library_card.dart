import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_ink_surface.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';

import '../map_labels.dart';
import '../mind_maps_strings.dart';
import 'map_library_thumbnail.dart';

const Key kMapLibraryConfirmDeleteKey = Key('mind_map_confirm_delete');
const Key kMapLibraryCancelDeleteKey = Key('mind_map_cancel_delete');

/// What a card's menu can do; the screen runs them.
enum MapCardAction { rename, describe, duplicate, project, delete }

/// One map of the library: its title and description (two lines each), the
/// progress bar with its percent, the counts and the day it was edited. The
/// whole card opens the map; «⋮» holds rename, describe, duplicate and
/// delete, and delete asks inside the card.
class MapLibraryCard extends StatefulWidget {
  const MapLibraryCard({
    super.key,
    required this.summary,
    required this.strings,
    required this.now,
    required this.localeName,
    required this.onOpen,
    required this.onRename,
    required this.onDescribe,
    required this.onDuplicate,
    required this.onDelete,
    this.linked = false,
    this.onProject,
  });

  final MapSummary summary;
  final MindMapsStrings strings;
  final DateTime now;
  final String localeName;
  final VoidCallback onOpen;
  final VoidCallback onRename;
  final VoidCallback onDescribe;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  /// A live project holds this map: the card says so.
  final bool linked;

  /// «تحويل لمشروع» (a free map) or «فتح المشروع» (a linked one); the entry is
  /// hidden when the app gives no way to a project.
  final VoidCallback? onProject;

  @override
  State<MapLibraryCard> createState() => _MapLibraryCardState();
}

class _MapLibraryCardState extends State<MapLibraryCard> {
  bool _confirming = false;

  void _select(MapCardAction action) {
    switch (action) {
      case MapCardAction.rename:
        widget.onRename();
      case MapCardAction.describe:
        widget.onDescribe();
      case MapCardAction.duplicate:
        widget.onDuplicate();
      case MapCardAction.project:
        widget.onProject?.call();
      case MapCardAction.delete:
        setState(() => _confirming = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final map = widget.summary.map;
    final id = map.id;
    if (_confirming) {
      return AppInlineConfirmation(
        title: strings.deleteMapQuestion(map.title),
        body: widget.linked
            ? strings.deleteLinkedMapBody
            : strings.deleteMapBody,
        confirmLabel: strings.delete,
        cancelLabel: strings.cancel,
        confirmKey: kMapLibraryConfirmDeleteKey,
        cancelKey: kMapLibraryCancelDeleteKey,
        onConfirm: widget.onDelete,
        onCancel: () => setState(() => _confirming = false),
      );
    }
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    final hasTasks = widget.summary.nodeCount > 0;
    final percent = widget.summary.progressPercent;
    final countText = hasTasks
        ? strings.centralProgress(
            widget.summary.completedCount,
            widget.summary.nodeCount,
          )
        : strings.centralNoTasks;

    return AppInkSurface(
      key: ValueKey('mind-map-$id'),
      color: colors.surface,
      borderColor: colors.border,
      radius: AppMapSizes.cardRadius,
      onTap: widget.onOpen,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MapLibraryThumbnail(
              graph: widget.summary.graph,
              colors: colors,
              rtl: direction == TextDirection.rtl,
            ),
            const SizedBox(height: AppSpacing.s3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s1),
                    child: Text(
                      map.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textDirection: AppTypography.directionFor(
                        map.title,
                        direction,
                      ),
                      style: AppTypography.role(
                        AppTextRole.bodyStrong,
                        colors.textPrimary,
                      ),
                    ),
                  ),
                ),
                AppMenuButton<MapCardAction>(
                  key: ValueKey('mind-map-menu-$id'),
                  tooltip: strings.cardMenu,
                  onSelected: _select,
                  entries: [
                    AppMenuEntry(
                      key: ValueKey('mind-map-rename-$id'),
                      value: MapCardAction.rename,
                      label: strings.rename,
                      icon: AppIcons.edit,
                    ),
                    AppMenuEntry(
                      key: ValueKey('mind-map-description-$id'),
                      value: MapCardAction.describe,
                      label: strings.editDescription,
                      icon: AppIcons.text,
                    ),
                    AppMenuEntry(
                      key: ValueKey('mind-map-duplicate-$id'),
                      value: MapCardAction.duplicate,
                      label: strings.duplicate,
                      icon: AppIcons.copy,
                    ),
                    if (widget.onProject != null)
                      AppMenuEntry(
                        key: ValueKey('mind-map-project-$id'),
                        value: MapCardAction.project,
                        label: widget.linked
                            ? strings.openProject
                            : strings.convertToProject,
                        icon: AppIcons.project,
                      ),
                    AppMenuEntry(
                      key: ValueKey('mind-map-delete-$id'),
                      value: MapCardAction.delete,
                      label: strings.delete,
                      icon: AppIcons.delete,
                      destructive: true,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s1),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s1,
              children: [
                Text(
                  countText,
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textSecondary,
                  ),
                ),
                Text(
                  '·',
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textMuted,
                  ),
                ),
                Text(
                  strings.editedLabel(
                    map.updatedAt,
                    widget.now,
                    widget.localeName,
                  ),
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textSecondary,
                  ),
                ),
                if (widget.linked)
                  AppPill(
                    key: ValueKey('mind-map-linked-$id'),
                    label: strings.linkedCardChip,
                    tone: AppPillTone.neutral,
                    icon: AppIcons.project,
                    textRole: AppTextRole.captionStrong,
                    minHeight: 24,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s2,
                    ),
                  ),
              ],
            ),
            if (hasTasks) ...[
              const SizedBox(height: AppSpacing.s3),
              AppLinearProgress(
                progress: percent / 100,
                height: AppMapSizes.cardProgress,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
