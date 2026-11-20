import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_action_tile.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_row.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_states.dart';

const Key kTasksEmptyCreateKey = Key('tasks_empty_create');
const Key kTasksClearCategoryKey = Key('tasks_clear_category');
const Key kTasksEarlierKey = Key('tasks_earlier');
const Key kTasksAllDoneKey = Key('tasks_all_done');
const Key kTasksCompletedGroupKey = Key('tasks_completed_group');
const Key kTasksSyncingKey = Key('tasks_syncing');
const Key kTasksProgressKey = Key('tasks_progress');

/// What the rows of a list do. The page implements them so toasts, the delete
/// confirmation and the sheet are the same for the list and the matrix.
final class TaskRowActions {
  const TaskRowActions({
    required this.onOpen,
    required this.onToggleComplete,
    required this.onMovePriority,
    required this.onRequestDelete,
    required this.onConfirmDelete,
    required this.onCancelDelete,
  });

  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggleComplete;
  final void Function(Task task, EisenhowerQuadrant quadrant) onMovePriority;
  final ValueChanged<Task> onRequestDelete;
  final ValueChanged<Task> onConfirmDelete;
  final VoidCallback onCancelDelete;
}

/// The state of the rows on screen that is not in the cubit.
final class TaskRowsContext {
  const TaskRowsContext({
    required this.confirmingDeleteId,
    required this.justCompleted,
    required this.swipeEnabled,
    required this.focusNodeFor,
  });

  /// The task whose row is replaced by the delete confirmation.
  final String? confirmingDeleteId;

  /// Tasks completed a moment ago: they stay in place before they move down.
  final Set<String> justCompleted;
  final bool swipeEnabled;
  final FocusNode Function(String taskId) focusNodeFor;
}

/// One row of a task list, or its delete confirmation. Used by the list and
/// by the matrix, so a task looks and behaves the same in both.
class TaskRowTile extends StatelessWidget {
  const TaskRowTile({
    super.key,
    required this.task,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
  });

  final Task task;
  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;

  @override
  Widget build(BuildContext context) {
    if (rows.confirmingDeleteId == task.id) {
      return _DeleteConfirmation(
        task: task,
        l10n: l10n,
        onConfirm: () => actions.onConfirmDelete(task),
        onCancel: actions.onCancelDelete,
      );
    }
    return TaskRow(
      task: task,
      l10n: l10n,
      today: state.today,
      nowUtc: state.nowUtc,
      showXp: !task.isCompleted && state.awardForTask(task.id) == null,
      justCompleted: rows.justCompleted.contains(task.id),
      swipeEnabled: rows.swipeEnabled,
      focusNode: rows.focusNodeFor(task.id),
      onOpen: () => actions.onOpen(task),
      onToggleComplete: () => actions.onToggleComplete(task),
      onMovePriority: (quadrant) => actions.onMovePriority(task, quadrant),
      onDelete: () => actions.onRequestDelete(task),
    );
  }
}

/// «حذف هذه المهمة؟» in place of the row. Esc or a tap outside cancels.
class _DeleteConfirmation extends StatelessWidget {
  const _DeleteConfirmation({
    required this.task,
    required this.l10n,
    required this.onConfirm,
    required this.onCancel,
  });

  final Task task;
  final TasksStrings l10n;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => TapRegion(
    onTapOutside: (_) => onCancel(),
    child: CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onCancel},
      child: Focus(
        autofocus: true,
        child: Semantics(
          container: true,
          label: l10n.taskDeleteQuestion,
          child: AppInlineConfirmation(
            title: l10n.taskDeleteQuestion,
            subtitle: task.title,
            confirmLabel: l10n.taskDelete,
            cancelLabel: l10n.taskCancel,
            confirmKey: ValueKey<String>('task-delete-confirm-${task.id}'),
            cancelKey: ValueKey<String>('task-delete-cancel-${task.id}'),
            onConfirm: onConfirm,
            onCancel: onCancel,
          ),
        ),
      ),
    ),
  );
}

