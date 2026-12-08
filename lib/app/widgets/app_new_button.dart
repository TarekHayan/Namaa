import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// The full-width «جديد» button pinned under a world's tabs: a plus tile and
/// the translated [label] in the accent, on a bordered surface that takes the
/// world's focus ring. Habits' «عادة جديدة» and the maps' «خريطة جديدة» use
/// it; it opens a sheet. [buttonKey] goes on the tappable area.
class AppNewButton extends StatefulWidget {
  const AppNewButton({
    super.key,
    required this.label,
    required this.onTap,
    this.buttonKey,
  });

  final String label;
  final VoidCallback onTap;
  final Key? buttonKey;

  @override
  State<AppNewButton> createState() => _AppNewButtonState();
}

class _AppNewButtonState extends State<AppNewButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.mdAll,
          border: Border.all(
            color: _focused ? colors.primary : colors.border,
            width: _focused ? AppSizes.outline : 1,
          ),
          boxShadow: _focused
              ? [BoxShadow(color: colors.accentSoft, spreadRadius: 4)]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: widget.buttonKey,
            borderRadius: AppRadii.mdAll,
            onTap: widget.onTap,
            onFocusChange: (focused) => setState(() => _focused = focused),
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.field),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s2,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.addTile,
                    height: AppSizes.addTile,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: AppRadii.mdAll,
                    ),
                    child: Icon(
                      AppIcons.add,
                      size: AppSizes.iconMd,
                      color: colors.accentText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: AppTypography.role(
                        AppTextRole.bodyStrong,
                        colors.accentText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
