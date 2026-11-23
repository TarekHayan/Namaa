import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_world.dart';
import 'app_character_drawing.dart';
import 'app_scene_shapes.dart';
import 'app_svg_path.dart';

/// The moments a world is drawn at.
enum AppSceneMoment {
  /// The wide scene of a world's overview: the sky, hills, steps climbing to a
  /// flag, cards and a plant. The flag rises with [AppWorldScene.done].
  cover,

  /// A list with nothing in it yet: the first steps, Bud waiting beside an
  /// empty card.
  empty,

  /// Everything done: the steps reached, Bud celebrating, a sparkle.
  done,

  /// One small scene per world, for covers and the header's end.
  thumb,

  /// The world's character alone in a given [AppCharacterPose], on a soft
  /// disc: the 120 unit square that stays recognizable from 24 to 420 px.
  pose,

  /// The band along the top of an intro pop-up, with the character standing
  /// in it. It is drawn to the box it is given, one unit to one pixel, and
  /// the character reaches above the band, so the box is taller than the band.
  intro,
}

/// How the scene moves when it appears.
enum AppSceneMotion {
  /// It only shows.
  none,

  /// A world opens: the sky and hills first, then the steps rising, then the
  /// flag and the cards (420 ms).
  entrance,

  /// The last task is done: a small sparkle that peaks at 300 ms and settles
  /// by 900 ms.
  celebration,
}

/// A flat scene of a world, painted in the theme's colors (its accent mixed
/// into the world's base), so any theme or world tints it without a change.
/// It mirrors in right-to-left, never takes pointers and is hidden from
/// screen readers: the text around it says what it shows.
///
/// With [motion] the scene plays once when it appears, and an entrance plays
/// again each time a kept-alive world is reopened. Reduced motion shows the
/// final state at once. A celebration under reduced motion announces
/// [announcement] once instead.
class AppWorldScene extends StatefulWidget {
  const AppWorldScene({
    super.key,
    required this.moment,
    this.world,
    this.done = 0,
    this.total = 7,
    this.evening = true,
    this.skyless = false,
    this.motion = AppSceneMotion.none,
    this.announcement,
    this.pose = AppCharacterPose.welcome,
    this.spark = false,
  });

  final AppSceneMoment moment;

  /// The character's pose in the [AppSceneMoment.pose] and
  /// [AppSceneMoment.intro] moments.
  final AppCharacterPose pose;

  /// Sparkles around the character in the [AppSceneMoment.intro] moment.
  final bool spark;

  /// The world to draw; the surrounding world when null.
  final AppWorld? world;

  /// How many of [total] steps are climbed (the cover's flag position).
  final int done;
  final int total;

  /// The cover's sky: evening (a crescent and stars) or morning (a sun).
  final bool evening;

  /// A thumbnail without its sky, to sit on a page background.
  final bool skyless;

  final AppSceneMotion motion;

  /// What a screen reader hears when a celebration is not shown.
  final String? announcement;

  @override
  State<AppWorldScene> createState() => _AppWorldSceneState();
}

class _AppWorldSceneState extends State<AppWorldScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _ticking = true;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ticking = TickerMode.valuesOf(context).enabled;
    final reopened = ticking && !_ticking;
    _ticking = ticking;
    if (!_started) {
      _started = true;
      _play(widget.motion);
    } else if (reopened && widget.motion == AppSceneMotion.entrance) {
      _play(AppSceneMotion.entrance);
    }
  }

  @override
  void didUpdateWidget(AppWorldScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.motion != oldWidget.motion) _play(widget.motion);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _play(AppSceneMotion motion) {
    if (motion == AppSceneMotion.none) {
      _controller.value = 1;
      return;
    }
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
      final text = widget.announcement;
      if (motion == AppSceneMotion.celebration && text != null) {
        final view = View.maybeOf(context);
        if (view != null) {
          SemanticsService.sendAnnouncement(
            view,
            text,
            Directionality.of(context),
          );
        }
      }
      return;
    }
    _controller.duration = motion == AppSceneMotion.entrance
        ? AppMotion.sceneEntrance
        : AppMotion.celebration;
    _controller.forward(from: 0);
  }

  AppSceneFrame get _frame {
    final t = _controller.value;
    return switch (widget.motion) {
      AppSceneMotion.none => const AppSceneFrame(),
      AppSceneMotion.entrance => AppSceneFrame.entrance(
        _controller.value * AppMotion.sceneEntrance.inMilliseconds,
      ),
      AppSceneMotion.celebration => AppSceneFrame.celebration(
        t * AppMotion.celebration.inMilliseconds,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.world == null
        ? AppColors.of(context)
        : AppColors.inWorld(context, widget.world!);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: AppSceneStyle(
              colors: colors,
              moment: widget.moment,
              done: widget.done,
              total: widget.total,
              evening: widget.evening,
              skyless: widget.skyless,
              pose: widget.pose,
              spark: widget.spark,
              mirror: Directionality.of(context) == TextDirection.rtl,
              frame: _frame,
            ),
          ),
        ),
      ),
    );
  }
}

