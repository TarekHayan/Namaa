import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_ink_surface.dart';

/// One choice of a single-select group, drawn as a pill at least 56 x 48 px:
/// the selected choice gets the soft accent fill and the accent outline.
/// Callers pass the translated [label]; [semanticLabel] replaces it for
/// assistive technology when the label is only a number or a symbol.
/// When [compact] is true, the label uses `AppTextRole.label` (14 px, weight
/// 700 selected / 600 unselected) and a 6 px checkmark gap. When [outlined] is
/// true, unselected chips sit on a transparent fill with [AppColors.borderStrong]
/// and selected chips use [AppColors.accentText].
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.semanticLabel,
    this.showCheckmark = false,
    this.radioGroup = false,
    this.textDirection,
    this.compact = false,
    this.outlined = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onSelected;
  final String? semanticLabel;
  final bool showCheckmark;
  final bool radioGroup;
  final TextDirection? textDirection;
  final bool compact;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onSelected != null;
    final foreground = !enabled
        ? colors.textMuted
        : selected
        ? (outlined ? colors.accentText : colors.accentStrong)
        : colors.textPrimary;
    final labelStyle = compact
        ? AppTypography.role(AppTextRole.label, foreground).copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          )
        : AppTypography.role(
            AppTextRole.bodyStrong,
            foreground,
          ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final text = Text(
      label,
      textDirection: textDirection,
      textAlign: TextAlign.center,
      style: labelStyle,
    );
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: radioGroup,
      selected: selected,
      enabled: enabled,
      excludeSemantics: true,
      label: semanticLabel ?? label,
      onTap: onSelected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 56),
        child: AppInkSurface(
          stadium: true,
          color: selected
              ? colors.accentSoft
              : (outlined ? Colors.transparent : colors.surfaceSecondary),
          borderColor: selected
              ? (enabled ? colors.primary : colors.border)
              : (outlined && enabled ? colors.borderStrong : colors.border),
          minHeight: AppSizes.touchTarget,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
          onTap: onSelected,
          child: Center(
            widthFactor: 1,
            child: showCheckmark && selected
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.check,
                        size: AppSizes.iconSm,
                        color: foreground,
                      ),
                      SizedBox(
                        width: compact ? AppSizes.chipIconGap : AppSpacing.s1,
                      ),
                      Flexible(child: text),
                    ],
                  )
                : text,
          ),
        ),
      ),
    );
  }
}
