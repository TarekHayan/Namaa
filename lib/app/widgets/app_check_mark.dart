import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';

/// The round completion circle of a list row, in its 52 px tap area. Checking
/// it fills the circle with the world's accent in the world's motion; tapping
/// a checked circle undoes it. An open circle is outlined in the accent when
/// [emphasized] and in the muted color otherwise; a checked one is muted when
/// [quiet] (a row that already settled). [glow] adds the soft halo of a row
/// that was just checked. The caller passes the translated [label] (what a tap
/// does: «إنجاز اليوم» or «التراجع…»); a screen reader hears it with the
/// checked state. [inkKey] goes on the tappable area so tests can find it.
class AppCheckMark extends StatelessWidget {
  const AppCheckMark({
    super.key,
    required this.done,
    required this.label,
    required this.onTap,
    this.inkKey,
    this.emphasized = false,
    this.quiet = false,
    this.glow = false,
  });

  final bool done;
  final String label;
  final VoidCallback onTap;
  final Key? inkKey;
  final bool emphasized;
  final bool quiet;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final motion = AppMotion.of(colors.world);
    final ring = emphasized ? colors.primary : colors.textMuted;
    final Color? fill = !done
        ? null
        : quiet
        ? colors.textMuted
        : colors.primary;
    return Semantics(
      button: true,
      toggled: done,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Focus(
        canRequestFocus: false,
        descendantsAreFocusable: false,
        child: InkResponse(
          key: inkKey,
          onTap: onTap,
          radius: AppSizes.completeButton / 2,
          child: SizedBox(
            width: AppSizes.completeButton,
            height: AppSizes.completeButton,
            child: Center(
              child: AnimatedContainer(
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : motion.duration,
                curve: motion.curve,
                width: AppSizes.markCircle,
                height: AppSizes.markCircle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: fill,
                  border: done
                      ? null
                      : Border.all(color: ring, width: AppSizes.dotRing),
                  boxShadow: glow
                      ? [
                          BoxShadow(
                            color: colors.accentSoft,
                            spreadRadius: AppSpacing.s1 * 1.5,
                          ),
                        ]
                      : null,
                ),
                child: done
                    ? Icon(
                        AppIcons.check,
                        size: AppSizes.markIcon,
                        color: colors.onAccentStrong,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