/// How much of each layer shows at one instant of a motion.
@immutable
final class AppSceneFrame {
  const AppSceneFrame({
    this.steps = 1,
    this.figures = 1,
    this.effects = 1,
    this.rise = 0,
    this.sparkle = 1,
  });

  /// The entrance at [ms]: the sky and hills from the start, the steps
  /// showing by 160 ms and then rising into place, the flag and cards at
  /// full strength by 420 ms.
  factory AppSceneFrame.entrance(double ms) {
    final steps = AppMotion.sceneStepsDelay.inMilliseconds.toDouble();
    final end = AppMotion.sceneEntrance.inMilliseconds.toDouble();
    double span(double from, double to) =>
        ((ms - from) / (to - from)).clamp(0, 1);
    return AppSceneFrame(
      steps: span(0, steps),
      figures: ms < steps ? 0.4 * span(0, steps) : 0.4 + 0.6 * span(steps, end),
      effects: span(steps, end),
      rise: AppMotion.sceneStepsRise * (1 - span(steps, end)),
    );
  }

  /// The celebration at [ms]: the sparkle grows to its peak at 300 ms and
  /// settles back by 900 ms, leaving a faint sparkle.
  factory AppSceneFrame.celebration(double ms) {
    final peak = AppMotion.celebrationPeak.inMilliseconds.toDouble();
    final end = AppMotion.celebration.inMilliseconds.toDouble();
    if (ms <= peak) {
      final t = ms / peak;
      return AppSceneFrame(effects: t, sparkle: 1 + 0.25 * t);
    }
    final t = ((ms - peak) / (end - peak)).clamp(0, 1).toDouble();
    return AppSceneFrame(effects: 1 - 0.65 * t, sparkle: 1.25 - 0.25 * t);
  }

  final double steps;
  final double figures;
  final double effects;
  final double rise;
  final double sparkle;
}

/// Paints one scene. The shapes are the design's flat scenes (a viewBox, SVG
/// path data); the colors are mixes of the world's accent into its base, so
/// the painter holds no color of its own.
class AppSceneStyle extends CustomPainter {
  const AppSceneStyle({
    required this.colors,
    required this.moment,
    required this.done,
    required this.total,
    required this.evening,
    required this.skyless,
    required this.mirror,
    required this.frame,
    this.pose = AppCharacterPose.welcome,
    this.spark = false,
  });

  final AppColors colors;
  final AppSceneMoment moment;
  final int done;
  final int total;
  final bool evening;
  final bool skyless;
  final AppCharacterPose pose;
  final bool spark;
  final bool mirror;
  final AppSceneFrame frame;

  /// The shapes of the scene at [size], in the order they are painted.
  @visibleForTesting
  List<SceneShape> shapesFor(Size size) => _builder.build(size).shapes;

