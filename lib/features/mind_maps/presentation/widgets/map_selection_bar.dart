import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';

import '../mind_maps_strings.dart';

const Key kMindMapSelectionBarKey = Key('mind_map_selection_bar');
const Key kMindMapAddNodeKey = Key('mind_map_add_node');
const Key kMindMapEditKey = Key('mind_map_edit');
const Key kMindMapLinkKey = Key('mind_map_link');
const Key kMindMapDeleteConfirmKey = Key('mind_map_delete_confirm');
const Key kMindMapDeleteCancelKey = Key('mind_map_delete_cancel');

/// The «حذف هذه العقدة؟» question with its two answers, drawn in place of the
/// bar or toolbar that asked it.
class MapDeleteConfirm extends StatelessWidget {
  const MapDeleteConfirm({
    super.key,
    required this.strings,
    required this.onConfirm,
    required this.onCancel,
    this.title,
    this.body,
  });

  final MindMapsStrings strings;
  final String? title;
  final String? body;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => AppInlineConfirmation(
    title: title ?? strings.deleteIdeaQuestion,
    body: body,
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
/// «تعديل» and «ربط». The keyboard Delete asks inside the bar.
class MapSelectionBar extends StatelessWidget {
  const MapSelectionBar({
    super.key,
    required this.strings,
    required this.hasSelection,
    this.canAdd = true,
    required this.addLabel,
    required this.confirmingDelete,
    this.deleteTitle,
    this.deleteBody,
    required this.onAdd,
    required this.onEdit,
    required this.onLink,
    required this.onConfirmDelete,
    required this.onCancelDelete,
  });

  final MindMapsStrings strings;
  final bool hasSelection;

  /// False for a note: nothing is added under it.
  final bool canAdd;
  final String addLabel;
  final bool confirmingDelete;

  /// The delete question and its detail, when they differ from the usual
  /// (a branch of a linked map takes what is under it).
  final String? deleteTitle;
  final String? deleteBody;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onLink;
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
                    title: deleteTitle,
                    body: deleteBody,
                    onConfirm: onConfirmDelete,
                    onCancel: onCancelDelete,
                  )
                : Row(
                    children: [
                      if (canAdd)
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
