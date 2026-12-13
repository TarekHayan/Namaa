import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// The progress of a short walk-through: one dot for each step (the current
/// one is longer and in the accent) and the position as text («1 من 3»).
///
/// Callers pass the translated [text] and the [semanticLabel] a screen
/// reader hears instead of the dots and the text («الخطوة 1 من 3»).
class AppStepIndicator extends StatelessWidget {
  const AppStepIndicator({
    super.key,
    required this.current,
    required this.count,
    required this.text,
    required this.semanticLabel,
  });

  /// The current step, from 1.
  final int current;
  final int count;
  final String text;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.icon),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var step = 1; step <= count; step++) ...[
              if (step > 1) const SizedBox(width: AppSpacing.s2),
              Container(
                width: step == current
                    ? AppSizes.stepDotCurrent
                    : AppSizes.stepDot,
                height: AppSizes.stepDot,
                decoration: BoxDecoration(
                  color: step == current ? colors.primary : colors.borderStrong,
                  borderRadius: AppRadii.fullAll,
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.s3),
            Flexible(
              child: Text(
                text,
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
