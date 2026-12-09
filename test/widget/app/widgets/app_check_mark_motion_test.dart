import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_pulse_glow.dart';

/// A check mark that a test flips through [done].
Future<ValueNotifier<bool>> _pump(
  WidgetTester tester, {
  required bool done,
  bool reduced = false,
}) async {
  final notifier = ValueNotifier<bool>(done);
  addTearDown(notifier.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.namaa,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: AppWorldTheme(
          world: AppWorld.achieve,
          child: Scaffold(
            body: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: notifier,
                builder: (context, value, _) =>
                    AppCheckMark(done: value, label: 'complete', onTap: () {}),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return notifier;
}

Finder get _fillOpacity => find.descendant(
  of: find.byType(AppCheckMark),
  matching: find.byType(Opacity),
);

/// The fill circle's opacity, or null when no fill is drawn.
double? _opacity(WidgetTester tester) => _fillOpacity.evaluate().isEmpty
    ? null
    : tester.widget<Opacity>(_fillOpacity.first).opacity;

double _scale(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(of: _fillOpacity.first, matching: find.byType(Transform))
          .first,
    )
    .transform
    .storage[0];

/// How much of the check is drawn, 0 to 1.
double _drawn(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(AppCheckMark),
    matching: find.byType(ClipRect),
  );
  if (finder.evaluate().isEmpty) return 0;
  return tester
          .widget<ClipRect>(finder)
          .clipper!
          .getClip(const Size(16, 16))
          .width /
      16;
}

BoxShadow? _glow(WidgetTester tester) {
  final glow = find.descendant(
    of: find.byType(AppPulseGlow),
    matching: find.byType(Container),
  );
  if (glow.evaluate().isEmpty) return null;
  final decoration = tester.widget<Container>(glow).decoration;
  return (decoration! as BoxDecoration).boxShadow!.single;
}

Future<void> _at(WidgetTester tester, int ms, int previousMs) =>
    tester.pump(Duration(milliseconds: ms - previousMs));

void main() {
  group('completing', () {
    testWidgets('fills, draws the check and pulses on the spec timeline', (
      tester,
    ) async {
      final done = await _pump(tester, done: false);
      expect(_opacity(tester), isNull);

      done.value = true;
      await tester.pump(); // 0 ms
      expect(_opacity(tester), isNull);
      expect(_drawn(tester), 0);

      await _at(tester, 40, 0);
      // The pulse starts at 40 ms.
      expect(_glow(tester), isNull);

      await _at(tester, 60, 40);
      expect(_drawn(tester), 0);
      final start = _glow(tester)!;
      expect(start.spreadRadius, lessThan(AppMotion.completePulseSpread / 2));
      expect(start.color.a, closeTo(AppMotion.completePulseAlpha, 0.05));

      await _at(tester, 80, 60);
      expect(_opacity(tester), allOf(greaterThan(0), lessThan(1)));
      expect(
        _scale(tester),
        allOf(greaterThan(AppMotion.completeCircleFrom), lessThan(1)),
      );
      expect(_drawn(tester), allOf(greaterThan(0), lessThan(1)));

      await _at(tester, 160, 80);
      expect(_opacity(tester), 1);
      expect(_scale(tester), closeTo(1, 0.001));
      expect(_drawn(tester), allOf(greaterThan(0), lessThan(1)));

      await _at(tester, 220, 160);
      expect(_drawn(tester), 1);
      final middle = _glow(tester)!;
      expect(middle.spreadRadius, greaterThan(0));
      expect(middle.color.a, lessThan(AppMotion.completePulseAlpha));

      await _at(tester, 400, 220);
      expect(_glow(tester), isNull);
      expect(_opacity(tester), 1);
      await tester.pumpAndSettle();
      expect(_opacity(tester), 1);
      expect(_drawn(tester), 1);
    });

    testWidgets('the pulse spreads to 10 px', (tester) async {
      final done = await _pump(tester, done: false);
      done.value = true;
      await tester.pump();
      var widest = 0.0;
      for (var ms = 0; ms < 400; ms += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        widest = [
          widest,
          _glow(tester)?.spreadRadius ?? 0,
        ].reduce((a, b) => a > b ? a : b);
      }
      expect(widest, greaterThan(AppMotion.completePulseSpread * 0.9));
      expect(widest, lessThanOrEqualTo(AppMotion.completePulseSpread));
    });

    testWidgets('reduced motion only fades the circle over 100 ms', (
      tester,
    ) async {
      final done = await _pump(tester, done: false, reduced: true);
      done.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacity(tester), closeTo(0.5, 0.01));
      expect(_scale(tester), 1);
      expect(_glow(tester), isNull);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacity(tester), 1);
      expect(_drawn(tester), 1);
    });
  });

  group('undoing', () {
    testWidgets('empties the circle in 160 ms, erases the check in 100 ms', (
      tester,
    ) async {
      final done = await _pump(tester, done: true);
      done.value = false;
      await tester.pump();
      expect(_opacity(tester), 1);
      expect(_drawn(tester), 1);

      await tester.pump(const Duration(milliseconds: 80));
      expect(_opacity(tester), allOf(greaterThan(0), lessThan(1)));
      expect(_scale(tester), lessThan(1));
      expect(_drawn(tester), allOf(greaterThan(0), lessThan(1)));
      // No pulse on undo.
      expect(_glow(tester), isNull);

      await tester.pump(const Duration(milliseconds: 20));
      expect(_drawn(tester), 0);

      await tester.pump(const Duration(milliseconds: 60));
      expect(_opacity(tester), isNull);
      await tester.pumpAndSettle();
      expect(_opacity(tester), isNull);
    });

    testWidgets('reduced motion only fades over 100 ms', (tester) async {
      final done = await _pump(tester, done: true, reduced: true);
      done.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacity(tester), closeTo(0.5, 0.01));
      expect(_scale(tester), 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(_opacity(tester), isNull);
    });
  });

  testWidgets('a circle built already done shows it with no motion', (
    tester,
  ) async {
    await _pump(tester, done: true);
    expect(_opacity(tester), 1);
    expect(_scale(tester), 1);
    expect(_drawn(tester), 1);
    expect(_glow(tester), isNull);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 1);
    expect(_glow(tester), isNull);
  });

  testWidgets('a circle built open shows the open ring and no fill', (
    tester,
  ) async {
    await _pump(tester, done: false);
    expect(_opacity(tester), isNull);
    expect(_glow(tester), isNull);
  });
}
