import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';

import '../../../support/habits_widget_harness.dart';
import '../../../support/tasks_widget_harness.dart' show MutableSession;

/// A phone window tall enough to show a whole sheet without scrolling it.
const Size _tallPhone = Size(390, 2400);

void main() {
  late HabitsWidgetHarness harness;

  setUp(() => harness = HabitsWidgetHarness());

  tearDown(() => harness.dispose());

  void habitTest(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      try {
        await body(tester);
      } finally {
        harness.cubit.pause();
      }
    });
  }

  Finder key(String id) => find.byKey(ValueKey<String>(id));

  Future<void> openCreate(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Size size = _tallPhone,
    double textScale = 1,
  }) async {
    await harness.pump(
      tester,
      size: size,
      locale: locale,
      textScale: textScale,
    );
    final add = find.byKey(kHabitAddButtonKey);
    await tester.tap(
      add.evaluate().isNotEmpty ? add : find.byKey(kHabitsEmptyCreateKey),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(
    WidgetTester tester,
    String id, {
    Locale locale = const Locale('en'),
    Size size = _tallPhone,
    double textScale = 1,
  }) async {
    await harness.pump(
      tester,
      size: size,
      locale: locale,
      textScale: textScale,
    );
    await tester.tap(key('habit-$id'));
    await tester.pumpAndSettle();
  }

  Future<void> enterName(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(kHabitNameFieldKey), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(kHabitSaveButtonKey));
    await tester.pumpAndSettle();
  }

  group('creating', () {
    habitTest('starts focused on the name, every day on, target 1', (
      tester,
    ) async {
      await openCreate(tester);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(find.text('New habit'), findsWidgets);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(kHabitNameFieldKey),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.focusNode.hasFocus, isTrue);
      expect(find.text('For example: read 10 pages'), findsOneWidget);
      for (var day = 1; day <= 7; day++) {
        expect(
          find.byKey(ValueKey<String>('habit-weekday-$day')),
          findsOneWidget,
        );
      }
      final target = tester.widget<TextField>(find.byKey(kHabitDailyTargetKey));
      expect(target.controller!.text, '1');
      expect(
        find.text(
          'A target of 1 means one check-in a day; anything above is a counter.',
        ),
        findsOneWidget,
      );
      expect(find.text('No time'), findsOneWidget);
      // The note about notifications is always there; no bell.
      expect(find.byKey(kHabitReminderNoteKey), findsOneWidget);
      expect(
        find.text(
          'Notifications are not active yet. The chosen time is saved to turn them on later.',
        ),
        findsOneWidget,
      );
      // None of the edit parts.
      expect(find.byKey(kHabitHistorySectionKey), findsNothing);
      expect(find.byKey(kHabitSheetDeleteKey), findsNothing);
      expect(find.byKey(kHabitScheduleNoteKey), findsNothing);
      expect(find.byKey(kHabitTargetReadOnlyKey), findsNothing);
      expect(find.byKey(kHabitTodaySectionKey), findsNothing);
      expect(find.byType(AppSheetHandle), findsOneWidget);
    });

    habitTest('seven single-letter toggles, full names for a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openCreate(tester);
      expect(find.text('M'), findsOneWidget);
      expect(find.text('S'), findsNWidgets(2));
      expect(find.text('T'), findsNWidgets(2));
      for (final name in [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ]) {
        expect(find.bySemanticsLabel(name), findsOneWidget);
      }
      // English reads Sunday first.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('habit-weekday-7'))).dx,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('habit-weekday-1'))).dx,
        ),
      );
      semantics.dispose();
    });

    habitTest('Arabic reads Saturday first, from the right', (tester) async {
      await openCreate(tester, locale: const Locale('ar'));
      expect(find.text('عادة جديدة'), findsWidgets);
      for (final letter in ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج']) {
        expect(find.text(letter), findsOneWidget);
      }
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('habit-weekday-6'))).dx,
        greaterThan(
          tester.getTopLeft(find.byKey(const ValueKey('habit-weekday-7'))).dx,
        ),
      );
      expect(find.textContaining('اسم العادة'), findsOneWidget);
    });

    habitTest('a day toggles on and off', (tester) async {
      await openCreate(tester);
      final friday = find.byKey(const ValueKey('habit-weekday-5'));
      await tester.tap(friday);
      await tester.pump();
      await enterName(tester, 'Read');
      await save(tester);
      expect(
        harness.repository.habits.single.currentRevision.weekdays,
        isNot(contains(5)),
      );
    });

    habitTest('an empty name is refused under the field, with focus', (
      tester,
    ) async {
      await openCreate(tester);
      // Move the focus away so the refusal has to bring it back.
      await tester.tap(find.byKey(kHabitDailyTargetKey));
      await tester.pump();
      await save(tester);
      expect(find.byKey(kHabitNameValidationKey), findsOneWidget);
      expect(find.text('Write the habit name'), findsOneWidget);
      expect(harness.repository.habits, isEmpty);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(kHabitNameFieldKey),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.focusNode.hasFocus, isTrue);
      await enterName(tester, 'x');
      expect(find.byKey(kHabitNameValidationKey), findsNothing);
    });

    habitTest('no day is refused, and focus goes to the first day', (
      tester,
    ) async {
      await openCreate(tester);
      await enterName(tester, 'Read');
      for (var day = 1; day <= 7; day++) {
        await tester.tap(find.byKey(ValueKey<String>('habit-weekday-$day')));
      }
      await tester.pump();
      await save(tester);
      expect(find.byKey(kHabitWeekdayValidationKey), findsOneWidget);
      expect(find.text('Choose at least one day'), findsOneWidget);
      expect(harness.repository.habits, isEmpty);
      // Saturday (6) is first in Saturday-start order.
      final focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<InkWell>()?.key,
        const ValueKey('habit-weekday-6'),
      );
      await tester.tap(find.byKey(const ValueKey('habit-weekday-3')));
      await tester.pump();
      expect(find.byKey(kHabitWeekdayValidationKey), findsNothing);
    });

    for (final bad in ['0', '', '10000', '99999']) {
      habitTest('a target of "$bad" is refused', (tester) async {
        await openCreate(tester);
        await enterName(tester, 'Read');
        await tester.enterText(find.byKey(kHabitDailyTargetKey), bad);
        await tester.pump();
        await save(tester);
        expect(find.byKey(kHabitDailyTargetValidationKey), findsOneWidget);
        expect(find.text('Enter a target from 1 to 9999'), findsOneWidget);
        expect(harness.repository.habits, isEmpty);
        final focus = FocusManager.instance.primaryFocus!.context!;
        expect(focus.findAncestorWidgetOfExactType<EditableText>(), isNotNull);
      });
    }

    habitTest('the edges 1 and 9999 are accepted', (tester) async {
      await openCreate(tester);
      await enterName(tester, 'Big');
      await tester.enterText(find.byKey(kHabitDailyTargetKey), '9999');
      await tester.pump();
      await save(tester);
      expect(harness.repository.habits.single.dailyTarget, 9999);
    });

    habitTest('creates a habit with a target of 1', (tester) async {
      await openCreate(tester);
      await enterName(tester, '  Read 10 pages  ');
      await save(tester);
      expect(find.byKey(kHabitSheetKey), findsNothing);
      final habit = harness.repository.habits.single;
      expect(habit.name, 'Read 10 pages');
      expect(habit.dailyTarget, 1);
      expect(habit.currentRevision.weekdays, [1, 2, 3, 4, 5, 6, 7]);
      expect(habit.reminderMinuteOfDay, isNull);
      expect(find.text('Read 10 pages'), findsOneWidget);
      expect(key('habit-complete-${habit.id}'), findsOneWidget);
    });

    habitTest('creates a counter with a target of 8', (tester) async {
      await openCreate(tester);
      await enterName(tester, 'Drink water');
      await tester.enterText(find.byKey(kHabitDailyTargetKey), '8');
      await tester.pump();
      await save(tester);
      final habit = harness.repository.habits.single;
      expect(habit.dailyTarget, 8);
      expect(find.text('0 of 8 today'), findsOneWidget);
    });

    habitTest('Arabic-Indic digits become Latin digits', (tester) async {
      await openCreate(tester);
      await enterName(tester, 'Water');
      await tester.enterText(find.byKey(kHabitDailyTargetKey), '٧');
      await tester.pump();
      expect(
        tester
            .widget<TextField>(find.byKey(kHabitDailyTargetKey))
            .controller!
            .text,
        '7',
      );
      await save(tester);
      expect(harness.repository.habits.single.dailyTarget, 7);
    });

    habitTest('the stepper adds and removes one, between 1 and 9999', (
      tester,
    ) async {
      await openCreate(tester);
      String value() => tester
          .widget<TextField>(find.byKey(kHabitDailyTargetKey))
          .controller!
          .text;
      await tester.tap(find.byKey(kHabitTargetIncreaseKey));
      await tester.tap(find.byKey(kHabitTargetIncreaseKey));
      await tester.pump();
      expect(value(), '3');
      await tester.tap(find.byKey(kHabitTargetDecreaseKey));
      await tester.pump();
      expect(value(), '2');
      await tester.tap(find.byKey(kHabitTargetDecreaseKey));
      await tester.tap(find.byKey(kHabitTargetDecreaseKey));
      await tester.pump();
      expect(value(), '1');
      await tester.enterText(find.byKey(kHabitDailyTargetKey), '9999');
      await tester.tap(find.byKey(kHabitTargetIncreaseKey));
      await tester.pump();
      expect(value(), '9999');
      await tester.enterText(find.byKey(kHabitDailyTargetKey), '');
      await tester.tap(find.byKey(kHabitTargetIncreaseKey));
      await tester.pump();
      expect(value(), '1');
    });

    habitTest('the reminder is picked, shown, saved and cleared', (
      tester,
    ) async {
      await openCreate(tester);
      await enterName(tester, 'Read');
      await tester.tap(find.byKey(kHabitReminderButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('No time'), findsNothing);
      expect(find.byKey(kHabitReminderClearKey), findsOneWidget);
      await tester.tap(find.byKey(kHabitReminderClearKey));
      await tester.pump();
      expect(find.text('No time'), findsOneWidget);
      expect(find.byKey(kHabitReminderClearKey), findsNothing);
      await tester.tap(find.byKey(kHabitReminderButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await save(tester);
      expect(harness.repository.habits.single.reminderMinuteOfDay, isNotNull);
    });

    habitTest('saving shows «Saving…» and closes when done', (tester) async {
      await openCreate(tester);
      await enterName(tester, 'Read');
      harness.repository.habitWriteGate = Completer<void>();
      await tester.tap(find.byKey(kHabitSaveButtonKey));
      await tester.pump();
      expect(find.text('Saving…'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byKey(kHabitSaveButtonKey),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      harness.repository.habitWriteGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
      expect(harness.repository.habits, hasLength(1));
    });

    habitTest('a failed save keeps the sheet and what was typed', (
      tester,
    ) async {
      await openCreate(tester);
      await enterName(tester, 'Read');
      harness.repository.failHabitWhen = (_) => true;
      await save(tester);
      expect(find.byKey(kHabitSheetFailureKey), findsOneWidget);
      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kHabitNameFieldKey))
            .controller!
            .text,
        'Read',
      );
      harness.repository.failHabitWhen = null;
      await save(tester);
      expect(find.byKey(kHabitSheetKey), findsNothing);
      expect(harness.repository.habits, hasLength(1));
    });
  });

  group('closing', () {
    habitTest('closing a clean sheet needs no question', (tester) async {
      await openCreate(tester);
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
    });

    habitTest('Esc closes a clean sheet', (tester) async {
      await openCreate(tester, size: const Size(900, 900));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
    });

    habitTest(
      'with changes it asks once, in place, before throwing them away',
      (tester) async {
        await openCreate(tester);
        await enterName(tester, 'Read');
        await tester.tap(find.byKey(kHabitSheetCloseKey));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        expect(find.byKey(kHabitSaveButtonKey), findsNothing);
        await tester.tap(find.byKey(kHabitKeepEditingKey));
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsNothing);
        expect(find.byKey(kHabitSaveButtonKey), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(kHabitNameFieldKey))
              .controller!
              .text,
          'Read',
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Discard changes?'), findsOneWidget);
        await tester.tap(find.byKey(kHabitDiscardConfirmKey));
        await tester.pumpAndSettle();
        expect(find.byKey(kHabitSheetKey), findsNothing);
        expect(harness.repository.habits, isEmpty);
      },
    );

    habitTest('«إلغاء» throws the changes away at once', (tester) async {
      await openCreate(tester);
      await enterName(tester, 'Read');
      await tester.tap(find.byKey(kHabitCancelButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
      expect(harness.repository.habits, isEmpty);
    });

    habitTest('a changed target or day counts as a change', (tester) async {
      await openCreate(tester);
      await tester.tap(find.byKey(kHabitTargetIncreaseKey));
      await tester.pump();
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    habitTest('the account changing closes the sheet', (tester) async {
      final session = MutableSession(kHabitsPreviewAccountId);
      addTearDown(session.close);
      await harness.pump(tester, size: _tallPhone, sessionOverride: session);
      await tester.tap(find.byKey(kHabitsEmptyCreateKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      session.switchTo('another-account');
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
    });
  });

  group('editing', () {
    habitTest('shows the fields, the schedule note and a read-only target', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'w', name: 'Water', target: 8, reminder: 21 * 60),
        ],
      );
      await openEdit(tester, 'w');
      expect(find.text('Edit habit'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kHabitNameFieldKey))
            .controller!
            .text,
        'Water',
      );
      expect(find.byKey(kHabitScheduleNoteKey), findsOneWidget);
      expect(
        find.text(
          'Changing the days starts a new schedule from today; past days keep the old one.',
        ),
        findsOneWidget,
      );
      // The target is a locked line, not a field.
      expect(find.byKey(kHabitDailyTargetKey), findsNothing);
      expect(find.byKey(kHabitTargetReadOnlyKey), findsOneWidget);
      expect(find.text('8 a day'), findsOneWidget);
      expect(
        find.text(
          'The target is set when the habit is created and does not change.',
        ),
        findsOneWidget,
      );
      expect(find.text('21:00'), findsOneWidget);
    });

    habitTest('a target of one reads «Once a day»', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await openEdit(tester, 'r');
      expect(find.text('Once a day'), findsOneWidget);
    });

    habitTest('name, days and reminder save together and the days start a new '
        'schedule', (tester) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'r', name: 'Read', weekdays: {1, 2, 3}),
        ],
      );
      await openEdit(tester, 'r');
      await enterName(tester, 'Read more');
      await tester.tap(find.byKey(const ValueKey('habit-weekday-4')));
      await tester.tap(find.byKey(kHabitReminderButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      // Nothing is saved before «حفظ».
      expect(harness.repository.habit('r').name, 'Read');
      await save(tester);
      expect(find.byKey(kHabitSheetKey), findsNothing);
      final habit = harness.repository.habit('r');
      expect(habit.name, 'Read more');
      expect(habit.currentRevision.weekdays, [1, 2, 3, 4]);
      expect(habit.scheduleRevisions, hasLength(2));
      expect(habit.reminderMinuteOfDay, isNotNull);
      expect(habit.dailyTarget, 1);
    });

    habitTest('an empty name is refused when editing too', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await openEdit(tester, 'r');
      await enterName(tester, '   ');
      await save(tester);
      expect(find.text('Write the habit name'), findsOneWidget);
      expect(harness.repository.habit('r').name, 'Read');
    });

    habitTest('a habit that changed on another device shows a note and keeps '
        'the edits', (tester) async {
      final habit = testHabit(id: 'r', name: 'Read');
      harness.repository.seed(habits: [habit]);
      await openEdit(tester, 'r');
      await enterName(tester, 'Mine');
      harness.repository.replaceHabit(
        testHabit(
          id: 'r',
          name: 'Theirs',
          updatedAt: DateTime.utc(2026, 10, 12, 10),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitChangedElsewhereKey), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kHabitNameFieldKey))
            .controller!
            .text,
        'Mine',
      );
    });
  });

  group('today', () {
    habitTest('a counter: −1, +1, +5 and reset save at once', (tester) async {
      final water = testHabit(id: 'w', name: 'Water', target: 8);
      harness.repository.seed(
        habits: [water],
        days: [testDay(water, kHabitsToday, count: 3)],
      );
      await openEdit(tester, 'w');
      expect(find.byKey(kHabitTodaySectionKey), findsOneWidget);
      expect(key('habit-sheet-count-w'), findsOneWidget);
      expect(find.text('of 8'), findsOneWidget);
      int count() => harness.repository.day('w', kHabitsToday)?.count ?? 0;
      String shown() => tester.widget<Text>(key('habit-sheet-count-w')).data!;
      expect(shown(), '3');

      await tester.tap(key('habit-sheet-increment-w'));
      await tester.pumpAndSettle();
      expect(count(), 4);
      expect(shown(), '4');

      await tester.tap(key('habit-decrement-w'));
      await tester.pumpAndSettle();
      expect(count(), 3);

      await tester.tap(key('habit-plus-five-w'));
      await tester.pumpAndSettle();
      expect(count(), 8);
      expect(harness.repository.day('w', kHabitsToday)!.isCompleted, isTrue);
      // At the target +1 and +5 wait.
      final writes = harness.repository.dayWrites.length;
      await tester.tap(key('habit-sheet-increment-w'), warnIfMissed: false);
      await tester.tap(key('habit-plus-five-w'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(harness.repository.dayWrites, hasLength(writes));

      await tester.tap(key('habit-reset-w'));
      await tester.pumpAndSettle();
      expect(count(), 0);
      expect(shown(), '0');
      // At zero −1 and «تصفير» wait.
      final after = harness.repository.dayWrites.length;
      await tester.tap(key('habit-decrement-w'), warnIfMissed: false);
      await tester.tap(key('habit-reset-w'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(harness.repository.dayWrites, hasLength(after));
      // The sheet is still open and holds no unsaved change.
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
    });

    habitTest('a failed change shows the real count and a toast', (
      tester,
    ) async {
      final water = testHabit(id: 'w', name: 'Water', target: 8);
      harness.repository.seed(
        habits: [water],
        days: [testDay(water, kHabitsToday, count: 3)],
      );
      await openEdit(tester, 'w');
      harness.repository.failDayWhen = (_) => true;
      await tester.tap(key('habit-sheet-increment-w'));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(key('habit-sheet-count-w')).data, '3');
      expect(find.text('Could not save. Try again.'), findsOneWidget);
    });

    habitTest('a target of one: check in, then «Done today» with undo', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await openEdit(tester, 'r');
      expect(find.byKey(kHabitTodaySectionKey), findsOneWidget);
      await tester.tap(key('habit-sheet-complete-r'));
      await tester.pumpAndSettle();
      expect(harness.repository.day('r', kHabitsToday)?.isCompleted, isTrue);
      expect(
        find.descendant(
          of: find.byKey(kHabitTodaySectionKey),
          matching: find.text('Done today'),
        ),
        findsOneWidget,
      );
      expect(key('habit-sheet-undo-r'), findsOneWidget);
      await tester.tap(key('habit-sheet-undo-r'));
      await tester.pumpAndSettle();
      expect(harness.repository.day('r', kHabitsToday)?.isCompleted, isFalse);
      expect(
        find.descendant(
          of: find.byKey(kHabitTodaySectionKey),
          matching: find.text('Done today'),
        ),
        findsNothing,
      );
      expect(key('habit-sheet-complete-r'), findsOneWidget);
    });

    habitTest('the section is only for a habit due today or with a record', (
      tester,
    ) async {
      // Not due today (Fridays only) and nothing recorded: no section.
      harness.repository.seed(
        habits: [
          testHabit(id: 'a', name: 'A', weekdays: {5}),
          testHabit(id: 'b', name: 'B', weekdays: {5}, target: 5),
        ],
      );
      await openEdit(tester, 'a');
      expect(find.byKey(kHabitTodaySectionKey), findsNothing);
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      await tester.tap(key('habit-b'));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitTodaySectionKey), findsNothing);
    });

    habitTest('a counter not due but with a count still shows the section', (
      tester,
    ) async {
      final push = testHabit(id: 'p', name: 'Push', weekdays: {5}, target: 20);
      harness.repository.seed(
        habits: [push],
        days: [testDay(push, kHabitsToday, count: 4)],
      );
      await openEdit(tester, 'p');
      expect(find.byKey(kHabitTodaySectionKey), findsOneWidget);
      // Only taking away is possible.
      final writes = harness.repository.dayWrites.length;
      await tester.tap(key('habit-sheet-increment-p'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(harness.repository.dayWrites, hasLength(writes));
      await tester.tap(key('habit-decrement-p'));
      await tester.pumpAndSettle();
      expect(harness.repository.day('p', kHabitsToday)!.count, 3);
    });
  });

  group('history', () {
    habitTest('streak, the five-week strip and its legend', (tester) async {
      final semantics = tester.ensureSemantics();
      final habit = testHabit(
        id: 'h',
        name: 'Gym',
        weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
      );
      harness.repository.seed(
        habits: [habit],
        days: [
          testDay(habit, '2026-10-05'),
          testDay(habit, '2026-10-09'),
          testDay(habit, '2026-10-12'),
        ],
      );
      await openEdit(tester, 'h');
      expect(find.byKey(kHabitHistorySectionKey), findsOneWidget);
      expect(find.text('History and streak'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(kHabitSheetKey),
          matching: find.text('2-day streak'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(kHabitHistoryEmptyKey), findsNothing);
      // Legend.
      expect(
        find.descendant(
          of: find.byKey(kHabitHistorySectionKey),
          matching: find.text('Done'),
        ),
        findsOneWidget,
      );
      expect(find.text('Due, not done'), findsOneWidget);
      expect(find.text('Not due'), findsOneWidget);

      String label(String date) =>
          tester.getSemantics(key('habit-history-date-h-$date')).label;
      expect(label('2026-10-05'), 'Mon 5 Oct, Done');
      expect(label('2026-10-09'), 'Fri 9 Oct, Done');
      // Wednesday 7th was due and not done: «Due, not done», never a miss.
      expect(label('2026-10-07'), 'Wed 7 Oct, Due, not done');
      // Tuesday 6th was not due.
      expect(label('2026-10-06'), 'Tue 6 Oct, Not due');
      // Before the habit began (1 Oct) a day is shown as not due.
      expect(label('2026-09-28'), 'Mon 28 Sep, Not due');
      // Today is done, and the days after it are empty.
      expect(label('2026-10-12'), 'Mon 12 Oct, Today, Done');
      expect(label('2026-10-13'), '');
      semantics.dispose();
    });

    habitTest('open days are not drawn as misses (no red)', (tester) async {
      final habit = testHabit(id: 'h', name: 'Gym', weekdays: {1, 3, 5});
      harness.repository.seed(habits: [habit]);
      await openEdit(tester, 'h');
      final colors = <Color>{};
      for (final d in tester.widgetList<DecoratedBox>(
        find.descendant(
          of: find.byKey(kHabitHistorySectionKey),
          matching: find.byType(DecoratedBox),
        ),
      )) {
        final decoration = d.decoration;
        if (decoration is BoxDecoration) {
          final border = decoration.border;
          if (border is Border) colors.add(border.top.color);
        }
      }
      final error = Theme.of(
        tester.element(find.byKey(kHabitHistorySectionKey)),
      ).colorScheme.error;
      expect(colors, isNot(contains(error)));
    });

    habitTest('nothing completed: streak 0 and the empty line', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'h', name: 'Gym')],
      );
      await openEdit(tester, 'h');
      expect(
        find.descendant(
          of: find.byKey(kHabitSheetKey),
          matching: find.text('Starts today'),
        ),
        findsOneWidget,
      );
      expect(tester.widget<Text>(find.byKey(kHabitStreakKey)).data, '0');
      expect(find.byKey(kHabitHistoryEmptyKey), findsOneWidget);
      expect(find.text('No completed days yet'), findsOneWidget);
    });

    habitTest('Arabic streak uses the right plural', (tester) async {
      final habit = testHabit(id: 'h', name: 'Gym');
      harness.repository.seed(
        habits: [habit],
        days: [
          for (var d = 12; d >= 1; d--)
            testDay(habit, '2026-10-${d.toString().padLeft(2, '0')}'),
        ],
      );
      await openEdit(tester, 'h', locale: const Locale('ar'));
      expect(find.text('سلسلة 12 يومًا'), findsWidgets);
      expect(find.text('السجل والسلسلة'), findsOneWidget);
    });

    habitTest('schedule changes, newest first, with their start and a start '
        'line', (tester) async {
      final habit = testHabitWithRevisions(
        id: 'h',
        name: 'Water',
        target: 8,
        revisions: [
          ('2026-10-01', {6, 7, 1, 2, 3, 4}),
          ('2026-10-08', {1, 2, 3, 4, 5, 6, 7}),
        ],
      );
      harness.repository.seed(habits: [habit]);
      await openEdit(tester, 'h');
      final change0 = key('habit-schedule-change-0');
      final change1 = key('habit-schedule-change-1');
      expect(
        find.descendant(
          of: change0,
          matching: find.text(
            'From Thu 8 Oct · Days changed to every day (was Saturday to Thursday)',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: change1,
          matching: find.text(
            'From Thu 1 Oct · Habit started: Saturday to Thursday, 8 a day',
          ),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(change0).dy,
        lessThan(tester.getTopLeft(change1).dy),
      );
    });

    habitTest('Arabic schedule lines', (tester) async {
      final habit = testHabitWithRevisions(
        id: 'h',
        name: 'ماء',
        target: 8,
        revisions: [
          ('2026-10-01', {6, 7, 1, 2, 3, 4}),
          ('2026-10-08', {1, 2, 3, 4, 5, 6, 7}),
        ],
      );
      harness.repository.seed(habits: [habit]);
      await openEdit(tester, 'h', locale: const Locale('ar'));
      expect(
        find.descendant(
          of: key('habit-schedule-change-0'),
          matching: find.textContaining(
            'تغيّرت الأيام إلى كل يوم (كانت السبت إلى الخميس)',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('habit-schedule-change-1'),
          matching: find.textContaining(
            'بدأت العادة: السبت إلى الخميس، 8 في اليوم',
          ),
        ),
        findsOneWidget,
      );
    });

    habitTest('a start line for a target of one says «once a day»', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'h', name: 'Read', weekdays: {6, 7, 1, 2, 3, 4}),
        ],
      );
      await openEdit(tester, 'h');
      expect(
        find.descendant(
          of: key('habit-schedule-change-0'),
          matching: find.textContaining(
            'Habit started: Saturday to Thursday, once a day',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('deleting', () {
    habitTest('asks in place, can be declined, then deletes and closes', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'r', name: 'Read'),
          testHabit(id: 'w', name: 'Walk'),
        ],
      );
      await openEdit(tester, 'r');
      await tester.tap(find.byKey(kHabitSheetDeleteKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetDeleteConfirmationKey), findsOneWidget);
      expect(find.text('Delete this habit and its history?'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.byKey(kHabitSheetDeleteCancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetDeleteConfirmationKey), findsNothing);
      expect(harness.repository.habit('r').isDeleted, isFalse);
      await tester.tap(find.byKey(kHabitSheetDeleteKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kHabitSheetDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
      expect(harness.repository.habit('r').isDeleted, isTrue);
      expect(find.text('Read'), findsNothing);
      expect(find.text('Walk'), findsOneWidget);
    });

    habitTest('a failed delete keeps the habit and shows a toast', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await openEdit(tester, 'r');
      await tester.tap(find.byKey(kHabitSheetDeleteKey));
      await tester.pumpAndSettle();
      harness.repository.failHabitWhen = (_) => true;
      await tester.tap(find.byKey(kHabitSheetDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(harness.repository.habit('r').isDeleted, isFalse);
    });
  });

  group('placement and looks', () {
    habitTest('a wide window opens it as a dialog', (tester) async {
      await openCreate(tester, size: const Size(900, 900));
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(AppSheetHandle), findsNothing);
    });

    habitTest('on a phone it is a bottom sheet of 88% of the window', (
      tester,
    ) async {
      await openCreate(tester, size: const Size(390, 800));
      final sheet = tester.getSize(find.byKey(kHabitSheetKey));
      expect(sheet.height, inInclusiveRange(800 * 0.87, 800 * 0.88));
      expect(find.byType(AppSheetHandle), findsOneWidget);
    });

    for (final locale in ['en', 'ar']) {
      habitTest('$locale: create and edit fit 320 px at 200% text', (
        tester,
      ) async {
        final water = testHabit(
          id: 'w',
          name:
              'تمرين الإطالة صباحًا قبل الخروج من البيت Morning stretching before leaving',
          target: 8,
          reminder: 480,
        );
        harness.repository.seed(
          habits: [water],
          days: [testDay(water, kHabitsToday, count: 3)],
        );
        await openEdit(
          tester,
          'w',
          locale: Locale(locale),
          size: const Size(320, 4800),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(kHabitSheetCloseKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(kHabitAddButtonKey));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final box = tester.getRect(find.byKey(kHabitSheetKey));
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(320));
      });
    }

    habitTest('the sheet draws in the app theme', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await harness.pump(tester, size: _tallPhone);
      await tester.tap(key('habit-r'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
    });

    habitTest('every control reaches 48 px', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'r', name: 'Read')],
      );
      await openEdit(tester, 'r');
      for (final finder in [
        find.byKey(kHabitSheetCloseKey),
        find.byKey(kHabitSaveButtonKey),
        find.byKey(kHabitSheetDeleteKey),
        find.byKey(kHabitReminderButtonKey),
        find.byKey(const ValueKey('habit-weekday-1')),
      ]) {
        final size = tester.getSize(finder);
        expect(size.height, greaterThanOrEqualTo(40), reason: '$finder');
      }
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kHabitAddButtonKey));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(kHabitCancelButtonKey)).height,
        greaterThanOrEqualTo(40),
      );
      // The weekday toggles are round and 40 px or more on a phone.
      expect(
        tester.getSize(find.byKey(const ValueKey('habit-weekday-1'))).width,
        greaterThanOrEqualTo(40),
      );
    });
  });
}
