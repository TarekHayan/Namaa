import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';

import '../../../support/tasks_widget_harness.dart';

void main() {
  late TasksWidgetHarness harness;

  setUp(() => harness = TasksWidgetHarness());

  tearDown(() => harness.dispose());

  void taskTest(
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

  ValueKey<String> row(String id) => ValueKey<String>('task-$id');

  taskTest(
    'a task that holds steps shows none; saving keeps them and the parent '
    'completes with a step open',
    (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'parent',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(
              id: 'step-a',
              text: 'Existing step',
              completed: false,
              order: 0,
            ),
          ],
        ),
      ]);
      await harness.pump(tester);

      await tester.tap(find.byKey(row('parent')));
      await tester.pumpAndSettle();
      expect(find.text('Existing step'), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('task-checklist-row-step-a')),
        findsNothing,
      );

      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Renamed');
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.task('parent');
      expect(saved.title, 'Renamed');
      expect(saved.checklistItems.single.text, 'Existing step');
      expect(saved.checklistItems.single.completed, isFalse);
      expect(saved.isCompleted, isFalse);
      expect(harness.awardLedger.awards, isEmpty);

      // The parent can be completed while a step is still open.
      await tester.tap(
        find.byKey(const ValueKey<String>('task-complete-parent')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final completed = harness.repository.task('parent');
      expect(completed.isCompleted, isTrue);
      expect(completed.checklistItems.single.completed, isFalse);
      expect(harness.awardLedger.awards, hasLength(1));
      expect(harness.awardLedger.awards.single.sourceId, 'parent');
      await tester.pumpAndSettle();
    },
  );

  taskTest('the completed filter shows the right tasks', (tester) async {
    harness.repository.replace(<Task>[
      testTask(id: 'urgent', scheduledDate: DateTime(2026, 10, 7)),
      testTask(id: 'calm', quadrant: EisenhowerQuadrant.notUrgentImportant),
      testTask(id: 'completed', completedAt: DateTime.utc(2026, 10, 8, 8)),
    ]);
    await harness.pump(tester);

    expect(find.text('Urgent'), findsNothing);

    final completedFilter = find.byKey(kTasksCompletedFilterKey);
    await tester.ensureVisible(completedFilter);
    await tester.pumpAndSettle();
    await tester.tap(completedFilter);
    await tester.pumpAndSettle();
    expect(find.byKey(row('completed')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('task-completed-at-completed')),
      findsOneWidget,
    );
    expect(find.byKey(row('overdue')), findsNothing);
  });

  taskTest('Arabic completed review stays right to left with readable dates', (
    tester,
  ) async {
    harness.repository.replace(<Task>[
      testTask(
        id: 'arabic-history',
        title: 'مهمة مكتملة',
        completedAt: DateTime.utc(2026, 10, 8, 8),
      ),
    ]);
    await harness.pump(tester, locale: const Locale('ar'));

    final completedFilter = find.byKey(kTasksCompletedFilterKey);
    await tester.ensureVisible(completedFilter);
    await tester.pumpAndSettle();
    await tester.tap(completedFilter);
    await tester.pumpAndSettle();

    expect(find.text('مهمة مكتملة'), findsOneWidget);
    final dateFinder = find.byKey(
      const ValueKey<String>('task-completed-at-arabic-history'),
    );
    expect(dateFinder, findsOneWidget);
    expect(Directionality.of(tester.element(dateFinder)), TextDirection.rtl);
    final text = tester.widget<Text>(
      find.descendant(of: dateFinder, matching: find.byType(Text)),
    );
    expect(text.data, startsWith('اكتملت في'));
  });
}
