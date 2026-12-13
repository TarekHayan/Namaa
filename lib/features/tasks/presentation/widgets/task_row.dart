import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_complete_transition.dart';
import 'package:namma_project/app/widgets/app_rising_points.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_row_menu.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

/// One task in a list: the completion circle, the full title, up to two lines
/// of description, the reason it is overdue, the steps (each ticked right in
/// the row), one meta line, and the «⋮» menu.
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
    required this.onToggleStep,
    required this.onMovePriority,
    required this.onDelete,
    this.onTurnIntoMap,
    this.focusStats,
    this.focusNode,
    this.showPriority = true,
    this.showSteps = true,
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

  /// Ticks or unticks one of the steps listed under the title.
  final ValueChanged<ChecklistItem> onToggleStep;
  final ValueChanged<EisenhowerQuadrant> onMovePriority;
  final VoidCallback onDelete;

  /// Turns the task into a mind map; null hides the menu action.
  final VoidCallback? onTurnIntoMap;

  /// The task's completed focus sessions; null or none shows nothing.
  final TaskFocusStats? focusStats;
  final FocusNode? focusNode;

  /// Shows the row's priority tag.
  final bool showPriority;

  /// Lists the steps under the title, each with its own check; false keeps
  /// only the «0/1» counter.
  final bool showSteps;

  @override
  State<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<TaskRow> with SingleTickerProviderStateMixin {
  late final AnimationController _return = AnimationController(vsync: this);
  double _drag = 0;
  double _dragAtRelease = 0;
  bool _focused = false;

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
      child: ClipRect(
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
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          Container(
            color: Color.lerp(colors.surface, colors.surfaceSecondary, surface),
            child: InkWell(
              key: ValueKey<String>('task-${task.id}'),
              canRequestFocus: false,
              onTap: widget.onOpen,
              child: Row(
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
                    onTap: widget.onToggleComplete,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.s3,
                        bottom: AppSpacing.s3,
                      ),
                      child: _Details(
                        task: task,
                        l10n: widget.l10n,
                        today: widget.today,
                        quiet: quiet,
                        titleColor: Color.lerp(
                          colors.textPrimary,
                          colors.textSecondary,
                          title,
                        )!,
                        reason: reason,
                        showXp: widget.showXp,
                        showPriority: widget.showPriority,
                        showSteps: widget.showSteps,
                        focusStats: widget.focusStats,
                        onToggleStep: widget.onToggleStep,
                        completedAt: done || frame.undoing
                            ? task.completedAt ?? _lastCompletedAt
                            : null,
                        labelAmount: label,
                        labelMoves: !reduced,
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
                    onTurnIntoMap: widget.onTurnIntoMap,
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

/// The text of a row: title, description, overdue reason and the meta line.
class _Details extends StatelessWidget {
  const _Details({
    required this.task,
    required this.l10n,
    required this.today,
    required this.quiet,
    required this.titleColor,
    required this.reason,
    required this.showXp,
    required this.showPriority,
    required this.showSteps,
    required this.focusStats,
    required this.onToggleStep,
    required this.completedAt,
    required this.labelAmount,
    required this.labelMoves,
  });

  final Task task;
  final TasksStrings l10n;
  final DateTime today;
  final bool quiet;

  /// The title's color, easing from the main text color to the quiet one as
  /// the row settles.
  final Color titleColor;
  final String? reason;
  final bool showXp;
  final bool showPriority;
  final bool showSteps;
  final TaskFocusStats? focusStats;
  final ValueChanged<ChecklistItem> onToggleStep;

  /// The completion time to show in the «completed» label, if any.
  final DateTime? completedAt;

  /// How much of the label shows, 0 to 1; it also rises into place when
  /// [labelMoves].
  final double labelAmount;
  final bool labelMoves;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ambient = Directionality.of(context);
    final description = task.description;
    final steps = task.checklistItems;
    final deadline = TaskLabels.deadlineMeta(task, today: today, l10n: l10n);
    final doneSteps = steps.where((step) => step.completed).length;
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
        if (showSteps && steps.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s1),
          for (final step in steps)
            _StepLine(
              key: ValueKey<String>('task-step-${task.id}-${step.id}'),
              step: step,
              l10n: l10n,
              onToggle: () => onToggleStep(step),
            ),
        ],
        const SizedBox(height: AppSpacing.s2),
        Wrap(
          spacing: AppSpacing.s3,
          runSpacing: AppSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (showPriority)
              TaskPriorityTag(quadrant: task.quadrant, l10n: l10n),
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
            if (steps.isNotEmpty)
              _Meta(
                icon: AppIcons.list,
                text: '$doneSteps/${steps.length}',
                semantics: l10n.taskChecklistTitle,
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
            if (deadline != null)
              _Meta(icon: AppIcons.deadline, text: deadline),
            if (showXp)
              _XpBadge(key: ValueKey<String>('task-xp-${task.id}'), l10n: l10n),
          ],
        ),
      ],
    );
  }
}

/// One step under a task's title: a small check and its text. Ticking it
/// never opens the task; a done step shows ticked and dimmed.
class _StepLine extends StatelessWidget {
  const _StepLine({
    super.key,
    required this.step,
    required this.l10n,
    required this.onToggle,
  });

  final ChecklistItem step;
  final TasksStrings l10n;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final done = step.completed;
    return Row(
      children: [
        AppCheckMark(
          inkKey: ValueKey<String>('task-step-toggle-${step.id}'),
          small: true,
          done: done,
          quiet: done,
          label: '${l10n.taskStepCheck}, ${step.text}',
          onTap: onToggle,
        ),
        const SizedBox(width: AppSpacing.s1),
        Expanded(
          child: Text(
            step.text,
            textDirection: AppTypography.directionFor(
              step.text,
              Directionality.of(context),
            ),
            style: AppTypography.role(
              AppTextRole.label,
              done ? colors.textMuted : colors.textPrimary,
            ).copyWith(decoration: done ? TextDecoration.lineThrough : null),
          ),
        ),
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
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.smAll,
      ),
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
    );
  }
}
