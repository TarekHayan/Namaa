import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_card.dart';

import '../../../support/habits_widget_harness.dart';

const Size _desktop = Size(1440, 900);
const Size _narrow = Size(320, 3600);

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

  ValueKey<String> row(String id) => ValueKey<String>('habit-$id');
  ValueKey<String> check(String id) => ValueKey<String>('habit-complete-$id');
  ValueKey<String> undoOne(String id) => ValueKey<String>('habit-undo-$id');
  ValueKey<String> plus(String id) => ValueKey<String>('habit-increment-$id');

  /// Reading (due, done), Water (due, 3 of 8), Stretch (due) and Review (only
  /// Fridays, so not due on the test Monday).
  void seedMix() {
    final reading = testHabit(id: 'reading', name: 'Reading');
    final water = testHabit(id: 'water', name: 'Water', target: 8);
    final stretch = testHabit(id: 'stretch', name: 'Stretch');
    final review = testHabit(id: 'review', name: 'Review', weekdays: {5});
    harness.repository.seed(
      habits: [reading, water, stretch, review],
      days: [
        testDay(reading, kHabitsToday),
        testDay(water, kHabitsToday, count: 3),
      ],
    );
  }

  group('the page', () {
    habitTest('has no app bar or title card, only the button and the list', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Habits'), findsNothing);
      expect(find.text('Personal habits'), findsNothing);
      expect(find.byKey(kHabitAddButtonKey), findsOneWidget);
      expect(find.text('New habit'), findsOneWidget);
    });

    habitTest('shows the due group, then the not-due group, and a summary', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester);
      expect(find.text('1 of 3 habits due today done'), findsOneWidget);
      expect(find.byKey(kHabitsProgressKey), findsOneWidget);
      expect(find.text('Due today'), findsOneWidget);
      double top(String id) => tester.getTopLeft(find.byKey(row(id))).dy;
      // Creation order inside the group; a done habit stays where it is.
      expect(top('reading'), lessThan(top('water')));
      await tester.ensureVisible(find.byKey(row('stretch')));
      await tester.pump();
      expect(top('water'), lessThan(top('stretch')));
      await tester.ensureVisible(find.byKey(kHabitsNotDueGroupKey));
      await tester.pump();
      expect(find.text('Not due today'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(kHabitsNotDueGroupKey)).dy,
        greaterThan(top('stretch')),
      );
      await tester.ensureVisible(find.byKey(row('review')));
      await tester.pump();
      expect(top('review'), greaterThan(top('stretch')));
    });

    habitTest('an empty group is hidden', (tester) async {
      harness.repository.seed(habits: [testHabit(id: 'a')]);
      await harness.pump(tester);
      expect(find.text('Due today'), findsOneWidget);
      expect(find.text('Not due today'), findsNothing);
      expect(find.byKey(kHabitsNotDueGroupKey), findsNothing);
    });

    habitTest('with nothing due the summary says so and shows an empty bar', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'review', name: 'Review', weekdays: {5}),
        ],
      );
      await harness.pump(tester);
      expect(find.text('No habits due today'), findsOneWidget);
      final bar = tester.widget<AppLinearProgress>(
        find.descendant(
          of: find.byKey(kHabitsProgressKey),
          matching: find.byType(AppLinearProgress),
        ),
      );
      expect(bar.progress, 0);
      expect(find.text('Due today'), findsNothing);
      expect(find.text('Not due today'), findsOneWidget);
    });

    habitTest('a streak shows in the card and zero says starts today', (
      tester,
    ) async {
      final habit = testHabit(id: 'run', name: 'Run');
      harness.repository.seed(
        habits: [
          habit,
          testHabit(id: 'idle', name: 'Idle'),
        ],
        days: [
          testDay(habit, '2026-10-12'),
          testDay(habit, '2026-10-11'),
          testDay(habit, '2026-10-10'),
        ],
      );
      await harness.pump(tester);
      expect(find.text('3-day streak'), findsOneWidget);
      expect(find.text('Starts today'), findsOneWidget);
    });

    habitTest('both layout keys follow the width', (tester) async {
      seedMix();
      await harness.pump(tester);
      expect(find.byKey(kHabitsMobileLayoutKey), findsOneWidget);
      await harness.pump(tester, size: const Size(900, 800));
      expect(find.byKey(kHabitsDesktopLayoutKey), findsOneWidget);
    });

    habitTest('signed out shows only the guard', (tester) async {
      await harness.pump(tester, accountId: null);
      expect(find.byKey(kHabitsSignedOutKey), findsOneWidget);
    });
  });

  group('checking in', () {
    habitTest('a tap checks in and a second tap undoes it, without a toast', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'a', name: 'A')],
      );
      await harness.pump(tester);
      await tester.tap(find.byKey(check('a')));
      await tester.pumpAndSettle();
      expect(harness.repository.day('a', kHabitsToday)?.isCompleted, isTrue);
      expect(find.byKey(undoOne('a')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('All of today’s habits are done'), findsOneWidget);
      expect(find.text('1 of 1'), findsOneWidget);
      await tester.tap(find.byKey(undoOne('a')));
      await tester.pumpAndSettle();
      expect(harness.repository.day('a', kHabitsToday)?.isCompleted, isFalse);
      expect(find.byKey(check('a')), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    habitTest('undo while the store is slow shows the habit open, with no '
        'error', (tester) async {
      harness.repository.seed(
        habits: [testHabit(id: 'a', name: 'A')],
        days: [testDay(testHabit(id: 'a', name: 'A'), kHabitsToday)],
      );
      await harness.pump(tester);
      harness.repository.dayWriteGate = Completer<void>();
      await tester.tap(find.byKey(undoOne('a')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(check('a')), findsOneWidget);
      harness.repository.dayWriteGate!.complete();
      await tester.pumpAndSettle();
      expect(harness.repository.day('a', kHabitsToday)?.isCompleted, isFalse);
      expect(find.byKey(check('a')), findsOneWidget);
    });

    habitTest('a counter goes up by one and switches to done/undo at target', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'w', name: 'Water', target: 3)],
      );
      await harness.pump(tester);
      expect(find.text('0 of 3 today'), findsOneWidget);
      for (var n = 1; n <= 3; n++) {
        await tester.tap(find.byKey(plus('w')));
        await tester.pumpAndSettle();
        expect(find.text('$n of 3 today'), findsOneWidget);
      }
      expect(harness.repository.day('w', kHabitsToday)?.isCompleted, isTrue);
      expect(find.byKey(plus('w')), findsNothing);
      expect(find.byKey(undoOne('w')), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    habitTest('a habit that is not due has no controls', (tester) async {
      harness.repository.seed(
        habits: [
          testHabit(id: 'r', name: 'Review', weekdays: {5}),
          testHabit(id: 'p', name: 'Push', weekdays: {5}, target: 20),
        ],
        days: [
          testDay(
            testHabit(id: 'p', weekdays: {5}, target: 20),
            kHabitsToday,
            count: 2,
          ),
        ],
      );
      await harness.pump(tester);
      expect(find.byKey(check('r')), findsNothing);
      expect(find.byKey(undoOne('r')), findsNothing);
      expect(find.byKey(plus('p')), findsNothing);
      expect(find.byKey(check('p')), findsNothing);
      expect(find.text('Not due today · Friday'), findsNWidgets(2));
    });

    habitTest('a failed check-in shows the real value and a calm toast', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'a', name: 'A')],
      );
      await harness.pump(tester);
      harness.repository.failDayWhen = (_) => true;
      await tester.tap(find.byKey(check('a')));
      await tester.pumpAndSettle();
      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(find.byKey(check('a')), findsOneWidget);
      expect(find.byKey(undoOne('a')), findsNothing);
      expect(harness.repository.day('a', kHabitsToday), isNull);
    });

    habitTest('a failed +1 keeps the count and shows the toast', (
      tester,
    ) async {
      harness.repository.seed(
        habits: [testHabit(id: 'w', name: 'Water', target: 5)],
      );
      await harness.pump(tester);
      harness.repository.failDayWhen = (_) => true;
      await tester.tap(find.byKey(plus('w')));
      await tester.pumpAndSettle();
      expect(find.text('0 of 5 today'), findsOneWidget);
      expect(find.text('Could not save. Try again.'), findsOneWidget);
    });
  });

  group('opening the sheet', () {
    habitTest('a tap on a row opens the edit sheet', (tester) async {
      seedMix();
      await harness.pump(tester);
      await tester.ensureVisible(find.text('Stretch'));
      await tester.pump();
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(find.text('Edit habit'), findsOneWidget);
    });

    habitTest('the New habit button opens the create sheet', (tester) async {
      seedMix();
      await harness.pump(tester);
      await tester.tap(find.byKey(kHabitAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(find.text('New habit'), findsWidgets);
      expect(find.byKey(kHabitNameFieldKey), findsOneWidget);
    });

    habitTest('the Home intent opens the create sheet once', (tester) async {
      await harness.pump(tester, entryIntent: OwnerEntryIntent.newHabit);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(find.byKey(kHabitNameFieldKey), findsOneWidget);
      // Close it: it does not open again.
      await tester.tap(find.byKey(kHabitSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(kHabitSheetKey), findsNothing);
      expect(harness.repository.habits, isEmpty);
    });

    habitTest('from 1100 px the sheet is a panel beside the list', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester, size: _desktop);
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsSidePanelKey), findsOneWidget);
      expect(tester.getSize(find.byKey(kHabitsSidePanelKey)).width, 440);
      // The list is still there beside it.
      expect(find.byKey(row('stretch')), findsOneWidget);
      expect(find.text('Edit habit'), findsOneWidget);
      // Esc closes it and puts the focus back on the row.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsSidePanelKey), findsNothing);
      final focus = FocusManager.instance.primaryFocus!.context!;
      expect(focus.findAncestorWidgetOfExactType<HabitCard>()?.id, 'stretch');
    });

    habitTest('below 1100 px the sheet is a bottom sheet or a dialog', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester, size: const Size(900, 800));
      await tester.tap(find.text('Stretch'));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsSidePanelKey), findsNothing);
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      expect(find.byType(Dialog), findsOneWidget);
    });
  });

  group('states', () {
    habitTest('no habits: the first-use state with its action', (tester) async {
      await harness.pump(tester);
      expect(find.byKey(kHabitsEmptyKey), findsOneWidget);
      expect(find.text('No habits yet'), findsOneWidget);
      expect(
        find.text('Start with one small habit; repeating it is enough.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(kHabitsEmptyCreateKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
    });

    habitTest('loading shows skeleton rows, then the list', (tester) async {
      seedMix();
      harness.repository.gate = Completer<void>();
      await harness.pump(tester, settle: false);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(kHabitsLoadingKey), findsOneWidget);
      expect(find.byKey(kHabitAddButtonKey), findsNothing);
      harness.repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsLoadingKey), findsNothing);
      expect(find.byKey(row('reading')), findsOneWidget);
    });

    habitTest('a failed load shows the retry state, and retry reloads', (
      tester,
    ) async {
      seedMix();
      harness.repository.failWatching = true;
      await harness.pump(tester);
      expect(find.text('Could not load habits.'), findsOneWidget);
      expect(
        find.text('Your habits are saved on this device; try again.'),
        findsOneWidget,
      );
      harness.repository.failWatching = false;
      await tester.tap(find.text('Retry'));
      // The reload awaits the old subscriptions' cancellation first.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load habits.'), findsNothing);
      expect(find.byKey(row('reading')), findsOneWidget);
    });
  });

  group('sync and conflicts', () {
    habitTest('a sync that fails shows the banner without a button', (
      tester,
    ) async {
      await harness.dispose();
      harness = HabitsWidgetHarness(sync: HabitsSyncMode.fail);
      seedMix();
      await harness.pump(tester);
      expect(find.byKey(kHabitsSyncFailedBannerKey), findsOneWidget);
      expect(
        find.text(
          'Sync failed; your changes are saved on this device and will retry '
          'automatically.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(kHabitsSyncFailedBannerKey),
          matching: find.byType(ElevatedButton),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byKey(kHabitsSyncFailedBannerKey),
          matching: find.byType(FilledButton),
        ),
        findsNothing,
      );
    });

    habitTest('the syncing note shows only once a sync lasts', (tester) async {
      await harness.dispose();
      harness = HabitsWidgetHarness(sync: HabitsSyncMode.hold);
      seedMix();
      await harness.pump(tester, settle: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(kHabitsSyncingKey), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(kHabitsSyncingKey), findsOneWidget);
      expect(find.text('Syncing…'), findsOneWidget);
      harness.syncGate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsSyncingKey), findsNothing);
    });

    habitTest('a conflict opens the shared differences page', (tester) async {
      seedMix();
      await harness.pump(tester);
      harness.conflicts.emit(const [
        HabitConflictView(
          id: 'c1',
          entityType: 'habit',
          entityId: 'reading',
          activeLabel: 'Reading',
          retainedLabel: 'Read a book',
          unresolved: false,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsConflictBannerKey), findsOneWidget);
      expect(
        find.text('Two versions of one habit differ between your devices.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(kHabitsConflictViewKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsConflictsPageKey), findsOneWidget);
      expect(find.text('Sync differences'), findsOneWidget);
      expect(find.text('Read a book'), findsOneWidget);
      await tester.tap(find.byKey(kHabitsConflictsBackKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitsConflictsPageKey), findsNothing);
      expect(find.byKey(row('reading')), findsOneWidget);
    });
  });

  group('keyboard', () {
    habitTest('Tab goes from the button to the rows; Space, Enter and Esc', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester, size: const Size(900, 800));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      var focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<InkWell>()?.key,
        kHabitAddButtonKey,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(focus.findAncestorWidgetOfExactType<HabitCard>()?.id, 'reading');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<InkWell>()?.key,
        undoOne('reading'),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(focus.findAncestorWidgetOfExactType<HabitCard>()?.id, 'water');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<InkWell>()?.key,
        plus('water'),
      );
      // Space adds one to the counter.
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('4 of 8 today'), findsOneWidget);
      // Next: Stretch card, then its action button checks in with Space.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(focus.findAncestorWidgetOfExactType<HabitCard>()?.id, 'stretch');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        focus.findAncestorWidgetOfExactType<InkWell>()?.key,
        check('stretch'),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(
        harness.repository.day('stretch', kHabitsToday)?.isCompleted,
        isTrue,
      );
      // Shift+Tab back to the Stretch card: Enter opens the sheet; Esc closes
      // it and the focus comes back.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kHabitSheetKey), findsNothing);
      focus = FocusManager.instance.primaryFocus!.context!;
      expect(focus.findAncestorWidgetOfExactType<HabitCard>()?.id, 'stretch');
    });
  });

  group('looks', () {
    habitTest('Arabic is right to left with Arabic words', (tester) async {
      seedMix();
      await harness.pump(tester, locale: const Locale('ar'));
      expect(
        Directionality.of(tester.element(find.byKey(kHabitsMobileLayoutKey))),
        TextDirection.rtl,
      );
      expect(find.text('عادة جديدة'), findsOneWidget);
      expect(find.text('أنجزت 1 من 3 عادات مطلوبة اليوم'), findsOneWidget);
      expect(find.text('مطلوبة اليوم'), findsOneWidget);
      // Latin digits in the counter status line.
      expect(find.text('3 من 8 اليوم'), findsOneWidget);
      // The leading edge of the card is its right edge.
      await tester.ensureVisible(find.byKey(check('stretch')));
      await tester.pump();
      final circle = tester.getTopRight(find.byKey(check('stretch')));
      expect(circle.dx, greaterThan(300));
      await tester.ensureVisible(find.byKey(kHabitsNotDueGroupKey));
      await tester.pump();
      expect(find.text('غير مطلوبة اليوم'), findsOneWidget);
    });

    habitTest('English is left to right', (tester) async {
      seedMix();
      await harness.pump(tester);
      final circle = tester.getTopLeft(find.byKey(check('stretch')));
      expect(circle.dx, lessThan(100));
    });

    habitTest('the screen draws in the app theme without errors', (
      tester,
    ) async {
      seedMix();
      await harness.pump(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(row('reading')), findsOneWidget);
    });

    for (final locale in ['en', 'ar']) {
      habitTest('$locale: 320 px at 200% text clips nothing', (tester) async {
        seedMix();
        harness.repository.seed(
          habits: [
            testHabit(
              id: 'long',
              name:
                  'تمرين الإطالة صباحًا قبل الخروج من البيت ثم قراءة الأذكار Morning stretching before leaving',
              target: 12,
            ),
          ],
        );
        await harness.pump(
          tester,
          size: _narrow,
          locale: Locale(locale),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(AppProgressRing), findsWidgets);
        expect(find.byKey(row('long')), findsOneWidget);
        // Every row is fully inside the screen's width.
        for (final id in ['reading', 'water', 'stretch', 'review', 'long']) {
          final box = tester.getRect(find.byKey(row(id)));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(320));
        }
      });
    }
  });
}
