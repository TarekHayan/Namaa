import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Which layer of a scene a shape belongs to. A scene's motion shows each
/// layer on its own: the sky first, then the steps, the figures, the effects.
enum SceneLayer { sky, steps, figures, effects }

/// One shape of a scene: SVG path data and how it is painted.
@immutable
final class SceneShape {
  const SceneShape(
    this.data, {
    this.fill,
    this.stroke,
    this.width = 0,
    this.opacity = 1,
    this.dash,
    this.layer = SceneLayer.figures,
  });

  final String data;
  final Color? fill;
  final Color? stroke;
  final double width;
  final double opacity;

  /// The dash and the gap of a dashed stroke.
  final List<double>? dash;
  final SceneLayer layer;
}

/// The path data of the shapes the design's scenes are made of, in the
/// design's viewBox units.
abstract final class ScenePaths {
  /// A number rounded to one decimal, as the design writes its path data.
  static String n(double v) => ((v * 10).round() / 10).toString();

  static String circle(double x, double y, double r) =>
      'M${n(x - r)} ${n(y)}a${n(r)} ${n(r)} 0 1 0 ${n(2 * r)} 0'
      'a${n(r)} ${n(r)} 0 1 0 ${n(-2 * r)} 0Z';

  static String rect(double x, double y, double w, double h, double radius) {
    final r = math.min(radius, math.min(w / 2, h / 2));
    return 'M${n(x + r)} ${n(y)}H${n(x + w - r)}'
        'Q${n(x + w)} ${n(y)} ${n(x + w)} ${n(y + r)}'
        'V${n(y + h - r)}'
        'Q${n(x + w)} ${n(y + h)} ${n(x + w - r)} ${n(y + h)}'
        'H${n(x + r)}'
        'Q${n(x)} ${n(y + h)} ${n(x)} ${n(y + h - r)}'
        'V${n(y + r)}'
        'Q${n(x)} ${n(y)} ${n(x + r)} ${n(y)}Z';
  }

  static String spark(double x, double y, double r) =>
      'M${n(x)} ${n(y - r)}Q${n(x)} ${n(y)} ${n(x + r)} ${n(y)}'
      'Q${n(x)} ${n(y)} ${n(x)} ${n(y + r)}'
      'Q${n(x)} ${n(y)} ${n(x - r)} ${n(y)}'
      'Q${n(x)} ${n(y)} ${n(x)} ${n(y - r)}Z';

  static String leaf(double x, double y, double dir, double s) =>
      'M${n(x)} ${n(y)}q${n(dir * s * 0.6)} ${n(-s * 0.9)} '
      '${n(dir * s * 1.5)} ${n(-s * 0.55)}'
      'q${n(-dir * s * 0.45)} ${n(s * 0.75)} '
      '${n(-dir * s * 1.5)} ${n(s * 0.55)}Z';

  static String crescent(double x, double y, double r) =>
      'M${n(x + r * 0.2)} ${n(y - r)}'
      'a${n(r)} ${n(r)} 0 1 0 ${n(r * 0.8)} ${n(r * 1.75)}'
      'a${n(r * 0.82)} ${n(r * 0.82)} 0 1 1 ${n(-r * 0.8)} ${n(-r * 1.75)}Z';
}
