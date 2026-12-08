import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';

const Key kFocusFullscreenEntryKey = Key('focus_fullscreen_entry');

/// The «ملء الشاشة» button at the end corner of the timer card: 48 square, the
/// page buttons' surface and border, radius 12, always enabled. It opens the
/// full-screen timer and never changes the timer. [focusNode] lets the page
/// give the focus back to it when the full-screen timer closes.
class FocusFullscreenEntryButton extends StatefulWidget {
  const FocusFullscreenEntryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.focusNode,
  });

  final String label;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  State<FocusFullscreenEntryButton> createState() =>
      _FocusFullscreenEntryButtonState();
}

class _FocusFullscreenEntryButtonState
    extends State<FocusFullscreenEntryButton> {
  bool _focused = false;

  /// Hides the hover tooltip first: it would otherwise stay over the
  /// full-screen page, which covers this button and never sees the pointer
  /// leave.
  void _open() {
    Tooltip.dismissAllToolTips();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Tooltip(
      message: widget.label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: true,
        label: widget.label,
        excludeSemantics: true,
        onTap: _open,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.mdAll,
            boxShadow: _focused ? colors.focusRing : null,
          ),
          child: Material(
            color: colors.surfaceSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.mdAll,
              side: BorderSide(color: colors.border),
            ),
            child: InkWell(
              focusNode: widget.focusNode,
              onTap: _open,
              customBorder: RoundedRectangleBorder(
                borderRadius: AppRadii.mdAll,
              ),
              onFocusChange: (focused) => setState(() => _focused = focused),
              child: SizedBox.square(
                dimension: AppSizes.touchTarget,
                child: Center(
                  child: Icon(
                    AppIcons.fullscreen,
                    size: AppSizes.iconMd,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
