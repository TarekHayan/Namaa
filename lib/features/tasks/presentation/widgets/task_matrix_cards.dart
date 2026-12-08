import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';

/// How many rows a wide card shows before «عرض الكل».
const int kMatrixCardRows = 3;

/// The wide matrix: the four priorities as a 2x2 grid of cards that are as
/// tall as their rows. A card shows its first [kMatrixCardRows] rows and
/// «عرض الكل (N)» opens the rest in place; the page scrolls, never a card.
/// The cards are the drop targets of a drag.
class MatrixCards extends StatelessWidget {
  const MatrixCards({
    super.key,
    required this.env,
    required this.expanded,
    required this.onExpand,
  });

  final MatrixEnv env;

  /// The priorities whose cards show every row.
  final Set<EisenhowerQuadrant> expanded;
  final ValueChanged<EisenhowerQuadrant> onExpand;

  @override
  Widget build(BuildContext context) {
    final quadrants = EisenhowerQuadrant.values;
    Widget card(EisenhowerQuadrant quadrant) => Expanded(
      child: _MatrixCard(
        key: matrixCardKey(quadrant),
        env: env,
        quadrant: quadrant,
        expanded: expanded.contains(quadrant),
        onExpand: () => onExpand(quadrant),
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < quadrants.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              card(quadrants[i]),
              const SizedBox(width: AppSpacing.s4),
              card(quadrants[i + 1]),
            ],
          ),
        ],
      ],
    );
  }
}

class _MatrixCard extends StatelessWidget {
  const _MatrixCard({
    super.key,
    required this.env,
    required this.quadrant,
    required this.expanded,
    required this.onExpand,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final bool expanded;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = env.l10n;
    final tasks = env.tasksOf(quadrant);
    final shown = expanded ? tasks : tasks.take(kMatrixCardRows).toList();
    final name = env.name(quadrant);
    return MatrixDropTarget(
      quadrant: quadrant,
      dragging: env.dragging,
      onDrop: env.move,
      builder: (context, hovering) => FocusTraversalGroup(
        child: AppCard(
          elevated: true,
          dropTarget: hovering,
          child: ClipRRect(
            borderRadius: AppRadii.lgAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MatrixHeader(env: env, quadrant: quadrant, showCount: true),
                if (hovering)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s4,
                      0,
                      AppSpacing.s4,
                      AppSpacing.s2,
                    ),
                    child: Text(
                      l10n.tasksMatrixDropHere(name),
                      style: AppTypography.role(
                        AppTextRole.captionStrong,
                        colors.accentText,
                      ),
                    ),
                  ),
                Divider(height: 1, color: colors.border),
                if (tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s4,
                      vertical: AppSpacing.s5,
                    ),
                    child: Text(
                      l10n.tasksMatrixQuadrantEmpty(name),
                      textAlign: TextAlign.center,
                      style: AppTypography.role(
                        AppTextRole.label,
                        colors.textSecondary,
                      ),
                    ),
                  )
                else
                  MatrixRows(env: env, tasks: shown),
                if (shown.length < tasks.length)
                  _ShowAll(
                    key: matrixMoreKey(quadrant),
                    label: l10n.tasksMatrixShowAll(tasks.length),
                    onTap: onExpand,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «عرض الكل (N)»: opens the rest of a card's rows.
class _ShowAll extends StatelessWidget {
  const _ShowAll({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      expanded: false,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        colors.accentText,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Icon(
                    AppIcons.expand,
                    size: AppSizes.iconSm,
                    color: colors.accentText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
