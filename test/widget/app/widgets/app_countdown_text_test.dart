import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';

const TextStyle _testStyle = TextStyle(fontSize: 32, color: Color(0xFF112233));

class _TestClock {
  _TestClock(this.now);
  DateTime now;
}

Widget _wrap({
  required Widget child,
  TextDirection direction = TextDirection.rtl,
  ThemeData? theme,
  bool tickerEnabled = true,
}) {
  return MaterialApp(
    theme: theme ?? AppTheme.namaa,
    home: Directionality(
      textDirection: direction,
      child: TickerMode(
        enabled: tickerEnabled,
        child: Scaffold(body: child),
      ),
    ),
  );
}

/// T032: Shared AppCountdownText, AppCountdownBuilder & AppCountdownFormat tests.
void main() {
  group('AppCountdownFormat', () {
    test(
      'formats durations with ceiling seconds and spoken minutes matching shown seconds',
      () {
        expect(AppCountdownFormat.format(Duration.zero), '00:00');
        expect(AppCountdownFormat.format(const Duration(seconds: -5)), '00:00');
        expect(AppCountdownFormat.spokenMinutes(Duration.zero), 0);
        expect(
          AppCountdownFormat.spokenMinutes(const Duration(seconds: -5)),
          0,
        );

        expect(
          AppCountdownFormat.format(const Duration(milliseconds: 1)),
          '00:01',
        );
        expect(
          AppCountdownFormat.format(const Duration(microseconds: 1)),
          '00:01',
        );
        expect(
          AppCountdownFormat.spokenMinutes(const Duration(seconds: 59)),
          0,
        );
        expect(
          AppCountdownFormat.spokenMinutes(
            const Duration(seconds: 59, milliseconds: 500),
          ),
          1,
        );
        expect(
          AppCountdownFormat.spokenMinutes(const Duration(seconds: 60)),
          1,
        );

        expect(
          AppCountdownFormat.format(
            const Duration(minutes: 24, seconds: 59, milliseconds: 1),
          ),
          '25:00',
        );
        expect(
          AppCountdownFormat.spokenMinutes(
            const Duration(minutes: 24, seconds: 59, milliseconds: 1),
          ),
          25,
        );
        expect(
          AppCountdownFormat.format(const Duration(minutes: 24, seconds: 59)),
          '24:59',
        );
        expect(
          AppCountdownFormat.spokenMinutes(
            const Duration(minutes: 24, seconds: 59),
          ),
          24,
        );
        expect(
          AppCountdownFormat.format(const Duration(minutes: 59, seconds: 59)),
          '59:59',
        );
        expect(
          AppCountdownFormat.format(const Duration(minutes: 60)),
          '1:00:00',
        );
        expect(
          AppCountdownFormat.spokenMinutes(const Duration(minutes: 60)),
          60,
        );
        expect(
          AppCountdownFormat.format(
            const Duration(hours: 2, minutes: 3, seconds: 4),
          ),
          '2:03:04',
        );
      },
    );
  });

  group('AppCountdownBuilder', () {
    testWidgets('ticks via running and stays static via still', (tester) async {
      final t0 = DateTime.utc(2026, 12, 1, 10);
      final clock = _TestClock(t0);
      final seen = <Duration>[];

      await tester.pumpWidget(
        _wrap(
          child: AppCountdownBuilder.running(
            endsAtUtc: t0.add(const Duration(seconds: 3)),
            nowUtc: () => clock.now,
            builder: (context, remaining) {
              seen.add(remaining);
              return Text('${remaining.inSeconds}');
            },
          ),
        ),
      );
      expect(find.text('3'), findsOneWidget);

      clock.now = clock.now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('2'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(
          child: AppCountdownBuilder.still(
            remaining: const Duration(seconds: 42),
            builder: (context, remaining) => Text('${remaining.inSeconds}'),
          ),
        ),
      );
      expect(find.text('42'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('42'), findsOneWidget);
    });
  });

  group('AppCountdownText', () {
    testWidgets(
      'still renders fixed mm:ss / h:mm:ss and never schedules ticks',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            child: AppCountdownText.still(
              remaining: const Duration(minutes: 65, seconds: 4),
              style: _testStyle,
              semanticsLabel: (m) => '$m minutes left',
            ),
          ),
        );

        expect(find.text('1:05:04'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('1:05:04'), findsOneWidget);

        await tester.pumpWidget(
          _wrap(
            child: AppCountdownText.still(
              remaining: const Duration(seconds: -10),
              style: _testStyle,
              semanticsLabel: (m) => '$m minutes left',
            ),
          ),
        );
        expect(find.text('00:00'), findsOneWidget);
      },
    );

    testWidgets(
      'running aligns first tick to next second boundary and stops at zero',
      (tester) async {
        final t0 = DateTime.utc(2026, 12, 1, 10);
        final endsAt = t0.add(const Duration(seconds: 2));
        final clock = _TestClock(t0.add(const Duration(milliseconds: 750)));
        var builds = 0;

        await tester.pumpWidget(
          _wrap(
            child: Builder(
              builder: (context) {
                return AppCountdownText.running(
                  endsAtUtc: endsAt,
                  nowUtc: () {
                    builds++;
                    return clock.now;
                  },
                  style: _testStyle,
                  semanticsLabel: (m) => '$m minutes left',
                );
              },
            ),
          ),
        );

        // 1.250s left -> rounds up to 00:02; next tick scheduled at 250ms.
        expect(find.text('00:02'), findsOneWidget);
        final initialCalls = builds;

        clock.now = clock.now.add(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('00:02'), findsOneWidget);
        expect(builds, initialCalls);

        // At 250ms total elapsed, 1.000s left -> drops to 00:01.
        clock.now = clock.now.add(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.text('00:01'), findsOneWidget);

        // 1 second later -> 00:00 and stops.
        clock.now = clock.now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:00'), findsOneWidget);

        final settledCalls = builds;
        clock.now = clock.now.add(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 5));
        expect(builds, settledCalls);
      },
    );

    testWidgets(
      'TickerMode pauses ticks and immediately catches up when re-enabled',
      (tester) async {
        final t0 = DateTime.utc(2026, 12, 1, 10);
        final endsAt = t0.add(const Duration(seconds: 30));
        final clock = _TestClock(t0);
        final tickerEnabled = ValueNotifier<bool>(true);
        addTearDown(tickerEnabled.dispose);

        await tester.pumpWidget(
          _wrap(
            child: ValueListenableBuilder<bool>(
              valueListenable: tickerEnabled,
              builder: (_, enabled, _) => TickerMode(
                enabled: enabled,
                child: AppCountdownText.running(
                  endsAtUtc: endsAt,
                  nowUtc: () => clock.now,
                  style: _testStyle,
                  semanticsLabel: (m) => '$m minutes left',
                ),
              ),
            ),
          ),
        );
        expect(find.text('00:30'), findsOneWidget);

        // Disable TickerMode (tab hidden).
        tickerEnabled.value = false;
        await tester.pump();

        clock.now = t0.add(const Duration(seconds: 12));
        await tester.pump(const Duration(seconds: 12));
        // Hidden: did not rebuild while TickerMode was off.
        expect(find.text('00:30'), findsOneWidget);

        // Re-enable TickerMode: immediately updates to 00:18 and resumes ticking.
        tickerEnabled.value = true;
        await tester.pump();
        expect(find.text('00:18'), findsOneWidget);

        clock.now = clock.now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('00:17'), findsOneWidget);
      },
    );

    testWidgets('didUpdateWidget updates mode and cancels timer on dispose', (
      tester,
    ) async {
      final t0 = DateTime.utc(2026, 12, 1, 10);
      final endsAt = t0.add(const Duration(minutes: 10));
      final clock = _TestClock(t0);
      final mode = ValueNotifier<int>(0);
      addTearDown(mode.dispose);

      await tester.pumpWidget(
        _wrap(
          child: ValueListenableBuilder<int>(
            valueListenable: mode,
            builder: (_, step, _) => switch (step) {
              0 => AppCountdownText.running(
                endsAtUtc: endsAt,
                nowUtc: () => clock.now,
                style: _testStyle,
                semanticsLabel: (m) => '$m minutes left',
              ),
              1 => AppCountdownText.still(
                remaining: const Duration(minutes: 4, seconds: 12),
                style: _testStyle,
                semanticsLabel: (m) => '$m minutes left',
              ),
              2 => AppCountdownText.running(
                endsAtUtc: t0.add(const Duration(minutes: 2)),
                nowUtc: () => clock.now,
                style: _testStyle,
                semanticsLabel: (m) => '$m minutes left',
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ),
      );
      expect(find.text('10:00'), findsOneWidget);

      mode.value = 1;
      await tester.pump();
      expect(find.text('04:12'), findsOneWidget);

      mode.value = 2;
      await tester.pump();
      expect(find.text('02:00'), findsOneWidget);

      mode.value = 3;
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets(
      'keeps Latin digits and LTR in RTL, tabular figures, required style color, and RepaintBoundary',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.namaa,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: AppCountdownText.still(
                  remaining: const Duration(minutes: 25),
                  style: _testStyle,
                  semanticsLabel: (m) => 'متبقٍ $m دقيقة',
                ),
              ),
            ),
          ),
        );

        final textFinder = find.descendant(
          of: find.byType(AppCountdownText),
          matching: find.text('25:00'),
        );
        expect(textFinder, findsOneWidget);

        final textWidget = tester.widget<Text>(textFinder);
        expect(
          textWidget.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        expect(textWidget.style?.color, _testStyle.color);

        final dir = tester.widget<Directionality>(
          find
              .ancestor(of: textFinder, matching: find.byType(Directionality))
              .first,
        );
        expect(dir.textDirection, TextDirection.ltr);

        expect(
          find.descendant(
            of: find.byType(AppCountdownText),
            matching: find.byType(RepaintBoundary),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'excludes visible digits, uses non-live node, and updates semantics when mode label changes within same minute',
      (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          final modeLabel = ValueNotifier<String>('Focus');
          addTearDown(modeLabel.dispose);

          await tester.pumpWidget(
            _wrap(
              child: ValueListenableBuilder<String>(
                valueListenable: modeLabel,
                builder: (_, mode, _) => AppCountdownText.still(
                  remaining: const Duration(minutes: 5),
                  style: _testStyle,
                  semanticsLabel: (m) => '$mode · $m minutes left',
                ),
              ),
            ),
          );

          expect(find.text('05:00'), findsOneWidget);
          expect(find.bySemanticsLabel(RegExp(r'\d{2}:\d{2}')), findsNothing);

          var node = tester.getSemantics(find.byType(AppCountdownText));
          expect(node.label, 'Focus · 5 minutes left');
          expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);

          // Same 5-minute duration, different mode name: semantics must update.
          modeLabel.value = 'Short break';
          await tester.pump();
          node = tester.getSemantics(find.byType(AppCountdownText));
          expect(node.label, 'Short break · 5 minutes left');
          expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
