import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_row.dart';

/// Mounts one [HabitRow] on its own, with plain values and callbacks.
Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Set<int> weekdays = const {1, 2, 3, 4, 5, 6, 7},
  int streak = 0,
  int target = 1,
  int count = 0,
  bool done = false,
  bool due = true,
  String name = 'Read',
  VoidCallback? onOpen,
  VoidCallback? onToggleCheck,
  VoidCallback? onIncrement,
  FocusNode? focusNode,
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.light,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: AppWorldTheme(
        world: AppWorld.achieve,
        child: Scaffold(
          // A list gives its rows all the height they need.
          body: SingleChildScrollView(
            child: Builder(
              builder: (context) => HabitRow(
                id: 'h',
                name: name,
                weekdays: weekdays,
                streak: streak,
                target: target,
                count: count,
                done: done,
                due: due,
                strings: resolveHabitsStrings(context),
                focusNode: focusNode,
                onOpen: onOpen ?? () {},
                onToggleCheck: onToggleCheck ?? () {},
                onIncrement: onIncrement ?? () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final Finder _check = find.byKey(const ValueKey<String>('habit-complete-h'));
final Finder _undo = find.byKey(const ValueKey<String>('habit-undo-h'));
final Finder _plus = find.byKey(const ValueKey<String>('habit-increment-h'));

void main() {
  group('target of one', () {
    testWidgets('a due habit has the check circle; a tap checks in', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, onToggleCheck: () => taps++);
      expect(_check, findsOneWidget);
      expect(_undo, findsNothing);
      expect(find.bySemanticsLabel('Check in today'), findsOneWidget);
      await tester.tap(_check);
      expect(taps, 1);
    });

    testWidgets('a checked habit stays, filled, and a tap undoes it', (
      tester,
    ) async {
      var taps = 0;
      await _pump(tester, done: true, onToggleCheck: () => taps++);
      expect(_undo, findsOneWidget);
      expect(_check, findsNothing);
      await tester.tap(_undo);
      expect(taps, 1);
    });

    testWidgets('the screen reader hears the action and the state', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);
      expect(find.bySemanticsLabel('Check in today'), findsOneWidget);
      await _pump(tester, done: true);
      expect(find.bySemanticsLabel('Undo today’s check-in'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('counter', () {
    testWidgets('shows 3 / 8, a ring and +1', (tester) async {
      var plus = 0;
      await _pump(tester, target: 8, count: 3, onIncrement: () => plus++);
      expect(find.text('3 / 8'), findsOneWidget);
      expect(find.byType(AppProgressRing), findsOneWidget);
      expect(_check, findsNothing);
      expect(_plus, findsOneWidget);
      await tester.tap(_plus);
      expect(plus, 1);
    });

    testWidgets('at the target +1 is disabled and the row reads done', (
      tester,
    ) async {
      var plus = 0;
      await _pump(
        tester,
        target: 8,
        count: 8,
        done: true,
        onIncrement: () => plus++,
      );
      expect(find.text('8 / 8'), findsOneWidget);
      await tester.tap(_plus, warnIfMissed: false);
      expect(plus, 0);
    });
  });

  group('not due', () {
    testWidgets('has no circle and no +1, and a quieter name', (tester) async {
      await _pump(tester, due: false, weekdays: const {5});
      expect(_check, findsNothing);
      expect(_undo, findsNothing);
      expect(_plus, findsNothing);
      final quiet = tester.widget<Text>(find.text('Read')).style!.color;
      await _pump(tester);
      final loud = tester.widget<Text>(find.text('Read')).style!.color;
      expect(quiet, isNot(loud));
    });

    testWidgets('a counter not due shows its count quietly, without +1', (
      tester,
    ) async {
      await _pump(tester, due: false, target: 20, count: 2);
      expect(find.text('2 / 20'), findsOneWidget);
      expect(_plus, findsNothing);
    });

    testWidgets('a counter not due with no count shows no ring', (
      tester,
    ) async {
      await _pump(tester, due: false, target: 20);
      expect(find.text('0 / 20'), findsOneWidget);
      expect(find.byType(AppProgressRing), findsNothing);
    });
  });

  group('the quiet line', () {
    testWidgets('every day', (tester) async {
      await _pump(tester);
      expect(find.text('Every day'), findsOneWidget);
    });

    testWidgets('a range, with the streak', (tester) async {
      await _pump(tester, weekdays: const {7, 1, 2, 3, 4}, streak: 5);
      expect(find.text('Sun–Thu · 5-day streak'), findsOneWidget);
    });

    testWidgets('a streak of zero is hidden', (tester) async {
      await _pump(tester, weekdays: const {7, 1, 2, 3, 4});
      expect(find.text('Sun–Thu'), findsOneWidget);
      expect(find.textContaining('streak'), findsNothing);
    });

    testWidgets('a list of separate days and a single day in full', (
      tester,
    ) async {
      await _pump(tester, weekdays: const {6, 1, 3});
      expect(find.text('Mon, Wed, Sat'), findsOneWidget);
      await _pump(tester, weekdays: const {5});
      expect(find.text('Friday'), findsOneWidget);
    });

    testWidgets('a range that crosses the end of the week', (tester) async {
      await _pump(tester, weekdays: const {6, 7, 1, 2, 3, 4});
      expect(find.text('Sat–Thu'), findsOneWidget);
    });

    testWidgets('Arabic: Saturday-first week, full names, Arabic plurals', (
      tester,
    ) async {
      const ar = Locale('ar');
      await _pump(
        tester,
        locale: ar,
        weekdays: const {7, 1, 2, 3, 4},
        streak: 5,
      );
      expect(find.text('الأحد–الخميس · سلسلة 5 أيام'), findsOneWidget);
      await _pump(tester, locale: ar, weekdays: const {6, 1, 3}, streak: 12);
      expect(
        find.text('السبت، الاثنين، الأربعاء · سلسلة 12 يومًا'),
        findsOneWidget,
      );
      await _pump(tester, locale: ar, streak: 21);
      expect(find.text('كل يوم · سلسلة 21 يومًا'), findsOneWidget);
      await _pump(tester, locale: ar, weekdays: const {5}, streak: 3);
      expect(find.text('الجمعة · سلسلة 3 أيام'), findsOneWidget);
      await _pump(tester, locale: ar, weekdays: const {6, 7, 1, 2, 3, 4});
      expect(find.text('السبت–الخميس'), findsOneWidget);
    });
  });

  group('opening and the keyboard', () {
    testWidgets('a tap on the name opens the habit', (tester) async {
      var opened = 0;
      await _pump(tester, onOpen: () => opened++);
      await tester.tap(find.text('Read'));
      expect(opened, 1);
    });

    testWidgets('Enter opens, Space checks in', (tester) async {
      var opened = 0;
      var checks = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await _pump(
        tester,
        focusNode: node,
        onOpen: () => opened++,
        onToggleCheck: () => checks++,
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(opened, 1);
      expect(checks, 1);
    });

    testWidgets('Space adds one to a counter until the target', (tester) async {
      var plus = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await _pump(
        tester,
        target: 3,
        count: 1,
        focusNode: node,
        onIncrement: () => plus++,
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(plus, 1);
      await _pump(
        tester,
        target: 3,
        count: 3,
        done: true,
        focusNode: node,
        onIncrement: () => plus++,
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(plus, 1);
    });

    testWidgets('Space does nothing on a habit that is not due', (
      tester,
    ) async {
      var checks = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await _pump(
        tester,
        due: false,
        weekdays: const {5},
        focusNode: node,
        onToggleCheck: () => checks++,
      );
      node.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(checks, 0);
    });
  });

  group('long names', () {
    testWidgets('wrap in full at 320 px and 200% text', (tester) async {
      const name =
          'تمرين الإطالة صباحًا قبل الخروج من البيت ثم قراءة الأذكار بتأنٍ';
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _pump(
        tester,
        locale: const Locale('ar'),
        width: 320,
        name: name,
        target: 8,
        count: 3,
        streak: 12,
      );
      expect(find.text(name), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
