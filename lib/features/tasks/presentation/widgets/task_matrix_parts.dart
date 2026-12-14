import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_quick_add.dart';

const Key kMatrixAllChipKey = Key('matrix_chip_all');
const Key kMatrixEmptyAddKey = Key('matrix_empty_add');

/// The back button of an open page, and the «+» of the «الكل» page.
const Key kMatrixBackKey = Key('matrix_back');
const Key kMatrixAllAddKey = Key('matrix_add_all');

/// The «الكل» page as the target of the inline add field (a priority is the
/// target of its own part).
const Object kMatrixAllTarget = #matrixAll;

/// A phone overview tile, by priority.
Key matrixTileKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-tile-${quadrant.name}');

/// The previewed title of a task in a phone tile.
Key matrixPreviewKey(String taskId) =>
    ValueKey<String>('matrix-preview-$taskId');

/// A wide card, by priority.
Key matrixCardKey(EisenhowerQuadrant quadrant) =>
    ValueKey<String>('matrix-card-${quadrant.name}');

/// A tab of the open-part row, by priority.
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
/// text, what the rows do, the drag in progress and the inline add field.
final class MatrixEnv {
  const MatrixEnv({
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.lists,
    required this.dragging,
    required this.hovered,
    required this.adding,
    required this.onToggleAdd,
    required this.onCloseAdd,
    required this.onQuickAdd,
    required this.onAdd,
    required this.onMove,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;
  final Map<EisenhowerQuadrant, List<Task>> lists;
  final MatrixDragging dragging;
  final MatrixHovered hovered;

  /// The part whose inline add field is open: a priority, or
  /// [kMatrixAllTarget]; null when none is.
  final Object? adding;
  final ValueChanged<Object> onToggleAdd;
  final VoidCallback onCloseAdd;

  /// Saves a task with this title and priority for today; resolves to whether
  /// it was saved.
  final Future<bool> Function(EisenhowerQuadrant quadrant, String title)
  onQuickAdd;

  /// Opens the task sheet for a new task of this priority, with the title
  /// typed so far.
  final void Function(EisenhowerQuadrant quadrant, String title) onAdd;

  /// Moves a task to another priority without any flight of its own (the
  /// drag draws its own): what a drop calls.
  final void Function(Task task, EisenhowerQuadrant quadrant) onMove;

  List<Task> tasksOf(EisenhowerQuadrant quadrant) =>
      lists[quadrant] ?? const <Task>[];

  String name(EisenhowerQuadrant quadrant) =>
      TaskLabels.quadrant(quadrant, l10n);

  String meaning(EisenhowerQuadrant quadrant) =>
      TaskLabels.quadrantMeaning(quadrant, l10n);

  /// Moves [task] to [quadrant]: the same edit as «نقل الأولوية».
  void move(Task task, EisenhowerQuadrant quadrant) => onMove(task, quadrant);

  /// What a part that has just been emptied says first.
  String quiet(EisenhowerQuadrant quadrant) => switch (quadrant) {
    EisenhowerQuadrant.urgentImportant => l10n.tasksMatrixQuietDoFirst,
    EisenhowerQuadrant.notUrgentImportant => l10n.tasksMatrixQuietSchedule,
    EisenhowerQuadrant.urgentNotImportant => l10n.tasksMatrixQuietDelegate,
    EisenhowerQuadrant.notUrgentNotImportant => l10n.tasksMatrixQuietEliminate,
  };
}

/// One part of the matrix, the phone's tile and the wide card alike: a tinted
/// fill over the page with a border and a bar at the inline-start edge, all
/// from the priority's tone. It is the drop target of a drag and shows where
/// the drag stands: the part the task comes from is dimmed, the others wake
/// with their color as border and a ring, and the one under the pointer fills
/// and rings. Every change eases over [AppMotion.matrixDragState]; the border
/// takes its full color under a mouse. A part arrives with the tab, rings when
/// it receives a row and rings again, wider, when it has just been emptied.
/// [builder] draws the content and is told whether the task hovers.
class MatrixPartSurface extends StatefulWidget {
  const MatrixPartSurface({
    super.key,
    required this.env,
    required this.quadrant,
    required this.padding,
    required this.builder,
    this.minHeight = 0,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;

  /// The space between the part's edge and its content, on every side.
  final double padding;
  final double minHeight;
  final Widget Function(BuildContext context, bool hovering) builder;

  @override
  State<MatrixPartSurface> createState() => _MatrixPartSurfaceState();
}

class _MatrixPartSurfaceState extends State<MatrixPartSurface> {
  bool _mouse = false;

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final quadrant = widget.quadrant;
    final tone = TaskPriorityLook.of(AppColors.of(context), quadrant).tone;
    final scope = MatrixMotionScope.maybeOf(context);
    final reduced = AppMotion.reduced(context);
    Widget part = MouseRegion(
      onEnter: (_) => setState(() => _mouse = true),
      onExit: (_) => setState(() => _mouse = false),
      child: MatrixDropTarget(
        quadrant: quadrant,
        dragging: env.dragging,
        hovered: env.hovered,
        onDrop: env.move,
        builder: (context, hovering) => ValueListenableBuilder<Task?>(
          valueListenable: env.dragging,
          builder: (context, dragged, _) {
            final source = dragged?.quadrant == quadrant;
            final awake = dragged != null && !source;
            final strong = hovering || awake || _mouse;
            final duration = reduced
                ? AppMotion.matrixReducedFade
                : dragged == null
                ? AppMotion.matrixHover
                : AppMotion.matrixDragState;
            final surface = Stack(
              fit: StackFit.passthrough,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: AppMotion.standard,
                  constraints: BoxConstraints(minHeight: widget.minHeight),
                  padding: EdgeInsetsDirectional.all(
                    widget.padding,
                  ).add(EdgeInsetsDirectional.only(start: tone.edgeWidth)),
                  decoration: BoxDecoration(
                    color: hovering ? tone.dragOverFill : tone.fill,
                    borderRadius: AppRadii.lgXlAll,
                    border: Border.all(
                      color: strong ? tone.color : tone.border,
                    ),
                  ),
                  // An outline, not a shadow: a shadow would show through the
                  // translucent fill.
                  foregroundDecoration: BoxDecoration(
                    borderRadius: AppRadii.lgXlAll,
                    border: Border.all(
                      color: hovering
                          ? tone.color
                          : awake
                          ? tone.ring
                          : tone.ring.withValues(alpha: 0),
                      width: AppSizes.matrixRing,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    ),
                  ),
                  child: widget.builder(context, hovering),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: AppRadii.lgXlAll,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SizedBox(
                          width: tone.edgeWidth,
                          height: double.infinity,
                          child: tone.edgeDashed
                              ? CustomPaint(
                                  painter: _DashedEdgePainter(color: tone.edge),
                                )
                              : ColoredBox(color: tone.edge),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
            return AnimatedOpacity(
              duration: duration,
              curve: AppMotion.standard,
              opacity: source ? AppSizes.matrixSourceOpacity : 1,
              child: AnimatedScale(
                duration: duration,
                curve: AppMotion.standard,
                scale: hovering && !reduced ? AppMotion.matrixOverScale : 1,
                child: surface,
              ),
            );
          },
        ),
      ),
    );
    if (scope != null) {
      final speed = AppMotion.matrixPartSpeed[quadrant.index];
      part = MatrixRingPulse(
        quadrant: quadrant,
        trigger: scope.effects.drop,
        color: tone.color,
        duration: AppMotion.matrixPulse * speed,
        radius: AppRadii.lgXlAll,
        alpha: AppMotion.matrixPulseAlpha,
        child: part,
      );
      part = MatrixRingPulse(
        quadrant: quadrant,
        trigger: scope.effects.reward,
        color: tone.color,
        duration: quadrant == EisenhowerQuadrant.urgentImportant
            ? AppMotion.matrixRewardRingFirst
            : AppMotion.matrixRewardRing,
        radius: AppRadii.lgXlAll,
        from: AppMotion.matrixRewardFrom,
        to: AppMotion.matrixRewardTo,
        alpha: AppMotion.matrixRewardAlpha,
        child: part,
      );
    }
    return MatrixEntrance(
      index: quadrant.index,
      child: MatrixAnchor(id: ('part', quadrant), child: part),
    );
  }
}

/// The inline-start edge bar drawn in dashes.
class _DashedEdgePainter extends CustomPainter {
  const _DashedEdgePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          y,
          size.width,
          (y + AppSizes.dashLength > size.height)
              ? size.height - y
              : AppSizes.dashLength,
        ),
        paint,
      );
      y += AppSizes.dashLength + AppSizes.dashGap;
    }
  }

  @override
  bool shouldRepaint(_DashedEdgePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// The priority's icon on its tinted tile: 40 px, 44 for «do first», or the
/// [size] given (the dock's 32). It grows when a drag is [lifted] over its
/// part, and is the [anchor] a row flies into when it cannot reach the row.
class MatrixIconTile extends StatelessWidget {
  const MatrixIconTile({
    super.key,
    required this.quadrant,
    this.size,
    this.lifted = false,
    this.anchor,
  });

  final EisenhowerQuadrant quadrant;
  final double? size;
  final bool lifted;
  final Object? anchor;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    final big = quadrant == EisenhowerQuadrant.urgentImportant;
    final side =
        size ?? (big ? AppSizes.matrixIconTileLg : AppSizes.matrixIconTile);
    final tile = ExcludeSemantics(
      child: AnimatedScale(
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : AppMotion.matrixDragState,
        curve: AppMotion.standard,
        scale: lifted && !AppMotion.reduced(context)
            ? AppMotion.matrixOverIcon
            : 1,
        child: Container(
          width: side,
          height: side,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: look.tone.iconFill,
            borderRadius: AppRadii.mdAll,
          ),
          child: Icon(
            look.icon,
            size: big && size == null ? AppSizes.icon : AppSizes.iconMd,
            color: look.color,
          ),
        ),
      ),
    );
    final id = anchor;
    return id == null ? tile : MatrixAnchor(id: id, child: tile);
  }
}

/// A plain icon tile in the accent (the «الكل» page).
class MatrixAccentTile extends StatelessWidget {
  const MatrixAccentTile({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.matrixIconTile,
        height: AppSizes.matrixIconTile,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.accentSoft,
          borderRadius: AppRadii.mdAll,
        ),
        child: Icon(
          AppIcons.matrix,
          size: AppSizes.iconMd,
          color: colors.accentText,
        ),
      ),
    );
  }
}

