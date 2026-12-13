import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme/app_atmosphere.dart';
import '../theme/app_colors.dart';
import '../theme/app_world.dart';
import 'app_svg_path.dart';
import 'app_world_scene.dart';

/// The atmosphere of the surrounding world: a light in the world's color
/// coming from above and a pattern of the world's symbols (for Achieve a
/// check, a flag, a calendar and steps) that fades out before the content.
/// With [scene] a touch of the world's scene sits at the end of the top edge,
/// fading toward the title.
///
/// It fills its parent from the top edge, never takes focus or pointers, is
/// hidden from screen readers and mirrors in right-to-left. [fade] is how far
/// down the pattern reaches: a world page passes the header and tabs plus
/// `AppAtmosphere.fadeBelowHeader`, so the pattern is gone before the list.
/// Sheets, menus, dialogs and the map editor stay plain: they do not use it.
class AppWorldAtmosphere extends StatelessWidget {
  const AppWorldAtmosphere({
    super.key,
    required this.fade,
    this.world,
    this.glow = true,
    this.scene = false,
  });

  /// The world to draw; the surrounding world when null.
  final AppWorld? world;

  /// How far down the symbol pattern reaches, in logical pixels.
  final double fade;

  /// Whether the light from above is drawn.
  final bool glow;

  /// Whether the world's scene touches the end of the top edge.
  final bool scene;

  @override
  Widget build(BuildContext context) {
    final colors = world == null
        ? AppColors.of(context)
        : AppColors.inWorld(context, world!);
    final target = colors.world;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final wide = width > AppAtmosphereMetrics.wideFrom;
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: AppAtmospherePainter(
                        colors: colors,
                        fade: fade,
                        glow: glow,
                        mirror: rtl,
                      ),
                    ),
                  ),
                  if (scene)
                    PositionedDirectional(
                      top: AppAtmosphereMetrics.sceneTop,
                      end: AppAtmosphereMetrics.sceneInset,
                      width: wide
                          ? AppAtmosphereMetrics.sceneWidthWide
                          : AppAtmosphereMetrics.sceneWidth,
                      height: wide
                          ? AppAtmosphereMetrics.sceneHeightWide
                          : AppAtmosphereMetrics.sceneHeight,
                      child: _SceneTouch(world: target, colors: colors),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The scene at the header's end: solid for half its width, then fading.
class _SceneTouch extends StatelessWidget {
  const _SceneTouch({required this.world, required this.colors});

  final AppWorld world;
  final AppColors colors;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      // The solid side is the end of the line; it fades toward the start.
      return ui.Gradient.linear(
        Offset(rtl ? 0 : bounds.width, 0),
        Offset(rtl ? bounds.width : 0, 0),
        [
          colors.background,
          colors.background,
          colors.background.withValues(alpha: 0),
        ],
        [0, AppAtmosphereMetrics.sceneSolid, 1],
      );
    },
    child: Opacity(
      opacity: colors.atmosphere.sceneOpacity,
      child: AppWorldScene(
        world: world,
        moment: AppSceneMoment.thumb,
        skyless: true,
      ),
    ),
  );
}

/// Paints the glow and the symbol pattern of one world.
class AppAtmospherePainter extends CustomPainter {
  const AppAtmospherePainter({
    required this.colors,
    required this.fade,
    required this.glow,
    required this.mirror,
  });

  final AppColors colors;
  final double fade;
  final bool glow;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final atmosphere = colors.atmosphere;
    final accent = colors.primary;
    final wide = size.width > AppAtmosphereMetrics.wideFrom;
    final reach = math.min(size.height, fade);
    if (glow) {
      final glowHeight = math.min(
        size.height,
        math.max(reach, AppAtmosphereMetrics.glowMinHeight),
      );
      final rx =
          size.width *
          (wide
              ? AppAtmosphereMetrics.glowReachWide
              : AppAtmosphereMetrics.glowReach);
      final ry = glowHeight;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(0, 0, size.width, glowHeight))
        ..translate(size.width / 2, 0)
        ..scale(rx, ry)
        ..drawRect(
          Rect.fromLTRB(-size.width / 2 / rx, 0, size.width / 2 / rx, 1),
          Paint()
            ..shader = ui.Gradient.radial(
              Offset.zero,
              1,
              [
                accent.withValues(alpha: atmosphere.glowTop),
                accent.withValues(alpha: atmosphere.glowMid),
                accent.withValues(alpha: 0),
              ],
              [0, AppAtmosphereMetrics.glowMidStop, 1],
            ),
        )
        ..restore();
    }
    _pattern(canvas, size, reach, wide);
  }

  // The symbols sit on a staggered grid, skipped and nudged by a fixed hash so
  // the pattern looks scattered but never moves between frames; each fades
  // with its distance from the top edge.
  void _pattern(Canvas canvas, Size size, double reach, bool wide) {
    final symbols = atmosphereSymbols;
    if (symbols.isEmpty || reach <= 0) return;
    final cell = wide
        ? AppAtmosphereMetrics.cellWide
        : AppAtmosphereMetrics.cell;
    final cols = (size.width / cell).ceil() + 1;
    final rows = (reach / cell).ceil() + 1;
    final peak = colors.atmosphere.patternPeak;
    final grid = AppAtmosphereMetrics.symbolGrid;
    var n = 0;
    for (var r = 0; r < rows; r++) {
      for (var q = 0; q < cols; q++) {
        n++;
        final h1 = ((n * 2654435761) & 0xFFFFFFFF) % 1000 / 1000;
        final h2 = ((n * 40503) & 0xFFFFFFFF) % 997 / 997;
        if (h1 < 0.28) continue;
        final x = q * cell + (r.isOdd ? cell / 2 : 0) + (h2 - 0.5) * cell * 0.4;
        final y =
            r * cell + AppAtmosphereMetrics.firstRow + (h1 - 0.5) * cell * 0.35;
        if (y > reach || x < -10 || x > size.width + 10) continue;
        final t = math.max(0.0, 1 - y / reach);
        final opacity = (peak * math.pow(t, 1.3) * 100).round() / 100;
        if (opacity < AppAtmosphereMetrics.faintest) continue;
        final scale = 0.8 + h2 * 0.35;
        final turn = ((h1 - 0.5) * 24).round() * math.pi / 180;
        final symbol = symbols[(q + r * 3 + n) % symbols.length];
        final mx = mirror ? size.width - x : x;
        canvas
          ..save()
          ..translate(mx - grid / 2 * scale, y - grid / 2 * scale)
          ..translate(grid / 2 * scale, grid / 2 * scale)
          ..rotate(turn)
          ..translate(-grid / 2 * scale, -grid / 2 * scale)
          ..scale(mirror ? -scale : scale, scale);
        if (mirror) canvas.translate(-grid, 0);
        canvas
          ..drawPath(
            symbol,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = AppAtmosphereMetrics.symbolStroke / scale
              ..color = accent.withValues(alpha: accent.a * opacity),
          )
          ..restore();
      }
    }
  }

  Color get accent => colors.primary;

  List<Path> get atmosphereSymbols => [
    for (final data
        in colors.atmosphere.symbols[colors.world] ?? const <String>[])
      AppSvgPath.parse(data),
  ];

  @override
  bool shouldRepaint(AppAtmospherePainter old) =>
      old.colors != colors ||
      old.fade != fade ||
      old.glow != glow ||
      old.mirror != mirror;
}
