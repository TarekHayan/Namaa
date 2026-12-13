import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';

/// A subtle pointer highlight for desktop cards without changing their size.
/// Touch input never enters the hover state.
class AppHoverSurface extends StatefulWidget {
  const AppHoverSurface({
    super.key,
    required this.child,
    this.radius = AppRadii.lg,
    this.enabled = true,
    this.clickable = false,
  });

  final Widget child;
  final double radius;
  final bool enabled;
  final bool clickable;

  @override
  State<AppHoverSurface> createState() => _AppHoverSurfaceState();
}

class _AppHoverSurfaceState extends State<AppHoverSurface> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final active = widget.enabled && _hovered;
    return MouseRegion(
      cursor: widget.clickable ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: AppMotion.of(colors.world).duration,
        curve: AppMotion.of(colors.world).curve,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: active ? colors.raisedShadow : const [],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          border: Border.all(
            color: active ? colors.primary : Colors.transparent,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
