import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_dates.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';

const Key kProjectSheetKey = Key('project_sheet');
const Key kProjectSheetCloseKey = Key('project_sheet_close');
const Key kProjectNameFieldKey = Key('project_name_field');
const Key kProjectDescriptionFieldKey = Key('project_description_field');
const Key kProjectStartRowKey = Key('project_start_row');
const Key kProjectDeadlineRowKey = Key('project_deadline_row');
const Key kProjectDeadlineClearKey = Key('project_deadline_clear');
const Key kProjectStartClearKey = Key('project_start_clear');
const Key kProjectSaveKey = Key('project_save');
const Key kProjectSheetCancelKey = Key('project_sheet_cancel');
const Key kProjectSheetDiscardKey = Key('project_sheet_discard');
const Key kProjectSheetKeepEditingKey = Key('project_sheet_keep_editing');
const Key kProjectSheetFailureKey = Key('project_sheet_failure');
const Key kProjectNameErrorKey = Key('project_name_error');
const Key kProjectDatesErrorKey = Key('project_dates_error');
const Key kMoveSheetKey = Key('project_move_sheet');

/// What a project, branch or note sheet hands back on save: trimmed [name]
/// (the title or text), [description] (empty for none) and the chosen days.
final class ProjectFormValues {
  const ProjectFormValues({
    required this.name,
    this.description = '',
    this.startDay,
    this.deadlineDay,
  });

  final String name;
  final String description;
  final DateTime? startDay;
  final DateTime? deadlineDay;

  /// The end of [deadlineDay] as the UTC instant the commands store, with the
  /// local offset of that day so the day reads back the same.
  DateTime? get deadlineInstant {
    final day = deadlineDay;
    return day == null
        ? null
        : DateTime(day.year, day.month, day.day, 23, 59).toUtc();
  }

  int? get deadlineOffsetMinutes {
    final day = deadlineDay;
    return day == null
        ? null
        : DateTime(
            day.year,
            day.month,
            day.day,
            23,
            59,
          ).timeZoneOffset.inMinutes;
  }
}

/// Saves the form; a failure result keeps the sheet open with its message.
typedef ProjectFormSubmit =
    Future<AppResult<Object?>> Function(ProjectFormValues values);

enum ProjectFormKind { project, branch, note }

/// The sheet that makes or edits a project (name, description, start,
/// deadline), a branch (title, dates) or a note (text).
class ProjectFormSheet extends StatefulWidget {
  const ProjectFormSheet({
    super.key,
    required this.kind,
    required this.strings,
    required this.placement,
    required this.onClose,
    required this.onSubmit,
    this.initialName = '',
    this.initialDescription = '',
    this.initialStart,
    this.initialDeadline,
    this.editing = false,
    this.now,
  });

  final ProjectFormKind kind;
  final ProjectsStrings strings;
  final AppSheetPlacement placement;
  final VoidCallback onClose;
  final ProjectFormSubmit onSubmit;
  final String initialName;
  final String initialDescription;
  final DateTime? initialStart;
  final DateTime? initialDeadline;
  final bool editing;
  final DateTime Function()? now;

