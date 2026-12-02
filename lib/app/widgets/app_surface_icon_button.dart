import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';

/// An icon button (or text-face button via [face]) on a bordered surface: a
/// rounded square by default, a circle with [circle]. It dims when [onTap] is
/// null. [label] is the accessibility label, so callers pass translated text.
class AppSurfaceIconButton extends StatelessWidget {
  const AppSurfaceIconButton({
    super.key,
    this.icon,
    this.face,
    required this.label,
    required this.onTap,
    this.size = 48,
    this.iconSize = 22,
    this.circle = false,
    this.raised = false,
    this.disabledOpacity = 0.4,
    this.borderColor,
  }) : assert((icon != null) != (face != null), 'Provide either icon or face');

  final IconData? icon;
  final Widget? face;
  final String label;
  final VoidCallback? onTap;

  /// The width and height of the button.
  final double size;
  final double iconSize;
  final bool circle;

  /// The page-surface fill with elevation 1, instead of the secondary
  /// surface fill (a floating control beside a column).
  final bool raised;
  final double disabledOpacity;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final side = BorderSide(color: borderColor ?? colors.border);
    final ShapeBorder shape = circle
        ? CircleBorder(side: side)
        : RoundedRectangleBorder(borderRadius: AppRadii.lgAll, side: side);
    final ShapeBorder ripple = circle
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: AppRadii.lgAll);
    final Widget button = Material(
      color: raised ? colors.surface : colors.surfaceSecondary,
      shape: shape,
      child: InkWell(
        onTap: onTap,
        customBorder: ripple,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child:
                face ?? Icon(icon, size: iconSize, color: colors.textPrimary),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? disabledOpacity : 1,
        child: raised
            ? Container(
                decoration: BoxDecoration(
                  shape: circle ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: circle ? null : AppRadii.lgAll,
                  boxShadow: colors.cardShadow,
                ),
                child: button,
              )
            : button,
      ),
    );
  }
}
