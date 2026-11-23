/// The Namaa mark: a «ن» shaped like a bowl with a leaf growing above it.
library;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_shape.dart';

/// Draws the Namaa mark, flat and in one color.
///
/// The color is the theme's primary text color unless [color] is given, so
/// the mark follows every theme. The same shape is the app icon on the device
/// (`tool/app_icon/source/mark.svg` is its source). It is symmetric on the
/// vertical axis, so it needs no mirroring in RTL.
class AppNamaaMark extends StatelessWidget {
  const AppNamaaMark({
    super.key,
    this.size = AppSizes.brandMark,
    this.color,
    this.semanticLabel,
  });

  final double size;
  final Color? color;

  /// Read by screen readers; without it the mark is decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? AppColors.of(context).textPrimary;
    return Semantics(
      label: semanticLabel,
      image: semanticLabel != null,
      excludeSemantics: semanticLabel == null,
      child: CustomPaint(
        size: Size.square(size),
        painter: _NamaaMarkPainter(ink),
      ),
    );
  }
}

class _NamaaMarkPainter extends CustomPainter {
  const _NamaaMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    namaaMarkPath(size),
    Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true,
  );

  @override
  bool shouldRepaint(_NamaaMarkPainter old) => old.color != color;
}

/// The size of the square the mark's path data is drawn in.
const double _kMarkViewBox = 1024;

/// The mark as a path scaled to [size], from the path data of
/// `tool/app_icon/source/mark.svg` (a 1024 × 1024 view box).
Path namaaMarkPath(Size size) {
  final kx = size.width / _kMarkViewBox;
  final ky = size.height / _kMarkViewBox;
  double x(double v) => v * kx;
  double y(double v) => v * ky;
  return Path()
    // The bowl of the «ن».
    ..moveTo(x(868.1), y(532.4))
    ..cubicTo(x(868.1), y(728.8), x(708.9), y(888.0), x(512.5), y(888.0))
    ..cubicTo(x(316.1), y(888.0), x(156.9), y(728.8), x(156.9), y(532.4))
    ..cubicTo(x(156.9), y(495.6), x(186.8), y(465.8), x(223.6), y(465.8))
    ..cubicTo(x(260.4), y(465.8), x(290.3), y(495.6), x(290.3), y(532.4))
    ..cubicTo(x(290.3), y(655.2), x(389.8), y(754.7), x(512.5), y(754.7))
    ..cubicTo(x(635.2), y(754.7), x(734.7), y(655.2), x(734.7), y(532.4))
    ..cubicTo(x(734.7), y(495.6), x(764.6), y(465.8), x(801.4), y(465.8))
    ..cubicTo(x(838.2), y(465.8), x(868.1), y(495.6), x(868.1), y(532.4))
    ..close()
    // The leaf: the dot of the «ن», growing.
    ..moveTo(x(512.5), y(88.0))
    ..cubicTo(x(622.5), y(188.0), x(622.5), y(321.3), x(512.5), y(421.3))
    ..cubicTo(x(402.5), y(321.3), x(402.5), y(188.0), x(512.5), y(88.0))
    ..close();
}
