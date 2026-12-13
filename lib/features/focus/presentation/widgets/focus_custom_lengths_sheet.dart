import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/app/widgets/app_stepper_row.dart';

import '../../application/focus_tasks_port.dart';
import '../../domain/focus_lengths.dart';
import '../../domain/focus_mode.dart';
import '../../domain/focus_task_plan.dart';
import '../../domain/focus_timer.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import '../focus_strings.dart';

const Key kFocusCustomSheetKey = Key('focus_custom_sheet');
const Key kFocusCustomFocusFieldKey = Key('focus_custom_focus_field');
const Key kFocusCustomShortFieldKey = Key('focus_custom_short_field');
const Key kFocusCustomLongFieldKey = Key('focus_custom_long_field');
const Key kFocusCustomSaveKey = Key('focus_custom_save');
const Key kFocusCustomCancelKey = Key('focus_custom_cancel');
const Key kFocusPlanSheetKey = Key('focus_plan_sheet');
const Key kFocusPlanFocusFieldKey = Key('focus_plan_focus_field');
const Key kFocusPlanShortFieldKey = Key('focus_plan_short_field');
const Key kFocusPlanLongFieldKey = Key('focus_plan_long_field');
const Key kFocusPlanEveryFieldKey = Key('focus_plan_every_field');

/// «استراحة طويلة بعد كل N جلسات» is chosen from 2 to 8 (the same range the
/// task sheet offers).
const int kFocusPlanEveryMin = 2;
const int kFocusPlanEveryMax = 8;

/// Opens the custom-lengths sheet (bottom sheet on phones, 480 px centered
/// dialog from [AppLayout.wideBreakpoint]) filled with the timer's current
/// lengths. «حفظ» calls [FocusCubit.setCustomLengths] once and closes; every
/// other way out changes nothing.
Future<void> showFocusCustomLengthsSheet(
  BuildContext context, {
  required FocusCubit cubit,
  required FocusStrings strings,
}) => showAppAdaptiveSheet<void>(
  context,
  dialogMaxWidth: AppLayout.pickerDialogWidth,
  (sheetContext) => _FocusCustomLengthsSheet(
    cubit: cubit,
    strings: strings,
    onClose: () => Navigator.of(sheetContext).pop(),
  ),
);

/// Opens the same sheet pointed at [task]: its four focus-setup numbers
/// (focus, short break, long break, a long break after every N sessions).
/// «حفظ» saves them to the task through Tasks and closes; a refusal keeps the
/// sheet open.
Future<void> showFocusTaskPlanSheet(
  BuildContext context, {
  required FocusCubit cubit,
  required FocusStrings strings,
  required FocusTaskOption task,
}) => showAppAdaptiveSheet<void>(
  context,
  dialogMaxWidth: AppLayout.pickerDialogWidth,
  (sheetContext) => _FocusCustomLengthsSheet(
    cubit: cubit,
    strings: strings,
    task: task,
    onClose: () => Navigator.of(sheetContext).pop(),
  ),
);

class _FocusCustomLengthsSheet extends StatefulWidget {
  const _FocusCustomLengthsSheet({
    required this.cubit,
    required this.strings,
    required this.onClose,
    this.task,
  });

  final FocusCubit cubit;
  final FocusStrings strings;
  final VoidCallback onClose;

  /// Non-null: the sheet edits this task's focus setup (four rows) instead of
  /// the timer's custom lengths (three rows).
  final FocusTaskOption? task;

  @override
  State<_FocusCustomLengthsSheet> createState() =>
      _FocusCustomLengthsSheetState();
}

class _FocusCustomLengthsSheetState extends State<_FocusCustomLengthsSheet> {
  static const _modes = [
    FocusMode.focus,
    FocusMode.shortBreak,
    FocusMode.longBreak,
  ];
  static const _customKeys = [
    kFocusCustomFocusFieldKey,
    kFocusCustomShortFieldKey,
    kFocusCustomLongFieldKey,
  ];
  static const _planKeys = [
    kFocusPlanFocusFieldKey,
    kFocusPlanShortFieldKey,
    kFocusPlanLongFieldKey,
    kFocusPlanEveryFieldKey,
  ];

  late final int _rows;
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _nodes;
  late final List<bool> _blurred;
  bool _saving = false;

