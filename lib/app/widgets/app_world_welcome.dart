import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world_theme.dart';
import 'app_button.dart';
import 'app_world_atmosphere.dart';

/// One tool listed on a world's welcome.
@immutable
final class AppWorldWelcomeTool {
  const AppWorldWelcomeTool({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The one-time welcome of a world: its atmosphere, icon and name, one sentence on
/// what lives there, its tools in a row, then «ابدأ» and «تخطٍّ». Both actions
/// call [onDone]; the caller records that the welcome was seen.
class AppWorldWelcome extends StatelessWidget {
  const AppWorldWelcome({
    super.key,
    required this.worldName,
    required this.description,
    required this.tools,
    required this.startLabel,
    required this.skipLabel,
    required this.onDone,
    this.startKey,
    this.skipKey,
  });

  final String worldName;
  final String description;
  final List<AppWorldWelcomeTool> tools;
  final String startLabel;
  final String skipLabel;
  final VoidCallback onDone;
  final Key? startKey;
  final Key? skipKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final world = AppWorldTheme.of(context);
    return ColoredBox(
      color: colors.background,
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: colors.accentSoft)),
          const Positioned.fill(
            child: AppWorldAtmosphere(fade: double.maxFinite, scene: true),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s6),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.columnMaxWidth,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: AppSizes.worldTileLg,
                        height: AppSizes.worldTileLg,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: AppRadii.mdAll,
                        ),
                        child: Icon(
                          AppIcons.world(world),
                          size: AppSizes.iconLg,
                          color: colors.onAccentStrong,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s4),
                      Text(
                        worldName,
                        textAlign: TextAlign.center,
                        style: AppTypography.role(
                          AppTextRole.display,
                          colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: AppTypography.role(
                          AppTextRole.body,
                          colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s6),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.s2,
                        runSpacing: AppSpacing.s2,
                        children: [
                          for (final tool in tools)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s3,
                                vertical: AppSpacing.s2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: AppRadii.mdAll,
                                border: Border.all(color: colors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tool.icon,
                                    size: AppSizes.iconMd,
                                    color: colors.accentText,
                                  ),
                                  const SizedBox(width: AppSpacing.s2),
                                  Text(
                                    tool.label,
                                    style: AppTypography.role(
                                      AppTextRole.labelStrong,
                                      colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      AppButton(
                        key: startKey,
                        look: AppButtonLook.refined,
                        size: AppButtonSize.large,
                        label: startLabel,
                        expanded: true,
                        onPressed: onDone,
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      TextButton(
                        key: skipKey,
                        onPressed: onDone,
                        child: Text(skipLabel),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
