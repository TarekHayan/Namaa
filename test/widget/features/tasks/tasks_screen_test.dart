import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/checklist_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import '../../../support/tasks_test_support.dart';
import '../../../support/tasks_widget_harness.dart';
import '../../../support/time_dial_support.dart';

const Size _tablet = Size(834, 1194);
const Size _desktop = Size(1440, 900);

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

  /// Taps [finder] after bringing it into view: scrolls the open sheet when
  /// there is one, the chip row otherwise.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    final sheet = find.descendant(
      of: find.byKey(kTaskSheetKey),
      matching: find.byType(Scrollable),
    );
    for (var i = 0; i < 8 && finder.hitTestable().evaluate().isEmpty; i++) {
      final inSheet =
          sheet.evaluate().isNotEmpty &&
          find
              .descendant(of: find.byKey(kTaskSheetKey), matching: finder)
              .evaluate()
              .isNotEmpty;
      if (inSheet) {
        // Scroll toward the target: down the sheet if it is below the middle
        // of the scroll area, back up if it is above.
        final above =
            tester.getCenter(finder).dy < tester.getCenter(sheet.first).dy;
        await tester.drag(sheet.first, Offset(0, above ? 200 : -200));
      } else {
        await tester.ensureVisible(finder);
      }
      await tester.pumpAndSettle();
    }
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String id) async {
    await tester.tap(find.byKey(ValueKey<String>('task-menu-$id')));
    await tester.pumpAndSettle();
  }

  group('filters and the list', () {
    taskTest('three filter chips and a category chip', (tester) async {
      await harness.pump(tester);

      expect(find.byKey(kTasksTodayFilterKey), findsOneWidget);
      expect(find.byKey(kTasksAllFilterKey), findsOneWidget);
      expect(find.byKey(kTasksCompletedFilterKey), findsOneWidget);
      expect(find.byKey(kTasksCategoryFilterKey), findsOneWidget);
      expect(find.text('Urgent'), findsNothing);
      expect(find.text('Overdue'), findsNothing);
      expect(find.text('History'), findsNothing);
      // No app bar, title or view toggle of its own.
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Tasks'), findsNothing);
    });

    taskTest(
      'Today lists today open first, completed in a group, with the count',
      (tester) async {
        harness.repository.replace(<Task>[
          testTask(
            id: 'done',
            title: 'Finished one',
            completedAt: DateTime.utc(2026, 10, 8, 8),
          ),
          testTask(id: 'open-a', title: 'Open A'),
          testTask(id: 'open-b', title: 'Open B'),
          testTask(id: 'tomorrow', scheduledDate: DateTime(2026, 10, 9)),
        ]);
        await harness.pump(tester);

        expect(find.byKey(row('open-a')), findsOneWidget);
        expect(find.byKey(row('open-b')), findsOneWidget);
        expect(find.byKey(row('done')), findsOneWidget);
        expect(find.byKey(row('tomorrow')), findsNothing);
        expect(find.byKey(kTasksCompletedGroupKey), findsOneWidget);
        expect(find.text('Completed today'), findsOneWidget);
        expect(find.text('1 of 3 done'), findsOneWidget);
        expect(find.text('Today · Thu 8 Oct'), findsOneWidget);
        // Open tasks are above the group, the completed one below it.
        final group = tester.getTopLeft(find.byKey(kTasksCompletedGroupKey)).dy;
        expect(
          tester.getTopLeft(find.byKey(row('open-b'))).dy,
          lessThan(group),
        );
        expect(
          tester.getTopLeft(find.byKey(row('done'))).dy,
          greaterThan(group),
        );
      },
    );

    taskTest('a calm line counts open tasks from earlier days and opens All', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'today'),
        testTask(id: 'earlier-a', scheduledDate: DateTime(2026, 10, 5)),
        testTask(id: 'earlier-b', scheduledDate: DateTime(2026, 10, 6)),
      ]);
      await harness.pump(tester);

      expect(find.text('2 tasks from earlier days'), findsOneWidget);
      expect(find.byKey(row('earlier-a')), findsNothing);

      await tester.tap(find.byKey(kTasksEarlierKey));
      await tester.pumpAndSettle();

      expect(harness.cubit.state, isA<TasksReady>());
      expect((harness.cubit.state as TasksReady).filter, TaskListFilter.all);
      expect(find.byKey(row('earlier-a')), findsOneWidget);
      expect(find.byKey(row('earlier-b')), findsOneWidget);
      expect(find.byKey(row('today')), findsOneWidget);
    });

    taskTest('overdue rows say why, calmly', (tester) async {
      final deadline = DateTime.utc(2026, 10, 8, 8);
      harness.repository.replace(<Task>[
        testTask(id: 'weekday', scheduledDate: DateTime(2026, 10, 5)),
        testTask(id: 'dated', scheduledDate: DateTime(2026, 9, 24)),
        testTask(id: 'deadline', targetDeadline: deadline),
      ]);
      await harness.pump(tester);
      await tapVisible(tester, find.byKey(kTasksAllFilterKey));

      expect(find.text('From Monday'), findsOneWidget);
      expect(find.text('From Thu 24 Sep'), findsOneWidget);
      final time = DateFormat.Hm('en').format(deadline.toLocal());
      expect(find.text('Deadline was $time'), findsOneWidget);
    });

    taskTest('Completed rows show when they were completed', (tester) async {
      final at = DateTime.utc(2026, 10, 8, 8, 15);
      harness.repository.replace(<Task>[
        testTask(id: 'done', completedAt: at),
        testTask(id: 'open'),
      ]);
      await harness.pump(tester);
      await tapVisible(tester, find.byKey(kTasksCompletedFilterKey));

      expect(find.byKey(row('open')), findsNothing);
      final local = at.toLocal();
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byKey(const ValueKey('task-completed-at-done')),
                matching: find.byType(Text),
              ),
            )
            .data,
        'Completed ${DateFormat('EEE d MMM').format(local)}, '
        '${DateFormat.Hm('en').format(local)}',
      );
    });

    taskTest('the category chip filters, shows «Work ×» and clears', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'work', title: 'Work item'),
        testTask(
          id: 'study',
          title: 'Study item',
          category: TaskCategory.study,
        ),
      ]);
      await harness.pump(tester);

      await tapVisible(tester, find.byKey(kTasksCategoryFilterKey));
      await tester.tap(find.byKey(const ValueKey('category-study')));
      await tester.pumpAndSettle();

      expect(find.byKey(row('work')), findsNothing);
      expect(find.byKey(row('study')), findsOneWidget);
      expect(find.text('Today · Study'), findsOneWidget);

      await tapVisible(tester, find.byKey(kTasksCategoryFilterKey));
      expect(find.byKey(row('work')), findsOneWidget);
      expect((harness.cubit.state as TasksReady).selectedCategory, isNull);
    });
  });

  group('states', () {
    taskTest('no tasks: the first-use state with a «New Task» button', (
      tester,
    ) async {
      await harness.pump(tester);

      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.byKey(kTasksEmptyCreateKey), findsOneWidget);
      // The empty state shows the Achieve «empty» scene.
      final scene = tester.widget<AppWorldScene>(find.byType(AppWorldScene));
      expect(scene.moment, AppSceneMoment.empty);
      expect(scene.motion, AppSceneMotion.none);

      await tester.tap(find.byKey(kTasksEmptyCreateKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
    });

    taskTest('all of today done: the warm card, completed still listed', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'done', completedAt: DateTime.utc(2026, 10, 8, 8)),
      ]);
      await harness.pump(tester);

      expect(find.byKey(kTasksAllDoneKey), findsOneWidget);
      expect(find.text('All of today’s tasks are done'), findsOneWidget);
      expect(find.byKey(row('done')), findsOneWidget);
      // Opened already done: the finished scene, with no celebration.
      final scene = tester.widget<AppWorldScene>(find.byType(AppWorldScene));
      expect(scene.moment, AppSceneMoment.done);
      expect(scene.motion, AppSceneMotion.none);
    });

    taskTest('completing the last open task celebrates once the card shows', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'last', title: 'Last'),
        testTask(id: 'before', completedAt: DateTime.utc(2026, 10, 8, 8)),
      ]);
      await harness.pump(tester);
      expect(find.byKey(kTasksAllDoneKey), findsNothing);

      await tester.tap(find.byKey(const ValueKey('task-complete-last')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      // The row holds its place first, so the card is not there yet.
      expect(find.byKey(kTasksAllDoneKey), findsNothing);

      await tester.pump(AppMotion.completedRowHold);
      await tester.pump();
      expect(find.byKey(kTasksAllDoneKey), findsOneWidget);
      final scene = tester.widget<AppWorldScene>(find.byType(AppWorldScene));
      expect(scene.moment, AppSceneMoment.done);
      expect(scene.motion, AppSceneMotion.celebration);
      expect(scene.announcement, 'All of today’s tasks are done');
      await tester.pumpAndSettle();
    });

    taskTest('with tasks still open nothing celebrates', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'one'),
        testTask(id: 'two'),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(const ValueKey('task-complete-one')));
      await tester.pump();
      await tester.pump(AppMotion.completedRowHold);
      await tester.pump();
      expect(find.byKey(kTasksAllDoneKey), findsNothing);
      expect(find.byType(AppWorldScene), findsNothing);
      await tester.pumpAndSettle();
    });

    taskTest('empty Completed says so', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'open', quadrant: EisenhowerQuadrant.notUrgentImportant),
      ]);
      await harness.pump(tester);

      await tapVisible(tester, find.byKey(kTasksCompletedFilterKey));
      expect(find.text('No completed tasks yet'), findsOneWidget);
    });

    taskTest('a category with no tasks offers to clear it', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'work')]);
      await harness.pump(tester);
      await tapVisible(tester, find.byKey(kTasksCategoryFilterKey));
      await tester.tap(find.byKey(const ValueKey('category-health')));
      await tester.pumpAndSettle();

      expect(find.text('No Health tasks today'), findsOneWidget);
      await tester.tap(find.byKey(kTasksClearCategoryKey));
      await tester.pumpAndSettle();
      expect(find.byKey(row('work')), findsOneWidget);
    });

    taskTest('loading shows skeleton rows, then the list', (tester) async {
      harness.repository
        ..replace(<Task>[testTask(id: 'later')])
        ..gate = Completer<void>();
      await harness.pump(tester, settle: false);
      expect(find.byKey(kTasksLoadingKey), findsOneWidget);
      expect(find.byKey(kTaskQuickAddFieldKey), findsNothing);

      harness.repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksLoadingKey), findsNothing);
      expect(find.byKey(row('later')), findsOneWidget);
    });

    taskTest('sync failure shows a quiet banner without a button', (
      tester,
    ) async {
      harness = TasksWidgetHarness(driveSync: true);
      harness.repository.replace(<Task>[testTask(id: 'open')]);
      await harness.pump(tester);
      await harness.sync!.fail();
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksSyncFailedBannerKey), findsOneWidget);
      expect(find.byKey(kTasksConflictBannerKey), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(kTasksSyncFailedBannerKey),
          matching: find.byType(TextButton),
        ),
        findsNothing,
      );
    });

    taskTest('syncing shows its note only after two seconds', (tester) async {
      harness = TasksWidgetHarness(driveSync: true);
      harness.repository.replace(<Task>[testTask(id: 'open')]);
      await harness.pump(tester);
      harness.sync!.begin();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(kTasksSyncingKey), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(kTasksSyncingKey), findsOneWidget);
      expect(find.text('Syncing…'), findsOneWidget);

      await harness.sync!.finish();
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSyncingKey), findsNothing);
    });

    taskTest('a conflict banner opens the shared differences page', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'conflicted')]);
      await harness.pump(tester);
      harness.repository.emitConflicts(const <TaskConflictRecord>[
        TaskConflictRecord(
          id: 'conflict-1',
          taskId: 'conflicted',
          activeTitle: 'Active local',
          retainedTitle: 'Remote candidate',
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksConflictBannerKey), findsOneWidget);
      await tester.tap(find.byKey(kTasksConflictViewKey));
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksConflictsPageKey), findsOneWidget);
      expect(find.text('Sync differences'), findsOneWidget);
      expect(find.text('Active local'), findsOneWidget);
      expect(find.text('Remote candidate'), findsOneWidget);

      await tester.tap(find.byKey(kTasksConflictsBackKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksConflictsPageKey), findsNothing);
      expect(find.byKey(kTasksConflictBannerKey), findsOneWidget);
    });

    taskTest('signed-out access renders the guard and never reads tasks', (
      tester,
    ) async {
      await harness.pump(tester, accountId: null);

      expect(find.byKey(kTasksSignedOutGuardKey), findsOneWidget);
      expect(harness.repository.watchCount, 0);
      expect(find.byKey(kTaskQuickAddFieldKey), findsNothing);
    });
  });

  group('quick add', () {
    taskTest('Enter saves the title with the defaults and keeps the focus', (
      tester,
    ) async {
      await harness.pump(tester);

      await tester.enterText(
        find.byKey(kTaskQuickAddFieldKey),
        '  Plan the week ',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final saved = harness.repository.tasks.single;
      expect(saved.title, 'Plan the week');
      expect(saved.scheduledDate, harness.clock.localDate());
      expect(saved.scheduledTime, isNull);
      expect(saved.quadrant, EisenhowerQuadrant.notUrgentImportant);
      expect(saved.category, TaskCategory.other);
      expect(saved.estimatedDurationMinutes, isNull);
      expect(find.byKey(row(saved.id)), findsOneWidget);
      final field = tester.widget<TextField>(find.byKey(kTaskQuickAddFieldKey));
      expect(field.controller!.text, isEmpty);
      expect(field.focusNode!.hasFocus, isTrue);
    });

    taskTest('the add button saves, an empty field does nothing', (
      tester,
    ) async {
      await harness.pump(tester);

      await tester.tap(find.byKey(kTaskQuickAddButtonKey));
      await tester.pumpAndSettle();
      expect(harness.repository.tasks, isEmpty);
      expect(find.byKey(kTaskSheetKey), findsNothing);

      await tester.enterText(
        find.byKey(kTaskQuickAddFieldKey),
        'Call the bank',
      );
      await tester.tap(find.byKey(kTaskQuickAddButtonKey));
      await tester.pumpAndSettle();
      expect(harness.repository.tasks.single.title, 'Call the bank');
    });

    taskTest('the details button opens the sheet with the typed title', (
      tester,
    ) async {
      await harness.pump(tester);

      await tester.enterText(find.byKey(kTaskQuickAddFieldKey), 'Big project');
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kTaskTitleFieldKey))
            .controller!
            .text,
        'Big project',
      );
      expect(harness.repository.tasks, isEmpty);
    });

    taskTest('the new-task entry intent opens the sheet once on today', (
      tester,
    ) async {
      await harness.pump(tester, entryIntent: OwnerEntryIntent.newTask);

      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.text('Today, Thu 8 Oct'), findsOneWidget);
      await tester.tap(find.byKey(kTaskCancelButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsNothing);
      expect(harness.repository.tasks, isEmpty);
    });

    taskTest('the overdue entry intent opens All', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'earlier', scheduledDate: DateTime(2026, 10, 5)),
      ]);
      await harness.pump(tester, entryIntent: OwnerEntryIntent.taskOverdue);

      expect((harness.cubit.state as TasksReady).filter, TaskListFilter.all);
      expect(find.byKey(row('earlier')), findsOneWidget);
    });
  });

  group('the task row', () {
    taskTest('shows the full title, two lines of description and the meta', (
      tester,
    ) async {
      const longTitle =
          'مهمة بعنوان طويل جدًا يحتاج إلى أكثر من سطر واحد حتى يظهر كاملًا '
          'على شاشة الهاتف الضيقة من غير أي قص';
      harness.repository.replace(<Task>[
        testTask(
          id: 'rich',
          title: longTitle,
          description: 'one two three four five six seven eight nine ten ' * 8,
          scheduledTime: DateTime(2026, 10, 8, 9, 30),
          durationMinutes: 45,
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 's1', text: 'a', completed: true, order: 0),
            ChecklistItem(id: 's2', text: 'b', completed: false, order: 1),
          ],
        ),
      ]);
      await harness.pump(tester);

      final title = tester.widget<Text>(find.text(longTitle));
      expect(title.maxLines, isNull);
      expect(title.overflow, isNull);
      expect(find.text('09:30'), findsOneWidget);
      expect(find.text('45 min'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Do First'), findsOneWidget);
      expect(find.text('Work'), findsWidgets);
      final description = tester.widget<Text>(
        find.textContaining('one two three'),
      );
      expect(description.maxLines, 2);
    });

    taskTest('lists the steps under the title and ticks one from the row', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'steps',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 's1', text: 'Draft', completed: true, order: 0),
            ChecklistItem(id: 's2', text: 'Review', completed: false, order: 1),
          ],
        ),
      ]);
      await harness.pump(tester);

      expect(find.text('Draft'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('task-step-toggle-s2')));
      await tester.pumpAndSettle();

      // The sheet did not open, the counter moved and the step was saved.
      expect(find.byKey(kTaskSheetKey), findsNothing);
      expect(find.text('2/2'), findsOneWidget);
      final saved = harness.repository.task('steps');
      expect(saved.checklistItems.map((step) => step.completed), [true, true]);
      expect(saved.isCompleted, isFalse);

      await tester.tap(find.byKey(const ValueKey('task-step-toggle-s1')));
      await tester.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
      expect(
        harness.repository.task('steps').checklistItems.first.completed,
        isFalse,
      );
    });

    taskTest('+20 XP shows only on open tasks that never earned points', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'fresh'),
        testTask(id: 'rewarded'),
        testTask(id: 'done', completedAt: DateTime.utc(2026, 10, 8, 8)),
      ]);
      harness.awardLedger.seed(
        TaskCompletionAward(
          accountId: kTasksTestAccountA,
          source: kTaskDoneAwardSource,
          sourceId: 'rewarded',
          amount: kTaskCompletionXp,
          awardedAt: DateTime.utc(2026, 10, 7),
        ),
      );
      await harness.pump(tester);

      expect(find.byKey(const ValueKey('task-xp-fresh')), findsOneWidget);
      expect(find.byKey(const ValueKey('task-xp-rewarded')), findsNothing);
      expect(find.byKey(const ValueKey('task-xp-done')), findsNothing);
      expect(find.text('+20 XP'), findsOneWidget);
    });

    taskTest('tapping the row opens the sheet to edit it', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'edit-me', title: 'Edit me'),
      ]);
      await harness.pump(tester);

      await tester.tap(find.byKey(row('edit-me')));
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.text('Edit Task'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kTaskTitleFieldKey))
            .controller!
            .text,
        'Edit me',
      );
    });

    taskTest('«Edit» in the menu opens the sheet too', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'm')]);
      await harness.pump(tester);
      await openMenu(tester, 'm');
      await tester.tap(find.byKey(const ValueKey('task-edit-m')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
    });

    taskTest('«Move priority» swaps the menu for the four, current marked', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'move')]);
      await harness.pump(tester);
      await openMenu(tester, 'move');

      await tester.tap(find.byKey(const ValueKey('task-move-move')));
      await tester.pumpAndSettle();
      expect(find.text('Urgent & Important'), findsWidgets);
      expect(find.text('Not Urgent & Not Important'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);

      await tester.tap(
        find.byKey(const ValueKey('task-priority-notUrgentImportant-move')),
      );
      await tester.pumpAndSettle();
      expect(
        harness.repository.task('move').quadrant,
        EisenhowerQuadrant.notUrgentImportant,
      );
      expect(find.text('Not Urgent & Not Important'), findsNothing);
    });

    taskTest('delete asks in place first: cancel keeps, confirm removes', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'doomed', title: 'Doomed task'),
        testTask(id: 'safe'),
      ]);
      await harness.pump(tester);
      await openMenu(tester, 'doomed');
      await tester.tap(find.byKey(const ValueKey('task-delete-doomed')));
      await tester.pumpAndSettle();

      expect(find.text('Delete this task?'), findsOneWidget);
      expect(harness.repository.tasks, hasLength(2));
      expect(find.byKey(row('doomed')), findsNothing);
      expect(find.byKey(row('safe')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('task-delete-cancel-doomed')));
      await tester.pumpAndSettle();
      expect(find.byKey(row('doomed')), findsOneWidget);
      expect(harness.repository.tasks, hasLength(2));

      await openMenu(tester, 'doomed');
      await tester.tap(find.byKey(const ValueKey('task-delete-doomed')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('task-delete-confirm-doomed')),
      );
      await tester.pumpAndSettle();
      expect(harness.repository.tasks.single.id, 'safe');
      expect(harness.repository.task('doomed').isDeleted, isTrue);
    });

    taskTest('Esc cancels the delete confirmation', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'esc')]);
      await harness.pump(tester);
      await openMenu(tester, 'esc');
      await tester.tap(find.byKey(const ValueKey('task-delete-esc')));
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsNothing);
      expect(find.byKey(row('esc')), findsOneWidget);
    });
  });

  group('completing', () {
    taskTest('the first completion thanks you with +20 XP and an undo', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'first', title: 'First')]);
      await harness.pump(tester);

      await tester.tap(find.byKey(const ValueKey('task-complete-first')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(harness.repository.task('first').isCompleted, isTrue);
      expect(harness.awardLedger.awards, hasLength(1));
      expect(find.text('Well done! +20 XP'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      // The row stays among the open ones, filled, for a moment.
      expect(find.byKey(kTasksCompletedGroupKey), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.byKey(kTasksCompletedGroupKey), findsOneWidget);
      await tester.pumpAndSettle();
    });

    taskTest('undo reopens the task and the points stay', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'undo')]);
      await harness.pump(tester);

      await tester.tap(find.byKey(const ValueKey('task-complete-undo')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(kTaskUndoKey));
      await tester.pumpAndSettle();

      expect(harness.repository.task('undo').isCompleted, isFalse);
      expect(harness.awardLedger.awards, hasLength(1));
      expect(find.byKey(kTasksCompletedGroupKey), findsNothing);
      // It earned its points, so the badge is gone for good.
      expect(find.byKey(const ValueKey('task-xp-undo')), findsNothing);
    });

    taskTest('a task that earned points completes with a plain toast', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'again')]);
      harness.awardLedger.seed(
        TaskCompletionAward(
          accountId: kTasksTestAccountA,
          source: kTaskDoneAwardSource,
          sourceId: 'again',
          amount: kTaskCompletionXp,
          awardedAt: DateTime.utc(2026, 10, 7),
        ),
      );
      await harness.pump(tester);

      await tester.tap(find.byKey(const ValueKey('task-complete-again')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Task completed'), findsOneWidget);
      expect(find.text('Well done! +20 XP'), findsNothing);
      expect(find.text('Undo'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    taskTest('tapping a completed circle reopens at once, with no toast', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'back', completedAt: DateTime.utc(2026, 10, 8, 8)),
      ]);
      await harness.pump(tester);

      await tester.tap(find.byKey(const ValueKey('task-reopen-back')));
      await tester.pumpAndSettle();

      expect(harness.repository.task('back').isCompleted, isFalse);
      expect(find.text('Task completed'), findsNothing);
      expect(find.text('Undo'), findsNothing);
    });

    taskTest('checking every step never completes the task', (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'steps',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 's1', text: 'one', completed: true, order: 0),
          ],
        ),
      ]);
      await harness.pump(tester);
      expect(harness.repository.task('steps').isCompleted, isFalse);
      expect(find.byKey(const ValueKey('task-complete-steps')), findsOneWidget);
    });

    taskTest('a failed save shows a calm toast and the row is unchanged', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'fails')]);
      await harness.pump(tester);
      harness.unitOfWork.failure = testFailure();

      await tester.tap(find.byKey(const ValueKey('task-complete-fails')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(harness.repository.task('fails').isCompleted, isFalse);
      expect(find.byKey(const ValueKey('task-complete-fails')), findsOneWidget);
      await tester.pumpAndSettle();
    });

    taskTest('a stale day refreshes the list and says so', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'stale')]);
      await harness.pump(tester);
      harness.unitOfWork.failure = testFailure('tasks.validation.stale_day');

      await tester.tap(find.byKey(const ValueKey('task-complete-stale')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        find.text(
          'A new day started and the list refreshed, so the completion was '
          'not saved. Try again.',
        ),
        findsOneWidget,
      );
      expect(harness.repository.task('stale').isCompleted, isFalse);
      await tester.pumpAndSettle();
    });

    taskTest('Space completes the focused row and Enter opens it', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'kb')]);
      await harness.pump(tester, size: _desktop);
      final inkWell = tester.element(find.byKey(row('kb')));
      Focus.of(inkWell).requestFocus();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.repository.task('kb').isCompleted, isTrue);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      Focus.of(tester.element(find.byKey(row('kb')))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSidePanelKey), findsOneWidget);
    });
  });

  group('swipe', () {
    taskTest('toward the reading start completes, past the threshold only', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'swipe')]);
      await harness.pump(tester);

      await tester.drag(find.byKey(row('swipe')), const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(harness.repository.task('swipe').isCompleted, isFalse);

      await tester.drag(find.byKey(row('swipe')), const Offset(-160, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.repository.task('swipe').isCompleted, isTrue);
      await tester.pumpAndSettle();
    });

    taskTest('toward the end asks to delete and never deletes', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'swipe-del')]);
      await harness.pump(tester);

      await tester.drag(find.byKey(row('swipe-del')), const Offset(160, 0));
      await tester.pumpAndSettle();

      expect(find.text('Delete this task?'), findsOneWidget);
      expect(harness.repository.tasks, hasLength(1));
      expect(harness.repository.task('swipe-del').isDeleted, isFalse);
    });

    taskTest('in Arabic the directions mirror', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'rtl-swipe')]);
      await harness.pump(tester, locale: const Locale('ar'));

      await tester.drag(find.byKey(row('rtl-swipe')), const Offset(160, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.repository.task('rtl-swipe').isCompleted, isTrue);
      await tester.pumpAndSettle();
    });

    taskTest('is off outside the phone layout', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'wide')]);
      await harness.pump(tester, size: _tablet);

      await tester.drag(find.byKey(row('wide')), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(harness.repository.task('wide').isCompleted, isFalse);
      expect(find.text('Delete this task?'), findsNothing);
    });
  });

  group('the task sheet', () {
    taskTest('the deadline has a date field and a time field', (tester) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Report');
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));

      expect(find.text('No deadline'), findsOneWidget);
      await tapVisible(tester, find.byKey(kTaskDeadlineButtonKey));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('No deadline'), findsNothing);
      expect(find.text('23:59'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(kTaskDeadlineTimeButtonKey),
          matching: find.text('No time'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(kTaskDeadlineTimeClearKey), findsNothing);

      await tapVisible(tester, find.byKey(kTaskDeadlineTimeButtonKey));
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await pickDialTime(tester, 14, 30);
      expect(find.text('14:30'), findsOneWidget);

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();
      final saved = harness.repository.tasks.single.targetDeadline!.toLocal();
      expect((saved.hour, saved.minute), (14, 30));
      expect(
        DateTime(saved.year, saved.month, saved.day),
        DateTime(2026, 10, 8),
      );

      await tester.tap(find.byKey(row(harness.repository.tasks.single.id)));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(kTaskDeadlineClearKey));
      expect(find.text('No deadline'), findsOneWidget);
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();
      expect(harness.repository.tasks.single.targetDeadline, isNull);
    });

    taskTest('the time X clears only the time, keeping the day', (
      tester,
    ) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Report');
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      await tapVisible(tester, find.byKey(kTaskDeadlineButtonKey));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(kTaskDeadlineTimeButtonKey));
      await pickDialTime(tester, 14, 30);
      expect(find.byKey(kTaskDeadlineTimeClearKey), findsOneWidget);

      await tapVisible(tester, find.byKey(kTaskDeadlineTimeClearKey));
      expect(find.text('14:30'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(kTaskDeadlineTimeButtonKey),
          matching: find.text('No time'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(kTaskDeadlineTimeClearKey), findsNothing);
      expect(find.text('No deadline'), findsNothing);

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();
      final saved = harness.repository.tasks.single.targetDeadline!.toLocal();
      expect((saved.hour, saved.minute), (23, 59));
      expect(
        DateTime(saved.year, saved.month, saved.day),
        DateTime(2026, 10, 8),
      );
    });

    taskTest('the deadline calendar starts on the start day', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'later', scheduledTime: DateTime(2026, 10, 8, 9)),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('later')));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      await tapVisible(tester, find.byKey(kTaskDeadlineButtonKey));

      final picker = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(picker.firstDate, DateTime(2026, 10, 8));
      await tester.tap(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();
    });

    taskTest('a deadline time before the start is refused with a hint', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'timed',
          scheduledTime: DateTime(2026, 10, 8, 15),
          targetDeadline: DateTime(2026, 10, 8, 17),
        ),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('timed')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskDeadlineHintKey), findsNothing);

      await tapVisible(tester, find.byKey(kTaskDeadlineTimeButtonKey));
      await pickDialTime(tester, 14, 30);
      expect(find.text('The deadline must be after the start'), findsOneWidget);
      expect(find.text('17:00'), findsOneWidget);
      expect(find.text('14:30'), findsNothing);

      await tapVisible(tester, find.byKey(kTaskDeadlineTimeButtonKey));
      await pickDialTime(tester, 16, 0);
      expect(find.byKey(kTaskDeadlineHintKey), findsNothing);
      expect(find.text('16:00'), findsOneWidget);
    });

    taskTest('moving the start after the deadline clears it with a hint', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'moved', targetDeadline: DateTime(2026, 10, 9, 12)),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('moved')));
      await tester.pumpAndSettle();
      expect(find.text('No deadline'), findsNothing);

      await tapVisible(tester, find.byKey(kTaskScheduledDateButtonKey));
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('No deadline'), findsOneWidget);
      expect(
        find.text(
          'The deadline was cleared because it was before the start. '
          'Pick a new one.',
        ),
        findsOneWidget,
      );
    });

    taskTest('creates a task with steps, saved together', (tester) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Launch plan');
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      await tapVisible(tester, find.byKey(kTaskChecklistAddButtonKey));
      await tester.enterText(
        find.byKey(const ValueKey('task-checklist-text-new-0')),
        'Draft',
      );
      await tapVisible(tester, find.byKey(kTaskChecklistAddButtonKey));
      await tester.enterText(
        find.byKey(const ValueKey('task-checklist-text-new-1')),
        'Review',
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('task-checklist-toggle-new-1')),
      );
      await tester.pumpAndSettle();
      // Nothing is written before «Save».
      expect(harness.repository.tasks, isEmpty);

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.tasks.single;
      expect(saved.title, 'Launch plan');
      expect(saved.quadrant, EisenhowerQuadrant.notUrgentImportant);
      expect(saved.category, TaskCategory.other);
      expect(saved.estimatedDurationMinutes, isNull);
      expect(saved.checklistItems.map((step) => step.text), <String>[
        'Draft',
        'Review',
      ]);
      expect(saved.checklistItems.map((step) => step.completed), <bool>[
        false,
        true,
      ]);
      expect(saved.isCompleted, isFalse);
      expect(find.byKey(kTaskSheetKey), findsNothing);
    });

    taskTest('edit saves the field and step differences together', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'diff',
          title: 'Before',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 'keep', text: 'Keep', completed: false, order: 0),
            ChecklistItem(id: 'edit', text: 'Edit', completed: false, order: 1),
            ChecklistItem(id: 'drop', text: 'Drop', completed: false, order: 2),
          ],
        ),
      ]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('diff')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'After');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('task-checklist-toggle-keep')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('task-checklist-text-edit')),
        'Edited',
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('task-checklist-remove-drop')),
      );
      await tapVisible(tester, find.byKey(kTaskChecklistAddButtonKey));
      await tester.enterText(
        find.byKey(const ValueKey('task-checklist-text-new-0')),
        'Added',
      );
      await tapVisible(
        tester,
        find.byKey(
          const ValueKey<String>('task-priority-option-urgentNotImportant'),
        ),
      );
      await tester.pumpAndSettle();
      expect(harness.repository.task('diff').title, 'Before');

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.task('diff');
      expect(saved.title, 'After');
      expect(saved.quadrant, EisenhowerQuadrant.urgentNotImportant);
      expect(saved.checklistItems.map((step) => step.id), contains('keep'));
      expect(
        saved.checklistItems.map((step) => step.id),
        isNot(contains('drop')),
      );
      expect(
        saved.checklistItems.firstWhere((step) => step.id == 'keep').completed,
        isTrue,
      );
      expect(
        saved.checklistItems.firstWhere((step) => step.id == 'edit').text,
        'Edited',
      );
      expect(saved.checklistItems.map((step) => step.text), contains('Added'));
      expect(saved.isCompleted, isFalse);
    });

    taskTest('cancel throws every change away, steps included', (tester) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'keep-it',
          title: 'Original',
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 's', text: 'Step', completed: false, order: 0),
          ],
        ),
      ]);
      await harness.pump(tester);
      final before = harness.repository.task('keep-it');
      await tester.tap(find.byKey(row('keep-it')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Changed');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('task-checklist-toggle-s')),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('task-checklist-remove-s')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskCancelButtonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetKey), findsNothing);
      expect(harness.repository.task('keep-it'), before);
      expect(harness.repository.writes, isEmpty);
    });

    taskTest('closing with changes asks once; «Keep editing» and «Discard»', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'ask', title: 'Ask')]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('ask')));
      await tester.pumpAndSettle();

      // Nothing changed: closing is immediate.
      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsNothing);

      await tester.tap(find.byKey(row('ask')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Edited');
      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(find.byKey(kTaskSaveButtonKey), findsNothing);

      await tester.tap(find.byKey(kTaskKeepEditingKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.byKey(kTaskSaveButtonKey), findsOneWidget);

      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskDiscardConfirmKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsNothing);
      expect(harness.repository.task('ask').title, 'Ask');
    });

    taskTest('pulling the phone sheet down closes it, asking when changed', (
      tester,
    ) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();

      final top =
          tester.getRect(find.byKey(kTaskSheetKey)).topCenter +
          const Offset(0, 12);
      await tester.dragFrom(top, const Offset(0, 220));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsNothing);

      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Typed');
      final again =
          tester.getRect(find.byKey(kTaskSheetKey)).topCenter +
          const Offset(0, 12);
      await tester.dragFrom(again, const Offset(0, 220));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    taskTest('Esc asks the same way when something changed', (tester) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Typed');
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
    });

    taskTest('validation shows under the fields and focuses the first', (
      tester,
    ) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      await tester.enterText(find.byKey(kTaskDurationFieldKey), '0');
      await tapVisible(tester, find.byKey(kTaskChecklistAddButtonKey));

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Duration must be positive'), findsOneWidget);
      expect(find.text('Step text is required'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kTaskTitleFieldKey))
            .focusNode!
            .hasFocus,
        isTrue,
      );
      expect(harness.repository.tasks, isEmpty);
    });

    taskTest('details open by themselves when they hold content', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'with-desc', description: 'Some notes'),
        testTask(id: 'plain'),
      ]);
      await harness.pump(tester);

      await tester.tap(find.byKey(row('plain')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskDescriptionFieldKey), findsNothing);
      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(row('with-desc')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskDescriptionFieldKey), findsOneWidget);
    });

    taskTest('a failed save writes nothing, and the retry saves once', (
      tester,
    ) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'Not half saved');
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      await tapVisible(tester, find.byKey(kTaskChecklistAddButtonKey));
      await tester.enterText(
        find.byKey(const ValueKey('task-checklist-text-new-0')),
        'Step one',
      );
      // The task and its step are one write: when it fails, nothing is saved.
      harness.repository.failWhen = (request) => true;

      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetFailureKey), findsOneWidget);
      expect(find.text('Could not save. Try again.'), findsOneWidget);
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.text('Edit Task'), findsNothing);
      expect(harness.repository.tasks, isEmpty);

      harness.repository.failWhen = null;
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      // The retry saved the step on the same task: no duplicate.
      final saved = harness.repository.tasks.single;
      expect(saved.title, 'Not half saved');
      expect(saved.checklistItems.map((step) => step.text), <String>[
        'Step one',
      ]);
      expect(find.byKey(kTaskSheetKey), findsNothing);
    });

    taskTest('an open task completes from the sheet, a done one reopens', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'from-sheet')]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('from-sheet')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(kTaskSheetCompleteKey));
      await tester.pumpAndSettle();
      expect(harness.repository.task('from-sheet').isCompleted, isTrue);
      expect(find.byKey(kTaskSheetReopenKey), findsOneWidget);
      expect(
        find.text(
          'Your completion points stay, and are not given again if you complete it again.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(kTaskSheetReopenKey));
      await tester.pumpAndSettle();
      expect(harness.repository.task('from-sheet').isCompleted, isFalse);
      expect(find.byKey(kTaskSheetCompleteKey), findsOneWidget);
    });

    taskTest('delete asks in place and closes the sheet', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'gone')]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('gone')));
      await tester.pumpAndSettle();

      await tapVisible(tester, find.byKey(kTaskSheetDeleteKey));
      expect(find.text('Delete this task?'), findsOneWidget);
      await tapVisible(tester, find.byKey(kTaskSheetDeleteCancelKey));
      expect(harness.repository.task('gone').isDeleted, isFalse);

      await tapVisible(tester, find.byKey(kTaskSheetDeleteKey));
      await tapVisible(tester, find.byKey(kTaskSheetDeleteConfirmKey));
      expect(harness.repository.task('gone').isDeleted, isTrue);
      expect(find.byKey(kTaskSheetKey), findsNothing);
    });

    taskTest('a change from another device is noted, never applied', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'remote', title: 'Mine')]);
      await harness.pump(tester);
      await tester.tap(find.byKey(row('remote')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kTaskTitleFieldKey), 'My edit');

      final current = harness.repository.task('remote');
      await harness.repository.applyInboundTask(
        current.copyWith(
          title: 'Theirs',
          updatedAt: current.updatedAt.add(const Duration(seconds: 5)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskChangedElsewhereKey), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(kTaskTitleFieldKey))
            .controller!
            .text,
        'My edit',
      );
    });

    taskTest('closes by itself when the account changes', (tester) async {
      final session = MutableSession(kTasksTestAccountA);
      addTearDown(session.close);
      await harness.pump(tester, sessionOverride: session);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);

      session.switchTo(kTasksTestAccountB);
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetKey), findsNothing);
      expect(harness.repository.tasks, isEmpty);
    });

    taskTest('a phone shows a bottom sheet, a tablet a dialog', (tester) async {
      await harness.pump(tester);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      final sheetHeight = tester.getSize(find.byKey(kTaskSheetKey)).height;
      expect(sheetHeight, closeTo(844 * 0.92, 60));
      await tester.tap(find.byKey(kTaskCancelButtonKey));
      await tester.pumpAndSettle();

      await harness.pump(tester, size: _tablet);
      await tester.tap(find.byKey(kTaskAddButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        tester.getSize(find.byKey(kTaskSheetKey)).width,
        lessThanOrEqualTo(560),
      );
    });

    taskTest('a desktop shows a 440 px side panel beside a usable list', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(id: 'one', title: 'One'),
        testTask(id: 'two', title: 'Two'),
      ]);
      await harness.pump(tester, size: _desktop);

      await tester.tap(find.byKey(row('one')));
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksSidePanelKey), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.getSize(find.byKey(kTasksSidePanelKey)).width, 440);
      // The list is still there and usable.
      expect(find.byKey(row('two')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('task-complete-two')));
      await tester.pumpAndSettle();
      expect(harness.repository.task('two').isCompleted, isTrue);

      await tester.tap(find.byKey(kTaskCancelButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSidePanelKey), findsNothing);
    });

    taskTest('Esc closes the panel and returns focus to the row', (
      tester,
    ) async {
      harness.repository.replace(<Task>[testTask(id: 'focus')]);
      await harness.pump(tester, size: _desktop);

      await tester.tap(find.byKey(row('focus')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTasksSidePanelKey), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.byKey(kTasksSidePanelKey), findsNothing);
      expect(
        Focus.of(tester.element(find.byKey(row('focus')))).hasFocus,
        isTrue,
      );
    });
  });

  group('layout and appearance', () {
    for (final locale in const <Locale>[Locale('en'), Locale('ar')]) {
      taskTest('${locale.languageCode}: list and '
          'sheet lay out with the right direction', (tester) async {
        harness.repository.replace(<Task>[
          testTask(
            id: 'one',
            title: locale.languageCode == 'ar' ? 'مهمة' : 'Task',
            description: 'Notes',
            checklistItems: const <ChecklistItem>[
              ChecklistItem(id: 's', text: 'x', completed: false, order: 0),
            ],
          ),
          testTask(id: 'late', scheduledDate: DateTime(2026, 10, 2)),
        ]);
        await harness.pump(tester, locale: locale);

        final layout = find.byKey(kTasksMobileLayoutKey);
        expect(layout, findsOneWidget);
        expect(
          Directionality.of(tester.element(layout)),
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await tester.tap(find.byKey(row('one')));
        await tester.pumpAndSettle();
        expect(find.byKey(kTaskSheetKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    taskTest('320 px at 200% text: list and sheet do not overflow', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        testTask(
          id: 'long',
          title:
              'مهمة طويلة للتأكد من عرض النص كاملًا على شاشة الهاتف الضيقة '
              'عندما يكبر الخط إلى الضعف',
          description: 'وصف طويل نسبيًا يظهر في سطرين على الأكثر داخل الصف',
          scheduledTime: DateTime(2026, 10, 8, 9),
          targetDeadline: DateTime.utc(2026, 10, 8, 23),
          durationMinutes: 45,
          checklistItems: const <ChecklistItem>[
            ChecklistItem(id: 's', text: 'خطوة', completed: false, order: 0),
          ],
        ),
      ]);
      await harness.pump(
        tester,
        size: const Size(320, 700),
        locale: const Locale('ar'),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);

      // The tall row's centre may be off screen: tap near its top.
      await tester.tapAt(
        tester.getTopLeft(find.byKey(row('long'))) + const Offset(100, 30),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.byKey(kTaskMoreDetailsButtonKey));
      expect(tester.takeException(), isNull);
    });

    taskTest('the quick add field keeps its place while the list scrolls', (
      tester,
    ) async {
      harness.repository.replace(<Task>[
        for (var i = 0; i < 30; i++) testTask(id: 'bulk-$i', title: 'Bulk $i'),
      ]);
      await harness.pump(tester, size: const Size(390, 600));
      final before = tester.getTopLeft(find.byKey(kTaskQuickAddFieldKey));

      await tester.drag(find.byType(ListView).first, const Offset(0, -800));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.byKey(kTaskQuickAddFieldKey)), before);
    });
  });

  taskTest('a completed circle is a 48 px target and the menu too', (
    tester,
  ) async {
    harness.repository.replace(<Task>[testTask(id: 'targets')]);
    await harness.pump(tester);

    final circle = tester.getSize(
      find.byKey(const ValueKey('task-complete-targets')),
    );
    final menu = tester.getSize(
      find.byKey(const ValueKey('task-menu-targets')),
    );
    expect(circle.width, greaterThanOrEqualTo(48));
    expect(circle.height, greaterThanOrEqualTo(48));
    expect(menu.width, greaterThanOrEqualTo(48));
    expect(menu.height, greaterThanOrEqualTo(48));
  });
}
