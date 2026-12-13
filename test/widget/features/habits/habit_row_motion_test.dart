import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_pulse_glow.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_row.dart';

/// A habit row that a test moves through its count.
Future<ValueNotifier<int>> _pump(
  WidgetTester tester, {
  required int target,
  required int count,
  bool reduced = false,
}) async {
  final notifier = ValueNotifier<int>(count);
  addTearDown(notifier.dispose);
  tester.view.physicalSize = const Size(390, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      theme: AppTheme.namaa,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 800),
          disableAnimations: reduced,
        ),
        child: AppWorldTheme(
          world: AppWorld.achieve,
          child: Scaffold(
            body: Builder(
              builder: (context) => ValueListenableBuilder<int>(
                valueListenable: notifier,
                builder: (context, value, _) => HabitRow(
                  id: 'h',
                  name: 'Water',
                  weekdays: const {1, 2, 3, 4, 5, 6, 7},
                  streak: 0,
                  target: target,
                  count: value,
                  done: value >= target,
                  due: true,
                  strings: resolveHabitsStrings(context),
                  onOpen: () {},
                  onToggleCheck: () {},
                  onIncrement: () {},
                ),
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

/// The ring's drawn progress.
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

Finder get _coreOpacity => find.descendant(
  of: find.byType(AppProgressRing),
  matching: find.byType(Opacity),
);

BoxShadow? _glow(WidgetTester tester) {
  final glow = find.descendant(
    of: find.byType(AppPulseGlow),
    matching: find.byType(Container),
  );
  if (glow.evaluate().isEmpty) return null;
  return (tester.widget<Container>(glow).decoration! as BoxDecoration)
      .boxShadow!
      .single;
}

void main() {
  group('a counted habit', () {
    testWidgets('each +1 advances the ring over 200 ms; numbers do not move', (
      tester,
    ) async {
      final count = await _pump(tester, target: 4, count: 1);
      expect(_ring(tester), closeTo(0.25, 0.001));
      count.value = 2;
      await tester.pump();
      expect(_ring(tester), closeTo(0.25, 0.001));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_ring(tester), allOf(greaterThan(0.25), lessThan(0.5)));
      // The numbers change at once, with no motion.
      expect(find.text('2 / 4'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_ring(tester), closeTo(0.5, 0.001));
      expect(_coreOpacity, findsNothing);
    });

    testWidgets('reaching the target shows the check after the last step', (
      tester,
    ) async {
      final count = await _pump(tester, target: 4, count: 3);
      count.value = 4;
      await tester.pump();
      expect(_coreOpacity, findsNothing);
      expect(_glow(tester), isNull);

      await tester.pump(const Duration(milliseconds: 190));
      expect(_coreOpacity, findsNothing);

      // 300 ms: the check is on its way in, the pulse has started.
      await tester.pump(const Duration(milliseconds: 110));
      final opacity = tester.widget<Opacity>(_coreOpacity.first).opacity;
      expect(opacity, allOf(greaterThan(0), lessThan(1)));
      final glow = _glow(tester)!;
      expect(glow.spreadRadius, greaterThan(0));
      expect(
        glow.spreadRadius,
        lessThanOrEqualTo(AppMotion.counterPulseSpread),
      );

      // 360 ms: the check is in place.
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.widget<Opacity>(_coreOpacity.first).opacity, 1);

      // 500 ms: the pulse is over.
      await tester.pump(const Duration(milliseconds: 141));
      expect(_glow(tester), isNull);
      expect(tester.widget<Opacity>(_coreOpacity.first).opacity, 1);
    });

    testWidgets('reduced motion jumps the ring and fades the check', (
      tester,
    ) async {
      final count = await _pump(tester, target: 4, count: 3, reduced: true);
      count.value = 4;
      await tester.pump();
      expect(_ring(tester), 1);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.widget<Opacity>(_coreOpacity.first).opacity,
        closeTo(0.5, 0.05),
      );
      expect(_glow(tester), isNull);
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.widget<Opacity>(_coreOpacity.first).opacity, 1);
    });

    testWidgets('a row opening at the target shows the check with no motion', (
      tester,
    ) async {
      await _pump(tester, target: 4, count: 4);
      expect(_ring(tester), 1);
      expect(tester.widget<Opacity>(_coreOpacity.first).opacity, 1);
      expect(_glow(tester), isNull);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_glow(tester), isNull);
    });
  });

  testWidgets('a simple habit checks like a task circle, with no chip', (
    tester,
  ) async {
    final count = await _pump(tester, target: 1, count: 0);
    expect(find.byType(AppCheckMark), findsOneWidget);
    count.value = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_glow(tester), isNotNull);
    expect(find.textContaining('XP'), findsNothing);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_glow(tester), isNull);
  });
}
