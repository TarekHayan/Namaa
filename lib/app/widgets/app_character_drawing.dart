import 'package:flutter/widgets.dart';

import 'app_scene_shapes.dart';

/// The poses of a world's character. Every pose keeps the same body, plant
/// and face; only the arms and the small props change.
enum AppCharacterPose {
  /// Both arms open: a greeting.
  welcome,

  /// One arm out: showing something.
  present,

  /// One hand up and a thought: thinking.
  think,

  /// A hand at its side and a pencil: working.
  work,

  /// Both arms up: celebrating.
  celebrate,

  /// Seated on a cushion, eyes closed: resting.
  rest,

  /// Arms down: waiting for the first thing to do.
  wait,
}

/// Draws «بُرعُم» (Bud), the guide of «إنجاز»: a soft bell of a body lit from
/// one side, two leaves of a sprout on its head (its signature, kept at every
/// size and in every pose), a check badge on its chest, two calm eyes and a
/// small smile.
///
/// The drawing is the design's path data, written in a 120 unit viewBox and
/// scaled by [s]; the colors are mixes of the world's accent into its base
/// ([SceneInk]), so the character holds no color of its own. Another world's
/// character is another drawing of the same shape list.
abstract final class AppCharacterDrawing {
  /// Appends Bud standing with its feet at ([x], [y]) at scale [s].
  static void bud(
    List<SceneShape> out,
    SceneInk ink, {
    required double x,
    required double y,
    required double s,
    required AppCharacterPose pose,
  }) {
    final n = ScenePaths.n;
    final acc = ink.accent;
    final on = ink.onAccent;
    final arm = ink.lift(0.18);
    final shade = ink.mix(acc, ink.base, 0.34);
    final sit = pose == AppCharacterPose.rest ? 6 * s : 0.0;
    final by = y + sit;
    String px(double v) => n(x + v * s);
    String py(double v) => n(by + v * s);

    void add(
      String data, {
      Color? fill,
      Color? stroke,
      double width = 0,
      double opacity = 1,
      List<double>? dash,
      SceneLayer layer = SceneLayer.figures,
    }) => out.add(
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

    // The ground shadow.
    add(
      'M${px(-21)} ${n(y + 1 * s)}a${n(21 * s)} ${n(3.2 * s)} 0 1 0 '
      '${n(42 * s)} 0a${n(21 * s)} ${n(3.2 * s)} 0 1 0 ${n(-42 * s)} 0Z',
      fill: ink.base,
      opacity: 0.5,
    );
    if (pose == AppCharacterPose.rest) {
      add(
        ScenePaths.rect(x - 22 * s, y + 2 * s, 44 * s, 8 * s, 4 * s),
        fill: ink.l(0.55),
      );
    }
    // The feet.
    add(
      ScenePaths.rect(x - 11 * s, by - 5 * s, 8.5 * s, 6 * s, 3 * s),
      fill: shade,
    );
    add(
      ScenePaths.rect(x + 2.5 * s, by - 5 * s, 8.5 * s, 6 * s, 3 * s),
      fill: shade,
    );
    // The sprout: a stem and two leaves.
    add(
      'M${px(0)} ${py(-42)}Q${px(0.8)} ${py(-47)} ${px(0)} ${py(-51)}',
      stroke: ink.lift(0.3),
      width: 1.8 * s,
    );
    add(
      ScenePaths.leaf(x, by - 47.5 * s, 1, 4.6 * s),
      fill: pose == AppCharacterPose.celebrate
          ? ink.lift(0.55)
          : ink.lift(0.38),
    );
    add(ScenePaths.leaf(x, by - 50 * s, -1, 4 * s), fill: ink.lift(0.22));
    // The body: a soft bell, lit from the left.
    add(
      'M${px(-17)} ${py(-13)}V${py(-25)}'
      'C${px(-17)} ${py(-36)} ${px(-9.5)} ${py(-43)} ${px(0)} ${py(-43)}'
      'C${px(9.5)} ${py(-43)} ${px(17)} ${py(-36)} ${px(17)} ${py(-25)}'
      'V${py(-13)}Q${px(17)} ${py(-5)} ${px(9)} ${py(-5)}H${px(-9)}'
      'Q${px(-17)} ${py(-5)} ${px(-17)} ${py(-13)}Z',
      fill: acc,
    );
    add(
      'M${px(5.5)} ${py(-42.7)}C${px(13.5)} ${py(-40)} ${px(17)} ${py(-33)} '
      '${px(17)} ${py(-25)}V${py(-13)}Q${px(17)} ${py(-5)} ${px(9)} ${py(-5)}'
      'H${px(1)}C${px(10.5)} ${py(-9)} ${px(12)} ${py(-32)} '
      '${px(5.5)} ${py(-42.7)}Z',
      fill: shade,
      opacity: 0.32,
    );
    add(
      'M${px(-12.5)} ${py(-29)}Q${px(-11.5)} ${py(-37)} ${px(-5)} ${py(-40.2)}',
      stroke: ink.lift(0.6),
      width: 2 * s,
      opacity: 0.55,
    );
    // The face: two calm eyes and a small smile.
    if (pose == AppCharacterPose.rest) {
      add(
        'M${px(-9)} ${py(-28)}q${n(2.6 * s)} ${n(2.4 * s)} ${n(5.2 * s)} 0'
        'M${px(3.8)} ${py(-28)}q${n(2.6 * s)} ${n(2.4 * s)} ${n(5.2 * s)} 0',
        stroke: on,
        width: 1.6 * s,
      );
    } else {
      add(
        ScenePaths.rect(x - 8.2 * s, by - 31 * s, 3.8 * s, 5.6 * s, 1.9 * s),
        fill: on,
      );
      add(
        ScenePaths.rect(x + 4.4 * s, by - 31 * s, 3.8 * s, 5.6 * s, 1.9 * s),
        fill: on,
      );
      add(
        ScenePaths.circle(x - 6.3 * s, by - 29.6 * s, 0.7 * s),
        fill: acc,
        opacity: 0.9,
      );
      add(
        ScenePaths.circle(x + 6.3 * s, by - 29.6 * s, 0.7 * s),
        fill: acc,
        opacity: 0.9,
      );
    }
    add(
      'M${px(-3.2)} ${py(-21)}Q${px(0)} ${py(-18)} ${px(3.2)} ${py(-21)}',
      stroke: on,
      width: 1.6 * s,
      opacity: 0.9,
    );
    // The emblem: a small check badge on the chest.
    add(
      ScenePaths.circle(x, by - 11.5 * s, 4.8 * s),
      fill: ink.lift(0.55),
      opacity: 0.9,
    );
    add(
      'M${px(-2.7)} ${py(-11.4)}l${n(1.4 * s)} ${n(1.5 * s)}'
      'l${n(3.7 * s)} ${n(-4.4 * s)}',
      stroke: shade,
      width: 1.5 * s,
    );
    // The arms and props, by pose.
    switch (pose) {
      case AppCharacterPose.celebrate:
        add(
          'M${n(x - 16 * s)} ${n(by - 26 * s)}q${n(-9 * s)} ${n(-6 * s)} '
          '${n(-9 * s)} ${n(-17 * s)}'
          'M${n(x + 16 * s)} ${n(by - 26 * s)}q${n(9 * s)} ${n(-6 * s)} '
          '${n(9 * s)} ${n(-17 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
      case AppCharacterPose.work:
        add(
          'M${n(x - 16 * s)} ${n(by - 20 * s)}q${n(-5 * s)} ${n(5 * s)} '
          '${n(-4 * s)} ${n(11 * s)}'
          'M${n(x + 16 * s)} ${n(by - 22 * s)}q${n(8 * s)} 0 '
          '${n(12 * s)} ${n(-7 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
        add(
          'M${n(x + 26 * s)} ${n(by - 27 * s)}l${n(6 * s)} ${n(-9 * s)}',
          stroke: ink.lift(0.5),
          width: 2.4 * s,
        );
      case AppCharacterPose.rest:
        add(
          'M${n(x - 16 * s)} ${n(by - 18 * s)}q${n(8 * s)} ${n(6 * s)} '
          '${n(14 * s)} ${n(4 * s)}'
          'M${n(x + 16 * s)} ${n(by - 18 * s)}q${n(-6 * s)} ${n(6 * s)} '
          '${n(-10 * s)} ${n(4 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
        add(
          ScenePaths.rect(x - 6 * s, by - 18 * s, 10 * s, 9 * s, 2 * s),
          fill: ink.surface,
          stroke: ink.l(0.5),
          width: 1,
        );
        add(
          'M${n(x - 3 * s)} ${n(by - 22 * s)}q${n(-2 * s)} ${n(-3 * s)} '
          '0 ${n(-6 * s)}'
          'M${n(x + 1 * s)} ${n(by - 22 * s)}q${n(-2 * s)} ${n(-3 * s)} '
          '0 ${n(-6 * s)}',
          stroke: ink.l(0.4),
          width: 1.2,
          layer: SceneLayer.effects,
        );
      case AppCharacterPose.welcome:
        String side(double sx) =>
            'M${n(x + sx * 16 * s)} ${n(by - 22 * s)}'
            'Q${n(x + sx * 27 * s)} ${n(by - 19 * s)} '
            '${n(x + sx * 32 * s)} ${n(by - 32 * s)}';
        add(side(-1) + side(1), stroke: arm, width: 3.4 * s);
        add(ScenePaths.circle(x - 32 * s, by - 32 * s, 2.3 * s), fill: arm);
        add(ScenePaths.circle(x + 32 * s, by - 32 * s, 2.3 * s), fill: arm);
        add(
          ScenePaths.spark(x + 30 * s, by - 48 * s, 3 * s),
          fill: ink.lift(0.4),
          layer: SceneLayer.effects,
        );
      case AppCharacterPose.present:
        add(
          'M${n(x + 16 * s)} ${n(by - 22 * s)}Q${n(x + 28 * s)} '
          '${n(by - 24 * s)} ${n(x + 37 * s)} ${n(by - 12 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
        add(ScenePaths.circle(x + 37 * s, by - 12 * s, 2.3 * s), fill: arm);
        add(
          'M${n(x - 16 * s)} ${n(by - 22 * s)}q${n(-4 * s)} ${n(6 * s)} '
          '${n(-2 * s)} ${n(13 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
      case AppCharacterPose.think:
        add(
          'M${n(x + 16 * s)} ${n(by - 22 * s)}Q${n(x + 28 * s)} '
          '${n(by - 22 * s)} ${n(x + 22 * s)} ${n(by - 36 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
        add(ScenePaths.circle(x + 22 * s, by - 36 * s, 2.3 * s), fill: arm);
        add(
          ScenePaths.circle(x + 28 * s, by - 44 * s, 1.2 * s),
          fill: ink.lift(0.4),
          layer: SceneLayer.effects,
        );
        add(
          ScenePaths.circle(x + 32 * s, by - 49 * s, 1.7 * s),
          fill: ink.lift(0.4),
          layer: SceneLayer.effects,
        );
        add(
          ScenePaths.spark(x + 38 * s, by - 56 * s, 3.8 * s),
          fill: ink.lift(0.4),
          layer: SceneLayer.effects,
        );
        add(
          'M${n(x - 16 * s)} ${n(by - 22 * s)}q${n(-4 * s)} ${n(6 * s)} '
          '${n(-2 * s)} ${n(13 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
      case AppCharacterPose.wait:
        add(
          'M${n(x - 16 * s)} ${n(by - 22 * s)}q${n(-4 * s)} ${n(6 * s)} '
          '${n(-2 * s)} ${n(13 * s)}'
          'M${n(x + 16 * s)} ${n(by - 22 * s)}q${n(4 * s)} ${n(6 * s)} '
          '${n(2 * s)} ${n(13 * s)}',
          stroke: arm,
          width: 3.4 * s,
        );
    }
  }
}
