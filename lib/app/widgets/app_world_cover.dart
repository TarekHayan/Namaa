import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world_theme.dart';
import 'app_world_atmosphere.dart';

/// The cover at the top of a world's overview: the world's soft tint, its
/// pattern and a touch of its scene, its icon tile and name, then a greeting in the world's voice and an
/// optional one-line summary. It fades in once when it first appears (not
/// with reduced motion).
///
/// The caller passes every text, translated. The colors come from the
/// surrounding `AppWorldTheme`.
class AppWorldCover extends StatefulWidget {
  const AppWorldCover({
    super.key,
    required this.worldName,
    required this.title,
    this.subtitle,
  });

  /// The world's name, shown small above the title.
  final String worldName;

  /// The greeting.
  final String title;

  final String? subtitle;

  /// The cover height on a phone and from the rail width up.
  static const double phoneHeight = 168;
  static const double wideHeight = 200;

  @override
  State<AppWorldCover> createState() => _AppWorldCoverState();
}

class _AppWorldCoverState extends State<AppWorldCover> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final world = AppWorldTheme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= AppLayout.railBreakpoint;
    final radius = wide ? AppRadii.xlAll : AppRadii.lgAll;
    final tile = wide ? AppSizes.worldTileLg : AppSizes.worldTile;
    final reduced = AppMotion.reduced(context);
    return AnimatedOpacity(
      opacity: _shown || reduced ? 1 : 0,
      duration: reduced ? Duration.zero : AppMotion.coverFade,
      curve: AppMotion.of(world).curve,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: wide
              ? AppWorldCover.wideHeight
              : AppWorldCover.phoneHeight,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: radius,
            border: Border.all(color: colors.border),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: colors.accentSoft)),
                const Positioned.fill(
                  child: AppWorldAtmosphere(
                    fade: double.maxFinite,
                    scene: true,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(wide ? AppSpacing.s8 : AppSpacing.s5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: tile,
                            height: tile,
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: AppRadii.mdAll,
                            ),
                            child: Icon(
                              AppIcons.world(world),
                              size: wide ? AppSizes.iconLg : AppSizes.iconMd,
                              color: colors.onAccentStrong,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s2),
                          Flexible(
                            child: Text(
                              widget.worldName,
                              style: AppTypography.role(
                                AppTextRole.labelStrong,
                                colors.accentText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      FractionallySizedBox(
                        widthFactor: wide ? 0.62 : 1,
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              style: AppTypography.role(
                                wide ? AppTextRole.title : AppTextRole.heading,
                                colors.textPrimary,
                              ),
                            ),
                            if (widget.subtitle != null) ...[
                              const SizedBox(height: AppSpacing.s1),
                              Text(
                                widget.subtitle!,
                                style: AppTypography.role(
                                  AppTextRole.label,
                                  colors.textSecondary,
                                ),
                              ),
                            ],
                          ],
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
    );
  }
}
