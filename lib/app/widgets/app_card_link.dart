import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';

/// The text-and-chevron link in a card's top row that opens the whole list
/// the card previews («كل المهام ‹»). The chevron mirrors in RTL.
class AppCardLink extends StatelessWidget {
  const AppCardLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return TextButton(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label)),
          const SizedBox(width: AppSpacing.s1),
          Icon(
            AppIcons.chevronForward,
            size: AppSizes.iconMd,
            color: colors.accentText,
          ),
        ],
      ),
    );
  }
}
