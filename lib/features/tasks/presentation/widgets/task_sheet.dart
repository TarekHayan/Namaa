import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_number_stepper.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_stepper_row.dart';
import 'package:namma_project/app/widgets/app_switch_tile.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';
import 'package:namma_project/features/tasks/presentation/task_actions.dart';
import 'package:namma_project/features/tasks/presentation/task_defaults.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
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
const Key kTaskDurationSessionsKey = Key('task_duration_sessions');
const Key kTaskFocusSwitchKey = Key('task_focus_switch');
const Key kTaskFocusStatsKey = Key('task_focus_stats');
const Key kTaskFocusNeedDurationKey = Key('task_focus_need_duration');
const Key kTaskFocusClampedKey = Key('task_focus_clamped');
const Key kTaskFocusFocusFieldKey = Key('task_focus_focus_field');
const Key kTaskFocusShortFieldKey = Key('task_focus_short_field');
const Key kTaskFocusLongFieldKey = Key('task_focus_long_field');
const Key kTaskFocusEveryFieldKey = Key('task_focus_every_field');
const Key kTaskDurationClearKey = Key('task_duration_clear');
const Key kTaskDurationMinusKey = Key('task_duration_minus');
const Key kTaskDurationPlusKey = Key('task_duration_plus');

/// The estimated duration stepper: 5-minute steps from 5 to 600 minutes; with
/// no duration yet, + starts at 15.
const int kTaskDurationMinMinutes = 5;
const int kTaskDurationMaxMinutes = 600;
const int kTaskDurationStepMinutes = 5;
const int kTaskDurationFirstMinutes = 15;
const Key kTaskScheduledDateButtonKey = Key('task_scheduled_date_button');
const Key kTaskScheduledTimeButtonKey = Key('task_scheduled_time_button');
const Key kTaskTimeClearKey = Key('task_time_clear');
const Key kTaskDeadlineButtonKey = Key('task_deadline_button');
const Key kTaskDeadlineClearKey = Key('task_deadline_clear');
const Key kTaskDeadlineTimeButtonKey = Key('task_deadline_time_button');
const Key kTaskDeadlineTimeClearKey = Key('task_deadline_time_clear');
const Key kTaskDeadlineHintKey = Key('task_deadline_hint');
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
const Key kTaskSheetTurnIntoMapKey = Key('task_sheet_turn_into_map');
const Key kTaskSheetDeleteConfirmKey = Key('task_sheet_delete_confirm');
const Key kTaskSheetDeleteCancelKey = Key('task_sheet_delete_cancel');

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
    this.onTurnIntoMap,
    this.focusSessionsFor,
    this.focusDefaults,
    this.focusStats,
    required this.onClose,
    this.handle,
    this.session,
    this.task,
    this.initialTitle = '',
    this.initialScheduledDate,
    this.initialQuadrant = TaskDefaults.quadrant,
  });

  final TasksCubit cubit;
  final TasksStringsResolver stringsResolver;
  final String accountId;
  final TaskActions actions;

  /// Makes a mind map from the task and opens it; resolves to whether it
  /// worked. Null hides «تحويل لخريطة ذهنية».
  final Future<bool> Function(Task task)? onTurnIntoMap;

  /// How many focus sessions an estimate of the given minutes comes to, by
  /// the user's current Focus length. Tasks does not know Focus: the app
  /// supplies it. Null hides the «≈ N جلسات تركيز» line.
  final int Function(int estimatedMinutes)? focusSessionsFor;

  /// The focus setup a task gets when its «إعداد التركيز» switch is turned on:
  /// the user's current Focus lengths and the default long-break rhythm.
  /// Tasks does not know Focus: the app supplies it. Null hides the section.
  final TaskFocusPlan Function()? focusDefaults;

  /// What each task has had in focus, by task ID; the sheet shows the one
  /// of its task, read only. Null shows nothing.
  final ValueListenable<Map<String, TaskFocusStats>>? focusStats;
  final AppSheetPlacement placement;

  /// Closes the sheet's host: pops its route or hides its panel. Called with
  /// nothing left to ask.
  final VoidCallback onClose;
  final AppSheetController? handle;
  final CloudSessionPort? session;
  final Task? task;
  final String initialTitle;
  final DateTime? initialScheduledDate;

  /// The priority a new task starts with (the matrix's «+» sets it).
  final EisenhowerQuadrant initialQuadrant;

  @override
  State<TaskSheet> createState() => _TaskSheetState();
}

