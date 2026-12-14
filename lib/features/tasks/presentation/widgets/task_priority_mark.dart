import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_priority_palette.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

/// How one priority (Eisenhower quadrant) is drawn: its color, its icon and
/// its tints, the same in the row's tag, the sheet's options, the priority
/// menu and the matrix. This is the one place that maps a quadrant to the
/// theme's priority tones and to its icon; a priority is told apart by color
/// and icon together, never by color alone.
@immutable
final class TaskPriorityLook {
  const TaskPriorityLook._({required this.tone, required this.icon});

  factory TaskPriorityLook.of(AppColors colors, EisenhowerQuadrant quadrant) =>
      switch (quadrant) {
        EisenhowerQuadrant.urgentImportant => TaskPriorityLook._(
          tone: colors.priority(AppPriority.doFirst),
          icon: AppIcons.priorityDo,
        ),
        EisenhowerQuadrant.notUrgentImportant => TaskPriorityLook._(
          tone: colors.priority(AppPriority.schedule),
          icon: AppIcons.prioritySchedule,
        ),
        EisenhowerQuadrant.urgentNotImportant => TaskPriorityLook._(
          tone: colors.priority(AppPriority.delegate),
          icon: AppIcons.priorityDelegate,
        ),
        EisenhowerQuadrant.notUrgentNotImportant => TaskPriorityLook._(
          tone: colors.priority(AppPriority.eliminate),
          icon: AppIcons.priorityEliminate,
        ),
      };

  /// The tints and edge of the priority.
  final AppPriorityTone tone;
  final IconData icon;

  /// The priority's own color: its icon, count and text.
  Color get color => tone.color;
}

/// The priority's icon in its color.
class TaskPriorityIcon extends StatelessWidget {
  const TaskPriorityIcon({
    super.key,
    required this.quadrant,
    this.size = AppSizes.iconMd,
  });

  final EisenhowerQuadrant quadrant;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    return Icon(look.icon, size: size, color: look.color);
  }
}

/// A task row's priority tag: the icon and the short name in the priority's
/// color on a soft fill of it.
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
        color: look.tone.iconFill,
        borderRadius: AppRadii.fullAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: TaskPriorityIcon(quadrant: quadrant, size: AppSizes.iconSm),
          ),
          const SizedBox(width: AppSpacing.s1),
          Flexible(
            child: Text(
              TaskLabels.quadrant(quadrant, l10n),
              style: AppTypography.role(AppTextRole.captionStrong, look.color),
            ),
          ),
        ],
      ),
    );
  }
}
