import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_choice_chip.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet_saver.dart';

/// The filled input look of the sheet: the secondary surface, a hairline
/// border, a thick accent border while focused and a thick error border when
/// the field is wrong.
InputDecoration taskFieldDecoration(
  AppColors colors, {
  String? hint,
  bool error = false,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: AppRadii.mdAll,
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    filled: true,
    fillColor: colors.surfaceSecondary,
    hintText: hint,
    hintStyle: AppTypography.role(AppTextRole.body, colors.textMuted),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.s4,
      vertical: AppSpacing.s3,
    ),
    border: border(
      error ? colors.error : colors.border,
      error ? AppSizes.outline : 1,
    ),
    enabledBorder: border(
      error ? colors.error : colors.border,
      error ? AppSizes.outline : 1,
    ),
    focusedBorder: border(error ? colors.error : colors.primary, 2),
  );
}

/// A field's label above it, with a required mark when [required].
class TaskFieldLabel extends StatelessWidget {
  const TaskFieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: colors.errorText),
            ),
        ],
      ),
      style: AppTypography.role(AppTextRole.labelStrong, colors.textPrimary),
    );
  }
}

/// A rejected input's message under its field.
class TaskFieldError extends StatelessWidget {
  const TaskFieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2),
    child: AppInlineNote(text: text, tone: AppNoticeTone.error),
  );
}

/// One line of the sheet's bordered groups: an icon, a label, the value and,
/// when the value can be cleared, a clear button. The whole line opens the
/// picker.
class TaskValueRow extends StatelessWidget {
  const TaskValueRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.muted,
    required this.onTap,
    this.clearLabel,
    this.onClear,
    this.clearKey,
  });

  final IconData icon;
  final String label;
  final String value;

  /// The value is the empty one («بلا وقت»), drawn quieter.
  final bool muted;
  final VoidCallback onTap;
  final String? clearLabel;
  final VoidCallback? onClear;
  final Key? clearKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.completeButton,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s4,
                  vertical: AppSpacing.s2,
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: AppSizes.iconMd,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Expanded(
                      child: Text(
                        label,
                        style: AppTypography.role(
                          AppTextRole.label,
                          colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: AppTypography.role(
                          muted ? AppTextRole.label : AppTextRole.labelStrong,
                          muted ? colors.textSecondary : colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onClear != null)
          IconButton(
            key: clearKey,
            tooltip: clearLabel,
            onPressed: onClear,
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
    );
  }
}

/// The group of lines the sheet draws inside one hairline border.
class TaskValueGroup extends StatelessWidget {
  const TaskValueGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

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
/// for each step, then «أضف خطوة». The order is fixed.
class TaskStepsEditor extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final done = steps.where((step) => step.completed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: TaskFieldLabel(l10n.taskChecklistTitle)),
            if (steps.isNotEmpty) const SizedBox(width: AppSpacing.s2),
            if (steps.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '$done / ${steps.length}',
                  style: AppTypography.role(
                    AppTextRole.label,
                    colors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
        for (final step in steps)
          _StepLine(
            key: ValueKey<String>('task-checklist-row-${step.uid}'),
            l10n: l10n,
            step: step,
            error: errors.contains(step),
            onToggle: () => onToggle(step),
            onRemove: () => onRemove(step),
            onChanged: () => onChanged(step),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: addKey,
            onPressed: onAdd,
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
    required this.error,
    required this.onToggle,
    required this.onRemove,
    required this.onChanged,
  });

  final TasksStrings l10n;
  final DraftStep step;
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
