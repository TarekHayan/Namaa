import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// How many task titles a tile of the overview previews.
const int kMatrixTilePreview = 2;

/// The phone's matrix overview: the four priorities as a 2x2 grid of tiles.
/// A tile shows the priority, its count, the first two titles and how many
/// more there are; tapping it opens that priority.
class MatrixOverview extends StatelessWidget {
  const MatrixOverview({super.key, required this.env, required this.onOpen});

  final MatrixEnv env;
  final ValueChanged<EisenhowerQuadrant> onOpen;

  @override
  Widget build(BuildContext context) {
    final quadrants = EisenhowerQuadrant.values;
    Widget tile(EisenhowerQuadrant quadrant) => _MatrixTile(
      key: matrixTileKey(quadrant),
      env: env,
      quadrant: quadrant,
      onOpen: () => onOpen(quadrant),
    );
    return Column(
      children: [
        for (var i = 0; i < quadrants.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s3),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tile(quadrants[i])),
                const SizedBox(width: AppSpacing.s3),
                Expanded(child: tile(quadrants[i + 1])),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MatrixTile extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final look = TaskPriorityLook.of(colors, quadrant);
    final l10n = env.l10n;
    final tasks = env.tasksOf(quadrant);
    final name = env.name(quadrant);
    final captionSecondary = AppTypography.role(
      AppTextRole.caption,
      colors.textSecondary,
    );
    return MatrixDropTarget(
      quadrant: quadrant,
      dragging: env.dragging,
      onDrop: env.move,
      builder: (context, hovering) => Semantics(
        button: true,
        label: '$name, ${env.meaning(quadrant)}, ${tasks.length}',
        excludeSemantics: true,
        onTap: onOpen,
        child: AppCard(
          elevated: true,
          dropTarget: hovering,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onOpen,
              borderRadius: AppRadii.lgAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.matrixTile,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          TaskPriorityDot(
                            quadrant: quadrant,
                            size: AppSizes.dotLg,
                          ),
                          const Spacer(),
                          Text(
                            '${tasks.length}',
                            style: AppTypography.role(
                              AppTextRole.title,
                              tasks.isEmpty
                                  ? colors.textMuted
                                  : colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      Text(
                        name,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          look.text,
                        ),
                      ),
                      Text(env.meaning(quadrant), style: captionSecondary),
                      if (hovering) ...[
                        const SizedBox(height: AppSpacing.s1),
                        Text(
                          l10n.tasksMatrixDropHere(name),
                          style: AppTypography.role(
                            AppTextRole.captionStrong,
                            colors.accentText,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.s2),
                      if (tasks.isEmpty)
                        Text(
                          l10n.tasksMatrixQuadrantEmpty(name),
                          style: captionSecondary,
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
                                colors.textSecondary,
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
      ),
    );
  }
}

/// One previewed title: a single line, draggable like the full row.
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
        child: Row(
          children: [
            // A task of a project: its name shows once the priority is open.
            if (env.state.projectTaskNames[task.id] case final names?) ...[
              Icon(
                AppIcons.project,
                size: AppSizes.iconSm,
                color: colors.textSecondary,
                semanticLabel: names.project,
              ),
              const SizedBox(width: AppSpacing.s1),
            ],
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: AppTypography.directionFor(
                  task.title,
                  Directionality.of(context),
                ),
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One priority opened on the phone: the chips that switch priority (and
/// «الكل», which goes back to the overview), then the priority's «+» and its
/// task rows. While a row is dragged the chips are the drop targets.
class MatrixQuadrantPage extends StatefulWidget {
  const MatrixQuadrantPage({
    super.key,
    required this.env,
    required this.quadrant,
    required this.onSelect,
    required this.onShowAll,
    required this.padding,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final ValueChanged<EisenhowerQuadrant> onSelect;
  final VoidCallback onShowAll;
  final EdgeInsets padding;

  @override
  State<MatrixQuadrantPage> createState() => _MatrixQuadrantPageState();
}

class _MatrixQuadrantPageState extends State<MatrixQuadrantPage> {
  bool _forward = true;

  @override
  void didUpdateWidget(MatrixQuadrantPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quadrant != widget.quadrant) {
      _forward = widget.quadrant.index > oldWidget.quadrant.index;
    }
  }

  /// A priority's body slides [AppMotion.tabSlide] in the reading direction
  /// while it fades in, as the tabs of a world do.
  Widget _transition(Widget child, Animation<double> animation) {
    final incoming = child.key == ValueKey<EisenhowerQuadrant>(widget.quadrant);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = (rtl ? -1 : 1) * (_forward ? 1 : -1) * (incoming ? 1 : -1);
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(sign * AppMotion.tabSlide * (1 - animation.value), 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final colors = AppColors.of(context);
    final motion = AppMotion.of(colors.world);
    final padding = widget.padding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(left: padding.left, right: padding.right),
          child: _MatrixChips(
            env: env,
            open: widget.quadrant,
            onSelect: widget.onSelect,
            onShowAll: widget.onShowAll,
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : motion.duration,
            switchInCurve: motion.curve,
            switchOutCurve: motion.curve,
            transitionBuilder: _transition,
            child: _QuadrantBody(
              key: ValueKey<EisenhowerQuadrant>(widget.quadrant),
              env: env,
              quadrant: widget.quadrant,
              padding: padding,
            ),
          ),
        ),
      ],
    );
  }
}

/// The chips row: «الكل» then the four priorities with their counts.
class _MatrixChips extends StatelessWidget {
  const _MatrixChips({
    required this.env,
    required this.open,
    required this.onSelect,
    required this.onShowAll,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant open;
  final ValueChanged<EisenhowerQuadrant> onSelect;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppChipButton(
                key: kMatrixAllChipKey,
                label: env.l10n.tasksMatrixAll,
                selected: false,
                leading: Icon(
                  AppIcons.matrix,
                  size: AppSizes.iconSm,
                  color: colors.textPrimary,
                ),
                onTap: onShowAll,
              ),
              for (final quadrant in EisenhowerQuadrant.values) ...[
                const SizedBox(width: AppSpacing.s2),
                MatrixDropTarget(
                  quadrant: quadrant,
                  dragging: env.dragging,
                  onDrop: env.move,
                  builder: (context, hovering) {
                    final count = env.tasksOf(quadrant).length;
                    return AppChipButton(
                      key: matrixChipKey(quadrant),
                      label: env.name(quadrant),
                      count: '$count',
                      semanticLabel: '${env.name(quadrant)} $count',
                      selected: quadrant == open,
                      dropTarget: hovering,
                      leading: TaskPriorityDot(quadrant: quadrant),
                      onTap: () => onSelect(quadrant),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        ValueListenableBuilder<Task?>(
          valueListenable: env.dragging,
          builder: (context, dragging, _) => dragging == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s2),
                  child: Text(
                    env.l10n.tasksMatrixDropHint,
                    style: AppTypography.role(
                      AppTextRole.captionStrong,
                      colors.accentText,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// The scrolling part of an open priority: its head with the «+», then the
/// rows (or the empty state).
class _QuadrantBody extends StatelessWidget {
  const _QuadrantBody({
    super.key,
    required this.env,
    required this.quadrant,
    required this.padding,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final tasks = env.tasksOf(quadrant);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        AppSpacing.s1,
        padding.right,
        padding.bottom,
      ),
      children: [
        AppCard(
          child: MatrixHeader(env: env, quadrant: quadrant, softAdd: true),
        ),
        const SizedBox(height: AppSpacing.s3),
        if (tasks.isEmpty)
          AppEmptyCard(
            icon: AppIcons.matrix,
            title: env.l10n.tasksMatrixQuadrantEmpty(env.name(quadrant)),
            actionLabel: env.l10n.tasksMatrixAddHere,
            actionKey: kMatrixEmptyAddKey,
            actionIcon: AppIcons.add,
            primaryAction: true,
            onAction: () => env.onAdd(quadrant),
          )
        else
          AppCard(
            elevated: true,
            child: ClipRRect(
              borderRadius: AppRadii.lgAll,
              child: MatrixRows(env: env, tasks: tasks),
            ),
          ),
      ],
    );
  }
}
