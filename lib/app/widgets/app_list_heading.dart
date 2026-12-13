import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_linear_progress.dart';

/// A list's title line: what is listed, and on the other side an optional
/// [note] (the syncing note) and a thin progress meter. [meter] is the share
/// done (0 to 1) and [meterLabel] the words beside it, when the heading does
/// not already say them. [meterKey] goes on the meter so tests can find it.
class AppListHeading extends StatelessWidget {
  const AppListHeading({
    super.key,
    required this.text,
    this.meter,
    this.meterLabel,
    this.meterKey,
    this.note,
  });

  final String text;
  final double? meter;
  final String? meterLabel;
  final Key? meterKey;
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = AppTypography.role(
      AppTextRole.caption,
      colors.textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s3,
        runSpacing: AppSpacing.s1,
        children: [
          Text(
            text,
            style: AppTypography.role(
              AppTextRole.labelStrong,
              colors.textPrimary,
            ),
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s3,
            children: [
              ?note,
              if (meter != null)
                Row(
                  key: meterKey,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: AppSizes.meterWidth,
                      child: AppLinearProgress(
                        progress: meter!,
                        height: AppSizes.meterHeight,
                      ),
                    ),
                    if (meterLabel != null) ...[
                      const SizedBox(width: AppSpacing.s2),
                      Flexible(child: Text(meterLabel!, style: caption)),
                    ],
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
