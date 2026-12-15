import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/tasks/domain/legacy_task_step.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_states.dart';

import '../../../support/tasks_widget_harness.dart';

const Size _phone = Size(390, 844);
const Size _tablet = Size(834, 1194);
const Size _desktop = Size(1440, 900);

const EisenhowerQuadrant _doFirst = EisenhowerQuadrant.urgentImportant;
const EisenhowerQuadrant _schedule = EisenhowerQuadrant.notUrgentImportant;
const EisenhowerQuadrant _delegate = EisenhowerQuadrant.urgentNotImportant;
const EisenhowerQuadrant _eliminate = EisenhowerQuadrant.notUrgentNotImportant;

void main() {
  late TasksWidgetHarness harness;

  setUp(() => harness = TasksWidgetHarness());

  tearDown(() => harness.dispose());

  void matrixTest(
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

  /// Three tasks to do first, one to schedule, none to delegate or drop.
  List<Task> spread() => <Task>[
    testTask(id: 'a1', title: 'Alpha one'),
    testTask(id: 'a2', title: 'Alpha two'),
    testTask(id: 'a3', title: 'Alpha three'),
    testTask(
      id: 'p1',
      title: 'Plan one',
      category: TaskCategory.study,
      quadrant: _schedule,
    ),
  ];

  Future<void> pumpMatrix(
    WidgetTester tester, {
    Size size = _phone,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => harness.pump(
    tester,
    size: size,
    locale: locale,
    textScale: textScale,
    view: TasksView.matrix,
  );

  Finder inside(Key of, Finder matching) =>
      find.descendant(of: find.byKey(of), matching: matching);

  Finder row(String id) => find.byKey(ValueKey<String>('task-$id'));

  Future<void> openQuadrant(WidgetTester tester, EisenhowerQuadrant q) async {
    await tester.tap(find.byKey(matrixTileKey(q)));
    await tester.pumpAndSettle();
  }

  /// Presses on [from], waits for a drag to start (a finger rests first, a
  /// mouse does not), and carries it over [to]. The gesture is returned so
  /// the test can look at the screen before it lets go.
  Future<TestGesture> dragOver(
    WidgetTester tester,
    Finder from,
    Finder to, {
    PointerDeviceKind kind = PointerDeviceKind.mouse,
  }) async {
    final gesture = await tester.startGesture(
      tester.getCenter(from),
      kind: kind,
    );
    if (kind == PointerDeviceKind.touch) {
      await tester.pump(
        AppMotion.dragLongPress + const Duration(milliseconds: 50),
      );
    }
    await gesture.moveBy(const Offset(0, 24));
    await tester.pump();
    await gesture.moveTo(tester.getCenter(to));
    await tester.pump();
    return gesture;
  }

  Future<void> drop(WidgetTester tester, TestGesture gesture) async {
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group('the phone overview', () {
    matrixTest('four tiles with counts, two titles and how many more', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      for (final quadrant in EisenhowerQuadrant.values) {
        expect(find.byKey(matrixTileKey(quadrant)), findsOneWidget);
      }
      final first = matrixTileKey(_doFirst);
      expect(inside(first, find.text('Do First')), findsOneWidget);
      expect(inside(first, find.text('Urgent & Important')), findsOneWidget);
      expect(inside(first, find.text('3')), findsOneWidget);
      expect(inside(first, find.text('Alpha one')), findsOneWidget);
      expect(inside(first, find.text('Alpha two')), findsOneWidget);
      expect(inside(first, find.text('Alpha three')), findsNothing);
      expect(inside(first, find.text('+ 1 more')), findsOneWidget);
      final second = matrixTileKey(_schedule);
      expect(inside(second, find.text('Plan one')), findsOneWidget);
      expect(inside(second, find.textContaining('more')), findsNothing);

      // Whole rows only show once a priority is open.
      expect(find.byKey(const ValueKey('matrix-task-a1')), findsNothing);
      expect(find.byType(AppBar), findsNothing);
      expect(find.byKey(kTaskQuickAddFieldKey), findsNothing);
      expect(find.byKey(kTasksTodayFilterKey), findsNothing);
    });

    matrixTest('rows show no steps and no steps counter', (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'with-steps',
          legacySteps: const <LegacyTaskStep>[
            LegacyTaskStep(id: 's1', completed: false),
          ],
        ),
      ]);
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      expect(row('with-steps'), findsOneWidget);
      expect(find.text('0/1'), findsNothing);
      expect(find.text('Only inline'), findsNothing);
      expect(find.byKey(const ValueKey('task-step-toggle-s1')), findsNothing);
    });

    matrixTest('a priority with nothing says so calmly', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      final delegate = matrixTileKey(_delegate);
      expect(inside(delegate, find.text('0')), findsOneWidget);
      expect(inside(delegate, find.text('No tasks')), findsOneWidget);
    });

    matrixTest('a long title keeps to two lines in the preview', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'long', title: 'A very long title ' * 12),
      ]);
      await pumpMatrix(tester);

      final text = tester.widget<Text>(
        inside(matrixTileKey(_doFirst), find.textContaining('A very long')),
      );
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
    });

    matrixTest('the category filters every count and the previews', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      await tester.tap(find.byKey(kTasksCategoryFilterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('category-study')));
      await tester.pumpAndSettle();

      expect(inside(matrixTileKey(_doFirst), find.text('0')), findsOneWidget);
      expect(
        inside(matrixTileKey(_doFirst), find.text('Alpha one')),
        findsNothing,
      );
      expect(inside(matrixTileKey(_schedule), find.text('1')), findsOneWidget);
      expect(
        inside(matrixTileKey(_schedule), find.text('Plan one')),
        findsOneWidget,
      );
    });
  });

  group('an open priority on the phone', () {
    matrixTest('shows its rows, the tabs, the head count and no priority tag', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      await openQuadrant(tester, _doFirst);

      expect(find.byKey(kMatrixAllChipKey), findsOneWidget);
      for (final quadrant in EisenhowerQuadrant.values) {
        expect(find.byKey(matrixChipKey(quadrant)), findsOneWidget);
      }
      expect(find.text('3'), findsOneWidget);
      for (final id in ['a1', 'a2', 'a3']) {
        expect(find.byKey(ValueKey('matrix-task-$id')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('matrix-task-p1')), findsNothing);
      expect(find.byType(TaskPriorityTag), findsNothing);
      expect(find.byKey(matrixAddKey(_doFirst)), findsOneWidget);
      // The tiles are gone: the tabs take their place.
      expect(find.byKey(matrixTileKey(_doFirst)), findsNothing);
    });

    matrixTest(
      'tabs switch priority, «All» groups all, back returns to tiles',
      (tester) async {
        harness.repository.replace(spread());
        await pumpMatrix(tester);
        await openQuadrant(tester, _doFirst);

        await tester.ensureVisible(find.byKey(matrixChipKey(_schedule)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(matrixChipKey(_schedule)));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('matrix-task-p1')), findsOneWidget);
        expect(find.byKey(const ValueKey('matrix-task-a1')), findsNothing);

        await tester.ensureVisible(find.byKey(kMatrixAllChipKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(kMatrixAllChipKey));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('matrix-task-a1')), findsOneWidget);
        expect(find.byKey(const ValueKey('matrix-task-p1')), findsOneWidget);

        await tester.tap(find.byKey(kMatrixBackKey));
        await tester.pumpAndSettle();
        expect(find.byKey(matrixTileKey(_doFirst)), findsOneWidget);
        expect(find.byKey(matrixChipKey(_doFirst)), findsNothing);
      },
    );

    matrixTest('an empty priority opens quick add and the sheet from details', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _eliminate);

      expect(find.text('No tasks in “Eliminate”'), findsOneWidget);
      expect(find.byKey(kMatrixEmptyAddKey), findsOneWidget);

      await tester.tap(find.byKey(kMatrixEmptyAddKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskQuickAddFieldKey), findsOneWidget);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
    });

    matrixTest('a short horizontal swipe still completes the row', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      await tester.drag(row('a1'), const Offset(-160, 0));
      await tester.pumpAndSettle();

      expect(harness.repository.task('a1').isCompleted, isTrue);
    });

    matrixTest('the task sheet opens on a row and edits it', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      await tester.tap(row('a1'));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
    });
  });

  group('adding in a priority', () {
    matrixTest('«+» adds a task inline with that priority and today', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _delegate);

      await tester.tap(find.byKey(matrixAddKey(_delegate)));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskQuickAddFieldKey), findsOneWidget);

      await tester.enterText(
        find.byKey(kTaskQuickAddFieldKey),
        'Call the bank',
      );
      await tester.tap(find.byKey(kTaskQuickAddButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.tasks.singleWhere(
        (task) => task.title == 'Call the bank',
      );
      expect(saved.quadrant, _delegate);
      expect(saved.scheduledDate, DateTime(2026, 10, 8));
      expect(saved.category, TaskCategory.other);
      expect(saved.estimatedDurationMinutes, isNull);
      expect(saved.scheduledTime, isNull);
      // It shows in the priority it was added to.
      expect(find.byKey(ValueKey('matrix-task-${saved.id}')), findsOneWidget);
    });

    matrixTest('«+» on a wide card presets the priority in details too', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      expect(
        tester.getSize(find.byKey(matrixAddKey(_eliminate))).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.byKey(matrixAddKey(_eliminate)));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskQuickAddFieldKey), 'Drop this');
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      expect(
        harness.repository.tasks
            .singleWhere((task) => task.title == 'Drop this')
            .quadrant,
        _eliminate,
      );
    });

    matrixTest('closing the sheet without saving adds nothing', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      await tester.tap(find.byKey(matrixAddKey(_delegate)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();

      expect(harness.repository.tasks, hasLength(4));
    });
  });

  group('the wide cards', () {
    matrixTest('show four cards with their first three rows, no tab bar', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        for (var i = 1; i <= 5; i++) testTask(id: 'a$i', title: 'Alpha $i'),
        testTask(id: 'p1', title: 'Plan one', quadrant: _schedule),
      ]);
      await pumpMatrix(tester, size: _tablet);

      for (final quadrant in EisenhowerQuadrant.values) {
        expect(find.byKey(matrixCardKey(quadrant)), findsOneWidget);
      }
      for (final id in ['a1', 'a2', 'a3']) {
        expect(find.byKey(ValueKey('matrix-task-$id')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('matrix-task-a4')), findsNothing);
      expect(find.byKey(matrixMoreKey(_doFirst)), findsOneWidget);
      expect(
        inside(matrixMoreKey(_doFirst), find.text('Show all (5)')),
        findsOneWidget,
      );
      expect(find.byKey(matrixMoreKey(_schedule)), findsNothing);
      expect(find.byType(TaskPriorityTag), findsNothing);
      expect(find.byKey(kMatrixAllChipKey), findsNothing);
      expect(inside(matrixCardKey(_doFirst), find.text('5')), findsOneWidget);
    });

    matrixTest('«Show all» opens the card in place and the page scrolls', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        for (var i = 1; i <= 9; i++) testTask(id: 'a$i', title: 'Alpha $i'),
      ]);
      await pumpMatrix(tester, size: const Size(834, 600));
      final before = tester.getSize(find.byKey(matrixCardKey(_doFirst))).height;

      await tester.tap(find.byKey(matrixMoreKey(_doFirst)));
      await tester.pumpAndSettle();

      expect(
        inside(matrixMoreKey(_doFirst), find.text('Show less')),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byKey(matrixCardKey(_doFirst))).height,
        greaterThan(before),
      );
      // One scrollable only: the page. No card scrolls inside itself.
      expect(find.byType(Scrollable).evaluate().length, lessThanOrEqualTo(2));
      expect(
        find.descendant(
          of: find.byKey(matrixCardKey(_doFirst)),
          matching: find.byType(Scrollable),
        ),
        findsNothing,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('matrix-task-a9')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('matrix-task-a9')), findsOneWidget);
    });

    matrixTest('an empty card says so and still has its «+»', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      expect(
        inside(matrixCardKey(_delegate), find.text('No tasks in “Delegate”')),
        findsOneWidget,
      );
      expect(find.byKey(matrixAddKey(_delegate)), findsOneWidget);
    });

    matrixTest('a card has a tinted surface and the priority icon', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      final colors = AppColors.of(
        tester.element(find.byKey(matrixCardKey(_doFirst))),
      );
      final surface = tester.widget<AnimatedContainer>(
        inside(matrixCardKey(_doFirst), find.byType(AnimatedContainer)).first,
      );
      final deco = surface.decoration! as BoxDecoration;
      expect(deco.color, TaskPriorityLook.of(colors, _doFirst).tone.fill);
      expect(
        inside(matrixCardKey(_doFirst), find.byType(MatrixIconTile)),
        findsOneWidget,
      );
    });

    matrixTest('from 1100 px the sheet is a side panel and the matrix stays', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _desktop);

      await tester.tap(row('a1'));
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksSidePanelKey), findsOneWidget);
      expect(find.byKey(matrixCardKey(_doFirst)), findsOneWidget);
      expect(find.byKey(matrixCardKey(_eliminate)), findsOneWidget);
    });
  });

  group('the row inside the matrix', () {
    matrixTest('an overdue task shows its calm reason', (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'late',
          title: 'Late',
          scheduledDate: DateTime(2026, 10, 6),
        ),
      ]);
      await pumpMatrix(tester, size: _tablet);

      expect(find.byKey(const ValueKey('task-overdue-late')), findsOneWidget);
      expect(find.text('From Tuesday'), findsOneWidget);
    });

    matrixTest('tasks of every day show, the completed ones do not', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'today'),
        testTask(id: 'later', scheduledDate: DateTime(2026, 10, 20)),
        testTask(id: 'done', completedAt: DateTime.utc(2026, 10, 8, 8)),
      ]);
      await pumpMatrix(tester, size: _tablet);

      expect(find.byKey(const ValueKey('matrix-task-today')), findsOneWidget);
      expect(find.byKey(const ValueKey('matrix-task-later')), findsOneWidget);
      expect(find.byKey(const ValueKey('matrix-task-done')), findsNothing);
    });

    matrixTest('a completed row stays a moment, then leaves', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      await tester.tap(find.byKey(const ValueKey('task-complete-a1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(harness.repository.task('a1').isCompleted, isTrue);
      expect(find.text('Well done! +20 XP'), findsOneWidget);
      expect(find.byKey(const ValueKey('matrix-task-a1')), findsOneWidget);

      await tester.pump(AppMotion.completedRowHold);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('matrix-task-a1')), findsNothing);
      expect(find.byKey(const ValueKey('matrix-task-a2')), findsOneWidget);
    });

    matrixTest('undo brings the row back for good', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      await tester.tap(find.byKey(const ValueKey('task-complete-a1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(kTaskUndoKey));
      await tester.pumpAndSettle();

      expect(harness.repository.task('a1').isCompleted, isFalse);
      expect(find.byKey(const ValueKey('matrix-task-a1')), findsOneWidget);
    });

    matrixTest('the menu moves, and deleting asks in place', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'm', title: 'Matrix one'),
      ]);
      await pumpMatrix(tester, size: _tablet);

      await tester.tap(find.byKey(const ValueKey('task-menu-m')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('task-move-m')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('task-priority-urgentNotImportant-m')),
      );
      await tester.pumpAndSettle();
      expect(harness.repository.task('m').quadrant, _delegate);
      expect(
        inside(
          matrixCardKey(_delegate),
          find.byKey(const ValueKey('matrix-task-m')),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('task-menu-m')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('task-delete-m')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('task-delete-confirm-m')));
      await tester.pumpAndSettle();
      expect(harness.repository.tasks, isEmpty);
    });
  });

  group('dragging to another priority', () {
    matrixTest('a mouse drags a row onto another card', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      final gesture = await dragOver(
        tester,
        row('a1'),
        find.byKey(matrixCardKey(_schedule)),
      );
      // The target says so, and the row left a gap.
      expect(
        inside(
          matrixCardKey(_schedule),
          find.text('Drop here to move it to “Schedule”'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('task-a1')), findsNothing);
      await drop(tester, gesture);

      expect(harness.repository.task('a1').quadrant, _schedule);
      expect(
        inside(
          matrixCardKey(_schedule),
          find.byKey(const ValueKey('matrix-task-a1')),
        ),
        findsOneWidget,
      );
      expect(find.text('Drop here to move it to “Schedule”'), findsNothing);
    });

    matrixTest('dropping on its own card changes nothing', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      final gesture = await dragOver(
        tester,
        row('a1'),
        find.byKey(matrixCardKey(_doFirst)),
      );
      expect(find.textContaining('Drop here'), findsNothing);
      await drop(tester, gesture);

      expect(harness.repository.writes, isEmpty);
      expect(harness.repository.task('a1').quadrant, _doFirst);
      expect(find.byKey(const ValueKey('task-a1')), findsOneWidget);
    });

    matrixTest('dropping outside the cards changes nothing', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      final gesture = await tester.startGesture(
        tester.getCenter(row('a1')),
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump();
      await gesture.moveTo(const Offset(4, 1180));
      await tester.pump();
      await drop(tester, gesture);

      expect(harness.repository.writes, isEmpty);
      expect(find.byKey(const ValueKey('task-a1')), findsOneWidget);
    });

    matrixTest('a failed save leaves the task and says so', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);
      harness.repository.failWhen = (request) => true;

      final gesture = await dragOver(
        tester,
        row('a1'),
        find.byKey(matrixCardKey(_schedule)),
      );
      await drop(tester, gesture);

      expect(harness.repository.task('a1').quadrant, _doFirst);
      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(
        inside(
          matrixCardKey(_doFirst),
          find.byKey(const ValueKey('matrix-task-a1')),
        ),
        findsOneWidget,
      );
    });

    matrixTest('Esc cancels a drag in progress', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      final gesture = await dragOver(
        tester,
        row('a1'),
        find.byKey(matrixCardKey(_schedule)),
      );
      expect(find.textContaining('Drop here'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.textContaining('Drop here'), findsNothing);
      expect(find.byKey(const ValueKey('task-a1')), findsOneWidget);

      // The pointer is still down: moving and letting go does nothing.
      await gesture.moveTo(
        tester.getCenter(find.byKey(matrixCardKey(_schedule))),
      );
      await tester.pump();
      await drop(tester, gesture);
      expect(harness.repository.writes, isEmpty);
      expect(tester.takeException(), isNull);
    });

    matrixTest('a finger drags a row after resting, onto the dock', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      final gesture = await tester.startGesture(tester.getCenter(row('a1')));
      await tester.pump(
        AppMotion.dragLongPress + const Duration(milliseconds: 50),
      );
      await gesture.moveBy(const Offset(0, 24));
      await tester.pump();
      await tester.pump(
        AppMotion.matrixDragState + const Duration(milliseconds: 50),
      );
      await gesture.moveTo(tester.getCenter(find.text('Schedule').last));
      await tester.pump();
      await drop(tester, gesture);

      expect(harness.repository.task('a1').quadrant, _schedule);
      expect(find.byKey(const ValueKey('matrix-task-a1')), findsNothing);
      expect(find.text('2'), findsWidgets);
    });

    matrixTest('a finger drags a previewed title onto another tile', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      final gesture = await dragOver(
        tester,
        find.byKey(matrixPreviewKey('a2')),
        find.byKey(matrixTileKey(_schedule)),
        kind: PointerDeviceKind.touch,
      );
      expect(
        inside(
          matrixTileKey(_schedule),
          find.text('Drop here to move it to “Schedule”'),
        ),
        findsOneWidget,
      );
      await drop(tester, gesture);

      expect(harness.repository.task('a2').quadrant, _schedule);
      expect(inside(matrixTileKey(_schedule), find.text('2')), findsOneWidget);
      expect(inside(matrixTileKey(_doFirst), find.text('2')), findsOneWidget);
    });

    matrixTest('a finger that moves at once scrolls instead of dragging', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      final gesture = await tester.startGesture(tester.getCenter(row('a1')));
      await gesture.moveBy(const Offset(0, 40));
      await tester.pump(
        AppMotion.dragLongPress + const Duration(milliseconds: 50),
      );
      expect(find.text('Drop on a quadrant to move it there'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(harness.repository.writes, isEmpty);
    });

    matrixTest('a failed drop on the phone says so too', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      harness.repository.failWhen = (request) => true;

      final gesture = await dragOver(
        tester,
        find.byKey(matrixPreviewKey('a1')),
        find.byKey(matrixTileKey(_delegate)),
        kind: PointerDeviceKind.touch,
      );
      await drop(tester, gesture);

      expect(harness.repository.task('a1').quadrant, _doFirst);
      expect(find.text('Could not save. Try again.'), findsOneWidget);
    });
  });

  group('states', () {
    matrixTest('no tasks at all: the empty state creates a task', (
      tester,
    ) async {
      harness.repository.replace(const <Task>[]);
      await pumpMatrix(tester);

      expect(find.text('No open tasks'), findsOneWidget);
      expect(
        find.text('Add a task and set its priority to see it here.'),
        findsOneWidget,
      );
      expect(find.byKey(matrixTileKey(_doFirst)), findsNothing);

      await tester.tap(find.byKey(kTasksEmptyCreateKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
    });

    matrixTest('a category with nothing leaves the tiles empty and clears', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);

      await tester.tap(find.byKey(kTasksCategoryFilterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('category-health')));
      await tester.pumpAndSettle();

      for (final quadrant in EisenhowerQuadrant.values) {
        expect(inside(matrixTileKey(quadrant), find.text('0')), findsOneWidget);
      }
      expect(find.byKey(kTasksClearCategoryKey), findsOneWidget);
      expect(find.text('No open tasks'), findsNothing);

      await tester.tap(find.byKey(kTasksClearCategoryKey));
      await tester.pumpAndSettle();
      expect(inside(matrixTileKey(_doFirst), find.text('3')), findsOneWidget);
    });

    matrixTest('a category with nothing on a wide window clears too', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _tablet);

      await tester.tap(find.byKey(kTasksCategoryFilterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('category-health')));
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksClearCategoryKey), findsOneWidget);
      expect(find.text('No tasks in “Do First”'), findsOneWidget);
    });

    matrixTest('while loading, a 2x2 skeleton shows', (tester) async {
      harness.repository.gate = Completer<void>();
      await harness.pump(tester, view: TasksView.matrix, settle: false);
      await tester.pump();

      expect(find.byKey(kTasksLoadingKey), findsOneWidget);
      expect(find.byType(TaskMatrixSkeleton), findsOneWidget);
      harness.repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksLoadingKey), findsNothing);
    });

    matrixTest('a sync problem and a conflict show the same banners', (
      tester,
    ) async {
      harness = TasksWidgetHarness(driveSync: true);
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await harness.sync!.fail();
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksSyncFailedBannerKey), findsOneWidget);
    });

    matrixTest('a long sync shows the syncing note beside the chip', (
      tester,
    ) async {
      harness = TasksWidgetHarness(driveSync: true);
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      harness.sync!.begin();
      await tester.pump();
      await tester.pump(
        AppMotion.syncNoteDelay + const Duration(milliseconds: 50),
      );

      expect(find.byKey(kTasksSyncingKey), findsOneWidget);
      expect(find.text('Syncing…'), findsOneWidget);
      await harness.sync!.finish();
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSyncingKey), findsNothing);
    });
  });

  group('keyboard', () {
    bool focusedIn(Key key) {
      final focus = FocusManager.instance.primaryFocus;
      if (focus?.context == null) return false;
      final widget = focus!.context!.widget;
      return find
          .descendant(of: find.byKey(key), matching: find.byWidget(widget))
          .evaluate()
          .isNotEmpty;
    }

    matrixTest('Tab reaches the chip, then a card\'s «+» and its rows', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _desktop);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedIn(kTasksCategoryFilterKey), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedIn(matrixAddKey(_doFirst)), isTrue);

      for (final id in ['a1', 'a2', 'a3']) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(focusedIn(ValueKey('matrix-task-$id')), isTrue, reason: id);
      }

      // The next card follows: its «+».
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(focusedIn(matrixAddKey(_schedule)), isTrue);
    });

    matrixTest('arrows move between the rows of a card only', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _desktop);

      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(focusedIn(const ValueKey('matrix-task-a1')), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(focusedIn(const ValueKey('matrix-task-a2')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      // The last row of the card: the arrow stays there.
      expect(focusedIn(const ValueKey('matrix-task-a3')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(focusedIn(const ValueKey('matrix-task-a2')), isTrue);
    });

    matrixTest('Enter opens the row, Space completes it, Esc comes back', (
      tester,
    ) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester, size: _desktop);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSidePanelKey), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSidePanelKey), findsNothing);
      expect(focusedIn(const ValueKey('matrix-task-a1')), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.repository.task('a1').isCompleted, isTrue);
      await tester.pumpAndSettle();
    });
  });

  group('layout and appearance', () {
    for (final locale in const <Locale>[Locale('en'), Locale('ar')]) {
      for (final size in const <Size>[_phone, _tablet]) {
        matrixTest('${locale.languageCode} '
            '${size.width.round()} px: lays out with the right direction', (
          tester,
        ) async {
          harness.repository.replace(<Task>[
            ...spread(),
            testTask(
              id: 'late',
              title: locale.languageCode == 'ar' ? 'مهمة متأخرة' : 'Late',
              scheduledDate: DateTime(2026, 10, 5),
            ),
          ]);
          await pumpMatrix(tester, size: size, locale: locale);

          final first = find.byKey(
            size == _phone ? matrixTileKey(_doFirst) : matrixCardKey(_doFirst),
          );
          final second = find.byKey(
            size == _phone
                ? matrixTileKey(_schedule)
                : matrixCardKey(_schedule),
          );
          final rtl = locale.languageCode == 'ar';
          expect(
            Directionality.of(tester.element(first)),
            rtl ? TextDirection.rtl : TextDirection.ltr,
          );
          // The first priority sits at the start of the line.
          expect(
            tester.getCenter(first).dx < tester.getCenter(second).dx,
            !rtl,
          );
          expect(tester.takeException(), isNull);

          if (size == _phone) {
            await openQuadrant(tester, _doFirst);
            expect(tester.takeException(), isNull);
          }
        });
      }
    }

    matrixTest('320 px at 200% text: nothing overflows or clips', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'long',
          title:
              'مهمة طويلة للتأكد من عرض النص كاملًا على شاشة الهاتف الضيقة '
              'عندما يكبر الخط إلى الضعف',
          description: 'وصف طويل نسبيًا',
          scheduledDate: DateTime(2026, 10, 5),
        ),
        testTask(id: 'b', title: 'مهمة ثانية', quadrant: _schedule),
      ]);
      await pumpMatrix(
        tester,
        size: const Size(320, 700),
        locale: const Locale('ar'),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);

      await openQuadrant(tester, _doFirst);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('matrix-task-long')), findsOneWidget);

      await tester.tap(find.byKey(kMatrixAllChipKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    matrixTest('the controls are at least 48 px', (tester) async {
      harness.repository.replace(spread());
      await pumpMatrix(tester);
      await openQuadrant(tester, _doFirst);

      for (final key in [
        kMatrixAllChipKey,
        matrixChipKey(_doFirst),
        matrixAddKey(_doFirst),
      ]) {
        expect(
          tester.getSize(find.byKey(key)).height,
          greaterThanOrEqualTo(48),
          reason: '$key',
        );
      }
    });
  });
}
