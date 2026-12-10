import 'package:flutter/painting.dart';

/// The outline of a sticky note: a card with three rounded corners and the
/// end-top corner cut and folded over (top-right in left-to-right text,
/// top-left in right-to-left). The fold is a small triangle painted in
/// [foldColor]. As a `ShapeDecoration` shape it also gives the card's shadow
/// and selection ring this outline.
final class MapStickyBorder extends ShapeBorder {
  const MapStickyBorder({
    required this.radius,
    required this.fold,
    required this.foldColor,
  });

  /// The radius of the three plain corners.
  final double radius;

  /// How far the fold reaches along the top and down the end edge.
  final double fold;
  final Color foldColor;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  ShapeBorder scale(double t) =>
      MapStickyBorder(radius: radius * t, fold: fold * t, foldColor: foldColor);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final flip = textDirection == TextDirection.rtl;
    final cut = fold.clamp(0.0, rect.shortestSide / 2);
    final r = radius.clamp(0.0, rect.shortestSide / 2);
    double x(double value) => flip ? rect.left + rect.right - value : value;
    // Drawn for left-to-right and mirrored for right-to-left.
    final path = Path()
      ..moveTo(x(rect.left + r), rect.top)
      ..lineTo(x(rect.right - cut), rect.top)
      ..lineTo(x(rect.right), rect.top + cut)
      ..lineTo(x(rect.right), rect.bottom - r)
      ..arcToPoint(
        Offset(x(rect.right - r), rect.bottom),
        radius: Radius.circular(r),
        clockwise: !flip,
      )
      ..lineTo(x(rect.left + r), rect.bottom)
      ..arcToPoint(
        Offset(x(rect.left), rect.bottom - r),
        radius: Radius.circular(r),
        clockwise: !flip,
      )
      ..lineTo(x(rect.left), rect.top + r)
      ..arcToPoint(
        Offset(x(rect.left + r), rect.top),
        radius: Radius.circular(r),
        clockwise: !flip,
      )
      ..close();
    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final flip = textDirection == TextDirection.rtl;
    final cut = fold.clamp(0.0, rect.shortestSide / 2);
    if (cut <= 0) return;
    double x(double value) => flip ? rect.left + rect.right - value : value;
    final flap = Path()
      ..moveTo(x(rect.right - cut), rect.top)
      ..lineTo(x(rect.right - cut), rect.top + cut)
      ..lineTo(x(rect.right), rect.top + cut)
      ..close();
    canvas.drawPath(flap, Paint()..color = foldColor);
  }

  @override
  bool operator ==(Object other) =>
      other is MapStickyBorder &&
      other.radius == radius &&
      other.fold == fold &&
      other.foldColor == foldColor;

  @override
  int get hashCode => Object.hash(radius, fold, foldColor);
}
