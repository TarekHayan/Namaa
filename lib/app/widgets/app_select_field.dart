import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A read-only selector field that opens a picker sheet or dialog on tap.
///
/// Displays a leading [icon], single-line ellipsized [value] (using secondary
/// text color when [isPlaceholder] is true), and a trailing directional chevron.
/// Set [onTap] to `null` for the disabled state.
class AppSelectField extends StatefulWidget {
  const AppSelectField({
    super.key,
    required this.value,
    required this.icon,
    required this.onTap,
    this.isPlaceholder = false,
    this.semanticsLabel,
    this.dialogHint,
    this.focusNode,
  });

  final String value;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isPlaceholder;
  final String? semanticsLabel;
  final String? dialogHint;
  final FocusNode? focusNode;

  @override
  State<AppSelectField> createState() => _AppSelectFieldState();
}

class _AppSelectFieldState extends State<AppSelectField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = widget.onTap != null;
    final foreground = !enabled
        ? colors.textMuted
        : widget.isPlaceholder
        ? colors.textSecondary
        : colors.textPrimary;
    final borderColor = enabled ? colors.borderStrong : colors.border;

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      focusable: enabled,
      focused: _focused && enabled,
      label: widget.semanticsLabel,
      value: widget.value,
      hint: enabled ? widget.dialogHint : null,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          focusNode: widget.focusNode,
          onTap: widget.onTap,
          onFocusChange: (focused) => setState(() => _focused = focused),
          borderRadius: AppRadii.mdLgAll,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.selectFieldMinHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.selectFieldPaddingH,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceSecondary,
              borderRadius: AppRadii.mdLgAll,
              border: Border.all(color: borderColor),
              boxShadow: _focused && enabled ? colors.focusRing : null,
            ),
            child: Row(
              children: [
                Icon(widget.icon, size: AppSizes.iconMd, color: foreground),
                const SizedBox(width: AppSizes.selectFieldIconGap),
                Expanded(
                  child: Text(
                    widget.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.role(
                      AppTextRole.body,
                      foreground,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: AppSizes.selectFieldIconGap),
                Icon(
                  AppIcons.chevronForward,
                  size: AppSizes.selectFieldChevron,
                  color: enabled ? colors.textSecondary : colors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
