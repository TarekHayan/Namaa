import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';

const Key kTaskQuickAddFieldKey = Key('task_quick_add_field');
const Key kTaskQuickAddButtonKey = Key('task_quick_add_button');
const Key kTaskAddButtonKey = Key('task_add_button');

/// The field pinned under the world tabs: Enter or the add button saves a
/// task with only the typed title and the defaults and keeps the focus here
/// for the next one; an empty field does nothing. The details button opens
/// the task sheet with the typed title. With [onClose] (the matrix's «+»
/// field, which opens on demand) the field takes the focus when it appears and
/// asks to close on Esc or when it loses the focus while empty; [hint]
/// replaces the usual hint.
class TaskQuickAdd extends StatefulWidget {
  const TaskQuickAdd({
    super.key,
    required this.l10n,
    required this.onAdd,
    required this.onOpenDetails,
    this.hint,
    this.onClose,
  });

  final TasksStrings l10n;

  /// Saves a task with this (trimmed, not empty) title; resolves to whether
  /// it was saved. The field clears only when it was.
  final Future<bool> Function(String title) onAdd;

  /// Opens the sheet with this title ("" when the field is empty).
  final ValueChanged<String> onOpenDetails;
  final String? hint;
  final VoidCallback? onClose;

  @override
  State<TaskQuickAdd> createState() => _TaskQuickAddState();
}

class _TaskQuickAddState extends State<TaskQuickAdd> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _focused = false;
  bool _busy = false;
  Timer? _closing;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    _controller.addListener(() => setState(() {}));
  }

  void _onFocusChange() {
    setState(() => _focused = _focus.hasFocus);
    _closing?.cancel();
    if (widget.onClose == null || _focus.hasFocus) return;
    // The press that took the focus may be on a row under the field: let it
    // finish before the rows move up, or it misses its target.
    _closing = Timer(AppMotion.quickAddClose, () {
      if (!mounted || _focus.hasFocus || _busy) return;
      if (_controller.text.trim().isEmpty) widget.onClose?.call();
    });
  }

  @override
  void dispose() {
    _closing?.cancel();
    _focus.removeListener(_onFocusChange);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _busy) {
      _focus.requestFocus();
      return;
    }
    _busy = true;
    final saved = await widget.onAdd(title);
    _busy = false;
    if (!mounted) return;
    if (saved) _controller.clear();
    _focus.requestFocus();
  }

  void _openDetails() {
    final title = _controller.text.trim();
    _controller.clear();
    widget.onOpenDetails(title);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = widget.l10n;
    final hasText = _controller.text.trim().isNotEmpty;
    final row = Row(
      children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSizes.field),
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.s4,
              end: AppSpacing.s1,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: AppRadii.mdAll,
              border: Border.all(
                color: _focused ? colors.primary : colors.border,
                width: _focused ? AppSizes.outline : 1,
              ),
              boxShadow: _focused
                  ? [BoxShadow(color: colors.accentSoft, spreadRadius: 4)]
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: kTaskQuickAddFieldKey,
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: widget.onClose != null,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    style: AppTypography.role(
                      AppTextRole.body,
                      colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      hintText: widget.hint ?? l10n.tasksQuickAdd,
                      hintStyle: AppTypography.role(
                        AppTextRole.body,
                        colors.textMuted,
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: l10n.tasksQuickAddButton,
                  excludeSemantics: true,
                  onTap: _submit,
                  child: Material(
                    color: hasText ? colors.primary : colors.surfaceSecondary,
                    borderRadius: AppRadii.mdAll,
                    child: InkWell(
                      key: kTaskQuickAddButtonKey,
                      borderRadius: AppRadii.mdAll,
                      onTap: _submit,
                      child: SizedBox(
                        width: AppSizes.fieldButton,
                        height: AppSizes.fieldButton,
                        child: Icon(
                          AppIcons.add,
                          size: AppSizes.iconMd,
                          color: hasText
                              ? colors.onAccentStrong
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        Semantics(
          button: true,
          label: l10n.tasksQuickAddDetails,
          excludeSemantics: true,
          onTap: _openDetails,
          child: Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.mdAll,
              side: BorderSide(color: colors.border),
            ),
            child: InkWell(
              key: kTaskAddButtonKey,
              customBorder: RoundedRectangleBorder(
                borderRadius: AppRadii.mdAll,
              ),
              onTap: _openDetails,
              child: Tooltip(
                message: l10n.tasksQuickAddDetails,
                child: SizedBox(
                  width: AppSizes.field,
                  height: AppSizes.field,
                  child: Icon(
                    AppIcons.text,
                    size: AppSizes.iconMd,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final onClose = widget.onClose;
    if (onClose == null) return row;
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
      child: row,
    );
  }
}
