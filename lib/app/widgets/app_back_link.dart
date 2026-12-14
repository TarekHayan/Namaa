import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// An accent text link with a back arrow that points toward the start of the
/// line (right in Arabic, left in English), for returning one level inside a
/// page (there is no app-bar back arrow). Callers pass the translated label.
class AppBackLink extends StatelessWidget {
  const AppBackLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? AppIcons.backRtl
                    : AppIcons.backLtr,
                size: AppSizes.iconMd,
                color: colors.accentStrong,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.role(
                    AppTextRole.bodyStrong,
                    colors.accentStrong,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
