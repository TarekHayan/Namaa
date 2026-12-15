import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_axes.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// How many task titles a tile of the overview previews.
const int kMatrixTilePreview = 2;

/// The phone's matrix overview: the four priorities as a 2x2 grid of tiles
/// between their axes. A tile shows the priority, its count, the first two
/// titles and how many more there are; tapping it opens that priority.
class MatrixOverview extends StatelessWidget {
  const MatrixOverview({super.key, required this.env, required this.onOpen});

  final MatrixEnv env;
  final ValueChanged<EisenhowerQuadrant> onOpen;

  @override
  Widget build(BuildContext context) => MatrixAxisGrid(
    l10n: env.l10n,
    wide: false,
    stretch: true,
    part: (quadrant) => _MatrixTile(
      key: matrixTileKey(quadrant),
      env: env,
      quadrant: quadrant,
      onOpen: () => onOpen(quadrant),
    ),
  );
}

class _MatrixTile extends StatefulWidget {
  const _MatrixTile({
    super.key,
    required this.env,
    required this.quadrant,
    required this.onOpen,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final VoidCallback onOpen;

  @override
  State<_MatrixTile> createState() => _MatrixTileState();
}

class _MatrixTileState extends State<_MatrixTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final quadrant = widget.quadrant;
    final onOpen = widget.onOpen;
    final colors = AppColors.of(context);
    final look = TaskPriorityLook.of(colors, quadrant);
    final l10n = env.l10n;
    final tasks = env.tasksOf(quadrant);
    final reduced = AppMotion.reduced(context);
    return AnimatedScale(
      duration: reduced ? Duration.zero : AppMotion.matrixHover,
      curve: AppMotion.standard,
      scale: _pressed && !reduced ? AppMotion.matrixPressScale : 1,
      child: MatrixPartSurface(
        env: env,
        quadrant: quadrant,
        padding: 0,
        minHeight: AppSizes.matrixTile,
        builder: (context, hovering) => Semantics(
          button: true,
          label:
              '${env.name(quadrant)}, ${env.meaning(quadrant)}, ${tasks.length}',
          excludeSemantics: true,
          onTap: onOpen,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onOpen,
              onHighlightChanged: (value) => setState(() => _pressed = value),
              borderRadius: AppRadii.lgXlAll,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.matrixTilePadding),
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
                        // The count shrinks rather than overflow a narrow
                        // tile at large text sizes.
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: MatrixAnchor(
                                id: ('tile-count', quadrant),
                                child: MatrixCount(
                                  count: tasks.length,
                                  color: look.color,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s2),
                    MatrixAnchor(
                      id: ('tile-name', quadrant),
                      child: MatrixNameBlock(env: env, quadrant: quadrant),
                    ),
                    MatrixReveal(
                      show: hovering,
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s2),
                        child: MatrixDropMessage(env: env, quadrant: quadrant),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s2),
                    if (tasks.isEmpty)
                      Row(
                        children: [
                          Icon(
                            AppIcons.check,
                            size: AppSizes.iconSm,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: AppSpacing.s1),
                          Flexible(
                            child: MatrixEmptyText(
                              env: env,
                              quadrant: quadrant,
                              normal: l10n.tasksMatrixTileEmpty,
                              style: AppTypography.fixed(
                                AppSizes.matrixText,
                                FontWeight.w400,
                                colors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      )
                    else ...[
                      for (final task in tasks.take(kMatrixTilePreview))
                        _PreviewLine(env: env, task: task),
                      if (tasks.length > kMatrixTilePreview)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s1),
                          child: Text(
                            l10n.tasksMatrixMore(
                              tasks.length - kMatrixTilePreview,
                            ),
                            style: AppTypography.role(
                              AppTextRole.captionStrong,
                              look.color,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One previewed title: up to two lines, draggable like the full row.
class _PreviewLine extends StatelessWidget {
  const _PreviewLine({required this.env, required this.task});

  final MatrixEnv env;
  final Task task;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return MatrixDraggable(
      key: matrixPreviewKey(task.id),
      task: task,
      dragging: env.dragging,
      hovered: env.hovered,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A task of a project: its name shows once the priority is open.
            if (env.state.projectTaskNames[task.id] case final names?) ...[
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s1 / 2),
                child: Icon(
                  AppIcons.project,
                  size: AppSizes.matrixPreviewIcon,
                  color: colors.textSecondary,
                  semanticLabel: names.project,
                ),
              ),
              const SizedBox(width: AppSpacing.s1),
            ],
            Expanded(
              child: Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: AppTypography.directionFor(
                  task.title,
                  Directionality.of(context),
                ),
                style: AppTypography.fixed(
                  AppSizes.matrixText,
                  FontWeight.w400,
                  colors.textPrimary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
