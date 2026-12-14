import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_sheets.dart';

/// Two actions side by side, stacked when the width is below [minInlineWidth].
/// Stacked, [primary] comes first; side by side it is first too unless
/// [primaryFirstInline] is false (a dialog that puts Cancel first).
class AppButtonPair extends StatelessWidget {
  const AppButtonPair({
    super.key,
    required this.primary,
    required this.secondary,
    this.minInlineWidth = 250,
    this.primaryFirstInline = true,
  });

  final Widget primary;
  final Widget secondary;
  final double minInlineWidth;
  final bool primaryFirstInline;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= minInlineWidth) {
        return Row(
          children: [
            Expanded(child: primaryFirstInline ? primary : secondary),
            const SizedBox(width: 10),
            Expanded(child: primaryFirstInline ? secondary : primary),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [primary, const SizedBox(height: 10), secondary],
      );
    },
  );
}

/// Opens a confirmation dialog with a destructive confirm button and a
/// cancel button; resolves to true when the person confirms. With
/// [destructive] false the confirm button is the plain primary one (a question
/// whose «yes» is not a loss). Callers pass the translated texts; the keys go
/// on the panel and the two buttons.
Future<bool?> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String body,
  required String cancelLabel,
  required String confirmLabel,
  Key? panelKey,
  Key? cancelKey,
  Key? confirmKey,
  bool destructive = true,
}) => showAppDialog<bool>(
  context: context,
  builder: (dialogContext) {
    final colors = AppColors.of(dialogContext);
    return AppCard(
      key: panelKey,
      radius: AppRadii.xl,
      padding: const EdgeInsets.all(24),
      elevated: true,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: AppTypography.role(
                AppTextRole.heading,
                colors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              body,
              style: AppTypography.role(AppTextRole.body, colors.textSecondary),
            ),
            const SizedBox(height: 20),
            AppButtonPair(
              primaryFirstInline: false,
              primary: AppButton(
                key: confirmKey,
                label: confirmLabel,
                onPressed: () => Navigator.of(dialogContext).pop(true),
                look: AppButtonLook.refined,
                variant: destructive
                    ? AppButtonVariant.danger
                    : AppButtonVariant.primary,
                tuning: const AppButtonTuning(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  fontWeight: FontWeight.w700,
                  labelHeight: 1.5,
                ),
              ),
              secondary: AppButton(
                key: cancelKey,
                label: cancelLabel,
                onPressed: () => Navigator.of(dialogContext).pop(false),
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
                tuning: const AppButtonTuning(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  fontWeight: FontWeight.w700,
                  labelHeight: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  },
);

/// An in-place delete confirmation: a tinted card with a title, an optional
/// subtitle (user text, so its direction follows the text), a body and the
/// destructive and cancel buttons. Both buttons are disabled while [busy].
/// With [onAlternate] there is a second way to confirm, and the three buttons
/// stack. Callers pass the translated texts; the keys go on the buttons.
class AppInlineConfirmation extends StatelessWidget {
  const AppInlineConfirmation({
    super.key,
    required this.title,
    this.subtitle,
    this.body,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.busy = false,
    this.confirmKey,
    this.cancelKey,
    this.alternateLabel,
    this.onAlternate,
    this.alternateKey,
  });

  final String title;
  final String? subtitle;

  /// The explanation under the title; none when the title and the subtitle
  /// say it all.
  final String? body;
  final String confirmLabel;
  final String cancelLabel;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final bool busy;
  final Key? confirmKey;
  final Key? cancelKey;

  /// A milder way to confirm, between the destructive button and cancel.
  final String? alternateLabel;
  final VoidCallback? onAlternate;
  final Key? alternateKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final confirm = AppButton(
      key: confirmKey,
      label: confirmLabel,
      onPressed: busy ? null : onConfirm,
      look: AppButtonLook.refined,
      variant: AppButtonVariant.danger,
      size: AppButtonSize.small,
      tuning: const AppButtonTuning(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
    );
    final cancel = AppButton(
      key: cancelKey,
      label: cancelLabel,
      onPressed: busy ? null : onCancel,
      look: AppButtonLook.refined,
      variant: AppButtonVariant.secondary,
      size: AppButtonSize.small,
      fill: colors.surface,
    );
    return AppCard(
      tone: AppCardTone.error,
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
          ),
          if (subtitle != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                subtitle!,
                textDirection: AppTypography.directionFor(
                  subtitle!,
                  Directionality.of(context),
                ),
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textSecondary,
                ),
              ),
            ),
          if (body != null) ...[
            const SizedBox(height: 10),
            Text(
              body!,
              style: AppTypography.role(AppTextRole.label, colors.textPrimary),
            ),
          ],
          const SizedBox(height: 14),
          if (onAlternate == null)
            AppButtonPair(primary: confirm, secondary: cancel)
          else ...[
            confirm,
            const SizedBox(height: 10),
            AppButton(
              key: alternateKey,
              label: alternateLabel!,
              onPressed: busy ? null : onAlternate,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              fill: colors.surface,
            ),
            const SizedBox(height: 10),
            cancel,
          ],
        ],
      ),
    );
  }
}
