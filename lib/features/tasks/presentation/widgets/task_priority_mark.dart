import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

/// How one priority (Eisenhower quadrant) is drawn: the same four looks in
/// the row's tag, the sheet's options and the priority menu. They differ by
/// fill and outline, never by color alone.
@immutable
final class TaskPriorityLook {
  const TaskPriorityLook._({
    required this.fill,
    required this.outline,
    required this.text,
    required this.dotFill,
    required this.dotRing,
    required this.dotRingWidth,
  });

  factory TaskPriorityLook.of(AppColors colors, EisenhowerQuadrant quadrant) =>
      switch (quadrant) {
        EisenhowerQuadrant.urgentImportant => TaskPriorityLook._(
          fill: colors.accentSoft,
          outline: null,
          text: colors.accentText,
          dotFill: colors.primary,
          dotRing: null,
          dotRingWidth: 0,
        ),
        EisenhowerQuadrant.notUrgentImportant => TaskPriorityLook._(
          fill: null,
          outline: colors.primary,
          text: colors.accentText,
          dotFill: null,
          dotRing: colors.primary,
          dotRingWidth: AppSizes.dotRing,
        ),
        EisenhowerQuadrant.urgentNotImportant => TaskPriorityLook._(
          fill: colors.surfaceSecondary,
          outline: null,
          text: colors.textSecondary,
          dotFill: colors.textSecondary,
          dotRing: null,
          dotRingWidth: 0,
        ),
        EisenhowerQuadrant.notUrgentNotImportant => TaskPriorityLook._(
          fill: null,
          outline: colors.borderStrong,
          text: colors.textSecondary,
          dotFill: null,
          dotRing: colors.textSecondary,
          dotRingWidth: AppSizes.dotRingThin,
        ),
      };

  final Color? fill;
  final Color? outline;
  final Color text;
  final Color? dotFill;
  final Color? dotRing;
  final double dotRingWidth;
}

/// The small dot that marks a priority: solid or ringed.
class TaskPriorityDot extends StatelessWidget {
  const TaskPriorityDot({
    super.key,
    required this.quadrant,
    this.size = AppSizes.dotSm,
  });

  final EisenhowerQuadrant quadrant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: look.dotFill,
        border: look.dotRing == null
            ? null
            : Border.all(color: look.dotRing!, width: look.dotRingWidth),
      ),
    );
  }
}

/// A task row's priority tag: the dot and the short name in the priority's
/// look.
class TaskPriorityTag extends StatelessWidget {
  const TaskPriorityTag({
    super.key,
    required this.quadrant,
    required this.l10n,
  });

  final EisenhowerQuadrant quadrant;
  final TasksStrings l10n;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.tagHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
      decoration: BoxDecoration(
        color: look.fill,
        borderRadius: AppRadii.fullAll,
        border: look.outline == null ? null : Border.all(color: look.outline!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TaskPriorityDot(quadrant: quadrant),
          const SizedBox(width: AppSpacing.s1),
          Flexible(
            child: Text(
              TaskLabels.quadrant(quadrant, l10n),
              style: AppTypography.role(AppTextRole.captionStrong, look.text),
            ),
          ),
        ],
      ),
    );
  }
}