  @override
  State<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<ProjectFormSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.initialDescription,
  );
  final FocusNode _nameFocus = FocusNode();
  late DateTime? _start = widget.initialStart;
  late DateTime? _deadline = widget.initialDeadline;
  bool _saving = false;
  bool _confirmDiscard = false;
  bool _nameError = false;
  String? _failure;

  ProjectsStrings get _l10n => widget.strings;
  bool get _hasDates => widget.kind != ProjectFormKind.note;
  bool get _hasDescription => widget.kind == ProjectFormKind.project;

  bool get _datesInvalid =>
      _start != null && _deadline != null && _deadline!.isBefore(_start!);

  bool get _dirty =>
      _name.text.trim() != widget.initialName ||
      _description.text.trim() != widget.initialDescription.trim() ||
      _start != widget.initialStart ||
      _deadline != widget.initialDeadline;

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    _description.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _requestClose() {
    if (_saving) return;
    if (_confirmDiscard) {
      setState(() => _confirmDiscard = false);
    } else if (_dirty) {
      setState(() => _confirmDiscard = true);
    } else {
      widget.onClose();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _nameError = true);
      _nameFocus.requestFocus();
      return;
    }
    if (_datesInvalid) {
      setState(() {});
      return;
    }
    setState(() {
      _saving = true;
      _failure = null;
      _confirmDiscard = false;
    });
    final result = await widget.onSubmit(
      ProjectFormValues(
        name: _name.text.trim(),
        description: _description.text.trim(),
        startDay: _start,
        deadlineDay: _deadline,
      ),
    );
    if (!mounted) return;
    final failure = result.failureOrNull;
    if (failure == null) {
      widget.onClose();
    } else {
      setState(() {
        _saving = false;
        _failure = _l10n.failureMessage(failure.messageKey);
      });
    }
  }

  Future<void> _pick({required bool start}) async {
    final today = projectToday((widget.now ?? DateTime.now)());
    final current = (start ? _start : _deadline) ?? _start ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final day = DateTime(picked.year, picked.month, picked.day);
      if (start) {
        _start = day;
      } else {
        _deadline = day;
      }
    });
  }

  String get _title => switch (widget.kind) {
    ProjectFormKind.project =>
      widget.editing ? _l10n.projectSheetEdit : _l10n.projectSheetNew,
    ProjectFormKind.branch =>
      widget.editing ? _l10n.branchSheetEdit : _l10n.branchSheetNew,
    ProjectFormKind.note =>
      widget.editing ? _l10n.noteSheetEdit : _l10n.menuAddNote,
  };

  String get _nameLabel => switch (widget.kind) {
    ProjectFormKind.project => _l10n.projectNameLabel,
    ProjectFormKind.branch => _l10n.branchTitleLabel,
    ProjectFormKind.note => _l10n.noteTextLabel,
  };

  String get _nameHint => switch (widget.kind) {
    ProjectFormKind.project => _l10n.projectNameHint,
    ProjectFormKind.branch => _l10n.branchTitleHint,
    ProjectFormKind.note => _l10n.addNoteHint,
  };

  String get _nameRequired => switch (widget.kind) {
    ProjectFormKind.project => _l10n.projectNameRequired,
    ProjectFormKind.branch => _l10n.branchTitleRequired,
    ProjectFormKind.note => _l10n.noteTextRequired,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    final note = widget.kind == ProjectFormKind.note;
    return AppSheetFrame(
      sheetKey: kProjectSheetKey,
      closeKey: kProjectSheetCloseKey,
      title: _title,
      closeLabel: l10n.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: !_dirty && !_saving,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(_nameLabel, required: true),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kProjectNameFieldKey,
            controller: _name,
            focusNode: _nameFocus,
            minLines: note ? 3 : 1,
            maxLines: note ? 6 : 3,
            textInputAction: note
                ? TextInputAction.newline
                : TextInputAction.next,
            textDirection: AppTypography.directionFor(_name.text, direction),
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
            decoration: appFilledFieldDecoration(
              colors,
              hint: _nameHint,
              error: _nameError,
            ),
            onChanged: (_) {
              if (_nameError) setState(() => _nameError = false);
            },
          ),
          if (_nameError)
            KeyedSubtree(
              key: kProjectNameErrorKey,
              child: AppFieldError(_nameRequired),
            ),
          if (_hasDescription) ...[
            const SizedBox(height: AppSpacing.s5),
            AppFieldLabel(l10n.projectDescriptionLabel),
            const SizedBox(height: AppSpacing.s2),
            TextField(
              key: kProjectDescriptionFieldKey,
              controller: _description,
              minLines: 2,
              maxLines: 5,
              textDirection: AppTypography.directionFor(
                _description.text,
                direction,
              ),
              style: AppTypography.role(AppTextRole.body, colors.textPrimary),
              decoration: appFilledFieldDecoration(
                colors,
                hint: l10n.projectDescriptionHint,
              ),
            ),
          ],
          if (_hasDates) ...[
            const SizedBox(height: AppSpacing.s5),
            AppValueGroup(
              children: [
                AppValueRow(
                  key: kProjectStartRowKey,
                  icon: AppIcons.calendar,
                  label: l10n.startLabel,
                  value: _start == null ? l10n.noDate : l10n.formatDay(_start!),
                  muted: _start == null,
                  onTap: () => _pick(start: true),
                  clearLabel: l10n.clearDate,
                  clearKey: kProjectStartClearKey,
                  onClear: _start == null
                      ? null
                      : () => setState(() => _start = null),
                ),
                AppValueRow(
                  key: kProjectDeadlineRowKey,
                  icon: AppIcons.deadline,
                  label: l10n.deadlineLabel,
                  value: _deadline == null
                      ? l10n.noDate
                      : l10n.formatDay(_deadline!),
                  muted: _deadline == null,
                  onTap: () => _pick(start: false),
                  clearLabel: l10n.clearDate,
                  clearKey: kProjectDeadlineClearKey,
                  onClear: _deadline == null
                      ? null
                      : () => setState(() => _deadline = null),
                ),
              ],
            ),
            if (_datesInvalid)
              KeyedSubtree(
                key: kProjectDatesErrorKey,
                child: AppFieldError(l10n.deadlineBeforeStart),
              ),
          ],
        ],
      ),
      footer: AppSheetFooter(
        confirmingDiscard: _confirmDiscard,
        discardQuestion: l10n.discardQuestion,
        discardLabel: l10n.discard,
        keepEditingLabel: l10n.keepEditing,
        saveLabel: _saving ? l10n.saving : l10n.save,
        cancelLabel: l10n.cancel,
        onSave: _saving ? null : _save,
        onCancel: _saving ? null : widget.onClose,
        onDiscard: widget.onClose,
        onKeepEditing: () => setState(() => _confirmDiscard = false),
        failure: _failure,
        saveKey: kProjectSaveKey,
        cancelKey: kProjectSheetCancelKey,
        discardKey: kProjectSheetDiscardKey,
        keepEditingKey: kProjectSheetKeepEditingKey,
        failureKey: kProjectSheetFailureKey,
      ),
    );
  }
}

