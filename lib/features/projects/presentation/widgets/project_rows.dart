import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/features/projects/domain/project_dates.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// What a row's «⋮» can ask for.
enum ProjectRowAction { edit, add, note, move, delete }

/// Shows [builder]'s `shown` true [delay] after [value] turned true (the
/// finishing chain: the task first, then its branch, then the project) and
/// false at once when it turns false. It only drives looks, so a tap is never
/// held up by it. Reduced motion shows the change at once.
class ChainFlag extends StatefulWidget {
  const ChainFlag({
    super.key,
    required this.value,
    required this.delay,
    required this.builder,
  });

  final bool value;
  final Duration delay;
  final Widget Function(BuildContext context, bool shown) builder;

  @override
  State<ChainFlag> createState() => _ChainFlagState();
}

class _ChainFlagState extends State<ChainFlag> {
  late bool _shown = widget.value;
  Timer? _timer;

  @override
  void didUpdateWidget(ChainFlag oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    _timer?.cancel();
    if (!widget.value || AppMotion.reduced(context)) {
      _shown = widget.value;
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _shown = true);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shown);
}

/// The thin vertical lines that show how deep a row sits.
class ProjectGuides extends StatelessWidget {
  const ProjectGuides({super.key, required this.depth, required this.child});

  final int depth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (depth == 0) return child;
    final colors = AppColors.of(context);
    const level = AppSpacing.s3 + 2;
    return Stack(
      children: [
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: 0,
          width: level * depth,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < depth; i++)
                Container(
                  width: AppSpacing.s3,
                  margin: const EdgeInsetsDirectional.only(start: 2),
                  decoration: BoxDecoration(
                    border: BorderDirectional(
                      start: BorderSide(color: colors.borderStrong, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsetsDirectional.only(start: level * depth),
          child: child,
        ),
      ],
    );
  }
}

TextDirection _dirOf(BuildContext context, String text) =>
    AppTypography.directionFor(text, Directionality.of(context));

/// A branch: name, count, a thin progress line across the whole card, the
/// arrow and «⋮». It has no check; tapping it opens or closes it.
class ProjectBranchRow extends StatelessWidget {
  const ProjectBranchRow({
    super.key,
    required this.branch,
    required this.count,
    required this.finished,
    required this.open,
    required this.dateHint,
    required this.l10n,
    required this.onToggle,
    required this.onAction,
    this.chainDelay = AppMotion.projectChainStep,
  });

  final ProjectItem branch;
  final ProjectCount count;
  final bool finished;
  final bool open;
  final bool dateHint;
  final ProjectsStrings l10n;
  final VoidCallback onToggle;
  final ValueChanged<ProjectRowAction> onAction;
  final Duration chainDelay;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final fade = reduced ? Duration.zero : AppMotion.of(colors.world).duration;
    final state = open ? l10n.branchStateOpen : l10n.branchStateClosed;
    // With large text the count moves under the name instead of squeezing it.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final countText = Text(
      l10n.branchCount(count.done, count.total),
      style: AppTypography.role(AppTextRole.labelStrong, colors.textSecondary),
    );
    return ChainFlag(
      value: finished,
      delay: chainDelay,
      builder: (context, settled) => AnimatedContainer(
        key: branchRowKey(branch.id),
        duration: fade,
        decoration: BoxDecoration(
          color: settled ? colors.accentSoft : colors.surfaceSecondary,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: settled ? colors.primary : colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    expanded: open,
                    label: l10n.branchSemantics(
                      branch.title,
                      count.done,
                      count.total,
                      state,
                    ),
                    excludeSemantics: true,
                    onTap: onToggle,
                    child: InkWell(
                      onTap: onToggle,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.touchTarget + AppSpacing.s2,
                        ),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.s4,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.s2,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        branch.title,
                                        textDirection: _dirOf(
                                          context,
                                          branch.title,
                                        ),
                                        style: AppTypography.role(
                                          AppTextRole.bodyStrong,
                                          settled
                                              ? colors.accentText
                                              : colors.textPrimary,
                                        ),
                                      ),
                                      if (stacked ||
                                          settled ||
                                          dateHint ||
                                          count.total == 0)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: AppSpacing.s1,
                                          ),
                                          child: Wrap(
                                            spacing: AppSpacing.s2,
                                            runSpacing: AppSpacing.s1,
                                            children: [
                                              if (stacked) countText,
                                              if (settled)
                                                ProjectChip(
                                                  label: l10n.branchFinished,
                                                  tone: AppPillTone.accent,
                                                  icon: AppIcons.check,
                                                ),
                                              if (count.total == 0)
                                                ProjectChip(
                                                  label: l10n.branchEmpty,
                                                ),
                                              if (dateHint)
                                                ProjectChip(
                                                  label: l10n
                                                      .taskAfterProjectBranch,
                                                  tone: AppPillTone.warning,
                                                  icon: AppIcons.deadline,
                                                ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              if (!stacked) ...[
                                const SizedBox(width: AppSpacing.s2),
                                countText,
                              ],
                              SizedBox(
                                width: AppSizes.touchTarget,
                                height: AppSizes.touchTarget,
                                child: Center(
                                  child: ProjectArrow(
                                    open: open,
                                    duration: reduced
                                        ? Duration.zero
                                        : AppMotion.projectArrow,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _RowMenu<ProjectRowAction>(
                  key: branchMenuKey(branch.id),
                  tooltip: l10n.branchMenu,
                  onSelected: onAction,
                  entries: [
                    AppMenuEntry(
                      key: branchMenuEditKey(branch.id),
                      value: ProjectRowAction.edit,
                      label: l10n.menuEditBranch,
                      icon: AppIcons.edit,
                    ),
                    AppMenuEntry(
                      value: ProjectRowAction.add,
                      label: l10n.menuAddToBranch,
                      icon: AppIcons.add,
                    ),
                    AppMenuEntry(
                      key: branchMenuMoveKey(branch.id),
                      value: ProjectRowAction.move,
                      label: l10n.menuMoveTo,
                      icon: AppIcons.moveInto,
                    ),
                    AppMenuEntry(
                      key: branchMenuDeleteKey(branch.id),
                      value: ProjectRowAction.delete,
                      label: l10n.menuDelete,
                      icon: AppIcons.delete,
                      destructive: true,
                    ),
                  ],
                ),
              ],
            ),
            ExcludeSemantics(
              child: AppLinearProgress(progress: count.fraction, height: 3),
            ),
          ],
        ),
      ),
    );
  }
}

