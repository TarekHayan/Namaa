import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';

import '../../../support/tasks_widget_harness.dart';

/// 010 T140: «تحويل لخريطة ذهنية» in a task row's menu and in its sheet. The
/// app wires the callback (Tasks does not know Mind Maps), so these tests give
/// the screen a callback and watch what it is asked.
void main() {
  late TasksWidgetHarness harness;
  late List<String> asked;
  var works = true;

  setUp(() {
    harness = TasksWidgetHarness();
    asked = [];
    works = true;
    harness.repository.replace(<Task>[
      testTask(id: 'plan', title: 'Plan trip'),
    ]);
  });

  tearDown(() => harness.dispose());

  Future<bool> convert(String id) async {
    asked.add(id);
    return works;
  }

  void taskTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          harness.cubit.pause();
        }
      });

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey<String>('task-menu-plan')));
    await tester.pumpAndSettle();
  }

  taskTest('the row menu offers it and asks for that task', (tester) async {
    await harness.pump(tester, onTurnIntoMap: convert);
    await openMenu(tester);
    expect(find.text('Turn into a mind map'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('task-turn-into-map-plan')),
    );
    await tester.pumpAndSettle();
    expect(asked, ['plan']);
    expect(find.text('Could not create the map. Try again.'), findsNothing);
  });

  taskTest('a failure shows a message', (tester) async {
    works = false;
    await harness.pump(tester, onTurnIntoMap: convert);
    await openMenu(tester);
    await tester.tap(
      find.byKey(const ValueKey<String>('task-turn-into-map-plan')),
    );
    await tester.pumpAndSettle();
    expect(asked, ['plan']);
    expect(find.text('Could not create the map. Try again.'), findsOneWidget);
  });

  taskTest('without the app wiring the menu has no such action', (
    tester,
  ) async {
    await harness.pump(tester);
    await openMenu(tester);
    expect(find.text('Turn into a mind map'), findsNothing);
  });

  taskTest('the task sheet offers it, asks and closes when it worked', (
    tester,
  ) async {
    await harness.pump(tester, onTurnIntoMap: convert);
    await tester.tap(find.text('Plan trip'));
    await tester.pumpAndSettle();
    expect(find.byKey(kTaskSheetKey), findsOneWidget);
    final button = find.byKey(kTaskSheetTurnIntoMapKey);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(asked, ['plan']);
    expect(find.byKey(kTaskSheetKey), findsNothing);
  });

  taskTest('the task sheet stays open when it failed', (tester) async {
    works = false;
    await harness.pump(tester, onTurnIntoMap: convert);
    await tester.tap(find.text('Plan trip'));
    await tester.pumpAndSettle();
    final button = find.byKey(kTaskSheetTurnIntoMapKey);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(asked, ['plan']);
    expect(find.byKey(kTaskSheetKey), findsOneWidget);
    expect(find.text('Could not create the map. Try again.'), findsOneWidget);
  });

  taskTest('a new task has no such button', (tester) async {
    harness.repository.replace(<Task>[]);
    await harness.pump(tester, onTurnIntoMap: convert);
    await tester.tap(find.byKey(kTasksEmptyCreateKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kTaskSheetTurnIntoMapKey), findsNothing);
  });
}
