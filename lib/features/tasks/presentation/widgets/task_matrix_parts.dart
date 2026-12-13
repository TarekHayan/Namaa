import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

const Key kMatrixAllChipKey = Key('matrix_chip_all');
const Key kMatrixEmptyAddKey = Key('matrix_empty_add');

/// A phone overview tile, by priority.
Key matrixTileKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-tile-${quadrant.name}');

/// The previewed title of a task in a phone tile.
Key matrixPreviewKey(String taskId) =>
    ValueKey<String>('matrix-preview-$taskId');

/// A wide card, by priority.
Key matrixCardKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-card-${quadrant.name}');

/// A chip of the open-quadrant row, by priority.
Key matrixChipKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-chip-${quadrant.name}');

/// The «+» of a priority.
Key matrixAddKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-add-${quadrant.name}');

/// The «عرض الكل (N)» button of a wide card.
Key matrixMoreKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-more-${quadrant.name}');

/// What every part of the matrix reads: the tasks of each priority (open ones,
/// plus the ones completed a moment ago that are still held in place), the
/// text, what the rows do, and the drag in progress.
final class MatrixEnv {
  const MatrixEnv({
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.lists,
    required this.dragging,
    required this.onAdd,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;
  final Map<EisenhowerQuadrant, List<Task>> lists;
  final MatrixDragging dragging;

  /// Opens the task sheet for a new task of this priority.
  final ValueChanged<EisenhowerQuadrant> onAdd;

  List<Task> tasksOf(EisenhowerQuadrant quadrant) =>
      lists[quadrant] ?? const <Task>[];

  String name(EisenhowerQuadrant quadrant) =>
      TaskLabels.quadrant(quadrant, l10n);

  String meaning(EisenhowerQuadrant quadrant) =>
      TaskLabels.quadrantMeaning(quadrant, l10n);

  /// Moves [task] to [quadrant]: the same edit as «نقل الأولوية».
  void move(Task task, EisenhowerQuadrant quadrant) =>
      actions.onMovePriority(task, quadrant);
}

/// The «+» of a priority: a 48 px button that opens a new task with that
/// priority. [soft] gives it the soft accent fill.
class MatrixAddButton extends StatefulWidget {
  const MatrixAddButton({
    super.key,
    required this.label,
    required this.onTap,
    this.soft = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool soft;

  @override
  State<MatrixAddButton> createState() => _MatrixAddButtonState();
}

class _MatrixAddButtonState extends State<MatrixAddButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: InkResponse(
        onTap: widget.onTap,
        onFocusChange: (focused) => setState(() => _focused = focused),
        highlightShape: BoxShape.rectangle,
        borderRadius: AppRadii.mdAll,
        containedInkWell: true,
        child: Container(
          width: AppSizes.touchTarget,
          height: AppSizes.touchTarget,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.soft ? colors.accentSoft : null,
            borderRadius: AppRadii.mdAll,
            boxShadow: _focused ? colors.focusRing : null,
          ),
          child: Icon(
            AppIcons.add,
            size: AppSizes.icon,
            color: colors.accentText,
          ),
        ),
      ),
    );
  }
}

/// The head of a priority: its dot, name and meaning, optionally the count,
/// and the «+».
class MatrixHeader extends StatelessWidget {
  const MatrixHeader({
    super.key,
    required this.env,
    required this.quadrant,
    this.showCount = false,
    this.softAdd = false,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final bool showCount;
  final bool softAdd;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final look = TaskPriorityLook.of(colors, quadrant);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s4,
        end: AppSpacing.s1,
        top: AppSpacing.s2,
        bottom: AppSpacing.s2,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: TaskPriorityDot(quadrant: quadrant, size: AppSizes.dotLg),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  env.name(quadrant),
                  style: AppTypography.role(AppTextRole.bodyStrong, look.text),
                ),
                Text(
                  env.meaning(quadrant),
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (showCount) ...[
            AppPill(
              label: '${env.tasksOf(quadrant).length}',
              tone: AppPillTone.neutral,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s3,
                vertical: AppSpacing.s1,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
          ],
          MatrixAddButton(
            key: matrixAddKey(quadrant),
            label: env.l10n.tasksMatrixAddIn(env.name(quadrant)),
            soft: softAdd,
            onTap: () => env.onAdd(quadrant),
          ),
        ],
      ),
    );
  }
}

/// The task rows of one priority: the same row as the Tasks list (without the
/// priority tag), each draggable to another priority, separated by hairlines.
/// Up and Down move the focus between the rows of this list only.
class MatrixRows extends StatelessWidget {
  const MatrixRows({super.key, required this.env, required this.tasks});

  final MatrixEnv env;
  final List<Task> tasks;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final step = key == LogicalKeyboardKey.arrowDown
        ? 1
        : key == LogicalKeyboardKey.arrowUp
        ? -1
        : 0;
    if (step == 0) return KeyEventResult.ignored;
    final current = tasks.indexWhere(
      (task) => env.rows.focusNodeFor(task.id).hasPrimaryFocus,
    );
    if (current < 0) return KeyEventResult.ignored;
    final target = current + step;
    // At the first or last row the arrow stays: it never leaves the list.
    if (target < 0 || target >= tasks.length) return KeyEventResult.handled;
    env.rows.focusNodeFor(tasks[target].id).requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Column(
        children: [
          for (var i = 0; i < tasks.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            KeyedSubtree(
              key: ValueKey<String>('matrix-task-${tasks[i].id}'),
              child: MatrixDraggable(
                task: tasks[i],
                dragging: env.dragging,
                gapInset: AppSpacing.s2,
                child: TaskRowTile(
                  task: tasks[i],
                  state: env.state,
                  l10n: env.l10n,
                  actions: env.actions,
                  rows: env.rows,
                  showPriority: false,
                  showSteps: false,
                  entranceIndex: i,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
