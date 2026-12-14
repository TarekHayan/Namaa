import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_axes.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// How many rows a wide card shows before «عرض الكل».
const int kMatrixCardRows = 3;

/// The wide matrix: the four priorities as a 2x2 grid of cards between their
/// axes, as tall as their rows and top aligned. A card shows its first
/// [kMatrixCardRows] rows and «عرض الكل (N)» opens the rest in place (and
/// «إخفاء» folds them again); the page scrolls, never a card. The cards are
/// the drop targets of a drag.
class MatrixCards extends StatelessWidget {
  const MatrixCards({
    super.key,
    required this.env,
    required this.expanded,
    required this.onToggle,
  });

  final MatrixEnv env;

  /// The priorities whose cards show every row.
  final Set<EisenhowerQuadrant> expanded;
  final ValueChanged<EisenhowerQuadrant> onToggle;

  @override
  Widget build(BuildContext context) => MatrixAxisGrid(
    l10n: env.l10n,
    wide: true,
    stretch: false,
    part: (quadrant) => _MatrixCard(
      key: matrixCardKey(quadrant),
      env: env,
      quadrant: quadrant,
      expanded: expanded.contains(quadrant),
      onToggle: () => onToggle(quadrant),
    ),
  );
}

class _MatrixCard extends StatelessWidget {
  const _MatrixCard({
    super.key,
    required this.env,
    required this.quadrant,
    required this.expanded,
    required this.onToggle,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    final l10n = env.l10n;
    final tasks = env.tasksOf(quadrant);
    final shown = expanded ? tasks : tasks.take(kMatrixCardRows).toList();
    return MatrixPartSurface(
      env: env,
      quadrant: quadrant,
      padding: AppSpacing.s4,
      builder: (context, hovering) => FocusTraversalGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MatrixIconTile(
                  quadrant: quadrant,
                  lifted: hovering,
                  anchor: ('icon', quadrant),
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: MatrixNameBlock(env: env, quadrant: quadrant),
                ),
                const SizedBox(width: AppSpacing.s3),
                MatrixCount(count: tasks.length, color: look.color),
                MatrixAddButton(
                  key: matrixAddKey(quadrant),
                  label: l10n.tasksMatrixAddIn(env.name(quadrant)),
                  color: look.color,
                  fill: look.tone.addFill,
                  onTap: () => env.onToggleAdd(quadrant),
                ),
              ],
            ),
            MatrixReveal(
              show: hovering,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s2),
                child: MatrixDropMessage(env: env, quadrant: quadrant),
              ),
            ),
            MatrixReveal(
              show: env.adding == quadrant,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s3),
                child: MatrixQuickAdd(env: env, quadrant: quadrant),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            // The rows that are leaving fold above the empty box, which
            // takes their place.
            MatrixRows(env: env, tasks: shown),
            if (tasks.isEmpty)
              MatrixEmptyBox(
                env: env,
                quadrant: quadrant,
                onTap: () => env.onToggleAdd(quadrant),
              ),
            if (tasks.length > kMatrixCardRows)
              _ShowAll(
                key: matrixMoreKey(quadrant),
                label: expanded
                    ? l10n.tasksMatrixShowLess
                    : l10n.tasksMatrixShowAll(tasks.length),
                expanded: expanded,
                color: look.color,
                onTap: onToggle,
              ),
          ],
        ),
      ),
    );
  }
}

/// «عرض الكل (N)» / «إخفاء»: opens or folds the rest of a card's rows.
class _ShowAll extends StatelessWidget {
  const _ShowAll({
    super.key,
    required this.label,
    required this.expanded,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool expanded;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: expanded,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.role(AppTextRole.labelStrong, color),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: AppMotion.reduced(context)
                      ? Duration.zero
                      : AppMotion.matrixChevron,
                  curve: AppMotion.standard,
                  child: Icon(
                    AppIcons.expand,
                    size: AppSizes.iconSm,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
