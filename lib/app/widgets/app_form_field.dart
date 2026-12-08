import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_notice.dart';

/// A form field with its label above it.
class AppLabeledField extends StatelessWidget {
  const AppLabeledField({super.key, required this.label, required this.field});

  final String label;
  final Widget field;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: AppTypography.role(
          AppTextRole.labelStrong,
          AppColors.of(context).textPrimary,
        ),
      ),
      const SizedBox(height: 8),
      field,
    ],
  );
}

/// The shared input look for a text field with a character counter: a filled
/// field with 16 px corners, a hairline border that becomes a 1.5 px primary
/// border while focused and a 1.5 px error border when invalid, the error
/// (with its icon) under the start side and the counter, always left to
/// right, under the end side. Callers pass the translated texts and counter.
InputDecoration appCountedFieldDecoration(
  AppColors colors, {
  required String counterText,
  required Key counterKey,
  required bool counterError,
  String? errorText,
  String? helperText,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: AppRadii.lgAll,
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    filled: true,
    fillColor: colors.surfaceSecondary,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border(colors.border, 1),
    enabledBorder: border(colors.border, 1),
    focusedBorder: border(colors.primary, 1.5),
    errorBorder: border(colors.error, 1.5),
    focusedErrorBorder: border(colors.error, 1.5),
    error: errorText == null
        ? null
        : AppInlineNote(text: errorText, tone: AppNoticeTone.error),
    helper: helperText == null
        ? null
        : Text(
            helperText,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
    helperMaxLines: 3,
    counter: Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        counterText,
        key: counterKey,
        style: AppTypography.role(
          AppTextRole.label,
          counterError ? colors.errorText : colors.textSecondary,
        ),
      ),
    ),
  );
}

/// The filled input look of a form sheet: the secondary surface, a hairline
/// border, a thick accent border while focused and a thick error border when
/// the field is wrong.
InputDecoration appFilledFieldDecoration(
  AppColors colors, {
  String? hint,
  bool error = false,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: AppRadii.mdAll,
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    filled: true,
    fillColor: colors.surfaceSecondary,
    hintText: hint,
    hintStyle: AppTypography.role(AppTextRole.body, colors.textMuted),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.s4,
      vertical: AppSpacing.s3,
    ),
    border: border(
      error ? colors.error : colors.border,
      error ? AppSizes.outline : 1,
    ),
    enabledBorder: border(
      error ? colors.error : colors.border,
      error ? AppSizes.outline : 1,
    ),
    focusedBorder: border(error ? colors.error : colors.primary, 2),
  );
}

/// A field's label above it, with a required mark when [required].
class AppFieldLabel extends StatelessWidget {
  const AppFieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Text.rich(
      TextSpan(
        text: text,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: colors.errorText),
            ),
        ],
      ),
      style: AppTypography.role(AppTextRole.labelStrong, colors.textPrimary),
    );
  }
}

/// A rejected input's message under its field.
class AppFieldError extends StatelessWidget {
  const AppFieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2),
    child: AppInlineNote(text: text, tone: AppNoticeTone.error),
  );
}

/// A quiet help line under a field.
class AppFieldHelp extends StatelessWidget {
  const AppFieldHelp(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s2),
    child: Text(
      text,
      style: AppTypography.role(
        AppTextRole.caption,
        AppColors.of(context).textSecondary,
      ),
    ),
  );
}

/// One line of a form sheet's bordered group: an icon, a label, the value and,
/// when the value can be cleared, a clear button. The whole line opens the
/// picker.
class AppValueRow extends StatelessWidget {
  const AppValueRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.muted,
    required this.onTap,
    this.clearLabel,
    this.onClear,
    this.clearKey,
  });

  final IconData icon;
  final String label;
  final String value;

  /// The value is the empty one («بلا وقت»), drawn quieter.
  final bool muted;
  final VoidCallback onTap;
  final String? clearLabel;
  final VoidCallback? onClear;
  final Key? clearKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.completeButton,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s4,
                  vertical: AppSpacing.s2,
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: AppSizes.iconMd,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Expanded(
                      child: Text(
                        label,
                        style: AppTypography.role(
                          AppTextRole.label,
                          colors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: AppTypography.role(
                          muted ? AppTextRole.label : AppTextRole.labelStrong,
                          muted ? colors.textSecondary : colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (onClear != null)
          IconButton(
            key: clearKey,
            tooltip: clearLabel,
            onPressed: onClear,
            constraints: const BoxConstraints(
              minWidth: AppSizes.touchTarget,
              minHeight: AppSizes.touchTarget,
            ),
            icon: Icon(
              AppIcons.close,
              size: AppSizes.iconMd,
              color: colors.textSecondary,
            ),
          ),
      ],
    );
  }
}

/// The group of lines a form sheet draws inside one hairline border.
class AppValueGroup extends StatelessWidget {
  const AppValueGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: AppRadii.mdAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            children[i],
          ],
        ],
      ),
    );
  }
}
