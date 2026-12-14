/// The four priority colors (the Eisenhower quadrants) and what each one is
/// made of: its tinted fill, border, edge and the strengths of its parts.
/// A priority is told apart by its color, its icon and its edge together,
/// never by color alone. Widgets read a tone by name through
/// `AppColors.priority`; the theme does not know the Tasks feature.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The four priorities, most to least pressing.
enum AppPriority { doFirst, schedule, delegate, eliminate }

/// One priority: its solid [color] and the tints and edge drawn from it.
@immutable
final class AppPriorityTone {
  const AppPriorityTone._({
    required this.color,
    required this.fill,
    required this.border,
    required this.edge,
    required this.edgeWidth,
    required this.edgeDashed,
    required this.iconFill,
    required this.addFill,
    required this.dropMessageFill,
    required this.dragOverFill,
    required this.dockFill,
    required this.dockOverFill,
    required this.ring,
    required this.emptyBorder,
    required this.glow,
    required this.glowFade,
  });

  /// A tone of [color]: the part's fill and border strengths, the inline-start
  /// edge (its width, dashes and strength) and the icon tile's fill.
  factory AppPriorityTone._of(
    Color color, {
    required double fill,
    required double border,
    required double edgeWidth,
    required double iconFill,
    double edgeStrength = 1,
    bool edgeDashed = false,
  }) {
    Color tint(double alpha) => color.withValues(alpha: alpha);
    return AppPriorityTone._(
      color: color,
      fill: tint(fill),
      border: tint(border),
      edge: tint(edgeStrength),
      edgeWidth: edgeWidth,
      edgeDashed: edgeDashed,
      iconFill: tint(iconFill),
      addFill: tint(0.14),
      dropMessageFill: tint(0.28),
      dragOverFill: tint(0.34),
      dockFill: tint(0.22),
      dockOverFill: tint(0.45),
      ring: tint(0.35),
      emptyBorder: tint(0.4),
      glow: tint(0.16),
      glowFade: tint(0),
    );
  }

  /// The priority's own color: its icon, count, check and text.
  final Color color;

  /// The tint over the page behind a part, and the tint of its border.
  final Color fill;
  final Color border;

  /// The bar at the inline-start edge of a part: its color, width, and
  /// whether it is drawn in dashes.
  final Color edge;
  final double edgeWidth;
  final bool edgeDashed;

  /// The fill of the icon tile, and of the «+» button.
  final Color iconFill;
  final Color addFill;

  /// The fill behind the «drop here» message, and a part a task hovers over.
  final Color dropMessageFill;
  final Color dragOverFill;

  /// The fill of a dock slot, and of the one a task hovers over.
  final Color dockFill;
  final Color dockOverFill;

  /// The 2 px ring around a part that wakes for a drag, and a hovered one.
  final Color ring;

  /// The dashed outline of an empty part's box.
  final Color emptyBorder;

  /// The glow at the top of an open part's page, and where it fades to.
  final Color glow;
  final Color glowFade;
}

/// The four tones of a theme.
@immutable
final class AppPriorityPalette {
  /// The tones of four colors, with the strengths of direction A (Claude
  /// Design, 2026-12-14): the more pressing a priority, the stronger its
  /// fill, border and edge.
  AppPriorityPalette.fromColors({
    required Color doFirst,
    required Color schedule,
    required Color delegate,
    required Color eliminate,
  }) : doFirst = AppPriorityTone._of(
         doFirst,
         fill: 0.14,
         border: 0.5,
         edgeWidth: 4,
         iconFill: 0.2,
       ),
       schedule = AppPriorityTone._of(
         schedule,
         fill: 0.10,
         border: 0.3,
         edgeWidth: 3,
         iconFill: 0.2,
       ),
       delegate = AppPriorityTone._of(
         delegate,
         fill: 0.07,
         border: 0.25,
         edgeWidth: 3,
         edgeStrength: 0.8,
         edgeDashed: true,
         iconFill: 0.2,
       ),
       eliminate = AppPriorityTone._of(
         eliminate,
         fill: 0.025,
         border: 0.18,
         edgeWidth: 1,
         edgeStrength: 0.45,
         iconFill: 0.1,
       );

  final AppPriorityTone doFirst;
  final AppPriorityTone schedule;
  final AppPriorityTone delegate;
  final AppPriorityTone eliminate;

  AppPriorityTone of(AppPriority priority) => switch (priority) {
    AppPriority.doFirst => doFirst,
    AppPriority.schedule => schedule,
    AppPriority.delegate => delegate,
    AppPriority.eliminate => eliminate,
  };
}
