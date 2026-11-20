import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import 'app_dashed_border.dart';

/// The fill and outline of an [AppCard].
enum AppCardTone {
  /// The page surface with a hairline border.
  surface,

  /// The secondary surface with a hairline border (inset groups, tab bars).
  secondary,

  /// A soft accent fill with an accent border (a highlighted state).
  accent,

  /// A soft warning fill with a warning border (notices).
  warning,

  /// A soft error fill with an error border (destructive confirmations).
  error,
}

/// A rounded card whose fill, border and elevation come from the theme tokens.
/// Use it for any boxed block instead of hand-built `BoxDecoration`s. With
/// [dropTarget] the card shows where a dragged item would land: the soft
/// accent fill and a dashed accent outline instead of its own.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.tone = AppCardTone.surface,
    this.radius = AppRadii.lg,
    this.padding,
    this.constraints,
    this.elevated = false,
    this.dropTarget = false,
  });

  final Widget child;
  final AppCardTone tone;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;

  /// Adds elevation 1 (`AppColors.cardShadow`).
  final bool elevated;

  /// The card is where a dragged item would land.
  final bool dropTarget;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (fill, outline) = switch (tone) {
      AppCardTone.surface => (colors.surface, colors.border),
      AppCardTone.secondary => (colors.surfaceSecondary, colors.border),
      AppCardTone.accent => (colors.accentSoft, colors.primary),
      AppCardTone.warning => (colors.warningSoft, colors.warning),
      AppCardTone.error => (colors.errorSoft, colors.error),
    };
    final card = Container(
      constraints: constraints,
      padding: padding,
      decoration: BoxDecoration(
        color: dropTarget ? colors.accentSoft : fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: dropTarget ? Colors.transparent : outline),
        boxShadow: elevated && !dropTarget ? colors.cardShadow : null,
      ),
      child: child,
    );
    if (!dropTarget) return card;
    return AppDashedBorder(
      color: colors.primary,
      radius: radius,
      width: AppSizes.dropOutline,
      child: card,
    );
  }
}
