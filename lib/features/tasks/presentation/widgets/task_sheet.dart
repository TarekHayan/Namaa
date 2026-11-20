import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_actions.dart';
import 'package:namma_project/features/tasks/presentation/task_defaults.dart';
import 'package:namma_project/features/tasks/presentation/task_labels.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet_saver.dart';

const Key kTaskSheetKey = Key('task_sheet');
const Key kTaskSheetCloseKey = Key('task_sheet_close');
const Key kTaskTitleFieldKey = Key('task_title_field');
const Key kTaskTitleValidationKey = Key('task_title_validation');
const Key kTaskDescriptionFieldKey = Key('task_description_field');
const Key kTaskDurationFieldKey = Key('task_duration_field');
const Key kTaskDurationValidationKey = Key('task_duration_validation');
const Key kTaskScheduledDateButtonKey = Key('task_scheduled_date_button');
const Key kTaskScheduledTimeButtonKey = Key('task_scheduled_time_button');
const Key kTaskTimeClearKey = Key('task_time_clear');
const Key kTaskDeadlineButtonKey = Key('task_deadline_button');
const Key kTaskDeadlineClearKey = Key('task_deadline_clear');
const Key kTaskMoreDetailsButtonKey = Key('task_more_details_button');
const Key kTaskChecklistAddButtonKey = Key('task_checklist_add_button');
const Key kTaskSaveButtonKey = Key('task_save_button');
const Key kTaskCancelButtonKey = Key('task_cancel_button');
const Key kTaskDiscardConfirmKey = Key('task_discard_confirm');
const Key kTaskKeepEditingKey = Key('task_keep_editing');
const Key kTaskSheetFailureKey = Key('task_sheet_failure');
const Key kTaskChangedElsewhereKey = Key('task_changed_elsewhere');
const Key kTaskSheetCompleteKey = Key('task_sheet_complete');
const Key kTaskSheetReopenKey = Key('task_sheet_reopen');
const Key kTaskSheetDeleteKey = Key('task_sheet_delete');
const Key kTaskSheetDeleteConfirmKey = Key('task_sheet_delete_confirm');
const Key kTaskSheetDeleteCancelKey = Key('task_sheet_delete_cancel');

/// A way for the page that hosts a [TaskSheet] to ask it about unsaved
/// changes and to close it politely. The sheet fills the callbacks while it is
/// on screen.
final class TaskSheetHandle {
  bool Function() _isDirty = () => false;
  VoidCallback _requestClose = () {};

  /// Whether the sheet holds changes that «حفظ» has not saved.
  bool get isDirty => _isDirty();

  /// Closes the sheet, or asks to discard its changes first.
  void requestClose() => _requestClose();
}

/// How a [TaskSheet] sits on screen, which decides its chrome.
enum TaskSheetPlacement {
  /// A bottom sheet on a phone: it has a drag handle you can pull down.
  bottomSheet,

  /// A centered dialog.
  dialog,

  /// A panel inside the page, next to the list.
  panel,
}

/// The one form for creating and editing a task: «العنوان», the day and time,
/// «الأولوية», «التصنيف», and «تفاصيل إضافية» (description, deadline, duration
/// and steps). Everything is saved together by «حفظ»; «إلغاء» throws every
/// change away, and closing (the × button, Esc, a tap outside, pulling the
/// sheet down) asks once first when something changed.
///
/// [task] null creates; otherwise it edits that task, with the immediate
/// actions on top («إنجاز المهمة» or «إعادة الفتح») and «حذف المهمة» below.
/// A failure after a new task was created switches the sheet to editing that
/// task, so trying again never creates it twice. The sheet closes by itself
/// when the account changes.
class TaskSheet extends StatefulWidget {
  const TaskSheet({
    super.key,
    required this.cubit,
    required this.stringsResolver,
    required this.accountId,
    required this.actions,
    required this.placement,
    required this.onClose,
    this.handle,
    this.session,
    this.task,
    this.initialTitle = '',
    this.initialScheduledDate,
  });

  final TasksCubit cubit;
  final TasksStringsResolver stringsResolver;
  final String accountId;
  final TaskActions actions;
  final TaskSheetPlacement placement;

  /// Closes the sheet's host: pops its route or hides its panel. Called with
  /// nothing left to ask.
  final VoidCallback onClose;
  final TaskSheetHandle? handle;
  final CloudSessionPort? session;
  final Task? task;
  final String initialTitle;
  final DateTime? initialScheduledDate;

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<TaskSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _durationFocus = FocusNode();
  final List<DraftStep> _steps = [];
  final Set<DraftStep> _stepErrors = {};
  int _newSteps = 0;

