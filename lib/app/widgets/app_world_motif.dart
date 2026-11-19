import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_world.dart';
import '../theme/app_world_theme.dart';

/// The decorative pattern of the surrounding world, drawn in its accent: a
/// grid and a stepped path for Achieve, an eight-point pattern with an arch
/// and crescent for Serenity, ledger lines and rings for Balance, diagonal
/// lines and a pulse for Wellbeing, dots and a leaf for Home.
///
/// It fills its parent, never takes focus and is hidden from screen readers.
/// The figure sits at the end of the line, so it mirrors in right-to-left.
class AppWorldMotif extends StatelessWidget {
  const AppWorldMotif({super.key, this.world, this.opacity});

  /// The world to draw; the surrounding world when null.
  final AppWorld? world;

  /// The motif's overall strength; the cover strength of the theme when null.
  final double? opacity;

  /// How strongly a motif shows behind a cover, per brightness.
  static double coverOpacity(Brightness brightness) =>
      brightness == Brightness.dark ? 0.32 : 0.26;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final target = world ?? AppWorldTheme.of(context);
    final color = target == colors.world
        ? colors.primary
        : AppWorldPalettes.of(target, colors.brightness).accent;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity ?? coverOpacity(colors.brightness),
          child: CustomPaint(
            size: Size.infinite,
            painter: _MotifPainter(
              world: target,
              color: color,
              mirror: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
      ),
    );
  }
}

class _MotifPainter extends CustomPainter {
  const _MotifPainter({
    required this.world,
    required this.color,
    required this.mirror,
  });

