import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

const Key kHabitAddButtonKey = Key('habit_add_button');

/// The full-width «عادة جديدة» button pinned under the world tabs, in the
/// place the Tasks quick-add row has. It opens the habit sheet.
class HabitNewButton extends StatefulWidget {
  const HabitNewButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<HabitNewButton> createState() => _HabitNewButtonState();
}

class _HabitNewButtonState extends State<HabitNewButton> {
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
            key: kHabitAddButtonKey,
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