/// A priority's name over its meaning, as every part of the matrix writes
/// them: the name bold (a little lighter for «تجاهل») and the meaning quiet.
/// [big] is the open part's head.
class MatrixNameBlock extends StatelessWidget {
  const MatrixNameBlock({
    super.key,
    required this.env,
    required this.quadrant,
    this.big = false,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final quiet = quadrant == EisenhowerQuadrant.notUrgentNotImportant;
    final name = AppTypography.role(
      big ? AppTextRole.heading : AppTextRole.bodyStrong,
      colors.textPrimary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          env.name(quadrant),
          style: quiet && !big
              ? name.copyWith(fontWeight: FontWeight.w600)
              : name,
        ),
        Text(
          env.meaning(quadrant),
          style: AppTypography.role(AppTextRole.caption, colors.textSecondary),
        ),
      ],
    );
  }
}

/// «أفلت هنا لنقلها إلى «…»» on a part the dragged task hovers over.
class MatrixDropMessage extends StatelessWidget {
  const MatrixDropMessage({
    super.key,
    required this.env,
    required this.quadrant,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tone = TaskPriorityLook.of(colors, quadrant).tone;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s2,
        vertical: AppSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: tone.dropMessageFill,
        borderRadius: AppRadii.mdAll,
      ),
      child: Text(
        env.l10n.tasksMatrixDropHere(env.name(quadrant)),
        style: AppTypography.role(
          AppTextRole.captionStrong,
          colors.textPrimary,
        ),
      ),
    );
  }
}