  final AppWorld world;
  final Color color;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (mirror) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    switch (world) {
      case AppWorld.achieve:
        _achieve(canvas, size);
      case AppWorld.serenity:
        _serenity(canvas, size);
      case AppWorld.balance:
        _balance(canvas, size);
      case AppWorld.wellbeing:
        _wellbeing(canvas, size);
      case AppWorld.home:
        _home(canvas, size);
    }
    canvas.restore();
  }

  Paint _stroke(double width, [double alpha = 1]) => Paint()
    ..color = color.withValues(alpha: color.a * alpha)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill([double alpha = 1]) =>
      Paint()..color = color.withValues(alpha: color.a * alpha);

  // A 24 px grid and a stepped path of three nodes toward the far edge.
  void _achieve(Canvas canvas, Size s) {
    final grid = _stroke(1, 0.45);
    for (var x = 0.0; x <= s.width; x += 24) {
      canvas.drawLine(Offset(x, 0), Offset(x, s.height), grid);
    }
    for (var y = 0.0; y <= s.height; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(s.width, y), grid);
    }
    final a = Offset(s.width * 0.48, s.height * 0.8);
    final b = Offset(s.width * 0.66, s.height * 0.8);
    final c = Offset(s.width * 0.66, s.height * 0.45);
    final d = Offset(s.width * 0.86, s.height * 0.45);
    final e = Offset(s.width * 0.86, s.height * 0.2);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..lineTo(e.dx, e.dy);
    canvas
      ..drawPath(path, _stroke(2))
      ..drawCircle(a, 5, _fill())
      ..drawCircle(c, 5, _stroke(2))
      ..drawCircle(e, 5, _stroke(2));
  }

  // A repeating eight-point pattern, a tall arch and a crescent.
  void _serenity(Canvas canvas, Size s) {
    final star = _stroke(1, 0.5);
    final tick = _stroke(1, 0.4);
    for (var x = 0.0; x < s.width; x += 40) {
      for (var y = 0.0; y < s.height; y += 40) {
        canvas.drawRect(Rect.fromLTWH(x + 14, y + 14, 12, 12), star);
        final diamond = Path()
          ..moveTo(x + 20, y + 11.5)
          ..lineTo(x + 28.5, y + 20)
          ..lineTo(x + 20, y + 28.5)
          ..lineTo(x + 11.5, y + 20)
          ..close();
        canvas
          ..drawPath(diamond, star)
          ..drawLine(Offset(x, y + 20), Offset(x + 6, y + 20), tick)
          ..drawLine(Offset(x + 34, y + 20), Offset(x + 40, y + 20), tick)
          ..drawLine(Offset(x + 20, y), Offset(x + 20, y + 6), tick)
          ..drawLine(Offset(x + 20, y + 34), Offset(x + 20, y + 40), tick);
      }
    }
    final ax = s.width * 0.8;
    final aw = math.min(s.width * 0.16, 90.0);
    final top = s.height * 0.18;
    final arch = Path()
      ..moveTo(ax - aw, s.height)
      ..lineTo(ax - aw, s.height * 0.55)
      ..quadraticBezierTo(ax - aw, top + 20, ax, top)
      ..quadraticBezierTo(ax + aw, top + 20, ax + aw, s.height * 0.55)
      ..lineTo(ax + aw, s.height);
    canvas.drawPath(arch, _stroke(2));
    final mr = math.min(s.height * 0.1, 16.0);
    final moon = Offset(s.width * 0.62, s.height * 0.28 + mr * 0.8);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: moon, radius: mr)),
      Path()..addOval(
        Rect.fromCircle(
          center: moon.translate(mr * 0.45, -mr * 0.25),
          radius: mr * 0.85,
        ),
      ),
    );
    canvas.drawPath(crescent, _fill());
  }

  // Ledger lines every 12 px and concentric rings at the far edge.
  void _balance(Canvas canvas, Size s) {
    final ledger = _stroke(1, 0.3);
    for (var y = 11.5; y <= s.height; y += 12) {
      canvas.drawLine(Offset(0, y), Offset(s.width, y), ledger);
    }
    final center = Offset(s.width * 0.85, s.height * 0.5);
    canvas
      ..drawCircle(center, s.height * 0.75, _stroke(1.5))
      ..drawCircle(center, s.height * 0.5, _stroke(1.5))
      ..drawCircle(center, s.height * 0.26, _stroke(2))
      ..drawCircle(center, 4, _fill());
  }

  // Diagonal lines every 18 px and an energetic wave.
  void _wellbeing(Canvas canvas, Size s) {
    final lines = _stroke(1, 0.35);
    for (var x = -s.height; x < s.width; x += 18) {
      canvas.drawLine(Offset(x, s.height), Offset(x + s.height, 0), lines);
    }
    final wave = Path()..moveTo(s.width * 0.35, s.height * 0.6);
    for (var i = 1; i <= 6; i++) {
      wave.quadraticBezierTo(
        s.width * (0.35 + i * 0.1 - 0.05),
        i.isOdd ? s.height * 0.2 : s.height * 0.95,
        s.width * (0.35 + i * 0.1),
        s.height * 0.6,
      );
    }
    canvas.drawPath(wave, _stroke(2.5));
  }

  // Soft dots every 16 px and Namaa's leaf.
  void _home(Canvas canvas, Size s) {
    final dot = _fill(0.55);
    for (var x = 8.0; x < s.width; x += 16) {
      for (var y = 8.0; y < s.height; y += 16) {
        canvas.drawCircle(Offset(x, y), 1.2, dot);
      }
    }
    final leaf = Path()
      ..moveTo(s.width * 0.62, s.height * 0.85)
      ..cubicTo(
        s.width * 0.7,
        s.height * 0.3,
        s.width * 0.85,
        s.height * 0.2,
        s.width * 0.95,
        s.height * 0.15,
      )
      ..moveTo(s.width * 0.72, s.height * 0.55)
      ..cubicTo(
        s.width * 0.78,
        s.height * 0.45,
        s.width * 0.84,
        s.height * 0.55,
        s.width * 0.88,
        s.height * 0.5,
      );
    canvas.drawPath(leaf, _stroke(2));
  }

  @override
  bool shouldRepaint(_MotifPainter old) =>
      old.world != world || old.color != color || old.mirror != mirror;
}
