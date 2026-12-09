import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_end_moment.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool reduced = false,
  String? points = '+15 pts',
}) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.namaa,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: AppWorldTheme(
        world: AppWorld.achieve,
        child: Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 200,
              child: FocusEndMoment(
                diameter: 200,
                strokeWidth: 12,
                points: points,
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

double _ring(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find
        .descendant(
          of: find.byType(AppProgressRing),
          matching: find.byType(CustomPaint),
        )
        .first,
  );
  // ignore: avoid_dynamic_calls
  return (paint.painter! as dynamic).progress as double;
}

/// The halo's opacity and scale, or null while it is not drawn.
({double opacity, double scale})? _halo(WidgetTester tester) {
  final finder = find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).boxShadow?.length == 1,
  );
  if (finder.evaluate().isEmpty) return null;
  final opacity = tester
      .widget<Opacity>(
        find.ancestor(of: finder, matching: find.byType(Opacity)),
      )
      .opacity;
  final scale = tester
      .widget<Transform>(
        find.ancestor(of: finder, matching: find.byType(Transform)).first,
      )
      .transform
      .storage[0];
  return (opacity: opacity, scale: scale);
}

final Finder _points = find.text('+15 pts');

double _pointsOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: _points, matching: find.byType(Opacity)).first,
    )
    .opacity;

double _pointsDy(WidgetTester tester) => tester
    .widget<Transform>(
      find.ancestor(of: _points, matching: find.byType(Transform)).first,
    )
    .transform
    .getTranslation()
    .y;

void main() {
  testWidgets('the ring finishes, the halo swells, the points rise', (
    tester,
  ) async {
    await _pump(tester);
    expect(_ring(tester), closeTo(AppMotion.focusRingFinishFrom, 0.001));
    expect(_halo(tester), isNull);
    expect(_pointsOpacity(tester), 0);

    // 120 ms: the ring is part way; no halo yet.
    await tester.pump(const Duration(milliseconds: 120));
    expect(_ring(tester), allOf(greaterThan(0.92), lessThan(1)));
    expect(_halo(tester), isNull);

    // 240 ms: the ring is complete; the halo starts.
    await tester.pump(const Duration(milliseconds: 120));
    expect(_ring(tester), closeTo(1, 0.001));
    expect(_pointsOpacity(tester), 0);

    // 300 ms: the points start, the halo is on its way in.
    await tester.pump(const Duration(milliseconds: 60));
    final early = _halo(tester)!;
    expect(early.opacity, greaterThan(0));
    expect(early.scale, closeTo(AppMotion.focusHaloFrom, 0.05));

    // 490 ms: the halo is at its peak (35% of 700 ms after 240 ms).
    await tester.pump(const Duration(milliseconds: 190));
    final peak = _halo(tester)!;
    expect(peak.opacity, closeTo(1, 0.05));
    expect(peak.scale, greaterThan(AppMotion.focusHaloFrom));
    expect(_pointsOpacity(tester), greaterThan(0.5));
    expect(_pointsDy(tester), lessThan(AppMotion.pointsStartY));

    // The end: halo gone, points gone, ring gone.
    await tester.pump(const Duration(milliseconds: 460));
    expect(_halo(tester), isNull);
    expect(_pointsOpacity(tester), closeTo(0, 0.01));
    expect(_pointsDy(tester), closeTo(AppMotion.pointsEndY, 0.5));
  });

  testWidgets('a session without points shows the ring and halo only', (
    tester,
  ) async {
    await _pump(tester, points: null);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_points, findsNothing);
    expect(_halo(tester), isNotNull);
  });

  testWidgets('reduced motion: ring complete at once, no halo, no rise', (
    tester,
  ) async {
    await _pump(tester, reduced: true);
    expect(_ring(tester), 1);
    expect(_halo(tester), isNull);
    expect(_pointsOpacity(tester), 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_halo(tester), isNull);
    expect(_pointsOpacity(tester), 1);
    expect(_pointsDy(tester), 0);
    await tester.pump(const Duration(milliseconds: 450));
    expect(_pointsOpacity(tester), closeTo(0.5, 0.15));
  });
}
