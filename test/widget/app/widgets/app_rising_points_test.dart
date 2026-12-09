import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_rising_points.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool reduced = false,
  VoidCallback? onDone,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(
        child: AppRisingPoints(
          delay: AppMotion.completePointsDelay,
          duration: AppMotion.completePoints,
          onDone: onDone,
          child: const Text('+20 XP'),
        ),
      ),
    ),
  ),
);

double _opacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text('+20 XP'), matching: find.byType(Opacity)),
    )
    .opacity;

double _dy(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(of: find.text('+20 XP'), matching: find.byType(Transform))
          .first,
    )
    .transform
    .getTranslation()
    .y;

void main() {
  testWidgets('rises 640 ms after a 100 ms delay: in by 18%, out at the end', (
    tester,
  ) async {
    var done = 0;
    await _pump(tester, onDone: () => done++);
    expect(_opacity(tester), 0);
    expect(_dy(tester), AppMotion.pointsStartY);

    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 0);

    // 18% of 640 ms is about 115 ms after the delay.
    await tester.pump(const Duration(milliseconds: 115));
    expect(_opacity(tester), closeTo(1, 0.02));
    expect(_dy(tester), closeTo(AppMotion.pointsPeakY, 0.3));

    await tester.pump(const Duration(milliseconds: 262));
    expect(_opacity(tester), closeTo(0.5, 0.05));
    expect(_dy(tester), lessThan(AppMotion.pointsPeakY));

    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 263));
    expect(_opacity(tester), closeTo(0, 0.01));
    expect(_dy(tester), closeTo(AppMotion.pointsEndY, 0.5));
    await tester.pump(const Duration(milliseconds: 1));
    expect(done, 1);
  });

  testWidgets('reduced motion holds still for 900 ms then fades, no rise', (
    tester,
  ) async {
    await _pump(tester, reduced: true);
    expect(_opacity(tester), 1);
    expect(_dy(tester), 0);
    await tester.pump(const Duration(milliseconds: 850));
    expect(_opacity(tester), 1);
    expect(_dy(tester), 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), closeTo(0.5, 0.01));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_opacity(tester), closeTo(0, 0.01));
    expect(_dy(tester), 0);
  });
}
