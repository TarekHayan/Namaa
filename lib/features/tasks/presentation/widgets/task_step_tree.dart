import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/checklist_tree.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

/// How far each level of groups is pushed in.
const double kTaskStepIndent = AppSpacing.s4;

/// «ملاحظة»: a small mark next to the step or group a note is attached to
/// (010, 2026-12-13). Tapping it shows the note's text.
class TaskNoteMark extends StatelessWidget {
  const TaskNoteMark({super.key, required this.note, required this.l10n});

  final ChecklistItem note;
  final TasksStrings l10n;

  @override
  Widget build(BuildContext context) {
    final label = '${l10n.taskNoteLabel}, ${note.text}';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: () => showTaskNote(context, note, l10n),
      child: InkWell(
        key: ValueKey<String>('task-note-${note.id}'),
        onTap: () => showTaskNote(context, note, l10n),
        borderRadius: AppRadii.fullAll,
        child: AppPill(
          label: l10n.taskNoteLabel,
          tone: AppPillTone.neutral,
          textRole: AppTextRole.caption,
          icon: AppIcons.text,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s2,
            vertical: 2,
          ),
        ),
      ),
    );
  }
}

/// The note's text in a small dialog.
Future<void> showTaskNote(
  BuildContext context,
  ChecklistItem note,
  TasksStrings l10n,
) => showAppDialog<void>(
  context: context,
  builder: (dialogContext) {
    final colors = AppColors.of(dialogContext);
    return AppCard(
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.taskNoteLabel,
            style: AppTypography.role(
              AppTextRole.labelStrong,
              colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            note.text,
            key: ValueKey<String>('task-note-text-${note.id}'),
            textDirection: AppTypography.directionFor(
              note.text,
              Directionality.of(dialogContext),
            ),
            style: AppTypography.role(AppTextRole.body, colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s3),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(
              label: l10n.taskClose,
              variant: AppButtonVariant.text,
              size: AppButtonSize.small,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ],
      ),
    );
  },
);

/// A group of a task: a chevron, its name, how many steps it holds and a
/// check once all of them are done. Tapping the line opens or closes it.
/// The notes attached to it show as marks after the count.
class TaskGroupLine extends StatelessWidget {
  const TaskGroupLine({
    super.key,
    required this.group,
    required this.stepCount,
    required this.done,
    required this.expanded,
    required this.notes,
    required this.l10n,
    required this.onToggle,
  });

  final ChecklistItem group;
  final int stepCount;
  final bool done;
  final bool expanded;
  final List<ChecklistItem> notes;
  final TasksStrings l10n;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final count = l10n.taskGroupCount(stepCount);
    return Semantics(
      button: true,
      expanded: expanded,
      label: '${group.text}, $count${done ? ', ${l10n.taskGroupDone}' : ''}',
      excludeSemantics: true,
      onTap: onToggle,
      child: InkWell(
        key: ValueKey<String>('task-group-toggle-${group.id}'),
        onTap: onToggle,
        borderRadius: AppRadii.smAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.markAreaSmall),
          child: Row(
            children: [
              SizedBox(
                width: AppSizes.markAreaSmall,
                child: Icon(
                  expanded ? AppIcons.expand : AppIcons.chevronForward,
                  size: AppSizes.iconSm,
                  color: colors.textSecondary,
                ),
              ),
              Flexible(
                child: Text(
                  group.text,
                  textDirection: AppTypography.directionFor(
                    group.text,
                    Directionality.of(context),
                  ),
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    done ? colors.textMuted : colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Text(
                count,
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.textSecondary,
                ),
              ),
              if (done) ...[
                const SizedBox(width: AppSpacing.s1),
                Icon(
                  AppIcons.check,
                  key: ValueKey<String>('task-group-done-${group.id}'),
                  size: AppSizes.iconSm,
                  color: colors.accentText,
                ),
              ],
              if (notes.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.s2),
                for (final note in notes)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.s1,
                    ),
                    child: TaskNoteMark(note: note, l10n: l10n),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A task's steps under its title (010, 2026-12-13): the top-level steps and
/// groups; a group opens to the steps, notes and groups inside it, indented
/// one level each. A step is ticked right here; a group is done by itself
/// when its steps are. Notes show as marks on the line they belong to.
class TaskStepTree extends StatefulWidget {
  const TaskStepTree({
    super.key,
    required this.taskId,
    required this.items,
    required this.l10n,
    required this.onToggleStep,
  });

  final String taskId;
  final List<ChecklistItem> items;
  final TasksStrings l10n;
  final ValueChanged<ChecklistItem> onToggleStep;

  @override
  State<TaskStepTree> createState() => _TaskStepTreeState();
}

class _TaskStepTreeState extends State<TaskStepTree> {
  /// The groups the person opened; the rest stay closed.
  final Set<String> _open = {};

  void _toggle(String id) =>
      setState(() => _open.contains(id) ? _open.remove(id) : _open.add(id));

  List<Widget> _lines(ChecklistTree tree, String? parentId, int depth) {
    final l10n = widget.l10n;
    final reduced = AppMotion.reduced(context);
    final indent = EdgeInsetsDirectional.only(start: depth * kTaskStepIndent);
    final widgets = <Widget>[];
    for (final item in tree.linesUnder(parentId)) {
      final notes = tree.notesOf(item.id);
      if (item.isGroup) {
        final open = _open.contains(item.id);
        widgets.add(
          Padding(
            padding: indent,
            child: TaskGroupLine(
              key: ValueKey<String>('task-group-${widget.taskId}-${item.id}'),
              group: item,
              stepCount: tree.stepsUnder(item.id).length,
              done: tree.isDone(item),
              expanded: open,
              notes: notes,
              l10n: l10n,
              onToggle: () => _toggle(item.id),
            ),
          ),
        );
        widgets.add(
          AnimatedSize(
            duration: reduced ? Duration.zero : AppMotion.rowGapOpen,
            curve: AppMotion.standard,
            alignment: AlignmentDirectional.topStart,
            child: SizedBox(
              width: double.infinity,
              child: open
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _lines(tree, item.id, depth + 1),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        );
        continue;
      }
      widgets.add(
        Padding(
          padding: indent,
          child: _StepLine(
            key: ValueKey<String>('task-step-${widget.taskId}-${item.id}'),
            step: item,
            notes: notes,
            l10n: l10n,
            onToggle: () => widget.onToggleStep(item),
          ),
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final tree = ChecklistTree(widget.items);
    final rootNotes = tree.notesOf(null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rootNotes.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s1),
            child: Wrap(
              spacing: AppSpacing.s1,
              runSpacing: AppSpacing.s1,
              children: [
                for (final note in rootNotes)
                  TaskNoteMark(note: note, l10n: widget.l10n),
              ],
            ),
          ),
        ..._lines(tree, null, 0),
      ],
    );
  }
}

/// One step under a task's title: a small check and its text. Ticking it
/// never opens the task; a done step shows ticked and dimmed. Its notes show
/// as marks after the text.
class _StepLine extends StatelessWidget {
  const _StepLine({
    super.key,
    required this.step,
    required this.notes,
    required this.l10n,
    required this.onToggle,
  });

  final ChecklistItem step;
  final List<ChecklistItem> notes;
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
        for (final note in notes)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.s1),
            child: TaskNoteMark(note: note, l10n: l10n),
          ),
      ],
    );
  }
}
