import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import 'app_button.dart';
import 'app_confirmation.dart';
import 'app_notice.dart';
import 'app_sheet_host.dart';
import 'app_sheets.dart';

/// The chrome every form or picker sheet shares: the title and a × button on
/// top (with a drag handle you can pull down when it is a bottom sheet), the
/// scrolling [body], and an optional [footer] under a hairline. Esc, the ×
/// button, the back gesture and a pull down all call [onRequestClose]; the
/// sheet decides whether to close at once or ask first. [canPop] says whether
/// the route may close without asking.
///
/// Set [sizeToContent] to hug the height of [body] up to the ambient bounds
/// instead of filling all available height. Pass [bodyPadding] to override the
/// default scroll padding.
class AppSheetFrame extends StatefulWidget {
  const AppSheetFrame({
    super.key,
    required this.title,
    required this.closeLabel,
    required this.placement,
    required this.onRequestClose,
    required this.canPop,
    required this.body,
    this.footer,
    this.bodyPadding,
    this.sizeToContent = false,
    this.compact = false,
    this.closeKey,
    this.sheetKey,
  });

  final String title;
  final String closeLabel;
  final AppSheetPlacement placement;
  final VoidCallback onRequestClose;
  final bool canPop;
  final Widget body;
  final Widget? footer;
  final EdgeInsetsGeometry? bodyPadding;
  final bool sizeToContent;
  final bool compact;
  final Key? closeKey;

  /// The key of the sheet's semantics container (the one tests look for).
  final Key? sheetKey;

  @override
  State<AppSheetFrame> createState() => _AppSheetFrameState();
}

class _AppSheetFrameState extends State<AppSheetFrame> {
  double _pulled = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onRequestClose();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape):
              widget.onRequestClose,
        },
        child: Semantics(
          key: widget.sheetKey,
          container: true,
          explicitChildNodes: true,
          label: widget.title,
          child: Column(
            mainAxisSize: widget.sizeToContent
                ? MainAxisSize.min
                : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              _bodyWrapper(
                SingleChildScrollView(
                  padding:
                      widget.bodyPadding ??
                      const EdgeInsets.fromLTRB(
                        AppSpacing.s5,
                        AppSpacing.s2,
                        AppSpacing.s5,
                        AppSpacing.s4,
                      ),
                  child: widget.body,
                ),
              ),
              if (widget.footer != null) widget.footer!,
            ],
          ),
        ),
      ),
    );
  }

  Widget _bodyWrapper(Widget child) =>
      widget.sizeToContent ? Flexible(child: child) : Expanded(child: child);

  Widget _header(BuildContext context) {
    final colors = AppColors.of(context);
    final bar = Padding(
      padding: EdgeInsetsDirectional.only(
        start: widget.compact ? AppSpacing.s4 : AppSpacing.s5,
        end: widget.compact ? AppSpacing.s1 : AppSpacing.s2,
        top: widget.compact ? AppSpacing.s1 : AppSpacing.s2,
        bottom: widget.compact ? 0 : AppSpacing.s1,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.title,
              style: AppTypography.role(
                widget.compact ? AppTextRole.bodyStrong : AppTextRole.heading,
                colors.textPrimary,
              ),
            ),
          ),
          IconButton(
            key: widget.closeKey,
            tooltip: widget.closeLabel,
            onPressed: widget.onRequestClose,
            constraints: BoxConstraints(
              minWidth: widget.compact ? 44 : AppSizes.touchTarget,
              minHeight: widget.compact ? 44 : AppSizes.touchTarget,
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
    if (widget.placement != AppSheetPlacement.bottomSheet) return bar;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _pulled = 0,
      onVerticalDragUpdate: (details) => _pulled += details.delta.dy,
      onVerticalDragEnd: (details) {
        final fast =
            (details.primaryVelocity ?? 0) > AppMotion.sheetPullVelocity;
        if (fast || _pulled > AppMotion.sheetPullDistance) {
          widget.onRequestClose();
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
}

/// The fixed footer of a form sheet: «حفظ» and «إلغاء», or, while
/// [confirmingDiscard], the in-place «تجاهل التغييرات؟» question with its two
/// answers. A failed save shows [failure] under them.
class AppSheetFooter extends StatelessWidget {
  const AppSheetFooter({
    super.key,
    required this.confirmingDiscard,
    required this.discardQuestion,
    required this.discardLabel,
    required this.keepEditingLabel,
    required this.saveLabel,
    required this.cancelLabel,
    required this.onSave,
    required this.onCancel,
    required this.onDiscard,
    required this.onKeepEditing,
    this.failure,
    this.saveKey,
    this.cancelKey,
    this.discardKey,
    this.keepEditingKey,
    this.failureKey,
    this.compact = false,
    this.buttonMinHeight,
  });

  final bool confirmingDiscard;
  final String discardQuestion;
  final String discardLabel;
  final String keepEditingLabel;
  final String saveLabel;
  final String cancelLabel;

  /// Null while a save or another write is running.
  final VoidCallback? onSave;
  final VoidCallback? onCancel;
  final VoidCallback onDiscard;
  final VoidCallback onKeepEditing;
  final String? failure;
  final Key? saveKey;
  final Key? cancelKey;
  final Key? discardKey;
  final Key? keepEditingKey;
  final Key? failureKey;
  final bool compact;
  final double? buttonMinHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tuning = buttonMinHeight == null
        ? null
        : AppButtonTuning(minHeight: buttonMinHeight);
    final Widget actions;
    if (confirmingDiscard) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              discardQuestion,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
          ),
          SizedBox(height: compact ? AppSpacing.s2 : AppSpacing.s3),
          AppButtonPair(
            primary: AppButton(
              key: discardKey,
              label: discardLabel,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.secondary,
              tuning: tuning,
              onPressed: onDiscard,
            ),
            secondary: AppButton(
              key: keepEditingKey,
              label: keepEditingLabel,
              look: AppButtonLook.refined,
              tuning: tuning,
              onPressed: onKeepEditing,
            ),
          ),
        ],
      );
    } else {
      actions = AppButtonPair(
        primary: AppButton(
          key: saveKey,
          label: saveLabel,
          look: AppButtonLook.refined,
          tuning: tuning,
          onPressed: onSave,
        ),
        secondary: AppButton(
          key: cancelKey,
          label: cancelLabel,
          look: AppButtonLook.refined,
          variant: AppButtonVariant.secondary,
          tuning: tuning,
          onPressed: onCancel,
        ),
      );
    }
    return Container(
      padding: compact
          ? const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s2,
              AppSpacing.s4,
              AppSpacing.s3,
            )
          : const EdgeInsets.fromLTRB(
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
          if (failure != null) ...[
            const SizedBox(height: AppSpacing.s3),
            Semantics(
              liveRegion: true,
              child: AppInlineNote(
                key: failureKey,
                text: failure!,
                tone: AppNoticeTone.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
