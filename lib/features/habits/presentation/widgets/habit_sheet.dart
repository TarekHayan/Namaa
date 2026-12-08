import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/presentation/habit_actions.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_state.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_history_section.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_sheet_parts.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_today_section.dart';

const Key kHabitSheetKey = Key('habit_sheet');
const Key kHabitSheetCloseKey = Key('habit_sheet_close');
const Key kHabitNameFieldKey = Key('habit_name_field');
const Key kHabitNameValidationKey = Key('habit_name_validation');
const Key kHabitWeekdayValidationKey = Key('habit_weekday_validation');
const Key kHabitScheduleNoteKey = Key('habit_schedule_note');
const Key kHabitDailyTargetKey = Key('habit_daily_target');
const Key kHabitDailyTargetValidationKey = Key('habit_daily_target_validation');
const Key kHabitTargetDecreaseKey = Key('habit_target_decrease');
const Key kHabitTargetIncreaseKey = Key('habit_target_increase');
const Key kHabitTargetReadOnlyKey = Key('habit_target_read_only');
const Key kHabitReminderButtonKey = Key('habit_reminder_button');
const Key kHabitReminderClearKey = Key('habit_reminder_clear');
const Key kHabitReminderNoteKey = Key('habit_reminder_note');
const Key kHabitSaveButtonKey = Key('habit_save_button');
const Key kHabitCancelButtonKey = Key('habit_cancel_button');
const Key kHabitDiscardConfirmKey = Key('habit_discard_confirm');
const Key kHabitKeepEditingKey = Key('habit_keep_editing');
const Key kHabitSheetFailureKey = Key('habit_sheet_failure');
const Key kHabitChangedElsewhereKey = Key('habit_changed_elsewhere');
const Key kHabitSheetDeleteKey = Key('habit_sheet_delete');
const Key kHabitSheetDeleteConfirmationKey = Key('habit_delete_confirmation');
const Key kHabitSheetDeleteConfirmKey = Key('habit_confirm_delete');
const Key kHabitSheetDeleteCancelKey = Key('habit_sheet_delete_cancel');

/// The one form for creating and editing a habit: «اسم العادة», «أيام التكرار»,
/// «الهدف اليومي» (a number to choose when creating, a read-only line after)
/// and «وقت التذكير». The name, days and reminder are saved together by «حفظ»;
/// «إلغاء» throws every change away, and closing (the × button, Esc, a tap
/// outside, pulling the sheet down) asks once first when something changed.
///
/// [habit] null creates; otherwise it edits that habit and adds, above the
/// fields, «اليوم» (today's check-in or counter, saved at once), and below
/// them «السجل والسلسلة» and «حذف العادة». The sheet closes by itself when the
/// account changes.
class HabitSheet extends StatefulWidget {
  const HabitSheet({
    super.key,
    required this.cubit,
    required this.stringsResolver,
    required this.accountId,
    required this.actions,
    required this.placement,
    required this.onClose,
    this.handle,
    this.session,
    this.habit,
  });

  final HabitsCubit cubit;
  final HabitsStringsResolver stringsResolver;
  final String accountId;
  final HabitActions actions;
  final AppSheetPlacement placement;

  /// Closes the sheet's host: pops its route or hides its panel. Called with
  /// nothing left to ask.
  final VoidCallback onClose;
  final AppSheetController? handle;
  final CloudSessionPort? session;
  final Habit? habit;

  @override
  State<HabitSheet> createState() => _HabitSheetState();
}

class _HabitSheetState extends State<HabitSheet> {
  static const Set<int> _everyDay = {1, 2, 3, 4, 5, 6, 7};

  final TextEditingController _name = TextEditingController();
  final TextEditingController _target = TextEditingController(text: '1');
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _daysFocus = FocusNode();
  final FocusNode _targetFocus = FocusNode();
  late final Set<int> _weekdays;
  int? _reminder;

  /// The habit as last saved: null while creating.
  Habit? _habit;
  bool _saving = false;
  bool _busy = false;
  bool _confirmDiscard = false;
  bool _confirmDelete = false;
  bool _changedElsewhere = false;
  bool _daysError = false;
  String? _nameError;
  String? _targetError;
  String? _failure;
  StreamSubscription<CloudSessionSnapshot>? _sessionSubscription;
  StreamSubscription<HabitsState>? _habitsSubscription;