  _SceneBuilder get _builder => _SceneBuilder(
    colors: colors,
    moment: moment,
    done: done,
    total: total,
    evening: evening,
    skyless: skyless,
    pose: pose,
    spark: spark,
    sparkle: frame.sparkle,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final build = _builder.build(size);
    final fit = build.slice
        ? math.max(size.width / build.width, size.height / build.height)
        : math.min(size.width / build.width, size.height / build.height);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(
        (size.width - build.width * fit) / 2,
        (size.height - build.height * fit) / 2,
      )
      ..scale(fit);
    if (mirror) {
      canvas
        ..translate(build.width, 0)
        ..scale(-1, 1);
    }
    for (final shape in build.shapes) {
      final strength = switch (shape.layer) {
        SceneLayer.sky => 1.0,
        SceneLayer.steps => frame.steps,
        SceneLayer.figures => frame.figures,
        SceneLayer.effects => frame.effects,
      };
      final alpha = shape.opacity * strength;
      if (alpha <= 0) continue;
      final lifted =
          shape.layer == SceneLayer.steps || shape.layer == SceneLayer.figures;
      if (lifted && frame.rise != 0) {
        canvas
          ..save()
          ..translate(0, frame.rise);
      }
      final path = AppSvgPath.parse(shape.data);
      final fill = shape.fill;
      if (fill != null) {
        canvas.drawPath(
          path,
          Paint()..color = fill.withValues(alpha: fill.a * alpha),
        );
      }
      final stroke = shape.stroke;
      if (stroke != null && shape.width > 0) {
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = shape.width
          ..color = stroke.withValues(alpha: stroke.a * alpha);
        final dash = shape.dash;
        canvas.drawPath(
          dash == null ? path : _dashed(path, dash[0], dash[1]),
          paint,
        );
      }
      if (lifted && frame.rise != 0) canvas.restore();
    }
    canvas.restore();
  }

  static Path _dashed(Path source, double on, double off) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        out.addPath(metric.extractPath(distance, distance + on), Offset.zero);
        distance += on + off;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(AppSceneStyle old) =>
      old.colors != colors ||
      old.moment != moment ||
      old.done != done ||
      old.total != total ||
      old.evening != evening ||
      old.skyless != skyless ||
      old.pose != pose ||
      old.spark != spark ||
      old.mirror != mirror ||
      old.frame != frame;
}

/// The shapes of a scene and the box they are drawn in.
final class _Built {
  const _Built(this.shapes, this.width, this.height, {required this.slice});

  final List<SceneShape> shapes;
  final double width;
  final double height;

  /// The scene fills its box and crops, instead of fitting inside it.
  final bool slice;
}

/// Builds the design's flat scenes from path data, in the world's colors.
final class _SceneBuilder {
  _SceneBuilder({
    required this.colors,
    required this.moment,
    required this.done,
    required this.total,
    required this.evening,
    required this.skyless,
    required this.pose,
    required this.spark,
    required this.sparkle,
  });

  final AppColors colors;
  final AppSceneMoment moment;
  final int done;
  final int total;
  final bool evening;
  final bool skyless;
  final AppCharacterPose pose;
  final bool spark;
  final double sparkle;

  final List<SceneShape> _shapes = [];
  late double _vw;
  late double _vh;

  Color get _accent => colors.primary;
  Color get _base => colors.background;

  /// The accent toward the world's base.
  Color _l(double t) => Color.lerp(_accent, _base, t)!;

  /// The accent toward the page's lightest color.
  Color _lift(double t) => Color.lerp(_accent, colors.textPrimary, t)!;

  void _add(
    String data, {
    Color? fill,
    Color? stroke,
    double width = 0,
    double opacity = 1,
    List<double>? dash,
    SceneLayer layer = SceneLayer.figures,
  }) => _shapes.add(
    SceneShape(
      data,
      fill: fill,
      stroke: stroke,
      width: width,
      opacity: opacity,
      dash: dash,
      layer: layer,
    ),
  );

