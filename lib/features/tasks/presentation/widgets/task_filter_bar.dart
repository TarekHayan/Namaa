import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_menu_design.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

const Key kTasksTodayFilterKey = Key('tasks_today_filter');
const Key kTasksOverdueFilterKey = Key('tasks_overdue_filter');
const Key kTasksAllFilterKey = Key('tasks_all_filter');
const Key kTasksCompletedFilterKey = Key('tasks_completed_filter');
const Key kTasksCategoryFilterKey = Key('tasks_category_filter');

/// The filter chips: «اليوم», «المتأخرة» with its count, «الكل», «المكتملة»,
/// then the category chip. They slide sideways when the width is short.
class TaskFilterBar extends StatelessWidget {
  const TaskFilterBar({
    super.key,
    required this.l10n,
    required this.filter,
    required this.overdueCount,
    required this.category,
    required this.onFilter,
    required this.onCategory,
  });

  final TasksStrings l10n;
  final TaskListFilter filter;
  final int overdueCount;
  final TaskCategory? category;
  final ValueChanged<TaskListFilter> onFilter;
  final ValueChanged<TaskCategory?> onCategory;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: l10n.tasksFilters,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          AppChipButton(
            key: kTasksTodayFilterKey,
            label: l10n.tasksFilterToday,
            selected: filter == TaskListFilter.today,
            onTap: () => onFilter(TaskListFilter.today),
          ),
          const SizedBox(width: AppSpacing.s2),
          AppChipButton(
            key: kTasksOverdueFilterKey,
            label: l10n.tasksFilterOverdue,
            count: overdueCount > 0 ? '$overdueCount' : null,
            semanticLabel: overdueCount > 0
                ? '${l10n.tasksFilterOverdue} $overdueCount'
                : null,
            selected: filter == TaskListFilter.overdue,
            onTap: () => onFilter(TaskListFilter.overdue),
          ),
          const SizedBox(width: AppSpacing.s2),
          AppChipButton(
            key: kTasksAllFilterKey,
            label: l10n.tasksFilterAll,
            selected: filter == TaskListFilter.all,
            onTap: () => onFilter(TaskListFilter.all),
          ),
          const SizedBox(width: AppSpacing.s2),
          AppChipButton(
            key: kTasksCompletedFilterKey,
            label: l10n.tasksFilterCompleted,
            selected: filter == TaskListFilter.completed,
            onTap: () => onFilter(TaskListFilter.completed),
          ),
          const SizedBox(width: AppSpacing.s2),
          TaskCategoryChip(
            l10n: l10n,
            category: category,
            onChanged: onCategory,
          ),
        ],
      ),
    ),
  );
}

/// «التصنيف» opens a menu of the seven categories; once one is chosen the
/// chip reads «عمل ×» and tapping it clears the choice.
class TaskCategoryChip extends StatelessWidget {
  const TaskCategoryChip({
    super.key,
    required this.l10n,
    required this.category,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final TaskCategory? category;
  final ValueChanged<TaskCategory?> onChanged;

  Future<void> _open(BuildContext context) async {
    final colors = AppColors.of(context);
    final design = AppMenuDesign.popupTheme(colors);
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final below = Offset(0, box.size.height);
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(below, ancestor: overlay),
        box.localToGlobal(
          box.size.bottomRight(Offset.zero) + below,
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );
    final picked = await showMenu<TaskCategory>(
      context: context,
      position: position,
      color: design.color,
      surfaceTintColor: design.surfaceTintColor,
      shadowColor: design.shadowColor,
      elevation: AppMenuDesign.overflowElevation,
      shape: design.shape,
      menuPadding: design.menuPadding,
      constraints: const BoxConstraints.tightFor(
        width: AppSizes.categoryMenuWidth,
      ),
      items: [
        for (final value in TaskCategory.values)
          PopupMenuItem<TaskCategory>(
            key: ValueKey<String>('category-${value.name}'),
            value: value,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Row(
              children: [
                Icon(
                  AppIcons.category,
                  size: AppSizes.iconMd,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    TaskLabels.category(value, l10n),
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      value == category
                          ? colors.accentText
                          : colors.textPrimary,
                    ),
                  ),
                ),
                if (value == category)
                  Icon(
                    AppIcons.check,
                    size: AppSizes.iconMd,
                    color: colors.accentText,
                  ),
              ],
            ),
          ),
      ],
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final chosen = category;
    return Builder(
      builder: (context) => AppChipButton(
        key: kTasksCategoryFilterKey,
        label: chosen == null
            ? l10n.tasksCategoryFilter
            : TaskLabels.category(chosen, l10n),
        selected: chosen != null,
        trailing: chosen == null
            ? AppChipTrailing.caret
            : AppChipTrailing.clear,
        semanticLabel: chosen == null
            ? null
            : '${TaskLabels.category(chosen, l10n)}, ${l10n.tasksClearCategory}',
        onTap: chosen == null ? () => _open(context) : () => onChanged(null),
      ),
    );
  }
}
