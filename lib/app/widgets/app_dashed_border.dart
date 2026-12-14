import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_shape.dart';

/// Draws a dashed rounded outline over its child. It marks a place that can
/// receive something (a drop target) or one that was left empty (the gap of a
/// row being dragged). The outline sits inside the child's bounds, takes no
/// space of its own and never takes a tap.
class AppDashedBorder extends StatelessWidget {
  const AppDashedBorder({
    super.key,
    required this.color,
    this.radius = AppRadii.lg,
    this.width = AppSizes.dashedOutline,
    this.dashLength = AppSizes.dashLength,
    this.dashGap = AppSizes.dashGap,
    this.outside = false,
    this.child,
  });

  /// The color of the dashes.
  final Color color;
  final double radius;
  final double width;
  final double dashLength;
  final double dashGap;
  final bool outside;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _DashedBorderPainter(
      color: color,
      radius: radius,
      width: width,
      dashLength: dashLength,
      dashGap: dashGap,
      outside: outside,
    ),
    child: child,
  );
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.width,
    required this.dashLength,
    required this.dashGap,
    required this.outside,
  });

  final Color color;
  final double radius;
  final double width;
  final double dashLength;
  final double dashGap;
  final bool outside;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = outside
        ? (Offset.zero & size).inflate(width / 2)
        : (Offset.zero & size).deflate(width / 2);
    if (rect.isEmpty) return;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = distance + dashLength;
        canvas.drawPath(
          metric.extractPath(distance, math.min(end, metric.length)),
          paint,
        );
        distance = end + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.width != width ||
      oldDelegate.dashLength != dashLength ||
      oldDelegate.dashGap != dashGap ||
      oldDelegate.outside != outside;
}

/// The gap a dragged row leaves behind: a dashed rounded box of the row's
/// [height], inset by [inset] on every side.
class AppDragGap extends StatelessWidget {
  const AppDragGap({
    super.key,
    required this.height,
    required this.color,
    this.inset = 0,
    this.radius = AppRadii.md,
  });

  final double height;
  final Color color;
  final double inset;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: Padding(
      padding: EdgeInsets.all(inset),
      child: AppDashedBorder(color: color, radius: radius),
    ),
  );
}
