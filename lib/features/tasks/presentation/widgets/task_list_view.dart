import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_action_tile.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_list_heading.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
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
const Key kTasksProgressKey = Key('tasks_progress');

const Key _rowsCardKey = ValueKey<String>('tasks-rows-card');
const Object _openGroup = 'open';
const Object _doneGroup = 'done';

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
    this.onOpenProject,
  });

  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggleComplete;

  final void Function(Task task, EisenhowerQuadrant quadrant) onMovePriority;
  final ValueChanged<Task> onRequestDelete;
  final ValueChanged<Task> onConfirmDelete;
  final VoidCallback onCancelDelete;

  /// Opens a project from the name on a project task's row (011); null when
  /// there is no projects side.
  final ValueChanged<String>? onOpenProject;
}

/// The state of the rows on screen that is not in the cubit.
final class TaskRowsContext {
  const TaskRowsContext({
    required this.confirmingDeleteId,
    required this.justCompleted,
    required this.swipeEnabled,
    required this.focusNodeFor,
    this.focusStats = const {},
  });

  /// The task whose row is replaced by the delete confirmation.
  final String? confirmingDeleteId;

  /// Tasks completed a moment ago: they stay in place before they move down.
  final Set<String> justCompleted;
  final bool swipeEnabled;
  final FocusNode Function(String taskId) focusNodeFor;

  /// What each task has had in focus, by task ID.
  final Map<String, TaskFocusStats> focusStats;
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
    this.showPriority = true,
    this.entranceIndex,
    this.accent,
    this.card = false,
  });

  final Task task;
  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;

  /// Shows the row's priority tag; the matrix hides it.
  final bool showPriority;

  /// The row's place on the page's first opening, for its entrance; null for
  /// no entrance.
  final int? entranceIndex;

  /// The color of the row's completion circle, and whether the row is drawn
  /// as its own card: the matrix passes its priority's color and true.
  final Color? accent;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final index = entranceIndex;
    final tile = _tile();
    return index == null
        ? tile
        : AppStaggeredEntrance(index: index, child: tile);
  }

  Widget _tile() {
    if (rows.confirmingDeleteId == task.id) {
      return _DeleteConfirmation(
        task: task,
        l10n: l10n,
        onConfirm: () => actions.onConfirmDelete(task),
        onCancel: actions.onCancelDelete,
      );
    }
    final projectNames = state.projectTaskNames[task.id];
    final projectId = projectNames?.projectId;
    return TaskRow(
      task: task,
      l10n: l10n,
      today: state.today,
      nowUtc: state.nowUtc,
      showXp: !task.isCompleted && state.awardForTask(task.id) == null,
      justCompleted: rows.justCompleted.contains(task.id),
      swipeEnabled: rows.swipeEnabled,
      focusNode: rows.focusNodeFor(task.id),
      focusStats: rows.focusStats[task.id],
      showPriority: showPriority,
      accent: accent,
      card: card,
      projectNames: projectNames,
      onOpenProject: projectId == null || actions.onOpenProject == null
          ? null
          : () => actions.onOpenProject!(projectId),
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
    required this.onShowEarlier,
    required this.padding,
    this.celebrate = false,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;

  /// «جارٍ المزامنة…» is shown: a sync has lasted more than two seconds.
  final bool syncingVisible;
  final VoidCallback onCreate;
  final VoidCallback onClearCategory;
  final VoidCallback onShowEarlier;
  final EdgeInsets padding;

  /// The last open task of today was just completed: the all-done card plays
  /// its small celebration when it appears.
  final bool celebrate;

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
    };
    return categoryName == null ? base : '$base · $categoryName';
  }

  @override
  Widget build(BuildContext context) {
    final everything = state.shownTasks.where((task) => !task.isDeleted);
    if (everything.isEmpty &&
        state.visibleTasks.isEmpty &&
        state.selectedCategory == null) {
      return ListView(
        padding: padding,
        children: [
          AppEmptyCard(
            motif: true,
            illustration: const AppWorldScene(moment: AppSceneMoment.empty),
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

    final scheduled = state.scheduledTodayCount;
    final showMeter = _isToday && scheduled > 0;
    children.add(
      AppListHeading(
        text: _heading(),
        meter: showMeter ? state.completedTodayCount / scheduled : null,
        meterLabel: showMeter
            ? l10n.tasksProgress(state.completedTodayCount, scheduled)
            : null,
        meterKey: kTasksProgressKey,
        note: syncingVisible
            ? AppSyncingNote(key: kTasksSyncingKey, text: l10n.tasksSyncing)
            : null,
      ),
    );
    if (_isToday && state.earlierCount > 0) {
      children.add(
        AppActionTile(
          key: kTasksEarlierKey,
          icon: AppIcons.time,
          label: l10n.tasksEarlierDays(state.earlierCount),
          onTap: onShowEarlier,
        ),
      );
    }
    if (allDone) {
      children.add(
        TaskAllDoneCard(
          key: kTasksAllDoneKey,
          title: l10n.tasksAllDone,
          body: l10n.tasksAllDoneBody,
          celebrate: celebrate,
        ),
      );
    }

    if (visible.isEmpty) {
      children.add(_emptyFiltered());
    } else {
      var entrance = 0;
      children.add(
        AppCard(
          key: _rowsCardKey,
          elevated: true,
          child: ClipRRect(
            borderRadius: AppRadii.lgAll,
            child: AppAnimatedRows(
              scope: (state.filter, state.selectedCategory),
              items: [
                for (final task in open)
                  AppRowItem(
                    id: task.id,
                    group: _openGroup,
                    child: _tile(task, entrance++),
                  ),
                for (final task in done)
                  AppRowItem(
                    id: task.id,
                    group: _doneGroup,
                    child: _tile(task, entrance++),
                  ),
              ],
              builder: _rows,
            ),
          ),
        ),
      );
    }

    return AppEntranceScope(
      pageKey: 'tasks',
      child: ListView(
        padding: padding,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s3),
            children[i],
          ],
        ],
      ),
    );
  }

  /// The rows in one column, with a hairline between two rows and «مكتملة
  /// اليوم» above the first completed one. A row that is leaving keeps its
  /// place until it has collapsed.
  Widget _rows(BuildContext context, List<AppRowEntry> entries) {
    final colors = AppColors.of(context);
    final children = <Widget>[];
    var labelShown = false;
    var previousIsRow = false;
    for (final entry in entries) {
      if (!entry.leaving && entry.group == _doneGroup && !labelShown) {
        labelShown = true;
        children.add(
          _GroupLabel(
            key: kTasksCompletedGroupKey,
            text: l10n.tasksCompletedToday,
          ),
        );
        previousIsRow = false;
      }
      children.add(
        entry.build(
          leading: previousIsRow
              ? Divider(height: 1, color: colors.border)
              : null,
        ),
      );
      previousIsRow = true;
    }
    return Column(children: children);
  }

  Widget _tile(Task task, int index) => TaskRowTile(
    entranceIndex: index,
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
      return AppEmptyCard(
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
      TaskListFilter.completed => AppEmptyCard(
        icon: AppIcons.check,
        title: l10n.tasksCompletedEmpty,
        body: l10n.tasksCompletedEmptyBody,
      ),
      _ => AppEmptyCard(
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
