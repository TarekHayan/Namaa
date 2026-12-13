import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_choice_chip.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/checklist_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet_saver.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_step_tree.dart';

/// «الأولوية»: the four priorities as a 2 x 2 grid, each with its meaning.
class TaskPriorityOptions extends StatelessWidget {
  const TaskPriorityOptions({
    super.key,
    required this.l10n,
    required this.value,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final EisenhowerQuadrant value;
  final ValueChanged<EisenhowerQuadrant> onChanged;

  @override
  Widget build(BuildContext context) {
    const quadrants = EisenhowerQuadrant.values;
    Widget option(EisenhowerQuadrant quadrant) => Expanded(
      child: _PriorityOption(
        quadrant: quadrant,
        l10n: l10n,
        selected: quadrant == value,
        onTap: () => onChanged(quadrant),
      ),
    );
    return Column(
      children: [
        for (var row = 0; row < quadrants.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.s2),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                option(quadrants[row]),
                const SizedBox(width: AppSpacing.s2),
                option(quadrants[row + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.quadrant,
    required this.l10n,
    required this.selected,
    required this.onTap,
  });

  final EisenhowerQuadrant quadrant;
  final TasksStrings l10n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      excludeSemantics: true,
      label:
          '${TaskLabels.quadrant(quadrant, l10n)}, '
          '${TaskLabels.quadrantMeaning(quadrant, l10n)}',
      onTap: onTap,
      child: Material(
        color: selected ? colors.accentSoft : colors.surfaceSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdAll,
          side: BorderSide(
            color: selected ? colors.primary : colors.border,
            width: selected ? AppSizes.dotRingThin : 1,
          ),
        ),
        child: InkWell(
          key: ValueKey<String>('task-priority-option-${quadrant.name}'),
          customBorder: RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.optionTile),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TaskPriorityDot(quadrant: quadrant, size: AppSizes.dotMd),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        TaskLabels.quadrant(quadrant, l10n),
                        style: AppTypography.role(
                          AppTextRole.labelStrong,
                          selected ? colors.accentText : colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  TaskLabels.quadrantMeaning(quadrant, l10n),
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «التصنيف»: the seven categories as chips.
class TaskCategoryOptions extends StatelessWidget {
  const TaskCategoryOptions({
    super.key,
    required this.l10n,
    required this.value,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final TaskCategory value;
  final ValueChanged<TaskCategory> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s2,
    runSpacing: AppSpacing.s2,
    children: [
      for (final category in TaskCategory.values)
        AppChoiceChip(
          key: ValueKey<String>('task-category-option-${category.name}'),
          label: TaskLabels.category(category, l10n),
          selected: category == value,
          onSelected: () => onChanged(category),
        ),
    ],
  );
}

/// «قائمة الخطوات»: a checkbox, the text edited in place and a remove button
/// for each step, then «أضف خطوة». The order is fixed. A task made from a map
/// also shows its groups (open and close like in the list; their text is not
/// edited here) and its notes as marks; steps added here sit at the top level.
class TaskStepsEditor extends StatefulWidget {
  const TaskStepsEditor({
    super.key,
    required this.l10n,
    required this.steps,
    required this.errors,
    required this.onToggle,
    required this.onRemove,
    required this.onAdd,
    required this.onChanged,
    required this.addKey,
  });

  final TasksStrings l10n;
  final List<DraftStep> steps;

  /// The steps whose text is empty after a save was tried.
  final Set<DraftStep> errors;
  final ValueChanged<DraftStep> onToggle;
  final ValueChanged<DraftStep> onRemove;
  final VoidCallback onAdd;
  final ValueChanged<DraftStep> onChanged;
  final Key addKey;

  @override
  State<TaskStepsEditor> createState() => _TaskStepsEditorState();
}

class _TaskStepsEditorState extends State<TaskStepsEditor> {
  /// The groups the person opened; the rest stay closed.
  final Set<String> _open = {};

  void _toggle(String id) =>
      setState(() => _open.contains(id) ? _open.remove(id) : _open.add(id));

  List<Widget> _lines(
    ChecklistTree tree,
    Map<String, DraftStep> drafts,
    String? parentId,
    int depth,
  ) {
    final l10n = widget.l10n;
    final reduced = AppMotion.reduced(context);
    final indent = EdgeInsetsDirectional.only(start: depth * kTaskStepIndent);
    final widgets = <Widget>[];
    for (final item in tree.linesUnder(parentId)) {
      final draft = drafts[item.id]!;
      final notes = tree.notesOf(item.id);
      if (item.isGroup) {
        final open = _open.contains(item.id);
        widgets.add(
          Padding(
            padding: indent,
            child: TaskGroupLine(
              key: ValueKey<String>('task-checklist-group-${item.id}'),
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _lines(tree, drafts, item.id, depth + 1),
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
            key: ValueKey<String>('task-checklist-row-${draft.uid}'),
            l10n: l10n,
            step: draft,
            notes: notes,
            error: widget.errors.contains(draft),
            onToggle: () => widget.onToggle(draft),
            onRemove: () => widget.onRemove(draft),
            onChanged: () => widget.onChanged(draft),
          ),
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final colors = AppColors.of(context);
    final drafts = {for (final step in widget.steps) step.uid: step};
    final tree = ChecklistTree([
      for (final (index, step) in widget.steps.indexed)
        ChecklistItem(
          id: step.uid,
          text: step.text,
          completed: step.completed,
          order: index,
          kind: step.kind,
          parentId: step.parentId,
        ),
    ]);
    final rootNotes = tree.notesOf(null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: AppFieldLabel(l10n.taskChecklistTitle)),
            if (tree.stepCount > 0) const SizedBox(width: AppSpacing.s2),
            if (tree.stepCount > 0)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '${tree.doneStepCount} / ${tree.stepCount}',
                  style: AppTypography.role(
                    AppTextRole.label,
                    colors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        if (rootNotes.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s1),
            child: Wrap(
              spacing: AppSpacing.s1,
              runSpacing: AppSpacing.s1,
              children: [
                for (final note in rootNotes)
                  TaskNoteMark(note: note, l10n: l10n),
              ],
            ),
          ),
        ..._lines(tree, drafts, null, 0),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: widget.addKey,
            onPressed: widget.onAdd,
            icon: const Icon(AppIcons.add, size: AppSizes.iconMd),
            label: Text(l10n.taskChecklistAdd),
            style: TextButton.styleFrom(
              foregroundColor: colors.accentText,
              minimumSize: const Size(0, AppSizes.touchTarget),
              textStyle: AppTypography.role(
                AppTextRole.labelStrong,
                colors.accentText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepLine extends StatelessWidget {
  const _StepLine({
    super.key,
    required this.l10n,
    required this.step,
    required this.notes,
    required this.error,
    required this.onToggle,
    required this.onRemove,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final DraftStep step;

  /// The notes attached to this step, as marks after its text.
  final List<ChecklistItem> notes;
  final bool error;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final done = step.completed;
    final ambient = Directionality.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              button: true,
              checked: done,
              label: step.text.isEmpty
                  ? l10n.taskStepCheck
                  : '${l10n.taskStepCheck}, ${step.text}',
              excludeSemantics: true,
              onTap: onToggle,
              child: InkResponse(
                key: ValueKey<String>('task-checklist-toggle-${step.uid}'),
                onTap: onToggle,
                radius: AppSizes.touchTarget / 2,
                child: SizedBox(
                  width: AppSizes.touchTarget,
                  height: AppSizes.touchTarget,
                  child: Center(
                    child: Container(
                      width: AppSizes.stepBox,
                      height: AppSizes.stepBox,
                      decoration: BoxDecoration(
                        borderRadius: AppRadii.smAll,
                        color: done ? colors.primary : null,
                        border: done
                            ? null
                            : Border.all(
                                color: colors.textMuted,
                                width: AppSizes.dotRing,
                              ),
                      ),
                      child: done
                          ? Icon(
                              AppIcons.check,
                              size: AppSizes.stepBoxIcon,
                              color: colors.onAccentStrong,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: TextField(
                key: ValueKey<String>('task-checklist-text-${step.uid}'),
                controller: step.controller,
                focusNode: step.focus,
                onChanged: (_) => onChanged(),
                textDirection: AppTypography.directionFor(
                  step.controller.text,
                  ambient,
                ),
                style:
                    AppTypography.role(
                      AppTextRole.label,
                      done ? colors.textSecondary : colors.textPrimary,
                    ).copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.taskStepText,
                  hintStyle: AppTypography.role(
                    AppTextRole.label,
                    colors.textMuted,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s3,
                    vertical: AppSpacing.s3,
                  ),
                  filled: error,
                  fillColor: colors.surfaceSecondary,
                  border: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: error
                        ? BorderSide(
                            color: colors.error,
                            width: AppSizes.outline,
                          )
                        : BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: error
                        ? BorderSide(
                            color: colors.error,
                            width: AppSizes.outline,
                          )
                        : BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadii.mdAll,
                    borderSide: BorderSide(
                      color: error ? colors.error : colors.primary,
                      width: AppSizes.outline,
                    ),
                  ),
                ),
              ),
            ),
            for (final note in notes)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.s1),
                child: TaskNoteMark(note: note, l10n: l10n),
              ),
            IconButton(
              key: ValueKey<String>('task-checklist-remove-${step.uid}'),
              tooltip: l10n.taskChecklistRemove,
              onPressed: onRemove,
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchTarget,
                minHeight: AppSizes.touchTarget,
              ),
              icon: Icon(
                AppIcons.close,
                size: AppSizes.iconMd,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        if (error)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSizes.touchTarget,
              bottom: AppSpacing.s1,
            ),
            child: AppInlineNote(
              key: ValueKey<String>('task-checklist-error-${step.uid}'),
              text: l10n.taskChecklistTextRequired,
              tone: AppNoticeTone.error,
            ),
          ),
      ],
    );
  }
}