  void _sky(double h, {required bool hills}) {
    _add(
      'M0 0H${ScenePaths.n(_vw)}V${ScenePaths.n(_vh)}H0Z',
      fill: _l(0.86),
      layer: SceneLayer.sky,
    );
    if (moment == AppSceneMoment.cover) {
      final cx = _vw * 0.66;
      const cy = 34.0;
      if (evening) {
        _add(
          ScenePaths.crescent(cx, cy, 11),
          fill: _lift(0.55),
          layer: SceneLayer.sky,
        );
        final stars = [
          [_vw * 0.58, 20.0],
          [_vw * 0.79, 16.0],
          [_vw * 0.88, 44.0],
          [_vw * 0.5, 44.0],
        ];
        for (var i = 0; i < stars.length; i++) {
          _add(
            ScenePaths.spark(stars[i][0], stars[i][1], i.isOdd ? 2.2 : 1.6),
            fill: _lift(0.5),
            opacity: 0.8,
            layer: SceneLayer.sky,
          );
        }
      } else {
        _add(
          ScenePaths.circle(cx, cy, 17),
          fill: _l(0.7),
          layer: SceneLayer.sky,
        );
        _add(
          ScenePaths.circle(cx, cy, 11),
          fill: _lift(0.4),
          layer: SceneLayer.sky,
        );
      }
    }
    if (hills) {
      _add(
        'M0 ${ScenePaths.n(h - 40)}C${ScenePaths.n(_vw * 0.25)} ${ScenePaths.n(h - 62)} ${ScenePaths.n(_vw * 0.5)} '
        '${ScenePaths.n(h - 50)} ${ScenePaths.n(_vw * 0.7)} ${ScenePaths.n(h - 70)}'
        'S${ScenePaths.n(_vw * 0.92)} ${ScenePaths.n(h - 80)} ${ScenePaths.n(_vw)} ${ScenePaths.n(h - 74)}'
        'V${ScenePaths.n(_vh)}H0Z',
        fill: _l(0.8),
        layer: SceneLayer.sky,
      );
      _add(
        'M0 ${ScenePaths.n(h - 14)}C${ScenePaths.n(_vw * 0.3)} ${ScenePaths.n(h - 24)} ${ScenePaths.n(_vw * 0.6)} '
        '${ScenePaths.n(h - 16)} ${ScenePaths.n(_vw)} ${ScenePaths.n(h - 22)}V${ScenePaths.n(_vh)}H0Z',
        fill: _l(0.7),
        layer: SceneLayer.sky,
      );
    }
  }

  /// A row of steps; returns each step's center and top.
  List<(double, double)> _steps(
    double x0,
    double x1,
    double base,
    int count,
    int climbed,
    double rise,
  ) {
    final width = (x1 - x0) / count;
    final out = <(double, double)>[];
    for (var i = 0; i < count; i++) {
      final x = x0 + i * width;
      final top = base - (i + 1) * rise;
      final reached = i < climbed;
      _add(
        'M${ScenePaths.n(x)} ${ScenePaths.n(top)}h${ScenePaths.n(width + 0.4)}V${ScenePaths.n(base + 24)}H${ScenePaths.n(x)}Z',
        fill: reached ? _l(0.22) : _l(0.62),
        layer: SceneLayer.steps,
      );
      _add(
        'M${ScenePaths.n(x + 1)} ${ScenePaths.n(top + 0.8)}h${ScenePaths.n(width - 1.6)}',
        stroke: reached ? _lift(0.35) : _l(0.45),
        width: 1.4,
        layer: SceneLayer.steps,
      );
      out.add((x + width / 2, top));
    }
    return out;
  }

  void _flag(double x, double y, double height) {
    _add(
      'M${ScenePaths.n(x)} ${ScenePaths.n(y)}V${ScenePaths.n(y - height)}',
      stroke: _lift(0.25),
      width: 1.8,
    );
    _add(
      'M${ScenePaths.n(x)} ${ScenePaths.n(y - height)}q${ScenePaths.n(height * 0.28)} ${ScenePaths.n(-height * 0.06)} '
      '${ScenePaths.n(height * 0.55)} ${ScenePaths.n(height * 0.16)}'
      'q${ScenePaths.n(-height * 0.27)} ${ScenePaths.n(height * 0.22)} '
      '${ScenePaths.n(-height * 0.55)} ${ScenePaths.n(height * 0.17)}Z',
      fill: _lift(0.15),
    );
  }

