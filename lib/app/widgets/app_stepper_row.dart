import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_number_stepper.dart';

/// One labeled [AppNumberStepper] as the Focus lengths sheet lays it out: the
/// [label] on top, the stepper under it and, while [error] is true and
/// [errorText] is set, the range error with its alert icon under that.
///
/// The caller owns the [controller] and [focusNode], as with the stepper.
class AppStepperRow extends StatelessWidget {
  const AppStepperRow({
    super.key,
    required this.label,
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    required this.min,
    required this.max,
    required this.minusLabel,
    required this.plusLabel,
    required this.semanticLabel,
    required this.unit,
    required this.onChanged,
    this.autofocus = false,
    this.error = false,
    this.errorText,
  });

  final String label;

  /// Goes on the stepper's text field.
  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final int min;
  final int max;
  final String minusLabel;
  final String plusLabel;
  final String semanticLabel;
  final String unit;
  final VoidCallback onChanged;
  final bool autofocus;
  final bool error;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.s2),
        AppNumberStepper(
          fieldKey: fieldKey,
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          min: min,
          max: max,
          minusLabel: minusLabel,
          plusLabel: plusLabel,
          semanticLabel: semanticLabel,
          unit: unit,
          error: error,
          onChanged: onChanged,
        ),
        if (error && errorText != null) ...[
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
                    errorText!,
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
