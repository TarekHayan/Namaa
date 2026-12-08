import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_dashed_border.dart';

/// A pill button for a row of filters: a [label], an optional count badge, an
/// optional trailing mark ([AppChipTrailing.caret] for a chip that opens a
/// menu, [AppChipTrailing.clear] for a chip that holds a choice and clears
/// it). The selected chip gets the soft accent fill and the accent outline.
/// The pill is [AppSizes.chip] tall inside a [AppSizes.touchTarget] tap area
/// and shows the world's focus ring while it has keyboard focus. Callers pass
/// the translated [label]; [semanticLabel] replaces it for assistive
/// technology (for a chip whose label hides a count or a clear action).
/// [leading] puts a small mark before the label (an icon or a priority dot);
/// [dropTarget] shows the chip as the place a dragged item will land: the soft
/// accent fill and a dashed accent outline.
class AppChipButton extends StatefulWidget {
  const AppChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.trailing = AppChipTrailing.none,
    this.semanticLabel,
    this.leading,
    this.dropTarget = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// A count shown in a small badge after the label.
  final String? count;
  final AppChipTrailing trailing;
  final String? semanticLabel;

  /// A mark shown before the label.
  final Widget? leading;

  /// The chip is where a dragged item would land.
  final bool dropTarget;

  @override
  State<AppChipButton> createState() => _AppChipButtonState();
}

/// The mark after the label of an [AppChipButton].
enum AppChipTrailing { none, caret, clear }

class _AppChipButtonState extends State<AppChipButton> {
  bool _focused = false;

  /// The pill around [child]: filled and outlined by state, or dashed while
  /// it is a drop target.
  Widget _outline(AppColors colors, {required Widget child}) {
    final selected = widget.selected;
    final dropping = widget.dropTarget;
    final pill = Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chip),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      decoration: BoxDecoration(
        color: selected || dropping ? colors.accentSoft : colors.surface,
        borderRadius: AppRadii.fullAll,
        border: dropping
            ? null
            : Border.all(color: selected ? colors.primary : colors.border),
        boxShadow: _focused ? colors.focusRing : null,
      ),
      child: child,
    );
    if (!dropping) return pill;
    return AppDashedBorder(
      color: colors.primary,
      radius: AppRadii.full,
      width: AppSizes.dropOutline,
      child: pill,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final selected = widget.selected;
    final highlighted = selected || widget.dropTarget;
    final textColor = highlighted ? colors.accentText : colors.textPrimary;
    final trailingIcon = switch (widget.trailing) {
      AppChipTrailing.none => null,
      AppChipTrailing.caret => AppIcons.expand,
      AppChipTrailing.clear => AppIcons.close,
    };
    return Semantics(
      button: true,
      selected: selected,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkResponse(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        highlightShape: BoxShape.rectangle,
        borderRadius: AppRadii.fullAll,
        containedInkWell: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: _outline(
              colors,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.leading != null) ...[
                    widget.leading!,
                    const SizedBox(width: AppSpacing.s2),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        textColor,
                      ),
                    ),
                  ),
                  if (widget.count != null) ...[
                    const SizedBox(width: AppSpacing.s2),
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: AppSizes.countBadge,
                        minHeight: AppSizes.countBadge,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s2,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? colors.primary
                            : colors.surfaceTertiary,
                        borderRadius: AppRadii.fullAll,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          widget.count!,
                          style: AppTypography.role(
                            AppTextRole.captionStrong,
                            selected
                                ? colors.onAccentStrong
                                : colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (trailingIcon != null) ...[
                    const SizedBox(width: AppSpacing.s2),
                    Icon(trailingIcon, size: AppSizes.iconSm, color: textColor),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