  void _figure(double x, double y, double s, {required bool arms}) {
    final body = _l(0.3);
    final head = _lift(0.45);
    _add(
      'M${ScenePaths.n(x - 4.5 * s)} ${ScenePaths.n(y)}L${ScenePaths.n(x - 3.4 * s)} ${ScenePaths.n(y - 13 * s)}'
      'Q${ScenePaths.n(x)} ${ScenePaths.n(y - 16.5 * s)} ${ScenePaths.n(x + 3.4 * s)} ${ScenePaths.n(y - 13 * s)}'
      'L${ScenePaths.n(x + 4.5 * s)} ${ScenePaths.n(y)}Z',
      fill: body,
    );
    _add(ScenePaths.circle(x, y - 19.5 * s, 3.4 * s), fill: head);
    if (arms) {
      _add(
        'M${ScenePaths.n(x - 3 * s)} ${ScenePaths.n(y - 13 * s)}l${ScenePaths.n(-3.5 * s)} ${ScenePaths.n(-7 * s)}'
        'M${ScenePaths.n(x + 3 * s)} ${ScenePaths.n(y - 13 * s)}l${ScenePaths.n(3.5 * s)} ${ScenePaths.n(-7 * s)}',
        stroke: body,
        width: 2.2 * s,
      );
    }
  }

  void _card(double x, double y, {required bool checked}) {
    _add(
      ScenePaths.rect(x, y, 30, 21, 5),
      fill: colors.surface,
      stroke: _l(0.5),
      width: 1,
    );
    if (checked) {
      _add(
        'M${ScenePaths.n(x + 7)} ${ScenePaths.n(y + 11)}l${ScenePaths.n(3.6)} ${ScenePaths.n(3.6)}l${ScenePaths.n(7.5)} ${ScenePaths.n(-7.5)}',
        stroke: _accent,
        width: 2.2,
      );
    } else {
      _add(
        ScenePaths.circle(x + 8.5, y + 10.5, 3.4),
        stroke: _l(0.35),
        width: 1.4,
      );
      _add(
        'M${ScenePaths.n(x + 15)} ${ScenePaths.n(y + 10.5)}h${ScenePaths.n(9)}',
        stroke: _l(0.5),
        width: 1.6,
      );
    }
  }

  void _plant(double px, double base, double grow, {required bool bloom}) {
    final height = 14 + 30 * grow;
    final leaves = 1 + (3 * grow).round();
    _add(
      'M${ScenePaths.n(px - 8)} ${ScenePaths.n(base - 13)}H${ScenePaths.n(px + 8)}L${ScenePaths.n(px + 6)} ${ScenePaths.n(base)}'
      'H${ScenePaths.n(px - 6)}Z',
      fill: _l(0.5),
    );
    _add(
      'M${ScenePaths.n(px)} ${ScenePaths.n(base - 13)}Q${ScenePaths.n(px - 2)} ${ScenePaths.n(base - 13 - height / 2)} '
      '${ScenePaths.n(px)} ${ScenePaths.n(base - 13 - height)}',
      stroke: _l(0.3),
      width: 1.6,
    );
    for (var i = 0; i < leaves; i++) {
      final y = base - 17 - i * (height - 6) / math.max(1, leaves);
      final dir = i.isOdd ? -1.0 : 1.0;
      _add(
        ScenePaths.leaf(px, y, dir, 6.0 + (i == 0 ? 1 : 0)),
        fill: i.isOdd ? _l(0.28) : _l(0.15),
      );
    }
    if (bloom) {
      _add(
        ScenePaths.circle(px, base - 13 - height, 4),
        fill: _lift(0.45),
        layer: SceneLayer.effects,
      );
      _add(
        ScenePaths.circle(px, base - 13 - height, 1.6),
        fill: _l(0.1),
        layer: SceneLayer.effects,
      );
    }
  }

  void _sparkles(List<List<double>> points) {
    for (var i = 0; i < points.length; i++) {
      _add(
        ScenePaths.spark(
          points[i][0],
          points[i][1],
          sparkle * (i.isOdd ? 3 : 4.5),
        ),
        fill: i % 3 == 1 ? _l(0.1) : _lift(0.4),
        layer: SceneLayer.effects,
      );
    }
  }

