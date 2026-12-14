import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/presentation/habit_actions.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_state.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_history_section.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_sheet_parts.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_streak_badge.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_today_section.dart';

const Key kHabitSheetKey = Key('habit_sheet');
const Key kHabitSheetCloseKey = Key('habit_sheet_close');
const Key kHabitNameFieldKey = Key('habit_name_field');
const Key kHabitNameValidationKey = Key('habit_name_validation');
const Key kHabitWeekdayValidationKey = Key('habit_weekday_validation');
const Key kHabitScheduleNoteKey = Key('habit_schedule_note');
const Key kHabitDailyTargetKey = Key('habit_daily_target');
const Key kHabitDailyTargetValidationKey = Key('habit_daily_target_validation');
const Key kHabitTargetDecreaseTenKey = Key('habit_target_decrease_ten');
const Key kHabitTargetDecreaseKey = Key('habit_target_decrease');
const Key kHabitTargetIncreaseKey = Key('habit_target_increase');
const Key kHabitTargetIncreaseTenKey = Key('habit_target_increase_ten');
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

/// The one form for creating and editing a habit (Direction A):
/// edit summary header (when editing), «اسم العادة», «أيام التكرار» starting on
/// Saturday, «الهدف اليومي» (−10 − number + +10 when creating, read-only after),
/// «وقت التذكير» with dial time picker, «اليوم», «السجل والسلسلة» with 5-week
/// square calendar, and delete confirmation inside the bottom bar.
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
      setState(() {
        _confirmDelete = false;
        _confirmDiscard = true;
      });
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
      footer: _footer(context, l10n, editing),
    );
  }

  Widget _footer(BuildContext context, HabitsStrings l10n, bool editing) {
    final colors = AppColors.of(context);
    final Widget actions;
    if (_confirmDiscard) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.discardQuestion,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          AppButtonPair(
            primary: AppButton(
              key: kHabitDiscardConfirmKey,
              label: l10n.discard,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              onPressed: widget.onClose,
            ),
            secondary: AppButton(
              key: kHabitKeepEditingKey,
              label: l10n.keepEditing,
              look: AppButtonLook.refined,
              onPressed: () => setState(() => _confirmDiscard = false),
            ),
          ),
        ],
      );
    } else if (editing && _confirmDelete) {
      actions = KeyedSubtree(
        key: kHabitSheetDeleteConfirmationKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.deleteConfirmPrompt,
                style: AppTypography.role(
                  AppTextRole.bodyStrong,
                  colors.errorText,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            AppButtonPair(
              primary: AppButton(
                key: kHabitSheetDeleteConfirmKey,
                label: l10n.deleteConfirm,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.danger,
                loading: _busy,
                tuning: const AppButtonTuning(radius: AppRadii.lg),
                onPressed: _busy ? null : _delete,
              ),
              secondary: AppButton(
                key: kHabitSheetDeleteCancelKey,
                label: l10n.keepAction,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
                tuning: const AppButtonTuning(radius: AppRadii.lg),
                onPressed: _busy
                    ? null
                    : () => setState(() => _confirmDelete = false),
              ),
            ),
          ],
        ),
      );
    } else if (editing) {
      final scaledText = MediaQuery.textScalerOf(context).scale(16) >= 24;
      final saveButton = AppButton(
        key: kHabitSaveButtonKey,
        label: _saving ? l10n.saving : l10n.save,
        look: AppButtonLook.refined,
        expanded: true,
        tuning: const AppButtonTuning(radius: AppRadii.lg),
        onPressed: _saving || _busy ? null : _save,
      );
      final deleteButton = AppButton(
        key: kHabitSheetDeleteKey,
        label: l10n.deleteAction,
        icon: AppIcons.delete,
        look: AppButtonLook.refined,
        variant: AppButtonVariant.secondary,
        fill: colors.errorSoft,
        color: colors.errorText,
        tuning: const AppButtonTuning(
          radius: AppRadii.lg,
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        ),
        onPressed: _saving || _busy
            ? null
            : () => setState(() => _confirmDelete = true),
      );
      actions = LayoutBuilder(
        builder: (context, constraints) {
          final stack =
              scaledText || constraints.maxWidth < AppLayout.habitCompactWidth;
          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                saveButton,
                const SizedBox(height: AppSpacing.s2),
                deleteButton,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: saveButton),
              const SizedBox(width: AppSpacing.s2),
              deleteButton,
            ],
          );
        },
      );
    } else {
      actions = AppButtonPair(
        primary: AppButton(
          key: kHabitSaveButtonKey,
          label: _saving ? l10n.saving : l10n.save,
          look: AppButtonLook.refined,
          tuning: const AppButtonTuning(radius: AppRadii.lg),
          onPressed: _saving || _busy ? null : _save,
        ),
        secondary: AppButton(
          key: kHabitCancelButtonKey,
          label: l10n.cancel,
          look: AppButtonLook.refined,
          variant: AppButtonVariant.secondary,
          tuning: const AppButtonTuning(radius: AppRadii.lg),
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
                key: kHabitSheetFailureKey,
                text: _failure!,
                tone: AppNoticeTone.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(BuildContext context, HabitsStrings l10n) {
    final colors = AppColors.of(context);
    final habit = _habit;
    final editing = habit != null;
    final item = _item;
    final localDate = _localDate;
    final order = habitWeekOrder(DateTime.saturday);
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
      if (editing && item != null) _summaryHeader(context, colors, l10n, item),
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
      _nameField(colors, l10n),
      _daysField(l10n, order, editing),
      _targetField(l10n, habit),
      _reminderField(colors, l10n),
      if (today != null && today.visible) today,
      if (item != null && localDate != null)
        HabitHistorySection(
          history: item.history,
          localDate: localDate,
          strings: l10n,
        ),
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

  Widget _summaryHeader(
    BuildContext context,
    AppColors colors,
    HabitsStrings l10n,
    HabitToday item,
  ) {
    final habit = item.habit;
    final target = habit.dailyTarget;
    final count = item.day?.count ?? 0;
    final done = item.isCompleted;
    final progress = done
        ? 1.0
        : target > 1
        ? (count / target).clamp(0.0, 1.0)
        : 0.0;

    final Widget inner;
    if (done) {
      inner = Container(
        margin: const EdgeInsets.all(AppSizes.habitCardRingFillInset),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary,
        ),
        alignment: Alignment.center,
        child: Icon(
          AppIcons.check,
          size: AppSizes.habitCardRingCheck,
          color: colors.onAccentStrong,
        ),
      );
    } else if (target <= 1) {
      inner = Center(
        child: Icon(
          AppIcons.check,
          size: AppSizes.habitCardRingCheck,
          color: colors.textMuted.withValues(alpha: 0.5),
        ),
      );
    } else {
      inner = Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$count',
                    style: AppTypography.fixed(
                      AppSizes.habitCardCounterCountSize,
                      FontWeight.w700,
                      colors.textPrimary,
                      height: 1.05,
                    ),
                  ),
                  Text(
                    '$target',
                    style: AppTypography.fixed(
                      AppSizes.habitCardCounterTargetSize,
                      FontWeight.w500,
                      colors.textMuted,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        ExcludeSemantics(
          child: AppProgressRing(
            size: AppSizes.habitSheetSummaryRing,
            strokeWidth: AppSizes.habitSheetSummaryRingStroke,
            strokeCap: StrokeCap.round,
            progress: progress,
            child: inner,
          ),
        ),
        const SizedBox(width: AppSpacing.s3 + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                habit.name,
                textDirection: AppTypography.directionFor(
                  habit.name,
                  Directionality.of(context),
                ),
                style: AppTypography.fixed(
                  AppSizes.habitSheetSummaryNameSize,
                  FontWeight.w700,
                  colors.textPrimary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.s1 + 2),
              HabitStreakBadge(
                streak: item.currentStreak,
                strings: l10n,
                outerGapColor: colors.surface,
              ),
            ],
          ),
        ),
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
        HabitTargetStepper(
          strings: l10n,
          controller: _target,
          focusNode: _targetFocus,
          error: _targetError != null,
          fieldKey: kHabitDailyTargetKey,
          decreaseTenKey: kHabitTargetDecreaseTenKey,
          decreaseKey: kHabitTargetDecreaseKey,
          increaseKey: kHabitTargetIncreaseKey,
          increaseTenKey: kHabitTargetIncreaseTenKey,
          onStep: _stepTarget,
          onChanged: () {
            if (_targetError != null) setState(() => _targetError = null);
          },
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

  Widget _reminderField(AppColors colors, HabitsStrings l10n) {
    final minute = _reminder;
    final hasValue = minute != null;
    final valueText = hasValue ? l10n.formatTime(minute) : l10n.reminderNone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppFieldLabel(l10n.reminderLabel),
        const SizedBox(height: AppSpacing.s2),
        Container(
          constraints: const BoxConstraints(minHeight: AppSizes.buttonMedium),
          decoration: BoxDecoration(
            color: colors.surfaceSecondary,
            borderRadius: AppRadii.mdLgAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: '${l10n.reminderLabel}: $valueText',
                  child: InkWell(
                    key: kHabitReminderButtonKey,
                    onTap: _pickReminder,
                    borderRadius: AppRadii.mdLgAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.buttonMedium,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s4,
                          vertical: AppSpacing.s2,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              AppIcons.reminder,
                              size: AppSizes.iconSm,
                              color: hasValue
                                  ? colors.accentText
                                  : colors.textMuted,
                            ),
                            const SizedBox(width: AppSpacing.s2 + 2),
                            Expanded(
                              child: Text(
                                valueText,
                                style: AppTypography.fixed(
                                  AppSizes.habitTodayTextSize,
                                  FontWeight.w500,
                                  hasValue
                                      ? colors.textPrimary
                                      : colors.textMuted,
                                  height: 1.4,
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
              if (hasValue)
                IconButton(
                  key: kHabitReminderClearKey,
                  tooltip: l10n.reminderClear,
                  onPressed: () => setState(() => _reminder = null),
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.touchTarget,
                    minHeight: AppSizes.touchTarget,
                  ),
                  icon: Icon(
                    AppIcons.close,
                    size: AppSizes.iconSm,
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        HabitInfoNote(noteKey: kHabitReminderNoteKey, text: l10n.reminderNote),
      ],
    );
  }
}
