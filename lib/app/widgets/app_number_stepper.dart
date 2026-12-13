import 'dart:ui' show SemanticsValidationResult;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

/// A whole number the user nudges with a − and a + button or types into the
/// box between them (Focus' custom lengths, a task's estimated duration).
///
/// The caller owns the [controller] (the digits) and the [focusNode]; the
/// stepper reads and writes the controller and calls [onChanged] after every
/// typed or stepped change. With [firstValue] the box may be empty: + then
/// starts at [firstValue] and − stays off. With [clearLabel] a small ×
/// empties the box again. From [AppSizes.focusCustomLargeTextScale] the
/// buttons go under the box so the number keeps its room.
class AppNumberStepper extends StatelessWidget {
  const AppNumberStepper({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.fieldKey,
    required this.min,
    required this.max,
    required this.minusLabel,
    required this.plusLabel,
    required this.semanticLabel,
    required this.unit,
    required this.onChanged,
    this.step = 1,
    this.autofocus = false,
    this.error = false,
    this.firstValue,
    this.emptyHint,
    this.clearLabel,
    this.clearKey,
    this.minusKey,
    this.plusKey,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Goes on the text field.
  final Key fieldKey;
  final int min;
  final int max;
  final int step;

  /// Spoken names of the − and + buttons.
  final String minusLabel;
  final String plusLabel;

  /// Spoken name of the number field.
  final String semanticLabel;

  /// The short unit written beside the number («دقيقة»).
  final String unit;
  final VoidCallback onChanged;
  final bool autofocus;
  final bool error;

  /// Lets the box be empty: the value the first + press sets.
  final int? firstValue;

  /// Shown in the empty box («—»); the unit is hidden while it shows.
  final String? emptyHint;

  /// Spoken name and key of the × that empties the box; null hides it.
  final String? clearLabel;
  final Key? clearKey;
  final Key? minusKey;
  final Key? plusKey;

  void _set(String text) {
    controller.text = text;
    controller.selection = TextSelection.collapsed(offset: text.length);
    onChanged();
  }

  void _nudge(int delta) {
    final current = int.tryParse(controller.text);
    if (current == null) {
      if (delta > 0 && firstValue != null) _set('$firstValue');
      return;
    }
    final next = delta < 0
        ? (current + delta < min ? min : current + delta)
        : (current + delta > max ? max : current + delta);
    _set('$next');
  }

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(1) >=
        AppSizes.focusCustomLargeTextScale;
    final size = large ? AppSizes.focusNudgeButtonSize : AppSizes.touchTarget;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final current = int.tryParse(controller.text);
        final minusOn = current != null && current > min;
        final plusOn = current == null ? firstValue != null : current < max;
        final minus = FocusTraversalOrder(
          order: const NumericFocusOrder(1),
          child: _StepButton(
            key: minusKey,
            label: minusLabel,
            icon: AppIcons.minus,
            size: size,
            large: large,
            onTap: minusOn ? () => _nudge(-step) : null,
          ),
        );
        final plus = FocusTraversalOrder(
          order: const NumericFocusOrder(3),
          child: _StepButton(
            key: plusKey,
            label: plusLabel,
            icon: AppIcons.add,
            size: size,
            large: large,
            onTap: plusOn ? () => _nudge(step) : null,
          ),
        );
        final value = FocusTraversalOrder(
          order: const NumericFocusOrder(2),
          child: _ValueBox(
            fieldKey: fieldKey,
            semanticLabel: semanticLabel,
            unit: unit,
            emptyHint: emptyHint,
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            height: size,
            error: error,
            onChanged: onChanged,
          ),
        );
        final clear = clearLabel != null && controller.text.isNotEmpty
            ? IconButton(
                key: clearKey,
                tooltip: clearLabel,
                onPressed: () => _set(''),
                constraints: const BoxConstraints(
                  minWidth: AppSizes.touchTarget,
                  minHeight: AppSizes.touchTarget,
                ),
                icon: Icon(
                  AppIcons.close,
                  size: AppSizes.iconMd,
                  color: AppColors.of(context).textSecondary,
                ),
              )
            : null;
        return FocusTraversalGroup(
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
                        ?clear,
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
                    ?clear,
                  ],
                ),
        );
      },
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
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
    required this.emptyHint,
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
  final String? emptyHint;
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
    final showHint = emptyHint != null && controller.text.isEmpty;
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
                decoration: InputDecoration(
                  isCollapsed: true,
                  counterText: '',
                  hintText: emptyHint,
                  hintStyle: numberStyle.copyWith(color: colors.textMuted),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.s3,
                  ),
                ),
              ),
            ),
          ),
          if (!showHint)
            Text(
              unit,
              style: AppTypography.role(
                AppTextRole.label,
                colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