/// Opens «مشروع جديد» and saves through [cubit]; [onCreated] gets the project.
Future<void> showNewProjectSheet(
  BuildContext context, {
  required ProjectsCubit cubit,
  required ProjectsStringsResolver stringsResolver,
  ValueChanged<Project>? onCreated,
}) {
  final strings = stringsResolver(context);
  return showAppSheetHost(
    context,
    (placement, close) => ProjectFormSheet(
      kind: ProjectFormKind.project,
      strings: strings,
      placement: placement,
      onClose: close,
      onSubmit: (values) async {
        final result = await cubit.createProject(
          name: values.name,
          description: values.description.isEmpty ? null : values.description,
          startDate: values.startDay,
          deadline: values.deadlineInstant,
          deadlineUtcOffsetMinutes: values.deadlineOffsetMinutes,
        );
        final project = result.valueOrNull;
        if (project != null) onCreated?.call(project);
        return result.when(
          success: (_) => const AppResult<Object?>.success(null),
          failure: AppResult<Object?>.failure,
        );
      },
    ),
  );
}

/// Opens the sheet of a project, a branch or a note, filled in. The caller
/// turns the values into its write.
Future<void> showProjectFormSheet(
  BuildContext context, {
  required ProjectFormKind kind,
  required ProjectsStrings strings,
  required ProjectFormSubmit onSubmit,
  String initialName = '',
  String initialDescription = '',
  DateTime? initialStart,
  DateTime? initialDeadline,
  bool editing = false,
}) => showAppSheetHost(
  context,
  (placement, close) => ProjectFormSheet(
    kind: kind,
    strings: strings,
    placement: placement,
    onClose: close,
    onSubmit: onSubmit,
    initialName: initialName,
    initialDescription: initialDescription,
    initialStart: initialStart,
    initialDeadline: initialDeadline,
    editing: editing,
  ),
);

/// The day a project or branch deadline falls on, for a sheet's field.
DateTime? deadlineDayOf(DateTime? deadline, int? offsetMinutes) =>
    deadline == null ? null : ProjectDates.deadlineDay(deadline, offsetMinutes);

/// «نقل إلى مهمة فرعية»: every place the moved row can go. The project itself
/// first, then each branch indented by depth; [excluded] (the moved branch
/// and what is under it) is left out and [current] is marked.
Future<void> showMoveSheet(
  BuildContext context, {
  required ProjectsStrings strings,
  required ProjectTree tree,
  required String? current,
  required Set<String> excluded,
  required ValueChanged<String?> onPick,
}) => showAppSheetHost(
  context,
  (placement, close) => _MoveSheet(
    strings: strings,
    tree: tree,
    current: current,
    excluded: excluded,
    placement: placement,
    onClose: close,
    onPick: (id) {
      close();
      onPick(id);
    },
  ),
);

class _MoveSheet extends StatelessWidget {
  const _MoveSheet({
    required this.strings,
    required this.tree,
    required this.current,
    required this.excluded,
    required this.placement,
    required this.onClose,
    required this.onPick,
  });

  final ProjectsStrings strings;
  final ProjectTree tree;
  final String? current;
  final Set<String> excluded;
  final AppSheetPlacement placement;
  final VoidCallback onClose;
  final ValueChanged<String?> onPick;

  void _collect(String? parent, int depth, List<(ProjectItem?, int)> into) {
    for (final branch in tree.branchesIn(parent)) {
      if (excluded.contains(branch.id)) continue;
      into.add((branch, depth));
      _collect(branch.id, depth + 1, into);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <(ProjectItem?, int)>[(null, 0)];
    _collect(null, 1, rows);
    return AppSheetFrame(
      sheetKey: kMoveSheetKey,
      title: strings.moveTitle,
      closeLabel: strings.close,
      placement: placement,
      onRequestClose: onClose,
      canPop: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (branch, depth) in rows)
            _MoveOption(
              key: moveOptionKey(branch?.id),
              label: branch?.title ?? strings.moveToProject,
              depth: depth == 0 ? 0 : depth - 1,
              icon: branch == null ? AppIcons.project : AppIcons.branch,
              selected: branch?.id == current,
              onTap: () => onPick(branch?.id),
            ),
        ],
      ),
    );
  }
}

class _MoveOption extends StatelessWidget {
  const _MoveOption({
    super.key,
    required this.label,
    required this.depth,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int depth;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: selected ? null : onTap,
      child: InkWell(
        onTap: selected ? null : onTap,
        borderRadius: AppRadii.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: AppSpacing.s2 + depth * AppSpacing.s5,
              end: AppSpacing.s2,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: AppSizes.iconMd,
                  color: selected ? colors.accentText : colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    label,
                    textDirection: AppTypography.directionFor(
                      label,
                      Directionality.of(context),
                    ),
                    style: AppTypography.role(
                      selected ? AppTextRole.bodyStrong : AppTextRole.body,
                      selected ? colors.accentText : colors.textPrimary,
                    ),
                  ),
                ),
                if (selected)
                  Icon(
                    AppIcons.check,
                    size: AppSizes.iconMd,
                    color: colors.accentText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
