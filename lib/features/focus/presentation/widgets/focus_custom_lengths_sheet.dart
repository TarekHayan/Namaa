import 'dart:ui' show SemanticsRole, SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

import '../../domain/focus_lengths.dart';
import '../../domain/focus_mode.dart';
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

class _FocusCustomLengthsSheet extends StatefulWidget {
  const _FocusCustomLengthsSheet({
    required this.cubit,
    required this.strings,
    required this.onClose,
  });

  final FocusCubit cubit;
  final FocusStrings strings;
  final VoidCallback onClose;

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
  static const _fieldKeys = [
    kFocusCustomFocusFieldKey,
    kFocusCustomShortFieldKey,
    kFocusCustomLongFieldKey,
  ];

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _nodes;

  /// Whether the row's field has lost focus once; an empty value only shows
  /// its error after that, so clearing and retyping does not flash it.
  final List<bool> _blurred = [false, false, false];

  @override
  void initState() {
    super.initState();
    final lengths = widget.cubit.state.timer.lengths;
    _controllers = [
      for (final mode in _modes)
        TextEditingController(text: '${lengths.minutesFor(mode)}'),
    ];
    _nodes = [
      for (var i = 0; i < _modes.length; i++)
        FocusNode()..addListener(() => _onFocusChange(i)),
    ];
  }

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

  bool _inRange(int? minutes) =>
      minutes != null &&
      minutes >= kFocusMinMinutes &&
      minutes <= kFocusMaxMinutes;

  bool _showsError(int row) {
    if (_controllers[row].text.isEmpty) return _blurred[row];
    return !_inRange(_minutes(row));
  }

  bool get _allValid => [
    for (var i = 0; i < _modes.length; i++) i,
  ].every((row) => _inRange(_minutes(row)));

  void _step(int row, int delta) {
    final minutes = _minutes(row);
    if (minutes == null) return;
    final next = minutes + delta;
    setState(() {
      _controllers[row].text = '$next';
      _controllers[row].selection = TextSelection.collapsed(
        offset: _controllers[row].text.length,
      );
    });
  }

