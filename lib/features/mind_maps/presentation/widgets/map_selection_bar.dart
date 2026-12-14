import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';

import '../mind_maps_strings.dart';

const Key kMindMapSelectionBarKey = Key('mind_map_selection_bar');
const Key kMindMapAddNodeKey = Key('mind_map_add_node');
const Key kMindMapEditKey = Key('mind_map_edit');
const Key kMindMapLinkKey = Key('mind_map_link');
const Key kMindMapDeleteConfirmKey = Key('mind_map_delete_confirm');
const Key kMindMapDeleteCancelKey = Key('mind_map_delete_cancel');
const Key kMindMapDeleteAloneKey = Key('mind_map_delete_alone');

/// The «حذف هذه العقدة؟» confirmation shown inside the tools capsule.
class MapDeleteConfirm extends StatelessWidget {
  const MapDeleteConfirm({
    super.key,
    required this.strings,
    required this.onConfirm,
    required this.onCancel,
    this.onDeleteAlone,
    this.title,
    this.body,
  });

  final MindMapsStrings strings;
  final String? title;
  final String? body;
  final VoidCallback onConfirm;

  /// Deletes the idea and keeps what is under it; null when nothing is.
  final VoidCallback? onDeleteAlone;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => AppInlineConfirmation(
    title: title ?? strings.deleteIdeaQuestion,
    body: onDeleteAlone == null ? body : strings.deleteIdeaBelowBody,
    confirmLabel: onDeleteAlone == null
        ? strings.delete
        : strings.deleteIdeaWithBelow,
    alternateLabel: strings.deleteIdeaAlone,
    onAlternate: onDeleteAlone,
    alternateKey: kMindMapDeleteAloneKey,
    cancelLabel: strings.cancel,
    confirmKey: kMindMapDeleteConfirmKey,
    cancelKey: kMindMapDeleteCancelKey,
    onConfirm: onConfirm,
    onCancel: onCancel,
  );
}

/// Phone bottom-center floating capsule with the three selected-idea tools:
/// add, edit and link. Keyboard Delete asks inside the capsule.
class MapSelectionBar extends StatelessWidget {
  const MapSelectionBar({
    super.key,
    required this.strings,
    this.canAdd = true,
    this.canLink = true,
    required this.confirmingDelete,
    this.deleteTitle,
    this.deleteBody,
    required this.onAdd,
    required this.onEdit,
    required this.onLink,
    required this.onConfirmDelete,
    this.onDeleteAlone,
    required this.onCancelDelete,
  });

  final MindMapsStrings strings;
  final bool canAdd;
  final bool canLink;
  final bool confirmingDelete;
  final String? deleteTitle;
  final String? deleteBody;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onLink;
  final VoidCallback onConfirmDelete;

  /// Deletes the idea and keeps what is under it; null when nothing is.
  final VoidCallback? onDeleteAlone;
  final VoidCallback onCancelDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      key: kMindMapSelectionBarKey,
      color: colors.surface.withValues(alpha: AppMapSizes.toolsCapsuleAlpha),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppMapSizes.toolsCapsuleRadius),
        side: BorderSide(color: colors.borderStrong),
      ),
      elevation: 4,
      shadowColor: colors.raisedShadow.first.color,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s1),
        child: confirmingDelete
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppMapSizes.previewMaxWidth + AppSpacing.s6,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s2),
                  child: MapDeleteConfirm(
                    strings: strings,
                    title: deleteTitle,
                    body: deleteBody,
                    onConfirm: onConfirmDelete,
                    onDeleteAlone: onDeleteAlone,
                    onCancel: onCancelDelete,
                  ),
                ),
              )
            : Wrap(
                spacing: AppSpacing.s1,
                children: [
                  _CapsuleAction(
                    key: kMindMapAddNodeKey,
                    icon: AppIcons.add,
                    label: strings.add,
                    onTap: canAdd ? onAdd : null,
                  ),
                  _CapsuleAction(
                    key: kMindMapEditKey,
                    icon: AppIcons.edit,
                    label: strings.edit,
                    onTap: onEdit,
                  ),
                  _CapsuleAction(
                    key: kMindMapLinkKey,
                    icon: AppIcons.link,
                    label: strings.link,
                    onTap: canLink ? onLink : null,
                  ),
                ],
              ),
      ),
    );
  }
}

class _CapsuleAction extends StatelessWidget {
  const _CapsuleAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    final ink = enabled
        ? colors.textPrimary
        : colors.textPrimary.withValues(alpha: 0.35);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.lgAll,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: AppMapSizes.toolsCapsuleButtonWidth,
              minHeight: AppMapSizes.toolsCapsuleButtonHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s2,
              vertical: AppSpacing.s1,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: AppSizes.icon, color: ink),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.role(
                    AppTextRole.captionStrong,
                    ink,
                  ).copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