enum _DeadlineHint { none, beforeStart, cleared }

class _TaskSheetState extends State<TaskSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _durationFocus = FocusNode();

  /// «إعداد التركيز»: the switch and its four numbers (focus, short break,
  /// long break, a long break after every N sessions).
  late bool _focusOn;
  late final List<TextEditingController> _focusValues;
  final List<FocusNode> _focusNodes = [
    FocusNode(),
    FocusNode(),
    FocusNode(),
    FocusNode(),
  ];

  /// The focus length was lowered to the duration: a short note says so.
  bool _focusClamped = false;

  /// A save was tried, so empty focus numbers show their error.
  bool _focusChecked = false;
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

  /// A short line under the deadline fields: a pick that was refused, or a
  /// deadline cleared because the start moved after it.
  _DeadlineHint _deadlineHint = _DeadlineHint.none;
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
      text: task?.estimatedDurationMinutes?.toString() ?? '',
    );
    final plan = task?.focusPlan;
    _focusOn = plan != null;
    final seed = plan ?? widget.focusDefaults?.call();
    _focusValues = [
      for (final value in [
        seed?.focusMinutes,
        seed?.shortBreakMinutes,
        seed?.longBreakMinutes,
        seed?.longBreakEvery,
      ])
        TextEditingController(text: value?.toString() ?? ''),
    ];
    _scheduledDate = task?.scheduledDate ?? _initialDate;
    _scheduledTime = task?.scheduledTime;
    _deadline = task?.targetDeadline?.toLocal();
    _category = task?.category ?? TaskDefaults.category;
    _quadrant = task?.quadrant ?? widget.initialQuadrant;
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
    for (final controller in _focusValues) {
      controller.addListener(_changed);
    }
    _duration.addListener(_onDurationChanged);
    widget.handle?.attach(isDirty: _isDirty, requestClose: _requestClose);
    _sessionSubscription = widget.session?.observeSession().listen((snapshot) {
      if (snapshot.status != CloudSessionStatus.signedIn ||
          snapshot.accountId != widget.accountId) {
        if (mounted) widget.onClose();
      }
    });
    if (task != null) _watchTask();
    if (widget.placement == AppSheetPlacement.panel) {
      // Opened from the keyboard, the page still holds the focus: bring it
      // into the panel so Esc closes it and hands the focus back to the row.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _titleFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sessionSubscription?.cancel());
    unawaited(_tasksSubscription?.cancel());
    for (final controller in [_title, _description, _duration]) {
      controller.dispose();
    }
    for (final controller in _focusValues) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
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

  /// The estimate as a positive whole number of minutes, or null.
  int? get _durationMinutes {
    final minutes = int.tryParse(_duration.text.trim());
    return minutes != null && minutes > 0 ? minutes : null;
  }

  /// The focus setup follows the duration: no duration turns it off, and a
  /// duration below the focus length lowers the focus length to it.
  void _onDurationChanged() {
    if (!_focusOn || !mounted) return;
    final duration = _durationMinutes;
    if (duration == null) {
      setState(() {
        _focusOn = false;
        _focusClamped = false;
      });
      return;
    }
    final focus = int.tryParse(_focusValues[0].text);
    if (focus != null && focus > duration) {
      _focusValues[0].text = '$duration';
      setState(() => _focusClamped = true);
    }
  }

  void _toggleFocus(bool on) {
    final duration = _durationMinutes;
    if (on && duration == null) return;
    setState(() {
      _focusOn = on;
      _focusClamped = false;
      _focusChecked = false;
      if (!on) return;
      final defaults = widget.focusDefaults?.call();
      if (defaults != null) {
        final seeds = [
          defaults.focusMinutes,
          defaults.shortBreakMinutes,
          defaults.longBreakMinutes,
          defaults.longBreakEvery,
        ];
        for (var i = 0; i < _focusValues.length; i++) {
          if (int.tryParse(_focusValues[i].text) == null) {
            _focusValues[i].text = '${seeds[i]}';
          }
        }
      }
      final focus = int.tryParse(_focusValues[0].text);
      if (duration != null && focus != null && focus > duration) {
        _focusValues[0].text = '$duration';
        _focusClamped = true;
      }
    });
  }

  /// The number in focus row [row] when it is inside that row's range.
  int? _focusValue(int row) {
    final value = int.tryParse(_focusValues[row].text);
    if (value == null) return null;
    final (low, high) = _focusRange(row);
    return value >= low && value <= high ? value : null;
  }

  /// The allowed range of focus row [row]: the focus length may not pass the
  /// duration.
  (int, int) _focusRange(int row) {
    if (row == 3) {
      return (kTaskFocusLongBreakEveryMin, kTaskFocusLongBreakEveryMax);
    }
    final duration = _durationMinutes ?? kTaskFocusMaxMinutes;
    final high = row == 0 && duration < kTaskFocusMaxMinutes
        ? duration
        : kTaskFocusMaxMinutes;
    return (kTaskFocusMinMinutes, high);
  }

  /// The plan the four numbers make, or null when the switch is off or a
  /// number is out of range.
  TaskFocusPlan? _draftPlan() {
    if (!_focusOn) return null;
    final values = [for (var i = 0; i < 4; i++) _focusValue(i)];
    if (values.any((value) => value == null)) return null;
    return TaskFocusPlan(
      focusMinutes: values[0]!,
      shortBreakMinutes: values[1]!,
      longBreakMinutes: values[2]!,
      longBreakEvery: values[3]!,
    );
  }

  /// Whether the description, deadline, duration or steps have content, so
  /// «تفاصيل إضافية» opens by itself.
  bool _hasDetails() {
    final duration = _duration.text.trim();
    return _description.text.trim().isNotEmpty ||
        _deadline != null ||
        _steps.isNotEmpty ||
        _durationError != null ||
        duration.isNotEmpty;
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
    if (_quadrant != (task?.quadrant ?? widget.initialQuadrant)) return true;
    final duration = task?.estimatedDurationMinutes?.toString() ?? '';
    if (_duration.text.trim() != duration) return true;
    if (_focusOn != (task?.focusPlan != null)) return true;
    if (_focusOn && _draftPlan() != task?.focusPlan) return true;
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
      _reconcileDeadline();
    });
  }

  /// A deadline must stay after the start: when the start moves past it, the
  /// deadline is cleared and a hint says so. Call inside `setState`.
  void _reconcileDeadline() {
    final deadline = _deadline;
    if (deadline == null) return;
    if (!_deadlineAllowed(deadline)) {
      _deadline = null;
      _deadlineChanged = true;
      _deadlineHint = _DeadlineHint.cleared;
    }
  }

  bool _deadlineAllowed(DateTime deadline) => TaskRules.isDeadlineAfterStart(
    scheduledDate: _scheduledDate,
    scheduledTime: _scheduledTime,
    deadline: deadline,
  );

  /// A deadline at 23:59 local is a day-only deadline: it shows "no time".
  bool _hasDeadlineTime(DateTime? deadline) =>
      deadline != null && !(deadline.hour == 23 && deadline.minute == 59);

  /// Takes [value] as the deadline when it is after the start; otherwise
  /// keeps the old value and shows the hint.
  void _setDeadline(DateTime value) {
    setState(() {
      if (_deadlineAllowed(value)) {
        _deadline = value;
        _deadlineChanged = true;
        _deadlineHint = _DeadlineHint.none;
      } else {
        _deadlineHint = _DeadlineHint.beforeStart;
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
      _reconcileDeadline();
    });
  }

  /// The deadline is one moment (a day and a time). Picking the day alone
  /// keeps the time already chosen, or the end of that day.
  Future<void> _pickDeadlineDay() async {
    final current = _deadline;
    // The first selectable day is the start day.
    final first = DateTime(
      _scheduledDate.year,
      _scheduledDate.month,
      _scheduledDate.day,
    );
    final initial = current == null || current.isBefore(first)
        ? first
        : current;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    _setDeadline(
      DateTime(
        date.year,
        date.month,
        date.day,
        current?.hour ?? 23,
        current?.minute ?? 59,
      ),
    );
  }

  /// Picking the time first puts the deadline on the scheduled day.
  Future<void> _pickDeadlineTime() async {
    final current = _deadline;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.now()
          : TimeOfDay.fromDateTime(current),
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
    if (time == null || !mounted) return;
    final day = current ?? _scheduledDate;
    _setDeadline(
      DateTime(day.year, day.month, day.day, time.hour, time.minute),
    );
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
    final plan = _draftPlan();
    final planOk = !_focusOn || plan != null;
    setState(() {
      _titleError = title.isEmpty ? l10n.taskTitleRequired : null;
      _durationError = durationOk ? null : l10n.taskDurationInvalid;
      _stepErrors
        ..clear()
        ..addAll(badSteps);
      _focusChecked = true;
      if (!durationOk || badSteps.isNotEmpty || !planOk) _showMore = true;
    });
    if (title.isEmpty || !durationOk || !planOk || badSteps.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (title.isEmpty) {
          _titleFocus.requestFocus();
        } else if (!durationOk) {
          _durationFocus.requestFocus();
        } else if (!planOk) {
          final row = [
            for (var i = 0; i < 4; i++) i,
          ].firstWhere((i) => _focusValue(i) == null);
          _focusNodes[row].requestFocus();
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
      focusPlan: plan,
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
    return AppSheetFrame(
      sheetKey: kTaskSheetKey,
      closeKey: kTaskSheetCloseKey,
      title: editing ? l10n.taskEdit : l10n.taskCreate,
      closeLabel: l10n.taskClose,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: !_isDirty() && !_saving && !_busy,
      body: _content(colors, l10n, editing),
      footer: AppSheetFooter(
        confirmingDiscard: _confirmDiscard,
        discardQuestion: l10n.taskDiscardQuestion,
        discardLabel: l10n.taskDiscard,
        keepEditingLabel: l10n.taskKeepEditing,
        saveLabel: _saving ? l10n.taskSaving : l10n.taskSave,
        cancelLabel: l10n.taskCancel,
        onSave: _saving || _busy ? null : _save,
        onCancel: _saving || _busy ? null : widget.onClose,
        onDiscard: widget.onClose,
        onKeepEditing: () => setState(() => _confirmDiscard = false),
        failure: _failure,
        saveKey: kTaskSaveButtonKey,
        cancelKey: kTaskCancelButtonKey,
        discardKey: kTaskDiscardConfirmKey,
        keepEditingKey: kTaskKeepEditingKey,
        failureKey: kTaskSheetFailureKey,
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
          AppFieldLabel(l10n.taskTitleLabel, required: true),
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
            decoration: appFilledFieldDecoration(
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
              child: AppFieldError(_titleError!),
            ),
        ],
      ),
      AppValueGroup(
        children: [
          AppValueRow(
            key: kTaskScheduledDateButtonKey,
            icon: AppIcons.calendar,
            label: l10n.taskScheduledDateLabel,
            value: dayText,
            muted: false,
            onTap: _pickDate,
          ),
          AppValueRow(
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
                : () => setState(() {
                    _scheduledTime = null;
                    _reconcileDeadline();
                  }),
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(l10n.taskQuadrantLabel),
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
          AppFieldLabel(l10n.taskCategoryLabel),
          const SizedBox(height: AppSpacing.s1),
          TaskCategoryOptions(
            l10n: l10n,
            value: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
        ],
      ),
      _moreDetails(colors, l10n, deadline),
      if (task != null && widget.onTurnIntoMap != null)
        _turnIntoMapBlock(colors, l10n, task),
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
          AppFieldLabel(l10n.taskDescriptionLabel),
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
            decoration: appFilledFieldDecoration(
              colors,
              hint: l10n.taskDescriptionHint,
            ),
          ),
          const SizedBox(height: AppSpacing.s4),
          AppValueGroup(
            children: [
              AppValueRow(
                key: kTaskDeadlineButtonKey,
                icon: AppIcons.deadline,
                label: l10n.taskDeadlineLabel,
                value: deadline == null
                    ? l10n.taskNoDeadline
                    : l10n.formatDay(deadline),
                muted: deadline == null,
                onTap: _pickDeadlineDay,
                clearLabel: l10n.taskClear,
                clearKey: kTaskDeadlineClearKey,
                onClear: deadline == null
                    ? null
                    : () => setState(() {
                        _deadline = null;
                        _deadlineChanged = true;
                        _deadlineHint = _DeadlineHint.none;
                      }),
              ),
              AppValueRow(
                key: kTaskDeadlineTimeButtonKey,
                icon: AppIcons.time,
                label: l10n.taskDeadlineTimeLabel,
                value: _hasDeadlineTime(deadline)
                    ? l10n.formatTime(deadline!)
                    : l10n.taskNoTime,
                muted: !_hasDeadlineTime(deadline),
                onTap: _pickDeadlineTime,
                clearLabel: l10n.taskClear,
                clearKey: kTaskDeadlineTimeClearKey,
                onClear: _hasDeadlineTime(deadline)
                    ? () => _setDeadline(
                        DateTime(
                          deadline!.year,
                          deadline.month,
                          deadline.day,
                          23,
                          59,
                        ),
                      )
                    : null,
              ),
            ],
          ),
          if (_deadlineHint == _DeadlineHint.beforeStart)
            KeyedSubtree(
              key: kTaskDeadlineHintKey,
              child: AppFieldError(l10n.taskDeadlineBeforeStart),
            )
          else if (_deadlineHint == _DeadlineHint.cleared)
            KeyedSubtree(
              key: kTaskDeadlineHintKey,
              child: AppFieldHelp(l10n.taskDeadlineClearedBeforeStart),
            ),
          const SizedBox(height: AppSpacing.s4),
          AppFieldLabel(l10n.taskDurationLabel),
          const SizedBox(height: AppSpacing.s2),
          AppNumberStepper(
            fieldKey: kTaskDurationFieldKey,
            controller: _duration,
            focusNode: _durationFocus,
            min: kTaskDurationMinMinutes,
            max: kTaskDurationMaxMinutes,
            step: kTaskDurationStepMinutes,
            firstValue: kTaskDurationFirstMinutes,
            emptyHint: '—',
            minusLabel: l10n.taskDurationMinus,
            plusLabel: l10n.taskDurationPlus,
            semanticLabel: _duration.text.trim().isEmpty
                ? l10n.taskDurationNone
                : l10n.taskDurationLabel,
            unit: l10n.taskDurationUnit,
            clearLabel: l10n.taskClear,
            clearKey: kTaskDurationClearKey,
            minusKey: kTaskDurationMinusKey,
            plusKey: kTaskDurationPlusKey,
            error: _durationError != null,
            onChanged: () {
              if (_durationError != null) {
                setState(() => _durationError = null);
              }
            },
          ),
          if (_durationError != null)
            KeyedSubtree(
              key: kTaskDurationValidationKey,
              child: AppFieldError(_durationError!),
            )
          else if (widget.focusSessionsFor != null || _focusOn)
            ListenableBuilder(
              listenable: Listenable.merge([_duration, _focusValues[0]]),
              builder: (context, _) {
                final minutes = int.tryParse(_duration.text.trim());
                if (minutes == null || minutes < 1) {
                  return const SizedBox.shrink();
                }
                // With a focus setup the estimate is split by its own focus
                // length; otherwise by the user's current Focus length.
                final planFocus = _focusOn ? _focusValue(0) : null;
                final sessions = planFocus != null
                    ? (minutes + planFocus - 1) ~/ planFocus
                    : widget.focusSessionsFor?.call(minutes) ?? 0;
                if (sessions < 1) return const SizedBox.shrink();
                return KeyedSubtree(
                  key: kTaskDurationSessionsKey,
                  child: AppFieldHelp(l10n.taskDurationSessions(sessions)),
                );
              },
            ),
          if (widget.focusDefaults != null) ..._focusSetup(l10n),
          if (widget.task != null && widget.focusStats != null)
            _focusHistory(l10n, widget.task!.id),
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

  /// «التركيز»: the task's completed focus sessions, their minutes and the last
  /// one, read only. Nothing while it has none.
  Widget _focusHistory(TasksStrings l10n, String taskId) =>
      ValueListenableBuilder<Map<String, TaskFocusStats>>(
        valueListenable: widget.focusStats!,
        builder: (context, all, _) {
          final stats = all[taskId];
          if (stats == null || stats.sessions < 1) {
            return const SizedBox.shrink();
          }
          final colors = AppColors.of(context);
          return Padding(
            key: kTaskFocusStatsKey,
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Semantics(
              container: true,
              label: l10n.taskFocusStatsTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        AppIcons.focus,
                        size: AppSizes.iconSm,
                        color: colors.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.s1),
                      Text(
                        l10n.taskFocusStatsMeta(stats.sessions, stats.minutes),
                        style: AppTypography.role(
                          AppTextRole.captionStrong,
                          colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  AppFieldHelp(
                    l10n.taskFocusStatsLast(
                      l10n.formatDayTime(stats.lastSessionAt.toLocal()),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  /// «إعداد التركيز»: a switch (off while there is no duration) and, when it
  /// is on, the four steppers laid out as Focus' custom-lengths sheet does.
  List<Widget> _focusSetup(TasksStrings l10n) {
    final hasDuration = _durationMinutes != null;
    final names = [
      l10n.taskFocusSetupFocus,
      l10n.taskFocusSetupShortBreak,
      l10n.taskFocusSetupLongBreak,
      l10n.taskFocusSetupEvery,
    ];
    const keys = [
      kTaskFocusFocusFieldKey,
      kTaskFocusShortFieldKey,
      kTaskFocusLongFieldKey,
      kTaskFocusEveryFieldKey,
    ];
    return [
      const SizedBox(height: AppSpacing.s2),
      AppSwitchTile(
        label: l10n.taskFocusSetupTitle,
        subtitle: hasDuration ? null : l10n.taskFocusSetupNeedDuration,
        value: _focusOn,
        switchKey: kTaskFocusSwitchKey,
        onChanged: hasDuration ? _toggleFocus : null,
      ),
      if (_focusOn) ...[
        if (_focusClamped)
          KeyedSubtree(
            key: kTaskFocusClampedKey,
            child: AppFieldHelp(l10n.taskFocusSetupClamped),
          ),
        for (var row = 0; row < 4; row++) ...[
          const SizedBox(height: AppSpacing.s4),
          Builder(
            builder: (context) {
              final (low, high) = _focusRange(row);
              final text = _focusValues[row].text;
              final invalid = _focusValue(row) == null;
              final showError = invalid && (text.isNotEmpty || _focusChecked);
              return AppStepperRow(
                label: names[row],
                fieldKey: keys[row],
                controller: _focusValues[row],
                focusNode: _focusNodes[row],
                min: low,
                max: high,
                minusLabel: l10n.taskFocusSetupMinus(names[row]),
                plusLabel: l10n.taskFocusSetupPlus(names[row]),
                semanticLabel: names[row],
                unit: row == 3 ? '' : l10n.taskDurationUnit,
                error: showError,
                errorText: l10n.taskFocusSetupRangeError(low, high),
                onChanged: () {
                  if (row == 0 && _focusClamped) {
                    setState(() => _focusClamped = false);
                  }
                },
              );
            },
          ),
        ],
      ],
    ];
  }

  Future<void> _turnIntoMap(Task task) async {
    final convert = widget.onTurnIntoMap;
    if (convert == null || _busy || _saving) return;
    setState(() => _busy = true);
    final done = await convert(task);
    if (!mounted) return;
    if (done) {
      widget.onClose();
    } else {
      setState(() => _busy = false);
    }
  }

  Widget _turnIntoMapBlock(AppColors colors, TasksStrings l10n, Task task) =>
      AppButton(
        key: kTaskSheetTurnIntoMapKey,
        label: l10n.taskTurnIntoMap,
        icon: AppIcons.mindMaps,
        look: AppButtonLook.refined,
        variant: AppButtonVariant.outline,
        color: colors.primary,
        expanded: true,
        onPressed: _busy || _saving ? null : () => _turnIntoMap(task),
      );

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
}
