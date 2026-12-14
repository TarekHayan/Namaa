import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_flight.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// The anchors of the open page's head (see [MatrixPartRects.head]).
const Object kMatrixHeadSurface = #matrixHeadSurface;
const Object kMatrixHeadIcon = #matrixHeadIcon;
const Object kMatrixHeadName = #matrixHeadName;
const Object kMatrixHeadCount = #matrixHeadCount;

/// The global rects of what travels when a phone tile becomes its page (or
/// goes back): the part's surface, its icon tile, its name with its meaning,
/// and its count.
final class MatrixPartRects {
  const MatrixPartRects({
    required this.surface,
    required this.icon,
    required this.name,
    required this.count,
  });

  final Rect surface;
  final Rect icon;
  final Rect name;
  final Rect count;

  /// The tile of [quadrant] in the overview; null when any rect is missing.
  static MatrixPartRects? tile(MatrixFlights flights, EisenhowerQuadrant q) =>
      _of(
        flights,
        ('part', q),
        ('icon', q),
        ('tile-name', q),
        ('tile-count', q),
      );

  /// The head of the open page; null when any rect is missing.
  static MatrixPartRects? head(MatrixFlights flights) => _of(
    flights,
    kMatrixHeadSurface,
    kMatrixHeadIcon,
    kMatrixHeadName,
    kMatrixHeadCount,
  );

  static MatrixPartRects? _of(
    MatrixFlights flights,
    Object surface,
    Object icon,
    Object name,
    Object count,
  ) {
    final rects = [
      for (final id in [surface, icon, name, count]) flights.rectOf(id),
    ];
    if (rects.any((rect) => rect == null || rect.isEmpty)) return null;
    return MatrixPartRects(
      surface: rects[0]!,
      icon: rects[1]!,
      name: rects[2]!,
      count: rects[3]!,
    );
  }
}

/// The flight of a tile into its page ([opening]) or back: its tinted surface
/// goes from [from] to [to] (and its border and edge fade out at the end of
/// opening, in at the start of going back) while the icon tile, the name with
/// its meaning and the count travel on their own; the two sizes of the name
/// and of the count crossfade, so no text is ever scaled.
Widget Function(BuildContext, double, MatrixFlightTarget?, Offset)
matrixPartFlightBuilder({
  required MatrixEnv env,
  required EisenhowerQuadrant quadrant,
  required AppColors colors,
  required MatrixPartRects from,
  required MatrixPartRects to,
  required bool opening,
}) => (context, t, _, origin) {
  final look = TaskPriorityLook.of(colors, quadrant);
  final tone = look.tone;
  Rect at(Rect a, Rect b) => Rect.lerp(a.shift(-origin), b.shift(-origin), t)!;
  final surface = at(from.surface, to.surface);
  final name = at(from.name, to.name);
  final count = at(from.count, to.count);
  // How far along the head's (big) text is.
  final big = opening ? t : 1 - t;
  final edge = opening
      ? 1 - const Interval(0.7, 1).transform(t)
      : const Interval(0, 0.3).transform(t);
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fromRect(
        rect: surface,
        child: Opacity(
          opacity: edge,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tone.fill,
              borderRadius: AppRadii.lgXlAll,
              border: Border.all(color: tone.border),
            ),
          ),
        ),
      ),
      Positioned.fromRect(
        rect: at(from.icon, to.icon),
        child: FittedBox(child: MatrixIconTile(quadrant: quadrant)),
      ),
      for (final (isBig, opacity) in [(false, 1 - big), (true, big)])
        Positioned(
          left: name.left,
          top: name.top,
          width: name.width,
          child: Opacity(
            opacity: opacity,
            child: MatrixNameBlock(env: env, quadrant: quadrant, big: isBig),
          ),
        ),
      for (final (isBig, opacity) in [(false, 1 - big), (true, big)])
        Positioned.fromRect(
          rect: count,
          child: Opacity(
            opacity: opacity,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: MatrixCount(
                count: env.tasksOf(quadrant).length,
                color: look.color,
                size: isBig ? AppSizes.matrixCountLg : null,
              ),
            ),
          ),
        ),
    ],
  );
};

/// How long the flight of an opening or a going back lasts.
Duration matrixPartFlightDuration({required bool opening}) =>
    opening ? AppMotion.matrixPageOpen : AppMotion.matrixPageBack;