  void _save() {
    if (!_allValid) return;
    widget.cubit.setCustomLengths(
      FocusLengths(
        focusMinutes: _minutes(0)!,
        shortBreakMinutes: _minutes(1)!,
        longBreakMinutes: _minutes(2)!,
      ),
    );
    widget.onClose();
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
    final large =
        MediaQuery.textScalerOf(context).scale(1) >=
        AppSizes.focusCustomLargeTextScale;

    return AppSheetPanel(
      fullyRounded: !phone,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SizedBox(
            width: double.infinity,
            child: AppSheetFrame(
              sheetKey: kFocusCustomSheetKey,
              title: strings.customTitle,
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
                    strings.customLead,
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textSecondary,
                    ),
                  ),
                  for (var row = 0; row < _modes.length; row++) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _LengthRow(
                      key: ValueKey('focus_custom_row_$row'),
                      fieldKey: _fieldKeys[row],
                      mode: _modes[row],
                      strings: strings,
                      controller: _controllers[row],
                      focusNode: _nodes[row],
                      autofocus: row == 0,
                      large: large,
                      minutes: _minutes(row),
                      showError: _showsError(row),
                      onChanged: () => setState(() {}),
                      onStep: (delta) => _step(row, delta),
                    ),
                  ],
                  _StopNote(cubit: widget.cubit, strings: strings),
                ],
              ),
              footer: _Footer(
                strings: strings,
                canSave: _allValid,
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

class _LengthRow extends StatelessWidget {
  const _LengthRow({
    super.key,
    required this.fieldKey,
    required this.mode,
    required this.strings,
    required this.controller,
    required this.focusNode,
    required this.autofocus,
    required this.large,
    required this.minutes,
    required this.showError,
    required this.onChanged,
    required this.onStep,
  });

  final Key fieldKey;
  final FocusMode mode;
  final FocusStrings strings;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool autofocus;
  final bool large;
  final int? minutes;
  final bool showError;
  final VoidCallback onChanged;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final name = strings.modeName(mode);
    final valid =
        minutes != null &&
        minutes! >= kFocusMinMinutes &&
        minutes! <= kFocusMaxMinutes;
    final size = large ? AppSizes.focusNudgeButtonSize : AppSizes.touchTarget;
    final minusOn = minutes != null && minutes! > kFocusMinMinutes;
    final plusOn = minutes != null && minutes! < kFocusMaxMinutes;

    final minus = FocusTraversalOrder(
      order: const NumericFocusOrder(1),
      child: _StepButton(
        label: strings.customMinus(mode),
        icon: AppIcons.minus,
        size: size,
        large: large,
        onTap: minusOn ? () => onStep(-1) : null,
      ),
    );
    final plus = FocusTraversalOrder(
      order: const NumericFocusOrder(3),
      child: _StepButton(
        label: strings.customPlus(mode),
        icon: AppIcons.add,
        size: size,
        large: large,
        onTap: plusOn ? () => onStep(1) : null,
      ),
    );
    final value = FocusTraversalOrder(
      order: const NumericFocusOrder(2),
      child: _ValueBox(
        fieldKey: fieldKey,
        semanticLabel: valid
            ? strings.customFieldSemantics(mode, minutes!)
            : name,
        unit: strings.customUnit,
        controller: controller,
        focusNode: focusNode,
        autofocus: autofocus,
        height: size,
        error: showError,
        onChanged: onChanged,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.s2),
        FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    value,
                    const SizedBox(height: AppSpacing.s2),
                    Row(
                      children: [
                        Expanded(child: minus),
                        const SizedBox(width: AppSpacing.s2),
                        Expanded(child: plus),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    minus,
                    const SizedBox(width: AppSpacing.s2),
                    Expanded(child: value),
                    const SizedBox(width: AppSpacing.s2),
                    plus,
                  ],
                ),
        ),
        if (showError) ...[
          const SizedBox(height: AppSpacing.s2),
          Semantics(
            role: SemanticsRole.alert,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s1 / 2),
                  child: Icon(
                    AppIcons.alert,
                    size: AppSizes.focusCustomNoteIcon,
                    color: colors.errorText,
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                Expanded(
                  child: Text(
                    strings.customRangeError,
                    style: AppTypography.role(
                      AppTextRole.labelStrong,
                      colors.errorText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.icon,
    required this.size,
    required this.large,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final double size;
  final bool large;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onTap != null;
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadii.mdAll,
      side: BorderSide(color: enabled ? colors.borderStrong : colors.border),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.surfaceSecondary,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          child: SizedBox(
            width: large ? double.infinity : size,
            height: size,
            child: Center(
              child: Icon(
                icon,
                size: large
                    ? AppSizes.focusCustomStepIconLarge
                    : AppSizes.focusCustomStepIcon,
                color: enabled ? colors.textPrimary : colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ValueBox extends StatelessWidget {
  const _ValueBox({
    required this.fieldKey,
    required this.semanticLabel,
    required this.unit,
    required this.controller,
    required this.focusNode,
    required this.autofocus,
    required this.height,
    required this.error,
    required this.onChanged,
  });

  final Key fieldKey;
  final String semanticLabel;
  final String unit;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool autofocus;
  final double height;
  final bool error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final numberStyle = AppTypography.role(
      AppTextRole.bodyStrong,
      colors.textPrimary,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final focused = focusNode.hasFocus;
    return Container(
      constraints: BoxConstraints(
        minHeight: height,
        minWidth: AppSizes.focusCustomValueBasis,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.mdAll,
        border: Border.all(
          color: error ? colors.error : colors.borderStrong,
          width: error ? AppSizes.outline : 1,
        ),
        boxShadow: focused
            ? [
                BoxShadow(color: colors.surface, spreadRadius: 2),
                BoxShadow(color: colors.primary, spreadRadius: 4),
              ]
            : null,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s2,
        children: [
          SizedBox(
            width: AppSizes.focusCustomInputWidth * scale.clamp(1, 2),
            child: Semantics(
              label: semanticLabel,
              textField: true,
              validationResult: error
                  ? SemanticsValidationResult.invalid
                  : SemanticsValidationResult.none,
              excludeSemantics: true,
              child: TextField(
                key: fieldKey,
                controller: controller,
                focusNode: focusNode,
                autofocus: autofocus,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                maxLength: 3,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: numberStyle,
                cursorColor: colors.primary,
                onChanged: (_) => onChanged(),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.s3),
                ),
              ),
            ),
          ),
          Text(
            unit,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
        ],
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
