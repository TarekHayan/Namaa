import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_cards.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_phone.dart';

export 'task_matrix_parts.dart'
    show
        kMatrixAllChipKey,
        kMatrixEmptyAddKey,
        matrixAddKey,
        matrixCardKey,
        matrixChipKey,
        matrixMoreKey,
        matrixPreviewKey,
        matrixTileKey;

/// The Matrix tab: the open tasks of every day by priority (Eisenhower
/// quadrant). On a phone a 2x2 overview of tiles opens one priority at a time;
/// from the wide breakpoint four cards show their rows at once. Its tasks are
/// the same rows as the Tasks list, so completing, editing, moving and
/// deleting work the same way, and a row can also be dragged to another
/// priority. Which priority is open and which cards are expanded are the
/// page's own state: they are not kept across visits.
class TaskMatrixView extends StatefulWidget {
  const TaskMatrixView({
    super.key,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.padding,
    required this.onAdd,
    required this.onCreate,
    required this.onClearCategory,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;
  final EdgeInsets padding;

  /// Opens the task sheet for a new task of the given priority.
  final ValueChanged<EisenhowerQuadrant> onAdd;

  /// Opens the task sheet with the defaults (the empty state's button).
  final VoidCallback onCreate;
  final VoidCallback onClearCategory;

  @override
  State<TaskMatrixView> createState() => _TaskMatrixViewState();
}

class _TaskMatrixViewState extends State<TaskMatrixView> {
  final MatrixDragging _dragging = ValueNotifier<Task?>(null);
  final Set<EisenhowerQuadrant> _expanded = <EisenhowerQuadrant>{};
  EisenhowerQuadrant? _open;

  @override
  void dispose() {
    _dragging.dispose();
    super.dispose();
  }

  /// The tasks of each priority: the open ones, plus the ones completed a
  /// moment ago that stay in place until their hold ends.
  Map<EisenhowerQuadrant, List<Task>> _lists() {
    final state = widget.state;
    final held = widget.rows.justCompleted;
    if (held.isEmpty) return state.matrix;
    final category = state.selectedCategory;
    final order = <String, int>{
      for (var i = 0; i < state.shownTasks.length; i++)
        state.shownTasks[i].id: i,
    };
    final heldTasks = [
      for (final task in state.shownTasks)
        if (held.contains(task.id) &&
            task.isCompleted &&
            !task.isDeleted &&
            (category == null || task.category == category))
          task,
    ];
    return {
      for (final quadrant in EisenhowerQuadrant.values)
        quadrant: [
          ...?state.matrix[quadrant],
          ...heldTasks.where((task) => task.quadrant == quadrant),
        ]..sort((a, b) => order[a.id]!.compareTo(order[b.id]!)),
    };
  }

  @override
  Widget build(BuildContext context) =>
      AppEntranceScope(pageKey: 'matrix', child: _body(context));

  Widget _body(BuildContext context) {
    final state = widget.state;
    final l10n = widget.l10n;
    final lists = _lists();
    final total = lists.values.fold<int>(0, (sum, tasks) => sum + tasks.length);
    if (total == 0 && state.selectedCategory == null) {
      return ListView(
        padding: widget.padding,
        children: [
          AppEmptyCard(
            motif: true,
            icon: AppIcons.matrix,
            title: l10n.tasksMatrixEmpty,
            body: l10n.tasksMatrixEmptyBody,
            actionLabel: l10n.taskCreate,
            actionKey: kTasksEmptyCreateKey,
            onAction: widget.onCreate,
          ),
        ],
      );
    }
    final env = MatrixEnv(
      state: state,
      l10n: l10n,
      actions: widget.actions,
      rows: widget.rows,
      lists: lists,
      dragging: _dragging,
      onAdd: widget.onAdd,
    );
    // A category with nothing in it leaves every priority empty: show them
    // all, with the way to clear the category.
    final clear = total == 0
        ? Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Center(
              child: AppButton(
                key: kTasksClearCategoryKey,
                label: l10n.tasksClearCategory,
                onPressed: widget.onClearCategory,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
              ),
            ),
          )
        : null;
    if (AppLayout.isWide(context)) {
      return ListView(
        padding: widget.padding,
        children: [
          MatrixCards(
            env: env,
            expanded: _expanded,
            onExpand: (quadrant) => setState(() => _expanded.add(quadrant)),
          ),
          ?clear,
        ],
      );
    }
    final open = total == 0 ? null : _open;
    if (open == null) {
      return ListView(
        padding: widget.padding,
        children: [
          MatrixOverview(
            env: env,
            onOpen: (quadrant) => setState(() => _open = quadrant),
          ),
          ?clear,
        ],
      );
    }
    return MatrixQuadrantPage(
      env: env,
      quadrant: open,
      padding: widget.padding,
      onSelect: (quadrant) => setState(() => _open = quadrant),
      onShowAll: () => setState(() => _open = null),
    );
  }
}