/// A task of the project: the check, the title, a note icon when it has a note
/// (tapping it shows or hides the note), a meta line under the whole row, and
/// «⋮». Tapping the title opens the task's sheet.
class ProjectTaskRow extends StatelessWidget {
  const ProjectTaskRow({
    super.key,
    required this.task,
    required this.today,
    required this.dateHint,
    required this.l10n,
    required this.onOpen,
    required this.onTick,
    required this.onAction,
    this.noteOpen = false,
    this.onToggleNote,
  });

  final bool noteOpen;
  final VoidCallback? onToggleNote;
  final Task task;
  final DateTime today;
  final bool dateHint;
  final ProjectsStrings l10n;
  final VoidCallback onOpen;
  final VoidCallback onTick;
  final ValueChanged<ProjectRowAction> onAction;

  List<Widget> _meta(BuildContext context) {
    final done = task.isCompleted;
    final items = <Widget>[];
    final day = task.scheduledDate;
    final deadline = task.targetDeadline;
    final deadlineDay = deadline == null
        ? null
        : ProjectDates.deadlineDay(
            deadline,
            task.targetDeadlineUtcOffsetMinutes,
          );
    final overdue =
        !done &&
        ((day != null && day.isBefore(today)) ||
            (deadlineDay != null && deadlineDay.isBefore(today)));
    if (!done && day != null && day == today) {
      items.add(
        ProjectChip(
          label: l10n.taskToday,
          tone: AppPillTone.accent,
          icon: AppIcons.calendar,
        ),
      );
    } else if (day != null) {
      items.add(
        ProjectChip(
          label: l10n.taskDate(l10n.formatDay(day)),
          icon: AppIcons.calendar,
        ),
      );
    }
    if (overdue) {
      items.add(
        ProjectChip(
          label: l10n.taskOverdue,
          tone: AppPillTone.warning,
          icon: AppIcons.time,
        ),
      );
    }
    if (deadlineDay != null) {
      items.add(
        ProjectChip(
          label: l10n.taskDeadline(l10n.formatDay(deadlineDay)),
          icon: AppIcons.deadline,
        ),
      );
    }
    final minutes = task.estimatedDurationMinutes;
    if (minutes != null) {
      items.add(
        ProjectChip(label: l10n.taskMinutes(minutes), icon: AppIcons.duration),
      );
    }
    if (dateHint) {
      items.add(
        ProjectChip(
          label: l10n.taskAfterProject,
          tone: AppPillTone.warning,
          icon: AppIcons.deadline,
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final done = task.isCompleted;
    final meta = _meta(context);
    final hasNote = task.description?.trim().isNotEmpty ?? false;
    return DecoratedBox(
      key: taskRowKey(task.id),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.lgAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppCheckMark(
                inkKey: taskCheckKey(task.id),
                done: done,
                quiet: done,
                label: done ? l10n.taskReopen : l10n.taskComplete,
                onTap: onTick,
              ),
              Expanded(
                child: InkWell(
                  onTap: onOpen,
                  borderRadius: AppRadii.mdAll,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.touchTarget,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.s2,
                        ),
                        child: AnimatedDefaultTextStyle(
                          duration: AppMotion.reduced(context)
                              ? Duration.zero
                              : AppMotion.completeTitle,
                          style:
                              AppTypography.role(
                                AppTextRole.bodyStrong,
                                done ? colors.textMuted : colors.textPrimary,
                              ).copyWith(
                                fontFamily: kProjectFontFamily,
                                decoration: done
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                          child: Text(
                            task.title,
                            textDirection: _dirOf(context, task.title),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (hasNote)
                IconButton(
                  key: taskNoteIconKey(task.id),
                  onPressed: onToggleNote,
                  tooltip: noteOpen ? l10n.noteHide : l10n.noteShow,
                  isSelected: noteOpen,
                  constraints: const BoxConstraints.tightFor(
                    width: AppSizes.touchTarget,
                    height: AppSizes.touchTarget,
                  ),
                  icon: Icon(
                    AppIcons.note,
                    size: AppSizes.iconMd,
                    color: noteOpen ? colors.accentText : colors.textSecondary,
                  ),
                ),
              _RowMenu<ProjectRowAction>(
                key: taskMenuKey(task.id),
                tooltip: l10n.taskMenu,
                onSelected: onAction,
                entries: [
                  AppMenuEntry(
                    key: taskMenuEditKey(task.id),
                    value: ProjectRowAction.edit,
                    label: l10n.menuEditTask,
                    icon: AppIcons.edit,
                  ),
                  AppMenuEntry(
                    key: taskMenuNoteKey(task.id),
                    value: ProjectRowAction.note,
                    label: hasNote ? l10n.menuEditNote : l10n.menuAddNote,
                    icon: AppIcons.note,
                  ),
                  AppMenuEntry(
                    key: taskMenuMoveKey(task.id),
                    value: ProjectRowAction.move,
                    label: l10n.menuMoveTo,
                    icon: AppIcons.moveInto,
                  ),
                  AppMenuEntry(
                    key: taskMenuDeleteKey(task.id),
                    value: ProjectRowAction.delete,
                    label: l10n.menuDelete,
                    icon: AppIcons.delete,
                    destructive: true,
                  ),
                ],
              ),
            ],
          ),
          if (meta.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.s4,
                end: AppSpacing.s4,
                bottom: AppSpacing.s3,
              ),
              child: Wrap(
                spacing: AppSpacing.s2,
                runSpacing: AppSpacing.s1,
                children: meta,
              ),
            ),
        ],
      ),
    );
  }
}

/// A note: quiet text with an accent edge, and «⋮». It is a task's note under
/// its row, or an item a mind map's note became.
class ProjectNoteRow extends StatelessWidget {
  const ProjectNoteRow({
    super.key,
    required this.id,
    required this.text,
    required this.l10n,
    required this.onOpen,
    required this.onAction,
    this.canMove = true,
  });

  final String id;
  final String text;

  /// A task's note stays with its task.
  final bool canMove;
  final ProjectsStrings l10n;
  final VoidCallback onOpen;
  final ValueChanged<ProjectRowAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      key: noteRowKey(id),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.mdAll,
        border: BorderDirectional(
          start: BorderSide(color: colors.primary, width: 3),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.touchTarget,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.s3,
                      top: AppSpacing.s3,
                      bottom: AppSpacing.s3,
                    ),
                    child: Text(
                      text,
                      textDirection: _dirOf(context, text),
                      style: AppTypography.role(
                        AppTextRole.label,
                        colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _RowMenu<ProjectRowAction>(
            key: noteMenuKey(id),
            tooltip: l10n.noteMenu,
            onSelected: onAction,
            entries: [
              AppMenuEntry(
                key: noteMenuEditKey(id),
                value: ProjectRowAction.edit,
                label: l10n.menuEditNote,
                icon: AppIcons.edit,
              ),
              if (canMove)
                AppMenuEntry(
                  value: ProjectRowAction.move,
                  label: l10n.menuMoveTo,
                  icon: AppIcons.moveInto,
                ),
              AppMenuEntry(
                key: noteMenuDeleteKey(id),
                value: ProjectRowAction.delete,
                label: l10n.menuDelete,
                icon: AppIcons.delete,
                destructive: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The «⋮» of a row (48 px).
class _RowMenu<T> extends StatelessWidget {
  const _RowMenu({
    super.key,
    required this.tooltip,
    required this.onSelected,
    required this.entries,
  });

  final String tooltip;
  final ValueChanged<T> onSelected;
  final List<AppMenuEntry<T>> entries;

  @override
  Widget build(BuildContext context) => AppMenuButton<T>(
    tooltip: tooltip,
    onSelected: onSelected,
    entries: entries,
  );
}
