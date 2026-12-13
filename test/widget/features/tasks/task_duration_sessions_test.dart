import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_quick_add.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';

import '../../../support/tasks_widget_harness.dart';

/// 010 T143: under the estimated duration the sheet says how many focus
/// sessions it comes to. The app supplies the split (here 25 minutes each).
void main() {
  late TasksWidgetHarness harness;

  setUp(() => harness = TasksWidgetHarness());
  tearDown(() => harness.dispose());

  int sessions(int minutes) => (minutes + 24) ~/ 25;

  Future<void> openWithDuration(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    int Function(int)? split,
    bool wired = true,
  }) async {
    await harness.pump(
      tester,
      locale: locale,
      focusSessionsFor: wired ? (split ?? sessions) : null,
    );
    await tester.tap(find.byKey(kTaskAddButtonKey));
    await tester.pumpAndSettle();
    final more = find.byKey(kTaskMoreDetailsButtonKey);
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
  }

  Future<void> typeMinutes(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(kTaskDurationFieldKey), text);
    await tester.pump();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
  }

  Finder hint() => find.byKey(kTaskDurationSessionsKey);

  void taskTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          harness.cubit.pause();
        }
      });

  taskTest('no duration, no line', (tester) async {
    await openWithDuration(tester);
    expect(hint(), findsNothing);
    await typeMinutes(tester, '0');
    expect(hint(), findsNothing);
  });

  taskTest('English: singular and plural, rounded up, live while typing', (
    tester,
  ) async {
    await openWithDuration(tester);
    await typeMinutes(tester, '25');
    expect(find.text('≈ 1 focus session'), findsOneWidget);
    await typeMinutes(tester, '26');
    expect(find.text('≈ 2 focus sessions'), findsOneWidget);
    await typeMinutes(tester, '100');
    expect(find.text('≈ 4 focus sessions'), findsOneWidget);
    await typeMinutes(tester, '');
    expect(hint(), findsNothing);
  });

  group('Arabic plural forms', () {
    const ar = Locale('ar');
    final cases = <String, String>{
      '25': '≈ جلسة تركيز واحدة',
      '50': '≈ جلستا تركيز',
      '75': '≈ 3 جلسات تركيز',
      '250': '≈ 10 جلسات تركيز',
      '275': '≈ 11 جلسة تركيز',
    };
    for (final entry in cases.entries) {
      taskTest('${entry.key} minutes says ${entry.value}', (tester) async {
        await openWithDuration(tester, locale: ar);
        await typeMinutes(tester, entry.key);
        expect(find.text(entry.value), findsOneWidget);
      });
    }
  });

  taskTest('without the app wiring there is no line', (tester) async {
    await openWithDuration(tester, wired: false);
    await typeMinutes(tester, '50');
    expect(hint(), findsNothing);
  });

  taskTest('the line follows the focus length the app reports', (tester) async {
    await openWithDuration(tester, split: (minutes) => (minutes + 49) ~/ 50);
    await typeMinutes(tester, '100');
    expect(find.text('≈ 2 focus sessions'), findsOneWidget);
  });

  group('stepper', () {
    String minutes(WidgetTester tester) => tester
        .widget<TextField>(find.byKey(kTaskDurationFieldKey))
        .controller!
        .text;

    taskTest('starts empty: no hint line, + sets 15 and shows the line', (
      tester,
    ) async {
      await openWithDuration(tester);
      expect(minutes(tester), '');
      expect(find.text('—'), findsOneWidget);
      expect(find.byKey(kTaskDurationClearKey), findsNothing);
      await tapVisible(tester, find.byKey(kTaskDurationPlusKey));
      await tester.pump();
      expect(minutes(tester), '15');
      expect(find.text('≈ 1 focus session'), findsOneWidget);
    });

    taskTest('steps by 5 and the clear X returns to no duration', (
      tester,
    ) async {
      await openWithDuration(tester);
      final plus = find.byKey(kTaskDurationPlusKey);
      await tapVisible(tester, plus);
      await tester.pump();
      await tapVisible(tester, plus);
      await tester.pump();
      expect(minutes(tester), '20');
      await tapVisible(tester, find.byKey(kTaskDurationMinusKey));
      await tester.pump();
      expect(minutes(tester), '15');
      await tapVisible(tester, find.byKey(kTaskDurationClearKey));
      await tester.pump();
      expect(minutes(tester), '');
      expect(hint(), findsNothing);
      expect(find.byKey(kTaskDurationClearKey), findsNothing);
    });

    taskTest('the stepped value is saved', (tester) async {
      await openWithDuration(tester);
      await tapVisible(tester, find.byKey(kTaskDurationPlusKey));
      await tester.pump();
      await tapVisible(tester, find.byKey(kTaskDurationPlusKey));
      await tester.pump();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Write');
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();
      expect(harness.repository.tasks.single.estimatedDurationMinutes, 20);
    });
  });
}
