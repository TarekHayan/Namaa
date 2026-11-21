import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';

import '../mind_maps_strings.dart';

const Key kMindMapSelectionBarKey = Key('mind_map_selection_bar');
const Key kMindMapAddNodeKey = Key('mind_map_add_node');
const Key kMindMapEditKey = Key('mind_map_edit');
const Key kMindMapLinkKey = Key('mind_map_link');
const Key kMindMapBarMoreKey = Key('mind_map_bar_more');
const Key kMindMapAddSiblingKey = Key('mind_map_add_sibling');
const Key kMindMapDeleteNodeKey = Key('mind_map_delete_node');
const Key kMindMapDeleteConfirmKey = Key('mind_map_delete_confirm');
const Key kMindMapDeleteCancelKey = Key('mind_map_delete_cancel');

/// What a toolbar or bar offers for the selection.
enum MapIdeaAction { addSibling, delete }

/// The «حذف هذه العقدة؟» question with its two answers, drawn in place of the
/// bar or toolbar that asked it.
class MapDeleteConfirm extends StatelessWidget {
  const MapDeleteConfirm({
    super.key,
    required this.strings,
    required this.onConfirm,
    required this.onCancel,
  });

  final MindMapsStrings strings;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => AppInlineConfirmation(
    title: strings.deleteIdeaQuestion,
    confirmLabel: strings.delete,
    cancelLabel: strings.cancel,
    confirmKey: kMindMapDeleteConfirmKey,
    cancelKey: kMindMapDeleteCancelKey,
    onConfirm: onConfirm,
    onCancel: onCancel,
  );
}

/// The phone's selection bar, always shown under the canvas: the add button
/// (a branch under the selected idea, or a main idea under the central one),
/// «تعديل», «ربط» and «⋮» with «إضافة أخ» and «حذف العقدة» (not for the
/// central idea). The delete asks inside the bar.
class MapSelectionBar extends StatelessWidget {
  const MapSelectionBar({
    super.key,
    required this.strings,
    required this.hasSelection,
    required this.central,
    required this.addLabel,
    required this.confirmingDelete,
    required this.onAdd,
    required this.onEdit,
    required this.onLink,
    required this.onAction,
    required this.onConfirmDelete,
    required this.onCancelDelete,
  });

  final MindMapsStrings strings;
  final bool hasSelection;
  final bool central;
  final String addLabel;
  final bool confirmingDelete;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onLink;
  final ValueChanged<MapIdeaAction> onAction;
  final VoidCallback onConfirmDelete;
  final VoidCallback onCancelDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      key: kMindMapSelectionBarKey,
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
          boxShadow: colors.raisedShadow,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s3,
              AppSpacing.s2,
              AppSpacing.s3,
              AppSpacing.s3,
            ),
            child: confirmingDelete
                ? MapDeleteConfirm(
                    strings: strings,
                    onConfirm: onConfirmDelete,
                    onCancel: onCancelDelete,
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 16,
                        child: AppButton(
                          key: kMindMapAddNodeKey,
                          label: addLabel,
                          icon: AppIcons.add,
                          look: AppButtonLook.refined,
                          onPressed: onAdd,
                          wrapLabel: true,
                        ),
                      ),
                      if (hasSelection) ...[
                        Expanded(
                          flex: 10,
                          child: _BarAction(
                            key: kMindMapEditKey,
                            icon: AppIcons.edit,
                            label: strings.edit,
                            onTap: onEdit,
                          ),
                        ),
                        Expanded(
                          flex: 10,
                          child: _BarAction(
                            key: kMindMapLinkKey,
                            icon: AppIcons.link,
                            label: strings.link,
                            onTap: onLink,
                          ),
                        ),
                        if (!central)
                          AppMenuButton<MapIdeaAction>(
                            key: kMindMapBarMoreKey,
                            tooltip: strings.moreOptions,
                            onSelected: onAction,
                            entries: [
                              AppMenuEntry(
                                key: kMindMapAddSiblingKey,
                                value: MapIdeaAction.addSibling,
                                label: strings.addSibling,
                                icon: AppIcons.add,
                              ),
                              AppMenuEntry(
                                key: kMindMapDeleteNodeKey,
                                value: MapIdeaAction.delete,
                                label: strings.deleteIdea,
                                icon: AppIcons.delete,
                                destructive: true,
                              ),
                            ],
                          ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _BarAction extends StatelessWidget {
  const _BarAction({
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
        borderRadius: AppRadii.lgAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppMapSizes.barButton),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSizes.iconMd, color: colors.textPrimary),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.role(
                  AppTextRole.captionStrong,
                  colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
