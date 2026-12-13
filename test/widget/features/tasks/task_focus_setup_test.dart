import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_quick_add.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';

import '../../../support/tasks_widget_harness.dart';

/// 010 T148: the task sheet's «إعداد التركيز» section under the estimated
/// duration: a switch, four steppers laid out as Focus' custom-lengths sheet.
void main() {
  late TasksWidgetHarness harness;

  setUp(() => harness = TasksWidgetHarness());
  tearDown(() => harness.dispose());

  TaskFocusPlan defaults() => TaskFocusPlan(
    focusMinutes: 25,
    shortBreakMinutes: 5,
    longBreakMinutes: 15,
  );

  Future<void> openNew(WidgetTester tester, {bool wired = true}) async {
    await harness.pump(tester, focusDefaults: wired ? defaults : null);
    await tester.tap(find.byKey(kTaskAddButtonKey));
    await tester.pumpAndSettle();
    final more = find.byKey(kTaskMoreDetailsButtonKey);
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
  }

  Future<void> openExisting(WidgetTester tester, String title) async {
    await harness.pump(tester, focusDefaults: defaults);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Future<void> typeDuration(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(kTaskDurationFieldKey), text);
    await tester.pump();
  }

  Future<void> toggle(WidgetTester tester) async {
    final finder = find.byKey(kTaskFocusSwitchKey);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String valueOf(WidgetTester tester, Key key) =>
      tester.widget<TextField>(find.byKey(key)).controller!.text;

  bool switchOn(WidgetTester tester) =>
      tester.widget<Switch>(find.byKey(kTaskFocusSwitchKey)).value;

  bool switchEnabled(WidgetTester tester) =>
      tester.widget<Switch>(find.byKey(kTaskFocusSwitchKey)).onChanged != null;

  Future<void> save(WidgetTester tester) async {
    final button = find.byKey(kTaskSaveButtonKey);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  void taskTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          harness.cubit.pause();
        }
      });

  taskTest('without the app wiring there is no section', (tester) async {
    await openNew(tester, wired: false);
    expect(find.byKey(kTaskFocusSwitchKey), findsNothing);
  });

  taskTest('no duration: the switch is off, disabled, with a note', (
    tester,
  ) async {
    await openNew(tester);
    expect(find.text('Focus setup'), findsOneWidget);
    expect(find.text('Set the duration first'), findsOneWidget);
    expect(switchOn(tester), isFalse);
    expect(switchEnabled(tester), isFalse);
    expect(find.byKey(kTaskFocusFocusFieldKey), findsNothing);
  });

  taskTest('a duration enables it; on shows four steppers with the defaults', (
    tester,
  ) async {
    await openNew(tester);
    await typeDuration(tester, '60');
    expect(switchEnabled(tester), isTrue);
    expect(find.text('Set the duration first'), findsNothing);

    await toggle(tester);

    expect(switchOn(tester), isTrue);
    expect(valueOf(tester, kTaskFocusFocusFieldKey), '25');
    expect(valueOf(tester, kTaskFocusShortFieldKey), '5');
    expect(valueOf(tester, kTaskFocusLongFieldKey), '15');
    expect(valueOf(tester, kTaskFocusEveryFieldKey), '4');
    expect(find.text('Focus time'), findsOneWidget);
    expect(find.text('Short break'), findsOneWidget);
    expect(find.text('Long break'), findsOneWidget);
    expect(find.text('Long break after every … sessions'), findsOneWidget);
    expect(find.byKey(kTaskFocusClampedKey), findsNothing);
  });

  taskTest('the focus stepper cannot pass the duration', (tester) async {
    await openNew(tester);
    await typeDuration(tester, '20');
    await toggle(tester);
    // The 25 minute default is lowered to the duration, with a note.
    expect(valueOf(tester, kTaskFocusFocusFieldKey), '20');
    expect(find.byKey(kTaskFocusClampedKey), findsOneWidget);

    await tester.enterText(find.byKey(kTaskFocusFocusFieldKey), '21');
    await tester.pump();
    expect(find.text('Enter a number from 1 to 20'), findsOneWidget);

    await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Write');
    await save(tester);
    expect(find.byKey(kTaskSheetKey), findsOneWidget);
    expect(harness.repository.tasks, isEmpty);
  });

  taskTest(
    'lowering the duration below the focus length clamps it with a note',
    (tester) async {
      await openNew(tester);
      await typeDuration(tester, '60');
      await toggle(tester);
      expect(valueOf(tester, kTaskFocusFocusFieldKey), '25');
      expect(find.byKey(kTaskFocusClampedKey), findsNothing);

      await typeDuration(tester, '20');

      expect(valueOf(tester, kTaskFocusFocusFieldKey), '20');
      expect(find.byKey(kTaskFocusClampedKey), findsOneWidget);
      expect(
        find.text('Focus time was set to the task\'s duration'),
        findsOneWidget,
      );
      expect(switchOn(tester), isTrue);
    },
  );

  taskTest('clearing the duration turns the section off', (tester) async {
    await openNew(tester);
    await typeDuration(tester, '60');
    await toggle(tester);
    expect(find.byKey(kTaskFocusFocusFieldKey), findsOneWidget);

    await typeDuration(tester, '');

    expect(switchOn(tester), isFalse);
    expect(switchEnabled(tester), isFalse);
    expect(find.byKey(kTaskFocusFocusFieldKey), findsNothing);
    expect(find.text('Set the duration first'), findsOneWidget);
  });

  taskTest('the sessions hint follows the plan\'s focus length', (
    tester,
  ) async {
    await openNew(tester);
    await typeDuration(tester, '60');
    await toggle(tester);
    expect(find.text('≈ 3 focus sessions'), findsOneWidget);

    await tester.enterText(find.byKey(kTaskFocusFocusFieldKey), '30');
    await tester.pump();
    expect(find.text('≈ 2 focus sessions'), findsOneWidget);
  });

  taskTest('the plan is saved with a new task', (tester) async {
    await openNew(tester);
    await typeDuration(tester, '60');
    await toggle(tester);
    await tester.enterText(find.byKey(kTaskFocusFocusFieldKey), '30');
    await tester.enterText(find.byKey(kTaskFocusEveryFieldKey), '3');
    await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Write');
    await tester.pump();

    await save(tester);

    final plan = harness.repository.tasks.single.focusPlan;
    expect(plan?.focusMinutes, 30);
    expect(plan?.shortBreakMinutes, 5);
    expect(plan?.longBreakMinutes, 15);
    expect(plan?.longBreakEvery, 3);
  });

  taskTest('a task saved with the switch off has no plan', (tester) async {
    await openNew(tester);
    await typeDuration(tester, '60');
    await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Write');
    await save(tester);

    expect(harness.repository.tasks.single.focusPlan, isNull);
    expect(harness.repository.tasks.single.estimatedDurationMinutes, 60);
  });

  taskTest('an existing plan opens on, and turning it off removes it', (
    tester,
  ) async {
    harness.repository.replace([
      testTask(id: 'a', title: 'Alpha', durationMinutes: 60).copyWith(
        focusPlan: TaskFocusPlan(
          focusMinutes: 20,
          shortBreakMinutes: 4,
          longBreakMinutes: 12,
          longBreakEvery: 3,
        ),
      ),
    ]);
    await openExisting(tester, 'Alpha');

    expect(switchOn(tester), isTrue);
    expect(valueOf(tester, kTaskFocusFocusFieldKey), '20');
    expect(valueOf(tester, kTaskFocusShortFieldKey), '4');
    expect(valueOf(tester, kTaskFocusLongFieldKey), '12');
    expect(valueOf(tester, kTaskFocusEveryFieldKey), '3');

    await toggle(tester);
    await save(tester);

    expect(harness.repository.tasks.single.focusPlan, isNull);
    expect(harness.repository.tasks.single.estimatedDurationMinutes, 60);
  });

  taskTest('editing an existing plan saves the new numbers', (tester) async {
    harness.repository.replace([
      testTask(id: 'a', title: 'Alpha', durationMinutes: 60).copyWith(
        focusPlan: TaskFocusPlan(
          focusMinutes: 20,
          shortBreakMinutes: 4,
          longBreakMinutes: 12,
          longBreakEvery: 3,
        ),
      ),
    ]);
    await openExisting(tester, 'Alpha');

    await tester.ensureVisible(find.byKey(kTaskFocusShortFieldKey));
    await tester.enterText(find.byKey(kTaskFocusShortFieldKey), '7');
    await tester.pump();
    await save(tester);

    final plan = harness.repository.tasks.single.focusPlan;
    expect(plan?.focusMinutes, 20);
    expect(plan?.shortBreakMinutes, 7);
  });

  taskTest('Arabic labels follow the app language', (tester) async {
    await harness.pump(
      tester,
      locale: const Locale('ar'),
      focusDefaults: defaults,
    );
    await tester.tap(find.byKey(kTaskAddButtonKey));
    await tester.pumpAndSettle();
    final more = find.byKey(kTaskMoreDetailsButtonKey);
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(kTaskFocusSwitchKey));
    expect(find.text('إعداد التركيز'), findsOneWidget);
    expect(find.text('حدّد المدة الأول'), findsOneWidget);
  });
}