/// A count in Latin digits with tabular figures, so it does not jump as it
/// changes. It never flips with the reading direction. When it changes the
/// new number slides [AppMotion.matrixCountSlide] px (up for more, down for
/// less) and fades in over [AppMotion.matrixCountRoll]; it is still on the
/// first build.
class MatrixCount extends StatefulWidget {
  const MatrixCount({
    super.key,
    required this.count,
    required this.color,
    this.role = AppTextRole.title,
    this.size,
  });

  final int count;
  final Color color;

  /// The type role of the count, or the exact [size] when given.
  final AppTextRole role;
  final double? size;

  @override
  State<MatrixCount> createState() => _MatrixCountState();
}

class _MatrixCountState extends State<MatrixCount>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.matrixCountRoll,
    value: 1,
  );
  int _from = 0;
  bool _up = true;

  @override
  void didUpdateWidget(MatrixCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count == widget.count) return;
    _from = oldWidget.count;
    _up = widget.count > oldWidget.count;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Text _text(int count) => Text(
    '$count',
    textAlign: TextAlign.end,
    textDirection: TextDirection.ltr,
    style:
        (widget.size == null
                ? AppTypography.role(widget.role, widget.color)
                : AppTypography.fixed(
                    widget.size!,
                    FontWeight.w700,
                    widget.color,
                    height: 1.2,
                  ))
            .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
  );

  @override
  Widget build(BuildContext context) {
    final slide = AppMotion.reduced(context) ? 0.0 : AppMotion.matrixCountSlide;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 28),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = AppMotion.standard.transform(_controller.value);
            if (_controller.isCompleted) return _text(widget.count);
            final sign = _up ? 1.0 : -1.0;
            // Right in both languages, where the resting number stands.
            return Stack(
              alignment: Alignment.centerRight,
              children: [
                Opacity(
                  opacity: 1 - t,
                  child: Transform.translate(
                    offset: Offset(0, -sign * slide * t),
                    child: _text(_from),
                  ),
                ),
                Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, sign * slide * (1 - t)),
                    child: _text(widget.count),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The «+» of a part: a 44 px tinted button inside a 48 px tap area. It does
/// not count as a tap outside the inline add field, so pressing it while the
/// field is open closes the field instead of closing and reopening it.
class MatrixAddButton extends StatefulWidget {
  const MatrixAddButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.color,
    required this.fill,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color fill;

  @override
  State<MatrixAddButton> createState() => _MatrixAddButtonState();
}

class _MatrixAddButtonState extends State<MatrixAddButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return TextFieldTapRegion(
      child: Semantics(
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
          child: SizedBox(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            child: Center(
              child: Container(
                width: AppSizes.matrixAddButton,
                height: AppSizes.matrixAddButton,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.fill,
                  borderRadius: AppRadii.mdAll,
                  boxShadow: _focused ? colors.focusRing : null,
                ),
                child: Icon(
                  AppIcons.add,
                  size: AppSizes.icon,
                  color: widget.color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The inline add field of a part, under its head. It adds to [quadrant] for
/// today and stays ready for the next task; Esc or leaving it empty closes it,
/// and its details button opens the task sheet for that priority.
class MatrixQuickAdd extends StatelessWidget {
  const MatrixQuickAdd({
    super.key,
    required this.env,
    required this.quadrant,
    this.hint,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;

  /// The field's hint; null names the part.
  final String? hint;

  @override
  Widget build(BuildContext context) => TaskQuickAdd(
    l10n: env.l10n,
    hint: hint ?? env.l10n.tasksMatrixQuickAddHint(env.name(quadrant)),
    onAdd: (title) => env.onQuickAdd(quadrant, title),
    onOpenDetails: (title) {
      env.onCloseAdd();
      env.onAdd(quadrant, title);
    },
    onClose: env.onCloseAdd,
  );
}

/// The empty text of a part. A part that has just been emptied by the user
/// says its quiet line (see [MatrixEnv.quiet]) for
/// [AppMotion.matrixQuietLine] and then crossfades to the [normal] text.
class MatrixEmptyText extends StatefulWidget {
  const MatrixEmptyText({
    super.key,
    required this.env,
    required this.quadrant,
    required this.normal,
    required this.style,
    this.textAlign,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final String normal;
  final TextStyle style;
  final TextAlign? textAlign;

  @override
  State<MatrixEmptyText> createState() => _MatrixEmptyTextState();
}

class _MatrixEmptyTextState extends State<MatrixEmptyText> {
  Timer? _timer;
  bool _quiet = false;

  @override
  void initState() {
    super.initState();
    final effects = MatrixMotionScope.maybeOf(context)?.effects;
    if (effects != null && effects.rewarding.contains(widget.quadrant)) {
      _quiet = true;
      _timer = Timer(AppMotion.matrixQuietLine, () {
        if (mounted) setState(() => _quiet = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.reduced(context)
        ? AppMotion.matrixReducedFade
        : AppMotion.matrixQuietFade,
    child: Text(
      _quiet ? widget.env.quiet(widget.quadrant) : widget.normal,
      key: ValueKey<bool>(_quiet),
      textAlign: widget.textAlign,
      style: widget.style,
    ),
  );
}

/// The empty state of a part: a dashed box in the part's color with a check,
/// what is empty, and a quiet line saying how to add. Tapping it opens the
/// inline add field. With [ring] the box takes the reward ring of a part that
/// has just been emptied (an open phone page: the part has no surface there).
class MatrixEmptyBox extends StatelessWidget {
  const MatrixEmptyBox({
    super.key,
    required this.env,
    required this.quadrant,
    required this.onTap,
    this.ring = false,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;
  final VoidCallback onTap;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final look = TaskPriorityLook.of(colors, quadrant);
    final name = env.name(quadrant);
    final box = Semantics(
      button: true,
      label: env.l10n.tasksMatrixAddIn(name),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.lgAll,
          child: AppDashedBorder(
            color: look.tone.emptyBorder,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s2,
                vertical: AppSpacing.s5,
              ),
              child: Column(
                children: [
                  Icon(AppIcons.check, size: AppSizes.icon, color: look.color),
                  const SizedBox(height: AppSpacing.s2),
                  MatrixEmptyText(
                    env: env,
                    quadrant: quadrant,
                    normal: env.l10n.tasksMatrixQuadrantEmpty(name),
                    textAlign: TextAlign.center,
                    style: AppTypography.fixed(
                      AppSizes.matrixText,
                      FontWeight.w400,
                      colors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s1),
                  Text(
                    env.l10n.tasksMatrixEmptyQuiet,
                    textAlign: TextAlign.center,
                    style: AppTypography.role(
                      AppTextRole.caption,
                      colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final scope = MatrixMotionScope.maybeOf(context);
    if (!ring || scope == null) return box;
    return MatrixRingPulse(
      quadrant: quadrant,
      trigger: scope.effects.reward,
      color: look.color,
      duration: quadrant == EisenhowerQuadrant.urgentImportant
          ? AppMotion.matrixRewardRingFirst
          : AppMotion.matrixRewardRing,
      radius: AppRadii.lgAll,
      from: AppMotion.matrixRewardFrom,
      to: AppMotion.matrixRewardTo,
      alpha: AppMotion.matrixRewardAlpha,
      child: box,
    );
  }
}

/// The task rows of a list: the same row as the Tasks list, each as its own
/// card with its priority's color on the check, a small gap between them, and
/// each draggable to another priority. Up and Down move the focus between the
/// rows of this list only. A row added opens its gap and fades in; a row that
/// leaves (finished, moved, deleted, or hidden by «إخفاء») fades and folds
/// over [AppMotion.matrixFold]; the rows below follow. A change of the
/// category shows its rows without any of it. With [reveal] (an open phone
/// page opening) the rows fade in and rise, one after another.
class MatrixRows extends StatelessWidget {
  const MatrixRows({
    super.key,
    required this.env,
    required this.tasks,
    this.reveal,
  });

  final MatrixEnv env;
  final List<Task> tasks;
  final MatrixPageReveal? reveal;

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
    final reveal = this.reveal;
    var index = 0;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: AppAnimatedRows(
        scope: env.state.selectedCategory,
        closeDuration: AppMotion.matrixFold,
        items: [
          for (var i = 0; i < tasks.length; i++)
            AppRowItem(
              id: tasks[i].id,
              child: MatrixAnchor(
                id: ('row', tasks[i].id, tasks[i].quadrant),
                child: KeyedSubtree(
                  key: ValueKey<String>('matrix-task-${tasks[i].id}'),
                  child: MatrixDraggable(
                    task: tasks[i],
                    dragging: env.dragging,
                    hovered: env.hovered,
                    gapRadius: AppRadii.mdLg,
                    child: TaskRowTile(
                      task: tasks[i],
                      state: env.state,
                      l10n: env.l10n,
                      actions: env.actions,
                      rows: env.rows,
                      showPriority: false,
                      card: true,
                      accent: TaskPriorityLook.of(
                        colors,
                        tasks[i].quadrant,
                      ).color,
                    ),
                  ),
                ),
              ),
            ),
        ],
        builder: (context, entries) => Column(
          children: [
            for (final entry in entries)
              () {
                final row = entry.build(
                  leading: entry == entries.first
                      ? null
                      : const SizedBox(height: AppSizes.matrixRowGap),
                );
                if (reveal == null) return row;
                return MatrixPageRise(
                  reveal: reveal,
                  index: index++,
                  child: row,
                );
              }(),
          ],
        ),
      ),
    );
  }
}