  bool get _planMode => widget.task != null;

  /// The longest focus session that may be set: the 180 minute limit, and for
  /// a linked task its estimated duration (2026-12-13).
  late final int _focusMax;

  @override
  void initState() {
    super.initState();
    final state = widget.cubit.state;
    final cap = _planMode
        ? widget.task!.estimatedMinutes
        : state.linkedDurationMinutes;
    _focusMax = cap == null || cap < 1 || cap > kFocusMaxMinutes
        ? kFocusMaxMinutes
        : cap;
    _rows = _planMode ? 4 : 3;
    final lengths = state.timer.lengths;
    final plan = widget.task?.focusPlan;
    final values = _planMode
        ? [
            plan?.focusMinutes ?? lengths.focusMinutes,
            plan?.shortBreakMinutes ?? lengths.shortBreakMinutes,
            plan?.longBreakMinutes ?? lengths.longBreakMinutes,
            plan?.longBreakEvery ?? 4,
          ]
        : [
            lengths.focusMinutes,
            lengths.shortBreakMinutes,
            lengths.longBreakMinutes,
          ];
    if (values[0] > _focusMax) values[0] = _focusMax;
    _controllers = [
      for (final value in values) TextEditingController(text: '$value'),
    ];
    _nodes = [
      for (var i = 0; i < _rows; i++)
        FocusNode()..addListener(() => _onFocusChange(i)),
    ];
    _blurred = List<bool>.filled(_rows, false);
  }

  /// Whether the row's field has lost focus once; an empty value only shows
  /// its error after that, so clearing and retyping does not flash it.
  void _onFocusChange(int row) {
    if (!_nodes[row].hasFocus && !_blurred[row]) {
      setState(() => _blurred[row] = true);
    } else if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  int? _minutes(int row) => int.tryParse(_controllers[row].text);

  (int, int) _range(int row) {
    if (row == 3) {
      return (kFocusPlanEveryMin, kFocusPlanEveryMax);
    }
    return (kFocusMinMinutes, row == 0 ? _focusMax : kFocusMaxMinutes);
  }

  bool _inRange(int row) {
    final minutes = _minutes(row);
    final (low, high) = _range(row);
    return minutes != null && minutes >= low && minutes <= high;
  }

  bool _showsError(int row) {
    if (_controllers[row].text.isEmpty) return _blurred[row];
    return !_inRange(row);
  }

  bool get _allValid => [for (var i = 0; i < _rows; i++) i].every(_inRange);

  String _rangeError(int row) {
    if (row == 3) return widget.strings.planEveryRangeError;
    if (row == 0 && _focusMax < kFocusMaxMinutes) {
      return widget.strings.planFocusRangeError(_focusMax);
    }
    return widget.strings.customRangeError;
  }

  Future<void> _save() async {
    if (!_allValid || _saving) return;
    final task = widget.task;
    if (task == null) {
      unawaited(
        widget.cubit.setCustomLengths(
          FocusLengths(
            focusMinutes: _minutes(0)!,
            shortBreakMinutes: _minutes(1)!,
            longBreakMinutes: _minutes(2)!,
          ),
        ),
      );
      widget.onClose();
      return;
    }
    setState(() => _saving = true);
    final saved = await widget.cubit.saveTaskPlan(
      task.id,
      FocusTaskPlan(
        focusMinutes: _minutes(0)!,
        shortBreakMinutes: _minutes(1)!,
        longBreakMinutes: _minutes(2)!,
        longBreakEvery: _minutes(3)!,
      ),
    );
    if (!mounted) return;
    if (saved) {
      widget.onClose();
    } else {
      setState(() => _saving = false);
    }
  }

  Widget _row(int row) {
    final strings = widget.strings;
    final (low, high) = _range(row);
    final minutes = _minutes(row);
    final valid = _inRange(row);
    if (row == 3) {
      return AppStepperRow(
        key: const ValueKey('focus_plan_row_3'),
        label: strings.planEvery,
        fieldKey: _planKeys[3],
        controller: _controllers[3],
        focusNode: _nodes[3],
        min: low,
        max: high,
        minusLabel: strings.planEveryMinus,
        plusLabel: strings.planEveryPlus,
        semanticLabel: valid
            ? strings.planEverySemantics(minutes!)
            : strings.planEvery,
        unit: '',
        error: _showsError(row),
        errorText: _rangeError(row),
        onChanged: () => setState(() {}),
      );
    }
    final mode = _modes[row];
    final name = strings.modeName(mode);
    return AppStepperRow(
      key: ValueKey('focus_custom_row_$row'),
      label: name,
      fieldKey: _planMode ? _planKeys[row] : _customKeys[row],
      controller: _controllers[row],
      focusNode: _nodes[row],
      autofocus: row == 0,
      min: low,
      max: high,
      minusLabel: strings.customMinus(mode),
      plusLabel: strings.customPlus(mode),
      semanticLabel: valid
          ? strings.customFieldSemantics(mode, minutes!)
          : name,
      unit: strings.customUnit,
      error: _showsError(row),
      errorText: _rangeError(row),
      onChanged: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final colors = AppColors.of(context);
    final phone = !AppLayout.isWide(context);
    final placement = phone
        ? AppSheetPlacement.bottomSheet
        : AppSheetPlacement.dialog;
    final maxHeight =
        MediaQuery.sizeOf(context).height *
        (phone
            ? AppLayout.pickerPhoneMaxHeightFactor
            : AppLayout.pickerDialogMaxHeightFactor);

    return AppSheetPanel(
      fullyRounded: !phone,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SizedBox(
            width: double.infinity,
            child: AppSheetFrame(
              sheetKey: _planMode ? kFocusPlanSheetKey : kFocusCustomSheetKey,
              title: _planMode ? strings.planTitle : strings.customTitle,
              closeLabel: strings.close,
              placement: placement,
              onRequestClose: widget.onClose,
              canPop: true,
              sizeToContent: true,
              bodyPadding: const EdgeInsets.fromLTRB(
                AppSpacing.s5,
                0,
                AppSpacing.s5,
                AppSpacing.s4,
              ),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _planMode ? strings.planLead : strings.customLead,
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textSecondary,
                    ),
                  ),
                  for (var row = 0; row < _rows; row++) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _row(row),
                  ],
                  if (!_planMode)
                    _StopNote(cubit: widget.cubit, strings: strings),
                ],
              ),
              footer: _Footer(
                strings: strings,
                canSave: _allValid && !_saving,
                onSave: _save,
                onCancel: widget.onClose,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.strings,
    required this.canSave,
    required this.onSave,
    required this.onCancel,
  });

