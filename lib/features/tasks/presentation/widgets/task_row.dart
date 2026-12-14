import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_complete_transition.dart';
import 'package:namma_project/app/widgets/app_rising_points.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_row_menu.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

/// One task in a list: the completion circle, the full title, up to two lines
/// of description, the reason it is overdue, one meta line, and the «⋮» menu.
/// On a phone the meta line runs under the whole row (the check, the text and
/// the menu); from 600 px it stays under the text.
/// Tapping anywhere opens the task. The row is one keyboard stop: Enter opens
/// it and Space completes or reopens it. On a phone it also swipes: toward the
/// reading start completes (or reopens), toward the end asks to delete; both
/// need a drag past [AppMotion.swipeCommitDistance] and spring back. The
/// priority tag is hidden with [showPriority] false, where the row already
/// sits under its priority (the matrix).
class TaskRow extends StatefulWidget {
  const TaskRow({
    super.key,
    required this.task,
    required this.l10n,
    required this.today,
    required this.nowUtc,
    required this.showXp,
    required this.justCompleted,
    required this.swipeEnabled,
    required this.onOpen,
    required this.onToggleComplete,
    required this.onMovePriority,
    required this.onDelete,
    this.focusStats,
    this.focusNode,
    this.showPriority = true,
    this.projectNames,
    this.onOpenProject,
    this.accent,
    this.card = false,
  });

  final Task task;
  final TasksStrings l10n;
  final DateTime today;
  final DateTime nowUtc;

  /// Shows the «+20 XP» badge: an open task that never earned its points.
  final bool showXp;

  /// The row was just completed and stays in place, filled, before it moves
  /// down to the completed group.
  final bool justCompleted;
  final bool swipeEnabled;
  final VoidCallback onOpen;
  final VoidCallback onToggleComplete;

  final ValueChanged<EisenhowerQuadrant> onMovePriority;
  final VoidCallback onDelete;

  /// The task's completed focus sessions; null or none shows nothing.
  final TaskFocusStats? focusStats;
  final FocusNode? focusNode;

  /// Shows the row's priority tag.
  final bool showPriority;

  /// The names of a project task (011): its row shows «المشروع › المهمة
  /// الفرعية» under the title and has no priority tag or «نقل الأولوية».
  final TaskProjectNames? projectNames;

  /// Runs when the project's name is tapped.
  final VoidCallback? onOpenProject;

  /// The color of the completion circle, when it is not the usual one (the
  /// matrix: the priority's).
  final Color? accent;

  /// Draws the row as its own rounded card (the matrix) instead of a band of
  /// a list.
  final bool card;

