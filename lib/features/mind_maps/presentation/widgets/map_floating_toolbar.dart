import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';

import '../mind_maps_strings.dart';
import 'map_selection_bar.dart';

const Key kMindMapToolbarKey = Key('mind_map_toolbar');
const Key kMindMapHandleKey = Key('mind_map_handle');

/// The floating toolbar above the selected idea on tablet and desktop (it
/// flips below the idea near the top edge): the add button, «تعديل», «ربط» and
/// «⋮», or the delete question in their place.
class MapFloatingToolbar extends StatelessWidget {
  const MapFloatingToolbar({
    super.key,
    required this.strings,
    required this.anchor,
    required this.addLabel,
    required this.central,
    required this.confirmingDelete,
    required this.onAdd,
    required this.onEdit,
    required this.onLink,
    required this.onAction,
    required this.onConfirmDelete,
    required this.onCancelDelete,
  });

  final MindMapsStrings strings;

  /// The selected idea's box on the viewport.
  final Rect anchor;
  final String addLabel;
  final bool central;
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
    return CustomSingleChildLayout(
      delegate: _ToolbarLayout(anchor),
      child: Container(
        key: kMindMapToolbarKey,
        padding: const EdgeInsets.all(AppSpacing.s1),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: colors.borderStrong),
          boxShadow: colors.overlayShadow,
        ),
        child: confirmingDelete
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppMapSizes.quickAddWidth,
                ),
                child: MapDeleteConfirm(
                  strings: strings,
                  onConfirm: onConfirmDelete,
                  onCancel: onCancelDelete,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ToolbarButton(
                    key: kMindMapAddNodeKey,
                    icon: AppIcons.add,
                    label: addLabel,
                    primary: true,
                    onTap: onAdd,
                  ),
                  _ToolbarButton(
                    key: kMindMapEditKey,
                    icon: AppIcons.edit,
                    label: strings.edit,
                    onTap: onEdit,
                  ),
                  _ToolbarButton(
                    key: kMindMapLinkKey,
                    icon: AppIcons.link,
                    label: strings.link,
                    onTap: onLink,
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
              ),
      ),
    );
  }
}

class _ToolbarLayout extends SingleChildLayoutDelegate {
  const _ToolbarLayout(this.anchor);

  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const edge = AppMapSizes.toolbarEdge;
    var y = anchor.top - AppMapSizes.toolbarGap - childSize.height;
    if (y < edge) y = anchor.bottom + AppMapSizes.toolbarGap;
    final x = (anchor.center.dx - childSize.width / 2)
        .clamp(edge, math.max(edge, size.width - childSize.width - edge))
        .toDouble();
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(covariant _ToolbarLayout old) => old.anchor != anchor;
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = primary ? colors.onAccentStrong : colors.textPrimary;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: primary ? colors.primary : Colors.transparent,
        borderRadius: AppRadii.mdAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.mdAll,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppMapSizes.toolbarButton,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: primary ? AppSizes.iconMd : AppSizes.iconSm,
                  color: primary ? ink : colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.s2),
                Text(
                  label,
                  style: AppTypography.role(AppTextRole.labelStrong, ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round «+» on the outer edge of the selected idea, in the direction its
/// children grow. It starts the same quick add as the toolbar's add button.
class MapAddHandle extends StatelessWidget {
  const MapAddHandle({
    super.key,
    required this.anchor,
    required this.label,
    required this.onTap,
  });

  final Rect anchor;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dx = (rtl ? -1 : 1) * (anchor.width / 2 + AppSpacing.s6);
    return Positioned(
      left: anchor.center.dx + dx - AppMapSizes.handleArea / 2,
      top: anchor.center.dy - AppMapSizes.handleArea / 2,
      width: AppMapSizes.handleArea,
      height: AppMapSizes.handleArea,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          key: kMindMapHandleKey,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: Container(
              width: AppMapSizes.handleDisc,
              height: AppMapSizes.handleDisc,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary,
                boxShadow: [
                  BoxShadow(color: colors.background, spreadRadius: 3),
                  ...colors.raisedShadow,
                ],
              ),
              child: Icon(
                AppIcons.add,
                size: AppSizes.iconMd,
                color: colors.onAccentStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