  _Built build(Size size) {
    final climbed = math.max(0, math.min(total, done));
    var slice = false;
    switch (moment) {
      case AppSceneMoment.cover:
        _vh = 200;
        _vw = math.max(
          300,
          math.min(1000, (200 * size.width / size.height).roundToDouble()),
        );
        slice = true;
        _cover(climbed);
      case AppSceneMoment.thumb:
        _vw = 160;
        _vh = 100;
        slice = true;
        _thumb();
      case AppSceneMoment.empty:
        _vw = 240;
        _vh = 160;
        _empty();
      case AppSceneMoment.done:
        _vw = 240;
        _vh = 160;
        _allDone();
      case AppSceneMoment.pose:
        _vw = 120;
        _vh = 120;
        _pose();
      case AppSceneMoment.intro:
        _vw = size.width;
        _vh = size.height;
        _intro();
    }
    return _Built(_shapes, _vw, _vh, slice: slice);
  }

  void _cover(int climbed) {
    const base = 184.0;
    _sky(_vh, hills: true);
    final x0 = _vw * 0.4;
    final x1 = _vw - 22;
    final rise = math.min(15.0, 108 / total);
    final steps = _steps(x0, x1, base, total, climbed, rise);
    final k = climbed - 1;
    final width = (x1 - x0) / total;
    final fx = k < 0 ? x0 - 10 : steps[k].$1;
    final fy = k < 0 ? base - 4 : steps[k].$2;
    final complete = climbed >= total;
    _card(_vw * 0.6, 100, checked: true);
    _card(_vw * 0.77, 66, checked: complete);
    _plant(_vw * 0.08 + 6, 190, climbed / total, bloom: complete);
    _flag(fx, fy, 30);
    _figure(fx - math.max(9, width * 0.38), fy, 0.95, arms: complete);
    if (complete) {
      _sparkles([
        [fx + 18, fy - 34],
        [fx - 22, fy - 40],
        [fx + 6, fy - 52],
        [_vw * 0.52, 70],
      ]);
    }
  }

  void _bud(double x, double y, double s, AppCharacterPose pose) =>
      AppCharacterDrawing.bud(
        _shapes,
        SceneInk(colors),
        x: x,
        y: y,
        s: s,
        pose: pose,
      );

  void _empty() {
    _add(ScenePaths.circle(120, 84, 66), fill: _l(0.86), layer: SceneLayer.sky);
    _add('M30 138H210', stroke: _l(0.6), width: 2, layer: SceneLayer.sky);
    _steps(138, 196, 138, 3, 0, 12);
    _bud(98, 138, 0.9, AppCharacterPose.wait);
    _add(
      ScenePaths.rect(126, 70, 44, 34, 7),
      fill: colors.surface,
      stroke: _l(0.5),
      width: 1.2,
      dash: const [4, 3],
    );
    _plant(52, 138, 0.15, bloom: false);
  }

  void _allDone() {
    _add(ScenePaths.circle(120, 84, 66), fill: _l(0.84), layer: SceneLayer.sky);
    _add('M30 138H210', stroke: _l(0.6), width: 2, layer: SceneLayer.sky);
    final steps = _steps(96, 196, 138, 5, 5, 13);
    final top = steps[4];
    _bud(top.$1 - 4, top.$2, 0.62, AppCharacterPose.celebrate);
    _plant(54, 138, 1, bloom: true);
    _sparkles([
      [top.$1 + 26, top.$2 - 34],
      [top.$1 - 26, top.$2 - 44],
      [top.$1 + 4, top.$2 - 58],
      [70, 52],
      [176, 30],
    ]);
  }

  void _pose() {
    _add(ScenePaths.circle(60, 64, 46), fill: _l(0.86), layer: SceneLayer.sky);
    _add('M18 104H102', stroke: _l(0.6), width: 1.6, layer: SceneLayer.sky);
    _bud(56, 104, 1.05, pose);
    switch (pose) {
      case AppCharacterPose.celebrate:
        _sparkles([
          [22, 34],
          [96, 30],
          [100, 62],
        ]);
      case AppCharacterPose.work:
        _add(
          ScenePaths.rect(78, 70, 26, 20, 4),
          fill: colors.surface,
          stroke: _l(0.5),
          width: 1,
        );
      case AppCharacterPose.wait:
        _add(
          ScenePaths.rect(80, 70, 26, 20, 4),
          stroke: _l(0.45),
          width: 1.2,
          dash: const [3, 3],
        );
      case AppCharacterPose.welcome ||
          AppCharacterPose.present ||
          AppCharacterPose.think ||
          AppCharacterPose.rest:
        break;
    }
  }

