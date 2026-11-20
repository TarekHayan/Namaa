import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// The Matrix tab: the open tasks of every day in the four Eisenhower cards,
/// one column on a phone and two on a wide window. Its tasks are the same
/// rows as the list, so editing, moving and deleting work the same way. Its
/// own redesign comes later; the layout is unchanged.
class TaskMatrixView extends StatelessWidget {
  const TaskMatrixView({
    super.key,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.padding,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final wide = AppLayout.isWide(context);
    final cards = [
      for (final quadrant in EisenhowerQuadrant.values)
        _QuadrantCard(
          quadrant: quadrant,
          tasks: state.matrix[quadrant] ?? const <Task>[],
          state: state,
          l10n: l10n,
          actions: actions,
          rows: rows,
          scrollsInside: wide,
        ),
    ];
    if (wide) {
      return GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.s4,
        mainAxisSpacing: AppSpacing.s4,
        mainAxisExtent: AppSizes.matrixCard,
        padding: padding,
        children: cards,
      );
    }
    return ListView(
      padding: padding,
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s4),
          cards[i],
        ],
      ],
    );
  }
}

class _QuadrantCard extends StatelessWidget {
  const _QuadrantCard({
    required this.quadrant,
    required this.tasks,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.scrollsInside,
  });

  final EisenhowerQuadrant quadrant;
  final List<Task> tasks;
  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;

  /// The card has a fixed height, so its tasks scroll inside it.
  final bool scrollsInside;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (fill, outline) = switch (quadrant) {
      EisenhowerQuadrant.urgentImportant => (colors.errorSoft, colors.error),
      EisenhowerQuadrant.notUrgentImportant => (
        colors.accentSoft,
        colors.primary,
      ),
      EisenhowerQuadrant.urgentNotImportant => (
        colors.warningSoft,
        colors.warning,
      ),
      EisenhowerQuadrant.notUrgentNotImportant => (
        colors.surfaceSecondary,
        colors.borderStrong,
      ),
    };
    final list = tasks.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s5),
            child: Center(
              child: Text(
                l10n.tasksEmpty,
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
            ),
          )
        : Column(
            children: [
              for (final task in tasks)
                KeyedSubtree(
                  key: ValueKey<String>('matrix-task-${task.id}'),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.s2),
                    child: ClipRRect(
                      borderRadius: AppRadii.lgAll,
                      child: TaskRowTile(
                        task: task,
                        state: state,
                        l10n: l10n,
                        actions: actions,
                        rows: rows,
                      ),
                    ),
                  ),
                ),
            ],
          );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: AppRadii.xlAll,
        border: Border.all(color: outline),
      ),
      child: Column(
        mainAxisSize: scrollsInside ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TaskPriorityDot(quadrant: quadrant, size: AppSizes.dotLg),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TaskLabels.quadrant(quadrant, l10n),
                      style: AppTypography.role(
                        AppTextRole.bodyStrong,
                        colors.textPrimary,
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
              AppPill(
                label: '${tasks.length}',
                tone: AppPillTone.neutral,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s1,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s3),
          if (scrollsInside)
            Expanded(child: SingleChildScrollView(child: list))
          else
            list,
        ],
      ),
    );
  }
}
