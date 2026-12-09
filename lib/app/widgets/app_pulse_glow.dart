import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

/// The soft accent glow that pulses around a completed circle: a circle of
/// [size] whose shadow spreads to [spread] while its alpha goes from
/// [AppMotion.completePulseAlpha] to 0 as [progress] goes from 0 to 1. It
/// paints outside its box and takes no taps.
class AppPulseGlow extends StatelessWidget {
  const AppPulseGlow({
    super.key,
    required this.progress,
    required this.size,
    required this.spread,
  });

  /// How far the pulse has played, 0 to 1.
  final double progress;
  final double size;

  /// How far the glow spreads at the end.
  final double spread;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    if (t <= 0 || t >= 1) return SizedBox.square(dimension: size);
    final accent = AppColors.of(context).primary;
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(
                alpha: AppMotion.completePulseAlpha * (1 - t),
              ),
              spreadRadius: spread * t,
            ),
          ],
        ),
      ),
    );
  }
}