/// The scrolling body of the Tasks tab: the heading with its progress, the
/// earlier-days line, the all-done card, the rows (open ones first, then
/// «مكتملة اليوم»), or the state that replaces them.
class TaskListView extends StatelessWidget {
  const TaskListView({
    super.key,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.syncingVisible,
    required this.onCreate,
    required this.onClearCategory,
    required this.onShowOverdue,
    required this.padding,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;

  /// «جارٍ المزامنة…» is shown: a sync has lasted more than two seconds.
  final bool syncingVisible;
  final VoidCallback onCreate;
  final VoidCallback onClearCategory;
  final VoidCallback onShowOverdue;
  final EdgeInsets padding;

  bool get _isToday => state.filter == TaskListFilter.today;

  String _heading() {
    final category = state.selectedCategory;
    final categoryName = category == null
        ? null
        : TaskLabels.category(category, l10n);
    final base = switch (state.filter) {
      TaskListFilter.today =>
        category == null
            ? l10n.tasksTodayHeading(l10n.formatDay(state.today))
            : l10n.tasksFilterToday,
      TaskListFilter.all => l10n.tasksFilterAll,
      TaskListFilter.completed => l10n.tasksFilterCompleted,
      TaskListFilter.overdue => l10n.tasksHeadingOverdue,
    };
    return categoryName == null ? base : '$base · $categoryName';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final everything = state.allTasks.where((task) => !task.isDeleted);
    if (everything.isEmpty && state.selectedCategory == null) {
      return ListView(
        padding: padding,
        children: [
          TaskEmptyView(
            motif: true,
            icon: AppIcons.tasks,
            title: l10n.tasksEmpty,
            body: l10n.tasksEmptyHint,
            actionLabel: l10n.taskCreate,
            actionKey: kTasksEmptyCreateKey,
            onAction: onCreate,
          ),
        ],
      );
    }

    final visible = state.visibleTasks;
    // Today lists its open tasks first and its completed ones in a group. A
    // task completed a moment ago stays among the open ones until it moves.
    final open = _isToday
        ? visible
              .where(
                (task) =>
                    !task.isCompleted || rows.justCompleted.contains(task.id),
              )
              .toList()
        : visible;
    final done = _isToday
        ? visible
              .where(
                (task) =>
                    task.isCompleted && !rows.justCompleted.contains(task.id),
              )
              .toList()
        : const <Task>[];
    final allDone = _isToday && state.scheduledTodayCount > 0 && open.isEmpty;
    final children = <Widget>[];

    children.add(
      _Heading(
        text: _heading(),
        progress: _isToday && state.scheduledTodayCount > 0
            ? (
                l10n.tasksProgress(
                  state.completedTodayCount,
                  state.scheduledTodayCount,
                ),
                state.completedTodayCount / state.scheduledTodayCount,
              )
            : null,
        syncing: syncingVisible ? l10n.tasksSyncing : null,
      ),
    );
    if (_isToday && state.earlierCount > 0) {
      children.add(
        AppActionTile(
          key: kTasksEarlierKey,
          icon: AppIcons.time,
          label: l10n.tasksEarlierDays(state.earlierCount),
          onTap: onShowOverdue,
        ),
      );
    }
    if (allDone) {
      children.add(
        TaskAllDoneCard(
          key: kTasksAllDoneKey,
          title: l10n.tasksAllDone,
          body: l10n.tasksAllDoneBody,
        ),
      );
    }

    if (visible.isEmpty) {
      children.add(_emptyFiltered());
    } else {
      final tiles = <Widget>[
        for (final task in open) _tile(task),
        if (done.isNotEmpty)
          _GroupLabel(
            key: kTasksCompletedGroupKey,
            text: l10n.tasksCompletedToday,
          ),
        for (final task in done) _tile(task),
      ];
      children.add(
        AppCard(
          elevated: true,
          child: ClipRRect(
            borderRadius: AppRadii.lgAll,
            child: Column(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0 &&
                      tiles[i] is! _GroupLabel &&
                      tiles[i - 1] is! _GroupLabel)
                    Divider(height: 1, color: colors.border),
                  tiles[i],
                ],
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: padding,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s3),
          children[i],
        ],
      ],
    );
  }

  Widget _tile(Task task) => TaskRowTile(
    key: ValueKey<String>('task-tile-${task.id}'),
    task: task,
    state: state,
    l10n: l10n,
    actions: actions,
    rows: rows,
  );

  /// The list of the chosen filter has nothing to show.
  Widget _emptyFiltered() {
    final category = state.selectedCategory;
    if (category != null) {
      final name = TaskLabels.category(category, l10n);
      return TaskEmptyView(
        icon: AppIcons.category,
        title: _isToday
            ? l10n.tasksCategoryEmptyToday(name)
            : l10n.tasksCategoryEmpty(name),
        actionLabel: l10n.tasksClearCategory,
        actionKey: kTasksClearCategoryKey,
        onAction: onClearCategory,
      );
    }
    return switch (state.filter) {
      TaskListFilter.overdue => TaskEmptyView(
        icon: AppIcons.check,
        title: l10n.tasksOverdueEmpty,
        body: l10n.tasksOverdueEmptyBody,
      ),
      TaskListFilter.completed => TaskEmptyView(
        icon: AppIcons.check,
        title: l10n.tasksCompletedEmpty,
        body: l10n.tasksCompletedEmptyBody,
      ),
      _ => TaskEmptyView(
        icon: AppIcons.tasks,
        title: l10n.tasksEmpty,
        body: l10n.tasksEmptyHint,
        actionLabel: l10n.taskCreate,
        actionKey: kTasksEmptyCreateKey,
        onAction: onCreate,
      ),
    };
  }
}

/// The list's title line: what is listed, and on the other side the sync
/// indicator and the progress meter.
class _Heading extends StatelessWidget {
  const _Heading({required this.text, this.progress, this.syncing});

  final String text;

  /// The label and share (0 to 1) of today's progress.
  final (String, double)? progress;
  final String? syncing;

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
              if (syncing != null)
                Semantics(
                  liveRegion: true,
                  child: Row(
                    key: kTasksSyncingKey,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        AppIcons.sync,
                        size: AppSizes.iconSm,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.s1),
                      Text(syncing!, style: caption),
                    ],
                  ),
                ),
              if (progress != null)
                Row(
                  key: kTasksProgressKey,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: AppSizes.meterWidth,
                      child: AppLinearProgress(
                        progress: progress!.$2,
                        height: AppSizes.meterHeight,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(child: Text(progress!.$1, style: caption)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s4,
        AppSpacing.s3,
        AppSpacing.s4,
        AppSpacing.s1,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Text(
        text,
        style: AppTypography.role(
          AppTextRole.captionStrong,
          colors.textSecondary,
        ),
      ),
    );
  }
}