  void _intro() {
    final top = _vh - 78;
    final ground = _vh - 12;
    _add(
      'M0 ${ScenePaths.n(top + 24)}Q0 ${ScenePaths.n(top)} 24 ${ScenePaths.n(top)}'
      'H${ScenePaths.n(_vw - 24)}Q${ScenePaths.n(_vw)} ${ScenePaths.n(top)} '
      '${ScenePaths.n(_vw)} ${ScenePaths.n(top + 24)}V${ScenePaths.n(_vh)}H0Z',
      fill: _l(0.8),
      layer: SceneLayer.sky,
    );
    _add(
      ScenePaths.crescent(_vw * 0.82, top + 24, 7),
      fill: _lift(0.55),
      opacity: 0.9,
      layer: SceneLayer.sky,
    );
    _add(
      'M0 ${ScenePaths.n(_vh - 34)}C${ScenePaths.n(_vw * 0.25)} '
      '${ScenePaths.n(_vh - 48)} ${ScenePaths.n(_vw * 0.5)} '
      '${ScenePaths.n(_vh - 36)} ${ScenePaths.n(_vw * 0.75)} '
      '${ScenePaths.n(_vh - 50)}S${ScenePaths.n(_vw)} ${ScenePaths.n(_vh - 44)} '
      '${ScenePaths.n(_vw)} ${ScenePaths.n(_vh - 42)}V${ScenePaths.n(_vh)}H0Z',
      fill: _l(0.7),
      layer: SceneLayer.sky,
    );
    _add(
      'M0 ${ScenePaths.n(_vh - 16)}C${ScenePaths.n(_vw * 0.3)} '
      '${ScenePaths.n(_vh - 24)} ${ScenePaths.n(_vw * 0.6)} '
      '${ScenePaths.n(_vh - 14)} ${ScenePaths.n(_vw)} ${ScenePaths.n(_vh - 20)}'
      'V${ScenePaths.n(_vh)}H0Z',
      fill: _l(0.58),
      layer: SceneLayer.sky,
    );
    final steps = _steps(_vw * 0.7, _vw - 26, ground, 3, 2, 8);
    _flag(steps[2].$1, steps[2].$2, 20);
    _plant(_vw * 0.14, ground + 2, 0.55, bloom: false);
    _add(
      ScenePaths.circle(_vw / 2, ground - 36, 62),
      fill: _l(0.6),
      opacity: 0.22,
      layer: SceneLayer.sky,
    );
    _bud(_vw / 2, ground, 1.95, pose);
    if (spark) {
      _sparkles([
        [_vw / 2 - 70, top - 4],
        [_vw / 2 + 74, top + 6],
        [_vw / 2 - 40, 14],
      ]);
    }
  }