  @override
  State<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<TaskRow> with SingleTickerProviderStateMixin {
  late final AnimationController _return = AnimationController(vsync: this);
  double _drag = 0;
  double _dragAtRelease = 0;
  bool _focused = false;

  /// The pointer is over, or presses, the row as a card.
  bool _hovered = false;
  bool _pressed = false;

  /// The «+20 XP» chip is rising: the task was just completed for its first
  /// points.
  bool _pointsRising = false;

  /// The last completion time shown, kept so the «completed» label can fade
  /// out when the completion is undone.
  DateTime? _lastCompletedAt;

  @override
  void didUpdateWidget(TaskRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasDone = oldWidget.task.isCompleted;
    final isDone = widget.task.isCompleted;
    if (!wasDone && isDone && oldWidget.showXp) {
      _pointsRising = true;
    } else if (wasDone && !isDone) {
      _pointsRising = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _return.addListener(() {
      final eased = AppMotion.standard.transform(_return.value);
      setState(() => _drag = _dragAtRelease * (1 - eased));
    });
  }

  @override
  void dispose() {
    _return.dispose();
    super.dispose();
  }

  /// Positive values move the row toward the right of the screen.
  double get _completeSign =>
      Directionality.of(context) == TextDirection.rtl ? 1 : -1;

  void _onDragUpdate(DragUpdateDetails details) {
    _return.stop();
    setState(() {
      _drag = (_drag + details.delta.dx).clamp(
        -AppMotion.swipeCommitDistance * 1.5,
        AppMotion.swipeCommitDistance * 1.5,
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    final committed = _drag.abs() >= AppMotion.swipeCommitDistance;
    final completes = _drag.sign == _completeSign;
    _springBack();
    if (!committed) return;
    if (completes) {
      widget.onToggleComplete();
    } else {
      widget.onDelete();
    }
  }

  void _springBack() {
    if (_drag == 0) return;
    if (AppMotion.reduced(context)) {
      setState(() => _drag = 0);
      return;
    }
    _dragAtRelease = _drag;
    _return
      ..duration = AppMotion.of(AppColors.of(context).world).duration
      ..forward(from: 0);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      widget.onOpen();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      widget.onToggleComplete();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final done = task.isCompleted;
    final quiet = done && !widget.justCompleted;
    final reason = TaskLabels.overdueReason(
      task,
      today: widget.today,
      nowUtc: widget.nowUtc,
      l10n: widget.l10n,
    );
    _lastCompletedAt = task.completedAt ?? _lastCompletedAt;
    final content = AppCompleteTransition(
      done: done,
      completeTotal: AppMotion.completeTotal,
      undoTotal: AppMotion.undoRow,
      builder: (context, frame) => _content(context, frame, quiet, reason),
    );
    if (!widget.swipeEnabled) return content;
    final completes = _drag.sign == _completeSign;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _onDragUpdate,
      onHorizontalDragEnd: _onDragEnd,
      onHorizontalDragCancel: _springBack,
      child: ClipRRect(
        borderRadius: widget.card ? AppRadii.mdLgAll : BorderRadius.zero,
        child: Stack(
          children: [
            if (_drag != 0)
              Positioned.fill(
                child: _SwipeBackground(
                  completes: completes,
                  reopens: done,
                  l10n: widget.l10n,
                  // The action sits on the side the row left behind.
                  alignment: _drag > 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                ),
              ),
            Transform.translate(offset: Offset(_drag, 0), child: content),
          ],
        ),
      ),
    );
  }

  /// The row at one frame of the moment of achievement.
  Widget _content(
    BuildContext context,
    AppCompleteFrame frame,
    bool quiet,
    String? reason,
  ) {
    final colors = AppColors.of(context);
    final task = widget.task;
    final done = task.isCompleted;
    final reduced = frame.reduced;
    // A card keeps its details right under the title at every width.
    final metaBelow =
        !widget.card &&
        AppLayout.navigationFor(MediaQuery.sizeOf(context).width) ==
            AppNavigationLayout.bottomBar;
    final surface = frame.amount(
      completeStart: reduced
          ? Duration.zero
          : AppMotion.completeRowSurfaceDelay,
      completeLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.completeRowSurface,
      completeCurve: reduced ? Curves.linear : AppMotion.standard,
      undoLength: reduced ? AppMotion.completeFadeReduced : AppMotion.undoRow,
      undoCurve: reduced ? Curves.linear : AppMotion.standard,
    );
    final title = frame.amount(
      completeStart: reduced ? Duration.zero : AppMotion.completeTitleDelay,
      completeLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.completeTitle,
      completeCurve: reduced ? Curves.linear : AppMotion.standard,
      undoLength: reduced ? AppMotion.completeFadeReduced : AppMotion.undoRow,
      undoCurve: reduced ? Curves.linear : AppMotion.standard,
    );
    final label = frame.amount(
      completeStart: reduced ? Duration.zero : AppMotion.completeLabelDelay,
      completeLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.completeLabel,
      completeCurve: reduced ? Curves.linear : AppMotion.standard,
      undoLength: reduced ? AppMotion.completeFadeReduced : AppMotion.undoLabel,
    );
    final meta = _MetaLine(
      task: task,
      l10n: widget.l10n,
      today: widget.today,
      showXp: widget.showXp,
      showPriority: widget.showPriority && widget.projectNames == null,
      focusStats: widget.focusStats,
      completedAt: done || frame.undoing
          ? task.completedAt ?? _lastCompletedAt
          : null,
      labelAmount: label,
      labelMoves: !reduced,
    );
    final rest = widget.card && _hovered
        ? colors.surfaceSecondary
        : colors.surface;
    final row = Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          AnimatedContainer(
            duration: widget.card ? AppMotion.matrixHover : Duration.zero,
            constraints: widget.card
                ? const BoxConstraints(minHeight: AppSizes.matrixRow)
                : null,
            decoration: BoxDecoration(
              color: Color.lerp(rest, colors.surfaceSecondary, surface),
              borderRadius: widget.card ? AppRadii.mdLgAll : null,
              border: widget.card ? Border.all(color: colors.border) : null,
            ),
            child: InkWell(
              key: ValueKey<String>('task-${task.id}'),
              canRequestFocus: false,
              borderRadius: widget.card ? AppRadii.mdLgAll : null,
              onTap: widget.onOpen,
              onHover: widget.card
                  ? (over) => setState(() => _hovered = over)
                  : null,
              onHighlightChanged: widget.card
                  ? (down) => setState(() => _pressed = down)
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppCheckMark(
                        inkKey: ValueKey<String>(
                          done
                              ? 'task-reopen-${task.id}'
                              : 'task-complete-${task.id}',
                        ),
                        done: done,
                        label: done
                            ? widget.l10n.taskReopen
                            : widget.l10n.taskComplete,
                        emphasized:
                            task.quadrant == EisenhowerQuadrant.urgentImportant,
                        quiet: quiet,
                        accent: widget.accent,
                        onTap: widget.onToggleComplete,
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: AppSpacing.s3,
                            bottom: metaBelow ? 0 : AppSpacing.s3,
                          ),
                          child: _Details(
                            task: task,
                            l10n: widget.l10n,
                            quiet: quiet,
                            titleColor: Color.lerp(
                              colors.textPrimary,
                              colors.textSecondary,
                              title,
                            )!,
                            reason: reason,
                            projectNames: widget.projectNames,
                            onOpenProject: widget.onOpenProject,
                            meta: metaBelow ? null : meta,
                          ),
                        ),
                      ),
                      TaskRowMenu(
                        task: task,
                        l10n: widget.l10n,
                        onEdit: widget.onOpen,
                        onMovePriority: widget.onMovePriority,
                        onToggleComplete: widget.onToggleComplete,
                        onDelete: widget.onDelete,
                        isProjectTask: widget.projectNames != null,
                      ),
                    ],
                  ),
                  if (metaBelow)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSizes.completeButton,
                        end: AppSpacing.s3,
                        top: AppSpacing.s1,
                        bottom: AppSpacing.s3,
                      ),
                      child: meta,
                    ),
                ],
              ),
            ),
          ),
          if (_focused)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: widget.card ? AppRadii.mdLgAll : null,
                    border: Border.all(
                      color: colors.primary,
                      width: AppSizes.outline,
                    ),
                  ),
                ),
              ),
            ),
          if (_pointsRising)
            PositionedDirectional(
              end: AppSizes.completeButton,
              bottom: AppSpacing.s3,
              child: AppRisingPoints(
                delay: AppMotion.completePointsDelay,
                duration: AppMotion.completePoints,
                onDone: () {
                  if (mounted) setState(() => _pointsRising = false);
                },
                child: _XpBadge(
                  key: ValueKey<String>('task-xp-rising-${task.id}'),
                  l10n: widget.l10n,
                ),
              ),
            ),
        ],
      ),
    );
    if (!widget.card) return row;
    return AnimatedScale(
      duration: AppMotion.matrixHover,
      scale: _pressed && !reduced ? AppMotion.matrixRowPressScale : 1,
      child: row,
    );
  }
}

