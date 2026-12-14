import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../mind_maps_strings.dart';
import 'map_selection_bar.dart';

const Key kMindMapToolbarKey = Key('mind_map_toolbar');
const Key kMindMapHandleKey = Key('mind_map_handle');

/// Desktop floating capsule beside the selected idea (add, edit, link), or
/// the keyboard-delete confirmation in place.
class MapFloatingToolbar extends StatelessWidget {
  const MapFloatingToolbar({
    super.key,
    required this.strings,
    required this.anchor,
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
    this.topClearance = 0,
  });

  final MindMapsStrings strings;
  final Rect anchor;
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
  final double topClearance;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return CustomSingleChildLayout(
      delegate: _ToolbarLayout(anchor, topClearance),
      child: Material(
        key: kMindMapToolbarKey,
        color: colors.surface.withValues(alpha: AppMapSizes.toolsCapsuleAlpha),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMapSizes.toolsCapsuleRadius),
          side: BorderSide(color: colors.borderStrong),
        ),
        elevation: 6,
        shadowColor: colors.overlayShadow.first.color,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s1),
          child: confirmingDelete
              ? ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppMapSizes.quickAddWidth,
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
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ToolbarButton(
                      key: kMindMapAddNodeKey,
                      icon: AppIcons.add,
                      label: strings.add,
                      onTap: canAdd ? onAdd : null,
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
                      onTap: canLink ? onLink : null,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ToolbarLayout extends SingleChildLayoutDelegate {
  const _ToolbarLayout(this.anchor, this.topClearance);

  final Rect anchor;
  final double topClearance;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minTop = math.max(AppMapSizes.toolbarEdge, topClearance);
    var y = anchor.top - AppMapSizes.toolbarGap - childSize.height;
    if (y < minTop) y = anchor.bottom + AppMapSizes.toolbarGap;
    y = y.clamp(
      minTop,
      math.max(
        minTop,
        size.height - childSize.height - AppMapSizes.toolbarEdge,
      ),
    );
    final x = (anchor.center.dx - childSize.width / 2)
        .clamp(
          AppMapSizes.toolbarEdge,
          math.max(
            AppMapSizes.toolbarEdge,
            size.width - childSize.width - AppMapSizes.toolbarEdge,
          ),
        )
        .toDouble();
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(covariant _ToolbarLayout old) =>
      old.anchor != anchor || old.topClearance != topClearance;
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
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
              minHeight: AppMapSizes.toolsDesktopButtonHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2 + 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: AppSizes.iconSm + 2, color: ink),
                const SizedBox(width: AppSpacing.s1 + 2),
                Text(
                  label,
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    ink,
                  ).copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round «+» handle shown beside the selected idea on desktop to start
/// quick add right next to it.
class MapAddHandle extends StatelessWidget {
  const MapAddHandle({
    super.key,
    required this.anchor,
    required this.label,
    required this.onTap,
    this.direction,
  });

  final Rect anchor;
  final String label;
  final VoidCallback onTap;

  /// Cardinal offset direction ((-1,0), (1,0), (0,1), (0,-1)) where the
  /// round handle sits outside [anchor]. Defaults to the reading end side.
  final Offset? direction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const size = AppMapSizes.handleArea;
    const disc = AppMapSizes.handleDisc;
    final dir = direction ?? Offset(rtl ? -1 : 1, 0);
    final dx = dir.dx * (anchor.width / 2 + size / 2);
    final dy = dir.dy * (anchor.height / 2 + size / 2);
    return Positioned(
      left: anchor.center.dx + dx - size / 2,
      top: anchor.center.dy + dy - size / 2,
      width: size,
      height: size,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          key: kMindMapHandleKey,
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Container(
              width: disc,
              height: disc,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
                boxShadow: colors.raisedShadow,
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
