import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import 'app_card.dart';

/// Skeleton rows in the shape of a list row (a round mark and two or three
/// lines, and optionally a trailing button) while the list loads. [label] is
/// what assistive technology hears; the bars themselves are hidden from it.
class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({
    super.key,
    required this.label,
    this.showTag = true,
    this.showTrailing = false,
  });

  final String label;

  /// A short third bar under the two lines (a task's meta tag).
  final bool showTag;

  /// A button-sized block at the end of each row (a habit's +1).
  final bool showTrailing;

  static const List<(double, double)> _lines = [
    (0.70, 0.50),
    (0.55, 0.35),
    (0.80, 0.60),
    (0.62, 0.40),
    (0.75, 0.30),
    (0.50, 0.45),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surfaceTertiary,
          borderRadius: AppRadii.smAll,
        ),
      ),
    );
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: AppCard(
          child: Column(
            children: [
              for (var i = 0; i < _lines.length; i++)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  decoration: BoxDecoration(
                    border: i == _lines.length - 1
                        ? null
                        : Border(bottom: BorderSide(color: colors.border)),
                  ),
                  child: Row(
                    crossAxisAlignment: showTag
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: AppSizes.markCircle,
                        height: AppSizes.markCircle,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.surfaceTertiary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s4),
                      Expanded(
                        child: Column(
                          children: [
                            bar(_lines[i].$1, AppSizes.skeletonLine),
                            const SizedBox(height: AppSpacing.s2),
                            bar(_lines[i].$2, AppSizes.skeletonLine),
                            if (showTag) ...[
                              const SizedBox(height: AppSpacing.s2),
                              bar(0.45, AppSizes.skeletonTag),
                            ],
                          ],
                        ),
                      ),
                      if (showTrailing) ...[
                        const SizedBox(width: AppSpacing.s4),
                        Container(
                          width: AppSizes.skeletonButtonWidth,
                          height: AppSizes.skeletonButtonHeight,
                          decoration: BoxDecoration(
                            color: colors.surfaceTertiary,
                            borderRadius: AppRadii.mdAll,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