/// The layer a swipe reveals: the accent with a check, or the error color
/// with a trash.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.completes,
    required this.reopens,
    required this.l10n,
    required this.alignment,
  });

  final bool completes;
  final bool reopens;
  final TasksStrings l10n;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final background = completes ? colors.primary : colors.error;
    final foreground = completes ? colors.onAccentStrong : colors.onError;
    final label = completes
        ? (reopens ? l10n.taskReopen : l10n.taskComplete)
        : l10n.taskDelete;
    return ExcludeSemantics(
      child: Container(
        color: background,
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              completes ? AppIcons.check : AppIcons.delete,
              size: AppSizes.icon,
              color: foreground,
            ),
            Text(
              label,
              style: AppTypography.role(AppTextRole.captionStrong, foreground),
            ),
          ],
        ),
      ),
    );
  }
}

/// The text of a row: title, description, overdue reason and, when [meta] is
/// given, the meta line under them.
class _Details extends StatelessWidget {
  const _Details({
    required this.task,
    required this.l10n,
    required this.quiet,
    required this.titleColor,
    required this.reason,
    required this.meta,
    this.projectNames,
    this.onOpenProject,
  });

  final Task task;
  final TasksStrings l10n;
  final bool quiet;

  /// The title's color, easing from the main text color to the quiet one as
  /// the row settles.
  final Color titleColor;
  final String? reason;
  final Widget? meta;
  final TaskProjectNames? projectNames;
  final VoidCallback? onOpenProject;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ambient = Directionality.of(context);
    final description = task.description;
    final names = projectNames;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          task.title,
          textDirection: AppTypography.directionFor(task.title, ambient),
          style: AppTypography.role(
            AppTextRole.bodyStrong,
            titleColor,
          ).copyWith(decoration: quiet ? TextDecoration.lineThrough : null),
        ),
        if (names != null)
          _ProjectLine(
            key: ValueKey<String>('task-project-${task.id}'),
            names: names,
            l10n: l10n,
            onTap: onOpenProject,
          ),
        if (description != null && description.isNotEmpty && !quiet) ...[
          const SizedBox(height: AppSpacing.s1),
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: AppTypography.directionFor(description, ambient),
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
        ],
        if (reason != null) ...[
          const SizedBox(height: AppSpacing.s1),
          _Meta(
            key: ValueKey<String>('task-overdue-${task.id}'),
            icon: AppIcons.time,
            text: reason!,
            color: colors.warningText,
          ),
        ],
        if (meta != null) ...[const SizedBox(height: AppSpacing.s2), meta!],
      ],
    );
  }
}

