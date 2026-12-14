import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A thin rounded progress bar: a hairline track and a primary fill that
/// grows from the start edge (the right in Arabic). [progress] is 0 to 1.
class AppLinearProgress extends StatelessWidget {
  const AppLinearProgress({
    super.key,
    required this.progress,
    this.margin,
    this.height = 4,
    this.trackColor,
    this.fillColor,
  });

  final double progress;
  final EdgeInsetsGeometry? margin;
  final double height;
  final Color? trackColor;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: margin,
      height: height,
      decoration: BoxDecoration(
        color: trackColor ?? colors.border,
        borderRadius: BorderRadius.circular(height),
      ),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: fillColor ?? colors.primary,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    );
  }
}
