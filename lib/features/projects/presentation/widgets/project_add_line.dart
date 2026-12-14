import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/features/projects/presentation/project_page_state.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';

/// The quiet «+ أضف مهمة» line (48 px) under an open branch, or at the end of
/// the project. Tapping it turns it into the field in place; Enter adds and the
/// field stays ready, an empty Enter, Esc or leaving it empty closes it. The
/// three small buttons under the field say what Enter adds: a task, a
/// sub-task or a note.
class ProjectAddLine extends StatelessWidget {
  const ProjectAddLine({
    super.key,
    required this.branchId,
    required this.adding,
    required this.label,
    required this.l10n,
    required this.onOpen,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
  });

  final String? branchId;

  /// The open field when it is this line's, else null.
  final ProjectAddTarget? adding;
  final String label;
  final ProjectsStrings l10n;
  final VoidCallback onOpen;
  final ValueChanged<ProjectAddKind> onKind;
  final Future<void> Function(String text) onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final target = adding;
    if (target == null) {
      return _QuietLine(key: addLineKey(branchId), label: label, onTap: onOpen);
    }
    return _AddField(
      key: addLineKey(branchId),
      kind: target.kind,
      l10n: l10n,
      onKind: onKind,
      onSubmit: onSubmit,
      onClose: onClose,
    );
  }
}

class _QuietLine extends StatelessWidget {
  const _QuietLine({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
            child: Row(
              children: [
                Icon(
                  AppIcons.add,
                  size: AppSizes.iconMd,
                  color: colors.accentText,
                ),
                const SizedBox(width: AppSpacing.s2),
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.role(
                      AppTextRole.labelStrong,
                      colors.accentText,
                    ),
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

class _AddField extends StatefulWidget {
  const _AddField({
    super.key,
    required this.kind,
    required this.l10n,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
  });

  final ProjectAddKind kind;
  final ProjectsStrings l10n;
  final ValueChanged<ProjectAddKind> onKind;
  final Future<void> Function(String text) onSubmit;
  final VoidCallback onClose;

  @override
  State<_AddField> createState() => _AddFieldState();
}

class _AddFieldState extends State<_AddField> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final value = _text.text.trim();
    if (value.isEmpty) {
      widget.onClose();
      return;
    }
    _busy = true;
    await widget.onSubmit(value);
    if (!mounted) return;
    _busy = false;
    _text.clear();
    _focus.requestFocus();
  }

  String get _hint => switch (widget.kind) {
    ProjectAddKind.task => widget.l10n.addTaskHint,
    ProjectAddKind.branch => widget.l10n.addBranchHint,
    ProjectAddKind.note => widget.l10n.addNoteHint,
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = widget.l10n;
    final hasText = _text.text.trim().isNotEmpty;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        if (!focused && _text.text.trim().isEmpty && !_busy) widget.onClose();
      },
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onClose();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: AppSizes.touchTarget,
            child: TextField(
              key: kProjectAddFieldKey,
              controller: _text,
              focusNode: _focus,
              textInputAction: TextInputAction.done,
              textDirection: AppTypography.directionFor(
                _text.text,
                Directionality.of(context),
              ),
              style: AppTypography.role(AppTextRole.body, colors.textPrimary),
              onSubmitted: (_) => _submit(),
              decoration: appFilledFieldDecoration(colors, hint: _hint)
                  .copyWith(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s3,
                    ),
                    suffixIcon: IconButton(
                      key: kProjectAddSubmitKey,
                      tooltip: l10n.addSubmit,
                      onPressed: _submit,
                      icon: Icon(
                        AppIcons.add,
                        size: AppSizes.icon,
                        color: hasText ? colors.accentText : colors.textMuted,
                      ),
                    ),
                  ),
            ),
          ),
          // The buttons belong to the field: a click on one is not a click
          // outside it, which on desktop would unfocus the empty field and
          // close it before the button gets the click.
          TextFieldTapRegion(
            child: Semantics(
              container: true,
              label: l10n.addKindGroup,
              child: Wrap(
                spacing: AppSpacing.s2,
                children: [
                  for (final kind in ProjectAddKind.values)
                    AppChipButton(
                      key: addKindKey(kind.name),
                      label: switch (kind) {
                        ProjectAddKind.task => l10n.addKindTask,
                        ProjectAddKind.branch => l10n.addKindBranch,
                        ProjectAddKind.note => l10n.addKindNote,
                      },
                      selected: widget.kind == kind,
                      onTap: () {
                        widget.onKind(kind);
                        _focus.requestFocus();
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