  /// The task as last saved: null while creating.
  Task? _task;
  late final DateTime _initialDate;
  late DateTime _scheduledDate;
  DateTime? _scheduledTime;
  DateTime? _deadline;
  bool _deadlineChanged = false;
  late TaskCategory _category;
  late EisenhowerQuadrant _quadrant;

  bool _showMore = false;
  bool _saving = false;
  bool _busy = false;
  bool _confirmDiscard = false;
  bool _confirmDelete = false;
  bool _changedElsewhere = false;
  String? _titleError;
  String? _durationError;
  String? _failure;
  double _pulled = 0;
  StreamSubscription<CloudSessionSnapshot>? _sessionSubscription;
  StreamSubscription<TasksState>? _tasksSubscription;

  TasksStrings get _l10n => widget.stringsResolver(context);

  DateTime get _today {
    final state = widget.cubit.state;
    return state is TasksReady ? state.today : TaskLabels.day(DateTime.now());
  }

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _task = task;
    final state = widget.cubit.state;
    final today = state is TasksReady
        ? state.today
        : TaskLabels.day(DateTime.now());
    _initialDate = widget.initialScheduledDate ?? today;
    _title = TextEditingController(text: task?.title ?? widget.initialTitle);
    _description = TextEditingController(text: task?.description ?? '');
    _duration = TextEditingController(
      text: task == null
          ? '${TaskDefaults.durationMinutes}'
          : task.estimatedDurationMinutes?.toString() ?? '',
    );
    _scheduledDate = task?.scheduledDate ?? _initialDate;
    _scheduledTime = task?.scheduledTime;
    _deadline = task?.targetDeadline?.toLocal();
    _category = task?.category ?? TaskDefaults.category;
    _quadrant = task?.quadrant ?? TaskDefaults.quadrant;
    if (task != null) {
      final items = List<ChecklistItem>.from(task.checklistItems)
        ..sort((a, b) => a.order.compareTo(b.order));
      for (final item in items) {
        _attach(DraftStep.saved(item));
      }
    }
    _showMore = _hasDetails();
    for (final controller in [_title, _description, _duration]) {
      controller.addListener(_changed);
    }
    final handle = widget.handle;
    if (handle != null) {
      handle._isDirty = _isDirty;
      handle._requestClose = _requestClose;
    }
    _sessionSubscription = widget.session?.observeSession().listen((snapshot) {
      if (snapshot.status != CloudSessionStatus.signedIn ||
          snapshot.accountId != widget.accountId) {
        if (mounted) widget.onClose();
      }
    });
    if (task != null) _watchTask();
  }

  @override
  void dispose() {
    unawaited(_sessionSubscription?.cancel());
    unawaited(_tasksSubscription?.cancel());
    for (final controller in [_title, _description, _duration]) {
      controller.dispose();
    }
    _titleFocus.dispose();
    _durationFocus.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _attach(DraftStep step) {
    step.controller.addListener(_changed);
    _steps.add(step);
  }

  void _watchTask() {
    _tasksSubscription ??= widget.cubit.stream.listen((state) {
      final current = _task;
      if (!mounted ||
          current == null ||
          _saving ||
          _busy ||
          state is! TasksReady) {
        return;
      }
      for (final latest in state.allTasks) {
        if (latest.id == current.id &&
            latest.accountId == widget.accountId &&
            !latest.isDeleted &&
            latest.updatedAt.isAfter(current.updatedAt) &&
            latest != current) {
          if (!_changedElsewhere) setState(() => _changedElsewhere = true);
          return;
        }
      }
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Whether the description, deadline, duration or steps have content, so
  /// «تفاصيل إضافية» opens by itself.
  bool _hasDetails() {
    final duration = _duration.text.trim();
    return _description.text.trim().isNotEmpty ||
        _deadline != null ||
        _steps.isNotEmpty ||
        _durationError != null ||
        (duration.isNotEmpty && duration != '${TaskDefaults.durationMinutes}');
  }

  /// Whether anything differs from what the task holds (or, for a new task,
  /// from the defaults).
  bool _isDirty() {
    final task = _task;
    if (_title.text.trim() != (task?.title ?? '')) return true;
    if (_description.text.trim() != (task?.description ?? '')) return true;
    if (_scheduledDate != (task?.scheduledDate ?? _initialDate)) return true;
    if (_scheduledTime != task?.scheduledTime) return true;
    if (_deadline?.toUtc() != task?.targetDeadline?.toUtc()) return true;
    if (_category != (task?.category ?? TaskDefaults.category)) return true;
    if (_quadrant != (task?.quadrant ?? TaskDefaults.quadrant)) return true;
    final duration = task == null
        ? '${TaskDefaults.durationMinutes}'
        : task.estimatedDurationMinutes?.toString() ?? '';
    if (_duration.text.trim() != duration) return true;
    if (_steps.any(
      (step) =>
          step.id == null ||
          step.text != step.savedText ||
          step.completed != step.savedCompleted,
    )) {
      return true;
    }
    return task != null &&
        task.checklistItems.any(
          (item) => !_steps.any((step) => step.id == item.id),
        );
  }

  /// The × button, Esc, a tap outside, the back gesture and a pull down:
  /// close at once, or ask once when there is something to lose.
  void _requestClose() {
    if (_saving || _busy) return;
    if (_confirmDiscard) {
      setState(() => _confirmDiscard = false);
      return;
    }
    if (_isDirty()) {
      setState(() => _confirmDiscard = true);
    } else {
      widget.onClose();
    }
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledDate = TaskLabels.day(selected);
      final time = _scheduledTime;
      if (time != null) {
        _scheduledTime = DateTime(
          selected.year,
          selected.month,
          selected.day,
          time.hour,
          time.minute,
        );
      }
    });
  }

  Future<void> _pickTime() async {
    final time = _scheduledTime;
    final selected = await showTimePicker(
      context: context,
      initialTime: time == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(time),
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledTime = DateTime(
        _scheduledDate.year,
        _scheduledDate.month,
        _scheduledDate.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  Future<void> _pickDeadline() async {
    final current = _deadline;
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? _scheduledDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(current),
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
    if (time == null || !mounted) return;
    setState(() {
      _deadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _deadlineChanged = true;
    });
  }

  void _addStep() {
    final step = DraftStep(text: '', uid: 'new-${_newSteps++}');
    setState(() {
      _attach(step);
      _showMore = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) step.focus.requestFocus();
    });
  }

  void _removeStep(DraftStep step) {
    setState(() {
      _steps.remove(step);
      _stepErrors.remove(step);
    });
    // The field is still in this frame's tree; free it after the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => step.dispose());
  }

  /// Checks the draft; null when something is wrong (the errors are shown and
  /// the first wrong field has the focus).
  TaskDraft? _validate() {
    final l10n = _l10n;
    final title = _title.text.trim();
    final durationText = _duration.text.trim();
    int? duration;
    var durationOk = true;
    if (durationText.isNotEmpty) {
      duration = int.tryParse(durationText);
      durationOk = duration != null && duration > 0;
    }
    final badSteps = {
      for (final step in _steps)
        if (step.text.isEmpty) step,
    };
    setState(() {
      _titleError = title.isEmpty ? l10n.taskTitleRequired : null;
      _durationError = durationOk ? null : l10n.taskDurationInvalid;
      _stepErrors
        ..clear()
        ..addAll(badSteps);
      if (!durationOk || badSteps.isNotEmpty) _showMore = true;
    });
    if (title.isEmpty || !durationOk || badSteps.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (title.isEmpty) {
          _titleFocus.requestFocus();
        } else if (!durationOk) {
          _durationFocus.requestFocus();
        } else {
          badSteps.first.focus.requestFocus();
        }
      });
      return null;
    }
    final description = _description.text.trim();
    return TaskDraft(
      title: title,
      description: description.isEmpty ? null : description,
      scheduledDate: _scheduledDate,
      scheduledTime: _scheduledTime,
      deadline: _deadline,
      deadlineChanged: _deadlineChanged,
      durationMinutes: duration,
      category: _category,
      quadrant: _quadrant,
      steps: List<DraftStep>.of(_steps),
    );
  }

  Future<void> _save() async {
    if (_saving || _busy) return;
    final session = widget.session;
    if (session != null) {
      final resolved = await session.obtainSyncContext();
      if (!mounted) return;
      if (resolved.valueOrNull?.accountId != widget.accountId) {
        widget.onClose();
        return;
      }
    }
    final draft = _validate();
    if (draft == null) return;
    setState(() {
      _saving = true;
      _failure = null;
      _confirmDiscard = false;
    });
    final outcome = await saveTaskDraft(
      cubit: widget.cubit,
      existing: _task,
      draft: draft,
    );
    if (!mounted) return;
    switch (outcome) {
      case TaskSaved():
        widget.onClose();
      case TaskSaveFailed(:final task):
        setState(() {
          _saving = false;
          _failure = _l10n.taskSaveFailed;
          if (task != null) {
            _task = task;
            _watchTask();
          }
        });
    }
  }

  Future<void> _runAction(Future<Task?> Function(Task task) action) async {
    final task = _task;
    if (task == null || _busy || _saving) return;
    setState(() => _busy = true);
    final updated = await action(task);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (updated != null) _task = updated;
    });
  }

  Future<void> _delete() async {
    final task = _task;
    if (task == null || _busy || _saving) return;
    setState(() => _busy = true);
    final deleted = await widget.actions.delete(task);
    if (!mounted) return;
    if (deleted) {
      widget.onClose();
    } else {
      setState(() {
        _busy = false;
        _confirmDelete = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = _l10n;
    final editing = _task != null;
    final dirty = _isDirty();
    return PopScope(
      canPop: !dirty && !_saving && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): _requestClose,
        },
        child: Semantics(
          key: kTaskSheetKey,
          container: true,
          explicitChildNodes: true,
          label: editing ? l10n.taskEdit : l10n.taskCreate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(colors, l10n, editing),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s5,
                    AppSpacing.s2,
                    AppSpacing.s5,
                    AppSpacing.s4,
                  ),
                  child: _content(colors, l10n, editing),
                ),
              ),
              _footer(colors, l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(AppColors colors, TasksStrings l10n, bool editing) {
    final bar = Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s5,
        end: AppSpacing.s2,
        top: AppSpacing.s2,
        bottom: AppSpacing.s1,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              editing ? l10n.taskEdit : l10n.taskCreate,
              style: AppTypography.role(
                AppTextRole.heading,
                colors.textPrimary,
              ),
            ),
          ),
          IconButton(
            key: kTaskSheetCloseKey,
            tooltip: l10n.taskClose,
            onPressed: _requestClose,
            constraints: const BoxConstraints(
              minWidth: AppSizes.touchTarget,
              minHeight: AppSizes.touchTarget,
            ),
            icon: Icon(
              AppIcons.close,
              size: AppSizes.icon,
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (widget.placement != TaskSheetPlacement.bottomSheet) return bar;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _pulled = 0,
      onVerticalDragUpdate: (details) => _pulled += details.delta.dy,
      onVerticalDragEnd: (details) {
        final fast =
            (details.primaryVelocity ?? 0) > AppMotion.sheetPullVelocity;
        if (fast || _pulled > AppMotion.sheetPullDistance) _requestClose();
      },
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.s2),
            child: AppSheetHandle(),
          ),
          bar,
        ],
      ),
    );
  }

  Widget _content(AppColors colors, TasksStrings l10n, bool editing) {
    final task = _task;
    final today = _today;
    final isToday = _scheduledDate == today;
    final dayText = isToday
        ? l10n.taskTodayDay(l10n.formatDay(_scheduledDate))
        : l10n.formatDay(_scheduledDate);
    final time = _scheduledTime;
    final deadline = _deadline;
    final children = <Widget>[
      if (_changedElsewhere)
        AppCard(
          key: kTaskChangedElsewhereKey,
          tone: AppCardTone.secondary,
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.info, size: AppSizes.iconSm, color: colors.info),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  l10n.taskChangedElsewhere,
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (task != null) _completionBlock(colors, l10n, task),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TaskFieldLabel(l10n.taskTitleLabel, required: true),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kTaskTitleFieldKey,
            controller: _title,
            focusNode: _titleFocus,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.next,
            textDirection: AppTypography.directionFor(
              _title.text,
              Directionality.of(context),
            ),
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
            decoration: taskFieldDecoration(
              colors,
              hint: l10n.taskTitleHint,
              error: _titleError != null,
            ),
            onChanged: (_) {
              if (_titleError != null) setState(() => _titleError = null);
            },
          ),
          if (_titleError != null)
            KeyedSubtree(
              key: kTaskTitleValidationKey,
              child: TaskFieldError(_titleError!),
            ),
        ],
      ),
      TaskValueGroup(
        children: [
          TaskValueRow(
            key: kTaskScheduledDateButtonKey,
            icon: AppIcons.calendar,
            label: l10n.taskScheduledDateLabel,
            value: dayText,
            muted: false,
            onTap: _pickDate,
          ),
          TaskValueRow(
            key: kTaskScheduledTimeButtonKey,
            icon: AppIcons.time,
            label: l10n.taskScheduledTimeLabel,
            value: time == null ? l10n.taskNoTime : l10n.formatTime(time),
            muted: time == null,
            onTap: _pickTime,
            clearLabel: l10n.taskClear,
            clearKey: kTaskTimeClearKey,
            onClear: time == null
                ? null
                : () => setState(() => _scheduledTime = null),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TaskFieldLabel(l10n.taskQuadrantLabel),
          const SizedBox(height: AppSpacing.s2),
          TaskPriorityOptions(
            l10n: l10n,
            value: _quadrant,
            onChanged: (value) => setState(() => _quadrant = value),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TaskFieldLabel(l10n.taskCategoryLabel),
          const SizedBox(height: AppSpacing.s1),
          TaskCategoryOptions(
            l10n: l10n,
            value: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
        ],
      ),
      _moreDetails(colors, l10n, deadline),
      if (task != null) _deleteBlock(colors, l10n),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s4),
          children[i],
        ],
      ],
    );
  }

  Widget _completionBlock(AppColors colors, TasksStrings l10n, Task task) {
    if (!task.isCompleted) {
      return AppButton(
        key: kTaskSheetCompleteKey,
        label: l10n.taskCompleteAction,
        icon: AppIcons.check,
        look: AppButtonLook.refined,
        variant: AppButtonVariant.outline,
        color: colors.primary,
        fill: colors.accentSoft,
        expanded: true,
        onPressed: _busy || _saving
            ? null
            : () => _runAction(widget.actions.complete),
      );
    }
    return AppCard(
      tone: AppCardTone.accent,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s3,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSizes.markCircle,
                height: AppSizes.markCircle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary,
                ),
                child: Icon(
                  AppIcons.check,
                  size: AppSizes.markIcon,
                  color: colors.onAccentStrong,
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  TaskLabels.completedAt(task.completedAt!, l10n),
                  style: AppTypography.role(
                    AppTextRole.bodyStrong,
                    colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          AppButton(
            key: kTaskSheetReopenKey,
            label: l10n.taskReopen,
            icon: AppIcons.undo,
            look: AppButtonLook.refined,
            variant: AppButtonVariant.outline,
            color: colors.primary,
            onPressed: _busy || _saving
                ? null
                : () => _runAction(widget.actions.reopen),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            l10n.taskPointsKept,
            style: AppTypography.role(
              AppTextRole.caption,
              colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreDetails(AppColors colors, TasksStrings l10n, DateTime? deadline) {
    final deadlineText = deadline == null
        ? l10n.taskNoDeadline
        : l10n.formatDayTime(deadline);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: colors.border),
        Semantics(
          button: true,
          expanded: _showMore,
          excludeSemantics: true,
          label: '${l10n.taskMoreDetails}, ${l10n.taskMoreDetailsHint}',
          onTap: () => setState(() => _showMore = !_showMore),
          child: InkWell(
            key: kTaskMoreDetailsButtonKey,
            onTap: () => setState(() => _showMore = !_showMore),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.touchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s1,
                  vertical: AppSpacing.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.taskMoreDetails,
                            style: AppTypography.role(
                              AppTextRole.bodyStrong,
                              colors.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.taskMoreDetailsHint,
                            style: AppTypography.role(
                              AppTextRole.caption,
                              colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _showMore ? 0.5 : 0,
                      duration: AppMotion.reduced(context)
                          ? Duration.zero
                          : AppMotion.of(colors.world).duration,
                      child: Icon(
                        AppIcons.expand,
                        size: AppSizes.iconMd,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_showMore) ...[
          const SizedBox(height: AppSpacing.s3),
          TaskFieldLabel(l10n.taskDescriptionLabel),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kTaskDescriptionFieldKey,
            controller: _description,
            minLines: 2,
            maxLines: 6,
            textDirection: AppTypography.directionFor(
              _description.text,
              Directionality.of(context),
            ),
            style: AppTypography.role(AppTextRole.body, colors.textPrimary),
            decoration: taskFieldDecoration(
              colors,
              hint: l10n.taskDescriptionHint,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          TaskValueGroup(
            children: [
              TaskValueRow(
                key: kTaskDeadlineButtonKey,
                icon: AppIcons.deadline,
                label: l10n.taskDeadlineLabel,
                value: deadlineText,
                muted: deadline == null,
                onTap: _pickDeadline,
                clearLabel: l10n.taskClear,
                clearKey: kTaskDeadlineClearKey,
                onClear: deadline == null
                    ? null
                    : () => setState(() {
                        _deadline = null;
                        _deadlineChanged = true;
                      }),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          TaskFieldLabel(l10n.taskDurationLabel),
          const SizedBox(height: AppSpacing.s2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: AppSizes.durationField,
              child: TextField(
                key: kTaskDurationFieldKey,
                controller: _duration,
                focusNode: _durationFocus,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppTypography.role(AppTextRole.body, colors.textPrimary),
                decoration: taskFieldDecoration(
                  colors,
                  error: _durationError != null,
                ),
                onChanged: (_) {
                  if (_durationError != null) {
                    setState(() => _durationError = null);
                  }
                },
              ),
            ),
          ),
          if (_durationError != null)
            KeyedSubtree(
              key: kTaskDurationValidationKey,
              child: TaskFieldError(_durationError!),
            ),
          const SizedBox(height: AppSpacing.s4),
          TaskStepsEditor(
            l10n: l10n,
            steps: _steps,
            errors: _stepErrors,
            addKey: kTaskChecklistAddButtonKey,
            onAdd: _addStep,
            onRemove: _removeStep,
            onToggle: (step) =>
                setState(() => step.completed = !step.completed),
            onChanged: (step) {
              if (_stepErrors.contains(step) && step.text.isNotEmpty) {
                setState(() => _stepErrors.remove(step));
              }
            },
          ),
        ],
      ],
    );
  }

  Widget _deleteBlock(AppColors colors, TasksStrings l10n) {
    if (_confirmDelete) {
      return AppInlineConfirmation(
        title: l10n.taskDeleteQuestion,
        confirmLabel: l10n.taskDelete,
        cancelLabel: l10n.taskCancel,
        confirmKey: kTaskSheetDeleteConfirmKey,
        cancelKey: kTaskSheetDeleteCancelKey,
        busy: _busy,
        onConfirm: _delete,
        onCancel: () => setState(() => _confirmDelete = false),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: kTaskSheetDeleteKey,
        onPressed: _busy || _saving
            ? null
            : () => setState(() => _confirmDelete = true),
        icon: const Icon(AppIcons.delete, size: AppSizes.iconMd),
        label: Text(l10n.taskDeleteTask),
        style: TextButton.styleFrom(
          foregroundColor: colors.errorText,
          minimumSize: const Size(0, AppSizes.touchTarget),
          textStyle: AppTypography.role(
            AppTextRole.bodyStrong,
            colors.errorText,
          ),
        ),
      ),
    );
  }

  Widget _footer(AppColors colors, TasksStrings l10n) {
    final Widget actions;
    if (_confirmDiscard) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.taskDiscardQuestion,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          AppButtonPair(
            primary: AppButton(
              key: kTaskDiscardConfirmKey,
              label: l10n.taskDiscard,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              onPressed: widget.onClose,
            ),
            secondary: AppButton(
              key: kTaskKeepEditingKey,
              label: l10n.taskKeepEditing,
              look: AppButtonLook.refined,
              onPressed: () => setState(() => _confirmDiscard = false),
            ),
          ),
        ],
      );
    } else {
      actions = AppButtonPair(
        primary: AppButton(
          key: kTaskSaveButtonKey,
          label: _saving ? l10n.taskSaving : l10n.taskSave,
          look: AppButtonLook.refined,
          onPressed: _saving || _busy ? null : _save,
        ),
        secondary: AppButton(
          key: kTaskCancelButtonKey,
          label: l10n.taskCancel,
          look: AppButtonLook.refined,
          variant: AppButtonVariant.secondary,
          onPressed: _saving || _busy ? null : widget.onClose,
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s5,
        AppSpacing.s3,
        AppSpacing.s5,
        AppSpacing.s5,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          actions,
          if (_failure != null) ...[
            const SizedBox(height: AppSpacing.s3),
            Semantics(
              liveRegion: true,
              child: AppInlineNote(
                key: kTaskSheetFailureKey,
                text: _failure!,
                tone: AppNoticeTone.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