  final FocusStrings strings;
  final bool canSave;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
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
          AppButtonPair(
            primary: canSave
                ? AppButton(
                    key: kFocusCustomSaveKey,
                    label: strings.customSave,
                    look: AppButtonLook.refined,
                    onPressed: onSave,
                  )
                : _DisabledSave(
                    key: kFocusCustomSaveKey,
                    label: strings.customSave,
                  ),
            secondary: AppButton(
              key: kFocusCustomCancelKey,
              label: strings.customCancel,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              onPressed: onCancel,
            ),
          ),
        ],
      ),
    );
  }
}

/// The quiet «the current timer will stop» line, at the end of the scrolling
/// body (directly above the fixed buttons), only while a timer runs or is
/// paused.
class _StopNote extends StatelessWidget {
  const _StopNote({required this.cubit, required this.strings});

  final FocusCubit cubit;
  final FocusStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return BlocBuilder<FocusCubit, FocusState>(
      bloc: cubit,
      buildWhen: (a, b) => a.timer.status != b.timer.status,
      builder: (context, state) {
        final active =
            state.timer.status == FocusTimerStatus.running ||
            state.timer.status == FocusTimerStatus.paused;
        if (!active) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s4),
          child: Semantics(
            container: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1 / 2),
                  child: Icon(
                    AppIcons.info,
                    size: AppSizes.focusCustomNoteIcon,
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: Text(
                    strings.customStopNote,
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The disabled «حفظ»: the board's own colors (tertiary surface fill, secondary
/// text), which the shared button's disabled look does not give.
class _DisabledSave extends StatelessWidget {
  const _DisabledSave({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      enabled: false,
      label: label,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.surfaceTertiary,
          borderRadius: AppRadii.mdAll,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.role(
            AppTextRole.bodyStrong,
            colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
