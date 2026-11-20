import 'dart:ui' show CheckedState;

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

  Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
    final scrollable = find
        .descendant(
          of: find.byKey(kTaskSheetKey),
          matching: find.byType(Scrollable),
        )
        .first;
    for (var i = 0; i < 8 && finder.hitTestable().evaluate().isEmpty; i++) {
      final above =
          tester.getCenter(finder).dy < tester.getCenter(scrollable).dy;
      await tester.drag(scrollable, Offset(0, above ? 200 : -200));
      await tester.pumpAndSettle();
    }
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  taskTest(
    'step controls never complete or award the task; the parent may complete '
    'with an unfinished step',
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
      expect(
        find.byKey(const ValueKey<String>('task-checklist-row-step-a')),
        findsOneWidget,
      );

      // Checking the only step does not complete the task or award points,
      // and nothing is saved before «Save».
      await tapInSheet(
        tester,
        find.byKey(const ValueKey<String>('task-checklist-toggle-step-a')),
      );
      expect(harness.repository.writes, isEmpty);
      await tapInSheet(tester, find.byKey(kTaskChecklistAddButtonKey));
      await tester.enterText(
        find.byKey(const ValueKey<String>('task-checklist-text-new-0')),
        'New step',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('task-checklist-text-step-a')),
        'Edited step',
      );
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.task('parent');
      expect(saved.checklistItems, hasLength(2));
      expect(saved.checklistItems.first.text, 'Edited step');
      expect(saved.checklistItems.first.completed, isTrue);
      expect(saved.checklistItems.last.completed, isFalse);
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
      expect(completed.checklistItems.last.completed, isFalse);
      expect(harness.awardLedger.awards, hasLength(1));
      expect(harness.awardLedger.awards.single.sourceId, 'parent');
      await tester.pumpAndSettle();
    },
  );

  taskTest(
    'the sheet keeps unsaved step text while the task changes elsewhere',
    (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'draft-parent',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(
              id: 'step-a',
              text: 'Original',
              completed: false,
              order: 0,
            ),
            ChecklistItem(
              id: 'step-b',
              text: 'Toggle me',
              completed: false,
              order: 1,
            ),
          ],
        ),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('draft-parent')));
      await tester.pumpAndSettle();

      const draftKey = ValueKey<String>('task-checklist-text-step-a');
      await tester.enterText(find.byKey(draftKey), 'Unsaved draft');
      await tapInSheet(
        tester,
        find.byKey(const ValueKey<String>('task-checklist-toggle-step-b')),
      );

      final current = harness.repository.task('draft-parent');
      await harness.repository.applyInboundTask(
        current.copyWith(
          checklistItems: <ChecklistItem>[
            ...current.checklistItems,
            const ChecklistItem(
              id: 'step-c',
              text: 'Remote step',
              completed: false,
              order: 2,
            ),
          ],
          updatedAt: current.updatedAt.add(const Duration(seconds: 1)),
        ),
      );
      await tester.pumpAndSettle();

      // The note is shown, the draft is untouched, the remote step is not added.
      expect(find.byKey(kTaskChangedElsewhereKey), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(draftKey)).controller!.text,
        'Unsaved draft',
      );
      expect(
        find.byKey(const ValueKey<String>('task-checklist-row-step-c')),
        findsNothing,
      );
    },
  );

  taskTest('a step checkbox exposes its label and checked state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    harness.repository.replace(<Task>[
      testTask(
        id: 'accessible',
        checklistItems: const <ChecklistItem>[
          ChecklistItem(
            id: 'step-a',
            text: 'Accessible step',
            completed: false,
            order: 0,
          ),
        ],
      ),
    ]);
    await harness.pump(tester);
    await tester.tap(find.byKey(row('accessible')));
    await tester.pumpAndSettle();
    final toggle = find.byKey(
      const ValueKey<String>('task-checklist-toggle-step-a'),
    );
    await tapInSheet(tester, toggle);
    // The tap above checked the step.
    expect(tester.getSemantics(toggle).label, contains('Accessible step'));
    expect(
      tester.getSemantics(toggle).flagsCollection.isChecked,
      CheckedState.isTrue,
    );

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(toggle).flagsCollection.isChecked,
      CheckedState.isFalse,
    );
    semantics.dispose();
  });

  taskTest('overdue and completed filters show the right tasks', (
    tester,
  ) async {
    harness.repository.replace(<Task>[
      testTask(id: 'overdue', scheduledDate: DateTime(2026, 10, 7)),
      testTask(id: 'today-time-only', scheduledTime: DateTime(2026, 10, 8, 8)),
      testTask(id: 'completed', completedAt: DateTime.utc(2026, 10, 8, 8)),
    ]);
    await harness.pump(tester);

    await tester.tap(find.byKey(kTasksOverdueFilterKey));
    await tester.pumpAndSettle();
    expect(find.byKey(row('overdue')), findsOneWidget);
    expect(find.byKey(row('today-time-only')), findsNothing);
    expect(find.byKey(row('completed')), findsNothing);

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
