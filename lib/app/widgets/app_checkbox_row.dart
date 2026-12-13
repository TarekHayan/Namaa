import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A full-width row with a check box and a [label] («لا تعرض هذا مرة أخرى»).
/// The whole row toggles, it is at least [AppSizes.touchTarget] tall, and it
/// shows the world's focus ring while it has keyboard focus. A screen reader
/// hears a check box with the label and its state. Callers pass the
/// translated [label].
class AppCheckboxRow extends StatefulWidget {
  const AppCheckboxRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<AppCheckboxRow> createState() => _AppCheckboxRowState();
}

class _AppCheckboxRowState extends State<AppCheckboxRow> {
  bool _focused = false;

  void _toggle() => widget.onChanged(!widget.value);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final checked = widget.value;
    return Semantics(
      checked: checked,
      focusable: true,
      focused: _focused,
      label: widget.label,
      excludeSemantics: true,
      onTap: _toggle,
      child: InkResponse(
        onTap: _toggle,
        onFocusChange: (focused) => setState(() => _focused = focused),
        highlightShape: BoxShape.rectangle,
        borderRadius: AppRadii.mdAll,
        containedInkWell: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadii.mdAll,
              boxShadow: _focused ? colors.focusRing : null,
            ),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.s1),
                Container(
                  width: AppSizes.checkBox,
                  height: AppSizes.checkBox,
                  decoration: BoxDecoration(
                    color: checked ? colors.primary : null,
                    borderRadius: AppRadii.smAll,
                    border: Border.all(
                      color: checked ? colors.primary : colors.textSecondary,
                      width: AppSizes.outline,
                    ),
                  ),
                  child: checked
                      ? Icon(
                          AppIcons.check,
                          size: AppSizes.checkBoxIcon,
                          color: colors.onAccentStrong,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s2,
                    ),
                    child: Text(
                      widget.label,
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