  void _thumb() {
    if (!skyless) {
      _add('M0 0H160V100H0Z', fill: _l(0.86), layer: SceneLayer.sky);
    }
    const hill = 'M0 78C40 64 80 74 112 62S150 58 160 60V100H0Z';
    switch (colors.world) {
      case AppWorld.achieve:
        _add(hill, fill: _l(0.76), layer: SceneLayer.sky);
        final steps = _steps(70, 148, 92, 5, 3, 10);
        _flag(steps[2].$1, steps[2].$2, 20);
        // A small card in the corner, scaled to 0.8 of the full one.
        _add(
          ScenePaths.rect(28, 30, 24, 16.8, 4),
          fill: colors.surface,
          stroke: _l(0.5),
          width: 1,
        );
        _add(
          'M${ScenePaths.n(28 + 5.6)} ${ScenePaths.n(30 + 8.8)}l${ScenePaths.n(2.88)} ${ScenePaths.n(2.88)}'
          'l${ScenePaths.n(6)} ${ScenePaths.n(-6)}',
          stroke: _accent,
          width: 1.76,
        );
        _add(
          ScenePaths.crescent(122, 20, 7),
          fill: _lift(0.55),
          layer: SceneLayer.sky,
        );
      case AppWorld.home:
        _add(
          ScenePaths.circle(124, 26, 10),
          fill: _lift(0.4),
          layer: SceneLayer.sky,
        );
        _add(hill, fill: _l(0.74), layer: SceneLayer.sky);
        _add('M56 84V58L76 44L96 58V84Z', fill: _l(0.4));
        _add('M52 60L76 41L100 60', stroke: _lift(0.2), width: 3);
        _add(ScenePaths.rect(70, 66, 12, 18, 2), fill: _l(0.75));
        _add(ScenePaths.rect(84, 60, 8, 8, 1.5), fill: _lift(0.5));
        _add(ScenePaths.circle(126, 66, 13), fill: _l(0.3));
        _add('M126 78V92', stroke: _l(0.4), width: 3);
      case AppWorld.serenity:
        if (!skyless) {
          _add('M0 0H160V100H0Z', fill: _l(0.9), layer: SceneLayer.sky);
        }
        _add(
          ScenePaths.crescent(40, 28, 10),
          fill: _lift(0.5),
          layer: SceneLayer.sky,
        );
        const stars = [
          [22.0, 50.0],
          [62.0, 18.0],
          [136.0, 22.0],
          [146.0, 52.0],
        ];
        for (var i = 0; i < stars.length; i++) {
          _add(
            ScenePaths.spark(stars[i][0], stars[i][1], i.isOdd ? 2 : 2.8),
            fill: _lift(0.45),
            layer: SceneLayer.sky,
          );
        }
        _add('M58 100V54a22 22 0 0 1 44 0V100Z', fill: _l(0.7));
        _add(
          'M66 100V56a14 14 0 0 1 28 0V100',
          stroke: _lift(0.25),
          width: 1.6,
        );
        _add('M80 30v6', stroke: _lift(0.3), width: 1.2);
        _add('M75 44Q80 36 85 44L86 56L80 62L74 56Z', fill: _lift(0.35));
        _add(ScenePaths.circle(80, 51, 2.2), fill: _l(0.85));
      case AppWorld.balance:
        _add(hill, fill: _l(0.76), layer: SceneLayer.sky);
        _add('M80 30V84M64 84H96M50 40H110', stroke: _lift(0.2), width: 2.4);
        _add('M50 40L42 58H58Z', fill: _l(0.3));
        _add('M110 40L102 58H118Z', fill: _l(0.3));
        _add(ScenePaths.circle(80, 28, 3.2), fill: _lift(0.3));
        for (var i = 0; i < 3; i++) {
          _add(
            ScenePaths.rect(124, 80 - i * 6.0, 18, 5, 2.5),
            fill: i == 2 ? _lift(0.35) : _l(0.35),
          );
        }
        _add(ScenePaths.rect(20, 66, 18, 20, 5), fill: _l(0.55));
        _add(ScenePaths.leaf(29, 64, 1, 6), fill: _l(0.2));
      case AppWorld.wellbeing:
        _add(
          ScenePaths.circle(120, 30, 12),
          fill: _lift(0.4),
          layer: SceneLayer.sky,
        );
        _add(hill, fill: _l(0.76), layer: SceneLayer.sky);
        _add(
          'M20 100C50 86 40 76 76 72S120 66 112 58',
          stroke: _l(0.55),
          width: 7,
        );
        _add(
          'M20 100C50 86 40 76 76 72S120 66 112 58',
          stroke: _lift(0.2),
          width: 1.4,
          dash: const [3, 4],
        );
        _add(ScenePaths.leaf(36, 60, 1, 10), fill: _l(0.2));
        _add(
          'M136 70C132 76 130 79 130 82a6 6 0 0 0 12 0C142 79 140 76 136 70Z',
          fill: _lift(0.3),
        );
    }
  }
}
