import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A single-choice picker row with a radio ring, wrapping [title], and an
/// optional secondary [meta] line beneath it.
///
/// The entire row is a tap target of at least [AppSizes.radioRowMinHeight],
/// shows [AppColors.focusRing] on keyboard focus, and exposes mutually
/// exclusive radio semantics to screen readers.
class AppRadioRow extends StatefulWidget {
  const AppRadioRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.meta,
    this.muted = false,
  });

  final String title;
  final String? meta;
  final bool selected;
  final bool muted;
  final VoidCallback onTap;

  @override
  State<AppRadioRow> createState() => _AppRadioRowState();
}

class _AppRadioRowState extends State<AppRadioRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final selected = widget.selected;
    final titleColor = widget.muted && !selected
        ? colors.textSecondary
        : colors.textPrimary;
    final titleStyle = AppTypography.role(
      AppTextRole.body,
      titleColor,
    ).copyWith(fontWeight: selected ? FontWeight.w700 : FontWeight.w500);
    final semanticLabel = widget.meta == null || widget.meta!.isEmpty
        ? widget.title
        : '${widget.title}\n${widget.meta}';

    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      focusable: true,
      focused: _focused,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: widget.onTap,
          onFocusChange: (focused) => setState(() => _focused = focused),
          highlightShape: BoxShape.rectangle,
          borderRadius: AppRadii.mdLgAll,
          containedInkWell: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.radioRowMinHeight,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? colors.accentSoft : Colors.transparent,
                borderRadius: AppRadii.mdLgAll,
                boxShadow: _focused ? colors.focusRing : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.radioRowPaddingH,
                  vertical: AppSizes.radioRowPaddingV,
                ),
                child: Row(
                  children: [
                    Container(
                      width: AppSizes.radioRing,
                      height: AppSizes.radioRing,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected ? colors.primary : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? colors.primary
                              : colors.textSecondary,
                          width: AppSizes.radioRingStroke,
                        ),
                      ),
                      child: selected
                          ? Center(
                              child: Icon(
                                AppIcons.check,
                                size: AppSizes.radioCheck,
                                color: colors.onAccentStrong,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(widget.title, style: titleStyle),
                          if (widget.meta != null && widget.meta!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(
                                top: AppSizes.radioRowMetaGap,
                              ),
                              child: Text(
                                widget.meta!,
                                style: AppTypography.role(
                                  AppTextRole.caption,
                                  colors.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
