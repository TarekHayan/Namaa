import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_menu_design.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

enum _RowAction { edit, movePriority, toggleComplete, turnIntoMap, delete }

/// The «⋮» menu of a task row: «تعديل», «نقل الأولوية», «إنجاز» or
/// «إعادة الفتح», and «حذف». Choosing «نقل الأولوية» swaps the menu for the
/// four priorities with their meanings, the current one marked; picking one
/// saves it and closes the menu. The button is 48 px wide and is not a
/// keyboard stop: the row is, and every action is also in the task sheet.
class TaskRowMenu extends StatelessWidget {
  const TaskRowMenu({
    super.key,
    required this.task,
    required this.l10n,
    required this.onEdit,
    required this.onMovePriority,
    required this.onToggleComplete,
    required this.onDelete,
    this.onTurnIntoMap,
  });

  final Task task;
  final TasksStrings l10n;
  final VoidCallback onEdit;
  final ValueChanged<EisenhowerQuadrant> onMovePriority;
  final VoidCallback onToggleComplete;
  final VoidCallback onDelete;

  /// Turns the task into a mind map; null hides the action.
  final VoidCallback? onTurnIntoMap;

  Future<void> _open(BuildContext context) async {
    final colors = AppColors.of(context);
    final design = AppMenuDesign.popupTheme(colors);
    final button = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final below = Offset(0, button.size.height);
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(below, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero) + below,
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );
    Future<T?> menu<T>(List<PopupMenuEntry<T>> items) => showMenu<T>(
      context: context,
      position: position,
      items: items,
      color: design.color,
      surfaceTintColor: design.surfaceTintColor,
      shadowColor: design.shadowColor,
      elevation: AppMenuDesign.overflowElevation,
      shape: design.shape,
      menuPadding: design.menuPadding,
      constraints: const BoxConstraints.tightFor(width: AppSizes.menuWidth),
    );

    final action = await menu<_RowAction>([
      _item(
        colors,
        _RowAction.edit,
        AppIcons.edit,
        l10n.taskEditAction,
        'task-edit-${task.id}',
      ),
      _item(
        colors,
        _RowAction.movePriority,
        AppIcons.matrix,
        l10n.taskMovePriority,
        'task-move-${task.id}',
        trailing: AppIcons.chevronForward,
      ),
      _item(
        colors,
        _RowAction.toggleComplete,
        AppIcons.check,
        task.isCompleted ? l10n.taskReopen : l10n.taskComplete,
        task.isCompleted
            ? 'task-menu-reopen-${task.id}'
            : 'task-menu-complete-${task.id}',
      ),
      if (onTurnIntoMap != null)
        _item(
          colors,
          _RowAction.turnIntoMap,
          AppIcons.mindMaps,
          l10n.taskTurnIntoMap,
          'task-turn-into-map-${task.id}',
        ),
      _item(
        colors,
        _RowAction.delete,
        AppIcons.delete,
        l10n.taskDelete,
        'task-delete-${task.id}',
        destructive: true,
      ),
    ]);
    if (action == null || !context.mounted) {
      return;
    }
    switch (action) {
      case _RowAction.edit:
        onEdit();
      case _RowAction.toggleComplete:
        onToggleComplete();
      case _RowAction.turnIntoMap:
        onTurnIntoMap?.call();
      case _RowAction.delete:
        onDelete();
      case _RowAction.movePriority:
        final picked = await menu<EisenhowerQuadrant>([
          PopupMenuItem<EisenhowerQuadrant>(
            enabled: false,
            child: Text(
              l10n.taskMovePriority,
              style: AppTypography.role(
                AppTextRole.labelStrong,
                colors.textSecondary,
              ),
            ),
          ),
          for (final quadrant in EisenhowerQuadrant.values)
            _priorityItem(colors, quadrant),
        ]);
        if (picked != null) onMovePriority(picked);
    }
  }

  PopupMenuItem<_RowAction> _item(
    AppColors colors,
    _RowAction value,
    IconData icon,
    String label,
    String key, {
    IconData? trailing,
    bool destructive = false,
  }) {
    final color = destructive ? colors.errorText : colors.textPrimary;
    return PopupMenuItem<_RowAction>(
      key: ValueKey<String>(key),
      value: value,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      child: Row(
        children: [
          Icon(icon, size: AppSizes.iconMd, color: color),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Text(
              label,
              style: AppTypography.role(AppTextRole.bodyStrong, color),
            ),
          ),
          if (trailing != null)
            Icon(trailing, size: AppSizes.iconSm, color: colors.textSecondary),
        ],
      ),
    );
  }

  PopupMenuItem<EisenhowerQuadrant> _priorityItem(
    AppColors colors,
    EisenhowerQuadrant quadrant,
  ) {
    final current = quadrant == task.quadrant;
    return PopupMenuItem<EisenhowerQuadrant>(
      key: ValueKey<String>('task-priority-${quadrant.name}-${task.id}'),
      value: quadrant,
      height: AppSizes.menuOption,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      child: Semantics(
        selected: current,
        child: Row(
          children: [
            TaskPriorityDot(quadrant: quadrant, size: AppSizes.dotLg),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TaskLabels.quadrant(quadrant, l10n),
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      current ? colors.accentText : colors.textPrimary,
                    ),
                  ),
                  Text(
                    TaskLabels.quadrantMeaning(quadrant, l10n),
                    style: AppTypography.role(
                      AppTextRole.caption,
                      colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (current)
              Icon(
                AppIcons.check,
                size: AppSizes.iconMd,
                color: colors.accentText,
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: l10n.tasksMoreActions,
      excludeSemantics: true,
      onTap: () => _open(context),
      child: Focus(
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: InkResponse(
          key: ValueKey<String>('task-menu-${task.id}'),
          onTap: () => _open(context),
          radius: AppSizes.touchTarget / 2,
          child: SizedBox(
            width: AppSizes.touchTarget,
            height: AppSizes.completeButton,
            child: Icon(
              AppIcons.menu,
              size: AppSizes.iconMd,
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
