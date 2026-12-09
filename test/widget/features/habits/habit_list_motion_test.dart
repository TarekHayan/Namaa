import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';

import '../../../support/habits_test_support.dart';
import '../../../support/habits_widget_harness.dart';

void main() {
  late HabitsWidgetHarness harness;

  setUp(() => harness = HabitsWidgetHarness());
  tearDown(() => harness.dispose());

  Finder slot(String id) => find.byKey(ValueKey<Object>(id));
  Finder tile(String id) => find.byKey(ValueKey<String>('habit-tile-$id'));

  Future<void> ms(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  double opacityOf(WidgetTester tester, String id) {
    final finder = find.descendant(
      of: slot(id),
      matching: find.byType(Opacity),
    );
    return finder.evaluate().isEmpty
        ? 1
        : tester.widget<Opacity>(finder.first).opacity;
  }

  Future<void> mount(WidgetTester tester) async {
    harness.repository.seed(
      habits: [
        testHabit(id: 'h1', name: 'Read'),
        testHabit(id: 'h2', name: 'Walk'),
        testHabit(id: 'h3', name: 'Water'),
      ],
    );
    await harness.pump(tester);
  }

  testWidgets('a deleted habit fades 100 ms, then its gap closes 160 ms', (
    tester,
  ) async {
    await mount(tester);
    final height = tester.getSize(slot('h2')).height;
    final below = tester.getTopLeft(tile('h3')).dy;
    await harness.cubit.deleteHabit('h2', confirmed: true);
    await tester.pump();
    await tester.pump();
    expect(tile('h2'), findsOneWidget);

    await ms(tester, 50);
    expect(
      opacityOf(tester, 'h2'),
      closeTo(1 - AppMotion.accelerate.transform(0.5), 0.05),
    );
    await ms(tester, 110);
    final open = 1 - AppMotion.standard.transform(0.5);
    expect(tester.getSize(slot('h2')).height, closeTo(open * height, 1.5));
    await ms(tester, 120);
    await tester.pump();
    expect(tile('h2'), findsNothing);
    expect(tester.getTopLeft(tile('h3')).dy, closeTo(below - height, 1.5));
  });

  testWidgets('an added habit opens its gap, then fades in', (tester) async {
    await mount(tester);
    await harness.cubit.createHabit(
      const CreateHabitInput(
        name: 'Stretch',
        weekdays: HabitsTestSchedules.daily,
      ),
    );
    await tester.pump();
    await tester.pump();
    final id = harness.repository.habits
        .firstWhere((habit) => habit.name == 'Stretch')
        .id;
    expect(tester.getSize(slot(id)).height, closeTo(0, 1));
    expect(opacityOf(tester, id), closeTo(0, 0.01));
    await ms(tester, 100);
    expect(tester.getSize(slot(id)).height, greaterThan(1));
    await ms(tester, 300);
    expect(
      tester.getSize(slot(id)).height,
      closeTo(tester.getSize(slot('h1')).height, 1),
    );
    expect(opacityOf(tester, id), 1);
  });
}
