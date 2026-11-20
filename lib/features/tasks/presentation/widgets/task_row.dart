import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_row_menu.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

/// One task in a list: the completion circle, the full title, up to two lines
/// of description, the reason it is overdue, one meta line, and the «⋮» menu.
/// Tapping anywhere opens the task. The row is one keyboard stop: Enter opens
/// it and Space completes or reopens it. On a phone it also swipes: toward the
/// reading start completes (or reopens), toward the end asks to delete; both
/// need a drag past [AppMotion.swipeCommitDistance] and spring back.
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
    this.focusNode,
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
  final FocusNode? focusNode;

  @override
  State<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends State<TaskRow> with SingleTickerProviderStateMixin {
  late final AnimationController _return = AnimationController(vsync: this);
  double _drag = 0;
  double _dragAtRelease = 0;
  bool _focused = false;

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
    final colors = AppColors.of(context);
    final task = widget.task;
    final done = task.isCompleted;
    final quiet = done && !widget.justCompleted;
    final reason = TaskLabels.overdueReason(
      task,
      today: widget.today,
      nowUtc: widget.nowUtc,
      l10n: widget.l10n,
    );
    final content = Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          Container(
            color: widget.justCompleted ? colors.accentSoft : colors.surface,
            child: InkWell(
              key: ValueKey<String>('task-${task.id}'),
              canRequestFocus: false,
              onTap: widget.onOpen,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CompleteMark(
                    task: task,
                    l10n: widget.l10n,
                    quiet: quiet,
                    glow: widget.justCompleted,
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
                        reason: reason,
                        showXp: widget.showXp,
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
        ],
      ),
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

/// The completion circle in its 52 px tap area. Completing fills it with the
/// world's accent in the world's motion; tapping a completed circle reopens.
class _CompleteMark extends StatelessWidget {
  const _CompleteMark({
    required this.task,
    required this.l10n,
    required this.quiet,
    required this.glow,
    required this.onTap,
  });

  final Task task;
  final TasksStrings l10n;
  final bool quiet;
  final bool glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(colors.world);
    final done = task.isCompleted;
    final ring = task.quadrant == EisenhowerQuadrant.urgentImportant
        ? colors.primary
        : colors.textMuted;
    final Color? fill = !done
        ? null
        : quiet
        ? colors.textMuted
        : colors.primary;
    return Semantics(
      button: true,
      toggled: done,
      label: done ? l10n.taskReopen : l10n.taskComplete,
      excludeSemantics: true,
      onTap: onTap,
      child: Focus(
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: InkResponse(
          key: ValueKey<String>(
            done ? 'task-reopen-${task.id}' : 'task-complete-${task.id}',
          ),
          onTap: onTap,
          radius: AppSizes.completeButton / 2,
          child: SizedBox(
            width: AppSizes.completeButton,
            height: AppSizes.completeButton,
            child: Center(
              child: AnimatedContainer(
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : motion.duration,
                curve: motion.curve,
                width: AppSizes.markCircle,
                height: AppSizes.markCircle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: done
                      ? null
                      : Border.all(color: ring, width: AppSizes.dotRing),
                  boxShadow: glow
                      ? [
                          BoxShadow(
                            color: colors.accentSoft,
                            spreadRadius: AppSpacing.s1 * 1.5,
                          ),
                        ]
                      : null,
                ),
                child: done
                    ? Icon(
                        AppIcons.check,
                        size: AppSizes.markIcon,
                        color: colors.onAccentStrong,
                      )
                    : null,
              ),
            ),
          ),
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
    required this.reason,
    required this.showXp,
  });

  final Task task;
  final TasksStrings l10n;
  final DateTime today;
  final bool quiet;
  final String? reason;
  final bool showXp;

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
            quiet ? colors.textSecondary : colors.textPrimary,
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
        const SizedBox(height: AppSpacing.s2),
        Wrap(
          spacing: AppSpacing.s3,
          runSpacing: AppSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TaskPriorityTag(quadrant: task.quadrant, l10n: l10n),
            if (task.completedAt != null)
              _Meta(
                key: ValueKey<String>('task-completed-at-${task.id}'),
                icon: AppIcons.check,
                text: TaskLabels.completedAt(task.completedAt!, l10n),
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
            if (deadline != null)
              _Meta(icon: AppIcons.deadline, text: deadline),
            if (showXp) _XpBadge(task: task, l10n: l10n),
          ],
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

/// «+20 XP»: shown only on an open task that never earned its points.
class _XpBadge extends StatelessWidget {
  const _XpBadge({required this.task, required this.l10n});

  final Task task;
  final TasksStrings l10n;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      key: ValueKey<String>('task-xp-${task.id}'),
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