  HabitsStrings get _l10n => widget.stringsResolver(context);

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    _habit = habit;
    _name.text = habit?.name ?? '';
    _weekdays = Set<int>.of(habit?.currentRevision.weekdays ?? _everyDay);
    _reminder = habit?.reminderMinuteOfDay;
    _name.addListener(_changed);
    _target.addListener(_changed);
    widget.handle?.attach(isDirty: _isDirty, requestClose: _requestClose);
    _sessionSubscription = widget.session?.observeSession().listen((snapshot) {
      if (snapshot.status != CloudSessionStatus.signedIn ||
          snapshot.accountId != widget.accountId) {
        if (mounted) widget.onClose();
      }
    });
    _habitsSubscription = widget.cubit.stream.listen(_onHabits);
    if (widget.placement == AppSheetPlacement.panel) {
      // Opened from the keyboard, the page still holds the focus: bring it
      // into the panel so Esc closes it and hands the focus back to the row.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nameFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_sessionSubscription?.cancel());
    unawaited(_habitsSubscription?.cancel());
    _name.dispose();
    _target.dispose();
    _nameFocus.dispose();
    _daysFocus.dispose();
    _targetFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// The habit changed on another device while the sheet was open: say so,
  /// and keep what was typed here.
  void _onHabits(HabitsState state) {
    final current = _habit;
    if (!mounted || current == null || _saving || state is! HabitsReady) {
      // Today's check-in still follows the cubit.
      if (mounted) setState(() {});
      return;
    }
    for (final item in state.today) {
      final latest = item.habit;
      if (latest.id == current.id &&
          latest.accountId == widget.accountId &&
          latest.updatedAt.isAfter(current.updatedAt)) {
        _changedElsewhere = true;
        break;
      }
    }
    setState(() {});
  }

  HabitToday? get _item {
    final state = widget.cubit.state;
    final current = _habit;
    if (state is! HabitsReady || current == null) return null;
    for (final item in state.today) {
      if (item.habit.id == current.id) return item;
    }
    return null;
  }

  String? get _localDate {
    final state = widget.cubit.state;
    return state is HabitsReady ? state.localDate : null;
  }

  /// Whether anything differs from what the habit holds (or, for a new habit,
  /// from the defaults).
  bool _isDirty() {
    final habit = _habit;
    if (_name.text.trim() != (habit?.name ?? '')) return true;
    final savedDays = habit?.currentRevision.weekdays.toSet() ?? _everyDay;
    if (!setEquals(_weekdays, savedDays)) return true;
    if (_reminder != habit?.reminderMinuteOfDay) return true;
    return habit == null && _target.text.trim() != '1';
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

  void _toggleDay(int weekday) => setState(() {
    if (!_weekdays.add(weekday)) _weekdays.remove(weekday);
    _daysError = false;
  });

  int? _parsedTarget() => int.tryParse(_target.text.trim());

  void _stepTarget(int delta) {
    final current = _parsedTarget();
    final next = ((current ?? 0) + delta).clamp(1, kHabitMaxTarget);
    _target.text = '$next';
    _target.selection = TextSelection.collapsed(offset: _target.text.length);
    setState(() => _targetError = null);
  }

  Future<void> _pickReminder() async {
    final minute = _reminder;
    final selected = await showTimePicker(
      context: context,
      initialTime: minute == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      initialEntryMode: TimePickerEntryMode.dialOnly,
    );
    if (selected == null || !mounted) return;
    setState(() => _reminder = selected.hour * 60 + selected.minute);
  }

  /// Checks the fields; false when something is wrong (the errors are shown
  /// and the first wrong field has the focus).
  bool _validate() {
    final l10n = _l10n;
    final creating = _habit == null;
    final nameOk = _name.text.trim().isNotEmpty;
    final daysOk = _weekdays.isNotEmpty;
    final target = _parsedTarget();
    final targetOk =
        !creating ||
        (target != null && target >= 1 && target <= kHabitMaxTarget);
    setState(() {
      _nameError = nameOk ? null : l10n.nameRequired;
      _daysError = !daysOk;
      _targetError = targetOk ? null : l10n.targetInvalid;
    });
    if (nameOk && daysOk && targetOk) return true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!nameOk) {
        _nameFocus.requestFocus();
      } else if (!daysOk) {
        _daysFocus.requestFocus();
      } else {
        _targetFocus.requestFocus();
      }
    });
    return false;
  }

  Future<void> _save() async {
    if (_saving || _busy) return;
    if (!_validate()) return;
    setState(() {
      _saving = true;
      _failure = null;
      _confirmDiscard = false;
    });
    final habit = _habit;
    final result = habit == null
        ? await widget.cubit.createHabit(
            CreateHabitInput(
              name: _name.text,
              weekdays: Set<int>.of(_weekdays),
              reminderMinuteOfDay: _reminder,
              dailyTarget: _parsedTarget()!,
            ),
          )
        : await widget.cubit.editHabit(
            EditHabitInput(
              habitId: habit.id,
              name: _name.text,
              weekdays: Set<int>.of(_weekdays),
              reminderMinuteOfDay: _reminder,
            ),
          );
    if (!mounted) return;
    if (result.failureOrNull == null) {
      widget.onClose();
    } else {
      setState(() {
        _saving = false;
        _failure = _l10n.saveFailed;
      });
    }
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (_busy || _saving) return;
    setState(() => _busy = true);
    await action();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _delete() async {
    final habit = _habit;
    if (habit == null || _busy || _saving) return;
    setState(() => _busy = true);
    final deleted = await widget.actions.delete(habit.id);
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
    final l10n = _l10n;
    final editing = _habit != null;
    return AppSheetFrame(
      sheetKey: kHabitSheetKey,
      closeKey: kHabitSheetCloseKey,
      title: editing ? l10n.edit : l10n.create,
      closeLabel: l10n.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: !_isDirty() && !_saving && !_busy,
      body: _content(context, l10n),
      footer: AppSheetFooter(
        confirmingDiscard: _confirmDiscard,
        discardQuestion: l10n.discardQuestion,
        discardLabel: l10n.discard,
        keepEditingLabel: l10n.keepEditing,
        saveLabel: _saving ? l10n.saving : l10n.save,
        cancelLabel: l10n.cancel,
        onSave: _saving || _busy ? null : _save,
        onCancel: _saving || _busy ? null : widget.onClose,
        onDiscard: widget.onClose,
        onKeepEditing: () => setState(() => _confirmDiscard = false),
        failure: _failure,
        saveKey: kHabitSaveButtonKey,
        cancelKey: kHabitCancelButtonKey,
        discardKey: kHabitDiscardConfirmKey,
        keepEditingKey: kHabitKeepEditingKey,
        failureKey: kHabitSheetFailureKey,
      ),
    );
  }

  Widget _content(BuildContext context, HabitsStrings l10n) {
    final colors = AppColors.of(context);
    final habit = _habit;
    final editing = habit != null;
    final item = _item;
    final localDate = _localDate;
    final order = HabitLabels.weekOrder(context);
    final today = item == null
        ? null
        : HabitTodaySection(
            id: item.habit.id,
            strings: l10n,
            target: item.habit.dailyTarget,
            count: item.day?.count ?? 0,
            done: item.isCompleted,
            due: item.isDue,
            busy: _busy || _saving,
            onAdjust: (delta) =>
                _run(() => widget.actions.adjust(item.habit.id, delta)),
            onReset: () => _run(() => widget.actions.undo(item.habit.id)),
            onCheckIn: () => _run(() => widget.actions.checkIn(item.habit.id)),
          );
    final children = <Widget>[
      if (_changedElsewhere)
        AppCard(
          key: kHabitChangedElsewhereKey,
          tone: AppCardTone.secondary,
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.info, size: AppSizes.iconSm, color: colors.info),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  l10n.changedElsewhere,
                  style: AppTypography.role(
                    AppTextRole.caption,
                    colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (today != null && today.visible) today,
      _nameField(colors, l10n),
      _daysField(l10n, order, editing),
      _targetField(l10n, habit),
      _reminderField(l10n),
      if (item != null && localDate != null)
        HabitHistorySection(
          history: item.history,
          localDate: localDate,
          strings: l10n,
        ),
      if (editing) _deleteBlock(colors, l10n),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s5),
          children[i],
        ],
      ],
    );
  }

  Widget _nameField(AppColors colors, HabitsStrings l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppFieldLabel(l10n.nameLabel, required: true),
      const SizedBox(height: AppSpacing.s2),
      TextField(
        key: kHabitNameFieldKey,
        controller: _name,
        focusNode: _nameFocus,
        autofocus:
            _habit == null || widget.placement != AppSheetPlacement.bottomSheet,
        minLines: 1,
        maxLines: 3,
        textInputAction: TextInputAction.done,
        textDirection: AppTypography.directionFor(
          _name.text,
          Directionality.of(context),
        ),
        style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        decoration: appFilledFieldDecoration(
          colors,
          hint: l10n.namePlaceholder,
          error: _nameError != null,
        ),
        onChanged: (_) {
          if (_nameError != null) setState(() => _nameError = null);
        },
      ),
      if (_nameError != null)
        KeyedSubtree(
          key: kHabitNameValidationKey,
          child: AppFieldError(_nameError!),
        ),
    ],
  );

  Widget _daysField(HabitsStrings l10n, List<int> order, bool editing) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(l10n.daysLabel),
          const SizedBox(height: AppSpacing.s2),
          HabitDayToggles(
            strings: l10n,
            order: order,
            selected: _weekdays,
            error: _daysError,
            firstFocus: _daysFocus,
            onToggle: _toggleDay,
          ),
          if (_daysError)
            KeyedSubtree(
              key: kHabitWeekdayValidationKey,
              child: AppFieldError(l10n.daysRequired),
            ),
          if (editing)
            KeyedSubtree(
              key: kHabitScheduleNoteKey,
              child: AppFieldHelp(l10n.scheduleNote),
            ),
        ],
      );

  Widget _targetField(HabitsStrings l10n, Habit? habit) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppFieldLabel(l10n.targetLabel),
      const SizedBox(height: AppSpacing.s2),
      if (habit == null) ...[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: HabitTargetStepper(
            strings: l10n,
            controller: _target,
            focusNode: _targetFocus,
            error: _targetError != null,
            fieldKey: kHabitDailyTargetKey,
            decreaseKey: kHabitTargetDecreaseKey,
            increaseKey: kHabitTargetIncreaseKey,
            onStep: _stepTarget,
            onChanged: () {
              if (_targetError != null) setState(() => _targetError = null);
            },
          ),
        ),
        if (_targetError != null)
          KeyedSubtree(
            key: kHabitDailyTargetValidationKey,
            child: AppFieldError(_targetError!),
          ),
        AppFieldHelp(l10n.targetHelp),
      ] else ...[
        HabitTargetReadOnly(
          valueKey: kHabitTargetReadOnlyKey,
          text: HabitLabels.perDay(habit.dailyTarget, l10n),
        ),
        AppFieldHelp(l10n.targetFixed),
      ],
    ],
  );

  Widget _reminderField(HabitsStrings l10n) {
    final minute = _reminder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppValueGroup(
          children: [
            AppValueRow(
              key: kHabitReminderButtonKey,
              icon: AppIcons.time,
              label: l10n.reminderLabel,
              value: minute == null
                  ? l10n.reminderNone
                  : l10n.formatTime(minute),
              muted: minute == null,
              onTap: _pickReminder,
              clearLabel: l10n.reminderClear,
              clearKey: kHabitReminderClearKey,
              onClear: minute == null
                  ? null
                  : () => setState(() => _reminder = null),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        HabitInfoNote(noteKey: kHabitReminderNoteKey, text: l10n.reminderNote),
      ],
    );
  }

  Widget _deleteBlock(AppColors colors, HabitsStrings l10n) {
    if (_confirmDelete) {
      return KeyedSubtree(
        key: kHabitSheetDeleteConfirmationKey,
        child: AppInlineConfirmation(
          title: l10n.deleteQuestion,
          body: l10n.deleteBody,
          confirmLabel: l10n.deleteConfirm,
          cancelLabel: l10n.keepAction,
          confirmKey: kHabitSheetDeleteConfirmKey,
          cancelKey: kHabitSheetDeleteCancelKey,
          busy: _busy,
          onConfirm: _delete,
          onCancel: () => setState(() => _confirmDelete = false),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: kHabitSheetDeleteKey,
        onPressed: _busy || _saving
            ? null
            : () => setState(() => _confirmDelete = true),
        icon: const Icon(AppIcons.delete, size: AppSizes.iconMd),
        label: Text(l10n.deleteAction),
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