/// «المشروع › المهمة الفرعية» under a project task's title. The name opens the
/// project; the row's own tap still opens the task.
class _ProjectLine extends StatelessWidget {
  const _ProjectLine({
    super.key,
    required this.names,
    required this.l10n,
    required this.onTap,
  });

  final TaskProjectNames names;
  final TasksStrings l10n;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final branch = names.branch;
    final text = branch == null ? names.project : '${names.project} › $branch';
    final color = onTap == null ? colors.textSecondary : colors.accentText;
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(AppIcons.project, size: AppSizes.iconSm, color: color),
        const SizedBox(width: AppSpacing.s1),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.role(AppTextRole.captionStrong, color),
          ),
        ),
      ],
    );
    if (onTap == null) return label;
    return Semantics(
      button: true,
      label: '${l10n.taskOpenProject}: $text',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: label,
          ),
        ),
      ),
    );
  }
}

/// The meta line of a row: priority, completion time, time of day, duration,
/// category, focus, deadline and the points badge.
class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.task,
    required this.l10n,
    required this.today,
    required this.showXp,
    required this.showPriority,
    required this.focusStats,
    required this.completedAt,
    required this.labelAmount,
    required this.labelMoves,
  });

  final Task task;
  final TasksStrings l10n;
  final DateTime today;
  final bool showXp;
  final bool showPriority;
  final TaskFocusStats? focusStats;

  /// The completion time to show in the «completed» label, if any.
  final DateTime? completedAt;

  /// How much of the label shows, 0 to 1; it also rises into place when
  /// [labelMoves].
  final double labelAmount;
  final bool labelMoves;

  @override
  Widget build(BuildContext context) {
    final deadline = TaskLabels.deadlineMeta(task, today: today, l10n: l10n);
    return Wrap(
      spacing: AppSpacing.s3,
      runSpacing: AppSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showPriority) TaskPriorityTag(quadrant: task.quadrant, l10n: l10n),
        if (completedAt != null)
          Opacity(
            opacity: labelAmount,
            child: Transform.translate(
              offset: Offset(
                0,
                labelMoves
                    ? AppMotion.completeLabelRise * (1 - labelAmount)
                    : 0,
              ),
              child: _Meta(
                key: ValueKey<String>('task-completed-at-${task.id}'),
                icon: AppIcons.check,
                text: TaskLabels.completedAt(completedAt!, l10n),
              ),
            ),
          ),
        if (task.scheduledTime != null)
          _Meta(
            icon: AppIcons.time,
            text: l10n.formatTime(task.scheduledTime!),
          ),
        if (task.estimatedDurationMinutes != null)
          _Meta(
            icon: AppIcons.duration,
            text: l10n.taskMinutesShort(task.estimatedDurationMinutes!),
          ),
        _Meta(
          icon: AppIcons.category,
          text: TaskLabels.category(task.category, l10n),
        ),
        if (focusStats != null && focusStats!.sessions > 0)
          _Meta(
            key: ValueKey<String>('task-focus-${task.id}'),
            icon: AppIcons.focus,
            text: l10n.taskFocusStatsMeta(
              focusStats!.sessions,
              focusStats!.minutes,
            ),
            semantics: l10n.taskFocusStatsTitle,
          ),
        if (deadline != null) _Meta(icon: AppIcons.deadline, text: deadline),
        if (showXp)
          _XpBadge(key: ValueKey<String>('task-xp-${task.id}'), l10n: l10n),
      ],
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    super.key,
    required this.icon,
    required this.text,
    this.color,
    this.semantics,
  });

  final IconData icon;
  final String text;
  final Color? color;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? AppColors.of(context).textSecondary;
    return Semantics(
      label: semantics == null ? null : '$semantics $text',
      excludeSemantics: semantics != null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSm, color: tone),
          const SizedBox(width: AppSpacing.s1),
          Flexible(
            child: Text(
              text,
              style: AppTypography.role(AppTextRole.captionStrong, tone),
            ),
          ),
        ],
      ),
    );
  }
}

/// «+20 XP»: shown on an open task that never earned its points, and rising
/// from the row when the task is completed for them.
class _XpBadge extends StatelessWidget {
  const _XpBadge({super.key, required this.l10n});

  final TasksStrings l10n;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.countBadge),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.smAll,
      ),
      // As wide as its text: an `alignment` would stretch it over the line.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            l10n.taskXpBadge(kTaskCompletionXp),
            style: AppTypography.role(
              AppTextRole.captionStrong,
              colors.accentText,
            ),
          ),
        ),
      ),
    );
  }
}
