import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

const Key kTasksSideSwitchKey = Key('tasks_side_switch');
const Key kTasksSideTasksKey = Key('tasks_side_tasks');
const Key kTasksSideProjectsKey = Key('tasks_side_projects');
const Key kTasksSideAddKey = Key('tasks_side_add');

/// The line at the top of the «المهام» tab: the «مهام | مشاريع» switch
/// and the add button that follows the side (a new task, or a new project). On a phone the switch takes the free width and the add
/// button is a square; from 600 px the switch is 320 px wide and the add
/// button names what it adds.
class TasksSideBar extends StatelessWidget {
  const TasksSideBar({
    super.key,
    required this.l10n,
    required this.side,
    required this.onSide,
    required this.onAdd,
  });

  final TasksStrings l10n;
  final TasksSide side;
  final ValueChanged<TasksSide> onSide;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final addLabel = side == TasksSide.tasks
        ? l10n.taskCreate
        : l10n.tasksNewProject;
    final switcher = TasksSideSwitch(l10n: l10n, side: side, onChanged: onSide);
    return Row(
      children: [
        if (wide)
          SizedBox(width: 320, child: switcher)
        else
          Expanded(child: switcher),
        const SizedBox(width: AppSpacing.s2),
        _AddButton(label: addLabel, showLabel: wide, onTap: onAdd),
      ],
    );
  }
}

/// «مهام | مشاريع»: two equal segments in a tray, the chosen one marked by an
/// outlined indicator that slides to it in [AppMotion.sideIndicator].
class TasksSideSwitch extends StatelessWidget {
  const TasksSideSwitch({
    super.key,
    required this.l10n,
    required this.side,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final TasksSide side;
  final ValueChanged<TasksSide> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final onProjects = side == TasksSide.projects;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.tasksSideLabel,
      child: Container(
        key: kTasksSideSwitchKey,
        height: AppSizes.touchTarget + AppSpacing.s2,
        padding: const EdgeInsets.all(AppSpacing.s1),
        decoration: BoxDecoration(
          color: colors.surfaceSecondary,
          borderRadius: AppRadii.lgAll,
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              alignment: onProjects
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              duration: reduced ? Duration.zero : AppMotion.sideIndicator,
              curve: AppMotion.standard,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: AppRadii.mdAll,
                    border: Border.all(
                      color: colors.primary,
                      width: AppSizes.outline,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _Segment(
                  key: kTasksSideTasksKey,
                  label: l10n.tasksSideTasks,
                  selected: !onProjects,
                  onTap: () => onChanged(TasksSide.tasks),
                ),
                _Segment(
                  key: kTasksSideProjectsKey,
                  label: l10n.tasksSideProjects,
                  selected: onProjects,
                  onTap: () => onChanged(TasksSide.projects),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.mdAll,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                selected ? colors.accentText : colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.label,
    required this.showLabel,
    required this.onTap,
  });

  final String label;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.primary,
        borderRadius: AppRadii.lgAll,
        child: InkWell(
          key: kTasksSideAddKey,
          borderRadius: AppRadii.lgAll,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: AppSizes.touchTarget + AppSpacing.s2,
              minHeight: AppSizes.touchTarget + AppSpacing.s2,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: showLabel ? AppSpacing.s4 : AppSpacing.s3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  AppIcons.add,
                  size: AppSizes.iconMd,
                  color: colors.onAccentStrong,
                ),
                if (showLabel) ...[
                  const SizedBox(width: AppSpacing.s2),
                  Text(
                    label,
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      colors.onAccentStrong,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
