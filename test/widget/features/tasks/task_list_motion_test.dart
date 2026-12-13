import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';

import '../../../support/tasks_widget_harness.dart';

void main() {
  late TasksWidgetHarness harness;

  setUp(() => harness = TasksWidgetHarness());
  tearDown(() => harness.dispose());

  Finder slot(String id) => find.byKey(ValueKey<Object>(id));
  Finder tile(String id) => find.byKey(ValueKey<String>('task-tile-$id'));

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
    harness.repository.replace([
      testTask(id: 'a', title: 'Alpha'),
      testTask(id: 'b', title: 'Bravo'),
      testTask(id: 'c', title: 'Charlie'),
    ]);
    await harness.pump(tester);
  }

  testWidgets('a deleted task fades 100 ms, then its gap closes 160 ms', (
    tester,
  ) async {
    await mount(tester);
    final height = tester.getSize(slot('b')).height;
    final below = tester.getTopLeft(tile('c')).dy;
    await harness.cubit.deleteTask('b');
    await tester.pump();
    await tester.pump();
    expect(tile('b'), findsOneWidget);

    await ms(tester, 50);
    expect(
      opacityOf(tester, 'b'),
      closeTo(1 - AppMotion.accelerate.transform(0.5), 0.05),
    );
    expect(tester.getSize(slot('b')).height, closeTo(height, 0.5));

    await ms(tester, 110);
    expect(opacityOf(tester, 'b'), closeTo(0, 0.01));
    final open = 1 - AppMotion.standard.transform(0.5);
    expect(tester.getSize(slot('b')).height, closeTo(open * height, 1.5));
    expect(
      tester.getTopLeft(tile('c')).dy,
      closeTo(below - height + open * height, 1.5),
    );

    await ms(tester, 120);
    await tester.pump();
    expect(tile('b'), findsNothing);
    expect(tester.getTopLeft(tile('c')).dy, closeTo(below - height, 1.5));
    harness.cubit.pause();
  });

  testWidgets('an added task opens its gap, then fades in', (tester) async {
    await mount(tester);
    await harness.cubit.quickAddTask('Delta');
    await tester.pump();
    await tester.pump();
    final id = harness.repository.tasks
        .firstWhere((task) => task.title == 'Delta')
        .id;
    final newSlot = slot(id);
    expect(tester.getSize(newSlot).height, closeTo(0, 1));

    await ms(tester, 100);
    final height = tester.getSize(newSlot).height;
    expect(height, greaterThan(1));

    await ms(tester, 300);
    final full = tester.getSize(newSlot).height;
    expect(full, greaterThan(height));
    expect(full, closeTo(tester.getSize(slot('a')).height, 1));
    harness.cubit.pause();
  });

  testWidgets('a filter change shows its rows at once', (tester) async {
    await mount(tester);
    harness.cubit.selectFilter(TaskListFilter.completed);
    await tester.pump();
    await tester.pump();
    expect(tile('b'), findsNothing);
    harness.cubit.selectFilter(TaskListFilter.all);
    await tester.pump();
    await tester.pump();
    expect(tile('b'), findsOneWidget);
    expect(tester.getSize(slot('b')).height, greaterThan(40));
    expect(opacityOf(tester, 'b'), 1);
    harness.cubit.pause();
  });

  testWidgets('with reduced motion a deleted task fades 80 ms, then is gone', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await mount(tester);
    final height = tester.getSize(slot('b')).height;
    await harness.cubit.deleteTask('b');
    await tester.pump();
    await tester.pump();
    await ms(tester, 40);
    expect(opacityOf(tester, 'b'), closeTo(0.5, 0.05));
    expect(tester.getSize(slot('b')).height, closeTo(height, 0.5));
    await ms(tester, 41);
    await tester.pump();
    expect(tile('b'), findsNothing);
    harness.cubit.pause();
  });

  testWidgets('a card that appears above the rows does not cut the motion', (
    tester,
  ) async {
    harness.repository.replace([
      testTask(id: 'a', title: 'Alpha'),
      testTask(
        id: 'z',
        title: 'Zulu',
        completedAt: DateTime.utc(2026, 10, 8, 8),
      ),
    ]);
    await harness.pump(tester);
    await harness.cubit.deleteTask('a');
    await tester.pump();
    await tester.pump();
    // «all done» now sits above the rows; the deleted row is still leaving.
    expect(find.byKey(kTasksAllDoneKey), findsOneWidget);
    await ms(tester, 50);
    expect(tile('a'), findsOneWidget);
    expect(opacityOf(tester, 'a'), lessThan(0.95));
    await ms(tester, 260);
    await tester.pump();
    expect(tile('a'), findsNothing);
    harness.cubit.pause();
  });
}
