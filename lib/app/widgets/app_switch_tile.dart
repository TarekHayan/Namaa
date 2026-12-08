import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A row with a label, an optional [subtitle], and an on/off switch: the label
/// starts the row and the switch ends it.
///
/// Minimum height is 48 px without [subtitle], or 56 px when [subtitle] is set.
/// The switch takes its colors from the theme tokens. Callers pass translated
/// strings; [switchKey] goes on the switch so tests can find it.
class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.switchKey,
  });

  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final hasSubtitle = subtitle != null;
    final titleStyle = AppTypography.role(
      AppTextRole.bodyStrong,
      colors.textPrimary,
    );
    final labelBlock = hasSubtitle
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: titleStyle.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSizes.radioRowMetaGap),
              Text(
                subtitle!,
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.textSecondary,
                ),
              ),
            ],
          )
        : Text(label, style: titleStyle);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: hasSubtitle ? AppSizes.optionTile : AppSizes.touchTarget,
        ),
        child: Row(
          children: [
            Expanded(child: labelBlock),
            const SizedBox(width: 12),
            Theme(
              data: theme.copyWith(
                switchTheme: SwitchThemeData(
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? colors.accentStrong
                        : colors.surfaceSecondary,
                  ),
                  trackOutlineColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? Colors.transparent
                        : colors.border,
                  ),
                  thumbColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? colors.onAccentStrong
                        : colors.textSecondary,
                  ),
                ),
              ),
              child: Switch(key: switchKey, value: value, onChanged: onChanged),
            ),
          ],
        ),
      ),
    );
  }
}
