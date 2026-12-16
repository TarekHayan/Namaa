import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/routing/app_routes.dart';
import 'package:namma_project/app/widgets/app_list_heading.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_filter_bar.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';
import 'package:namma_project/features/today/presentation/today_dashboard_view.dart';

import '../test/support/projects_app_harness.dart';

/// Projects US1 end to end on the real app and a real encrypted database
/// (quickstart scenarios 1 to 7): a project with branches and tasks
/// made by hand, finished and reopened by ticking, a move, a delete with undo,
/// a date cleared in the task sheet, a restart that keeps everything, a dated
/// project task on Home and under «اليوم», one XP award, and the task in the
/// Focus picker.
///
/// Run locally on Windows:
/// `flutter test integration_test/projects_flow_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const owner = kTasksPreviewAccountId;

  Future<T> real<T>(WidgetTester tester, Future<T> Function() action) async =>
      (await tester.runAsync(action)) as T;

  Future<ProjectTree> treeOf(WidgetTester tester, String projectId) async =>
      (await real(
        tester,
        () => GetIt.instance<ProjectRepository>().readTree(owner, projectId),
      )).valueOrNull!;

  Future<List<Project>> projectsNow(WidgetTester tester) => real(
    tester,
    () => GetIt.instance<ProjectRepository>().watchProjects(owner).first,
  );

  testWidgets('create, branch and tasks; tick to finish branch and '
      'project; move; delete with undo; date cleared; restart keeps all', (
    tester,
  ) async {
    final h = ProjectsAppHarness();
    await h.open(tester);
    await h.openTasks(tester, projects: true);

    // A project with a name only (scenario 1).
    await h.tap(tester, find.byKey(kProjectsNewKey));
    await h.type(tester, find.byKey(kProjectNameFieldKey), 'مشروع الإطلاق');
    await h.tap(tester, find.byKey(kProjectSaveKey));
    await h.pumpUntil(tester, find.text('مشروع الإطلاق'), 'the project card');
    final projectId = (await projectsNow(tester)).single.id;
    await h.tap(tester, find.byKey(projectCardKey(projectId)));
    await h.pumpUntil(tester, find.byKey(kProjectPageKey), 'project page');

    // Two branches, then tasks, all typed in place.
    await h.tap(tester, find.byKey(addLineKey(null)));
    await h.tap(tester, find.byKey(addKindKey('branch')));
    await h.type(tester, find.byKey(kProjectAddFieldKey), 'التصميم');
    await h.submit(tester);
    await h.type(tester, find.byKey(kProjectAddFieldKey), 'البرمجة');
    await h.submit(tester);
    await h.submit(tester); // empty Enter closes the field
    var tree = await treeOf(tester, projectId);
    final branches = {for (final b in tree.topBranches) b.title: b.id};
    expect(branches.keys, containsAll(['التصميم', 'البرمجة']));
    final design = branches['التصميم']!;
    final code = branches['البرمجة']!;

    // A finished branch folds by itself: open the branch holding [rowKey].
    Future<void> show(Key rowKey, String branch) async {
      if (find.byKey(rowKey).evaluate().isNotEmpty) return;
      await h.tap(tester, find.byKey(branchRowKey(branch)));
      await h.pumpUntil(tester, find.byKey(rowKey), 'a row of the branch');
    }

    Future<void> addIn(String branch, String kind, List<String> texts) async {
      await h.tap(tester, find.byKey(addLineKey(branch)));
      await h.tap(tester, find.byKey(addKindKey(kind)));
      for (final text in texts) {
        await h.type(tester, find.byKey(kProjectAddFieldKey), text);
        await h.submit(tester);
      }
      await h.submit(tester);
    }

    // The first unfinished branch starts open; open the second as well.
    await h.pumpUntil(tester, find.byKey(addLineKey(design)), 'design open');
    await addIn(design, 'task', ['رسم الشاشات', 'اختيار الألوان']);
    if (find.byKey(addLineKey(code)).evaluate().isEmpty) {
      await h.tap(tester, find.byKey(branchRowKey(code)));
    }
    await addIn(code, 'task', ['بناء الشاشة الأولى']);
    tree = await treeOf(tester, projectId);
    final tasks = {for (final t in tree.allTasks) t.title: t.id};
    expect(
      tasks.keys,
      containsAll(['رسم الشاشات', 'اختيار الألوان', 'بناء الشاشة الأولى']),
    );
    final t1 = tasks['رسم الشاشات']!;
    final t2 = tasks['اختيار الألوان']!;
    final t3 = tasks['بناء الشاشة الأولى']!;

    // Ticking the last task of a branch finishes it, then the project.
    await h.tap(tester, find.byKey(taskCheckKey(t1)));
    await h.settle(tester);
    expect(
      ProjectProgress.of(
        await treeOf(tester, projectId),
      ).isBranchFinished(design),
      isFalse,
    );
    await h.tap(tester, find.byKey(taskCheckKey(t2)));
    await h.settle(tester);
    var progress = ProjectProgress.of(await treeOf(tester, projectId));
    expect(progress.isBranchFinished(design), isTrue);
    expect(progress.isProjectFinished, isFalse);
    await show(taskCheckKey(t3), code);
    await h.tap(tester, find.byKey(taskCheckKey(t3)));
    await h.settle(tester);
    progress = ProjectProgress.of(await treeOf(tester, projectId));
    expect(progress.isProjectFinished, isTrue);
    // Reopening one task brings the project back to unfinished.
    await h.tap(tester, find.byKey(taskCheckKey(t3)));
    await h.settle(tester);
    progress = ProjectProgress.of(await treeOf(tester, projectId));
    expect(progress.isProjectFinished, isFalse);
    expect(progress.isBranchFinished(code), isFalse);
    expect(progress.isBranchFinished(design), isTrue);

    // Move t3 under the first branch from its menu.
    await show(taskMenuKey(t3), code);
    await h.tap(tester, find.byKey(taskMenuKey(t3)));
    await h.tap(tester, find.byKey(taskMenuMoveKey(t3)));
    await h.tap(tester, find.byKey(moveOptionKey(design)));
    await h.settle(tester);
    tree = await treeOf(tester, projectId);
    expect(tree.parentOf(t3), design);
    await h.pumpUntil(tester, find.byKey(taskRowKey(t3)), 'moved task row');

    // Delete with undo.
    await h.tap(tester, find.byKey(taskMenuKey(t3)));
    await h.tap(tester, find.byKey(taskMenuDeleteKey(t3)));
    await h.pumpUntil(tester, find.byKey(kProjectUndoKey), 'undo toast');
    expect(
      (await treeOf(tester, projectId)).allTasks.map((t) => t.id),
      isNot(contains(t3)),
    );
    await h.tap(tester, find.byKey(kProjectUndoKey));
    await h.settle(tester);
    expect(
      (await treeOf(tester, projectId)).allTasks.map((t) => t.id),
      contains(t3),
    );
    expect((await treeOf(tester, projectId)).parentOf(t3), design);

    // A date on a project task is cleared in the task sheet.
    final today = DateTime.now();
    final dated = (await real(
      tester,
      () => GetIt.instance<ProjectCommands>().addTask(
        projectId: projectId,
        branchId: code,
        title: 'مراجعة العقد',
        details: ProjectTaskDetails(
          scheduledDate: DateTime(today.year, today.month, today.day),
        ),
      ),
    )).valueOrNull!;
    await h.pumpUntil(tester, find.byKey(taskRowKey(dated.id)), 'dated row');
    await h.tap(tester, find.byKey(taskRowKey(dated.id)));
    await h.pumpUntil(tester, find.byKey(kTaskSheetKey), 'task sheet');
    expect(find.byKey(kTaskProjectLineKey), findsOneWidget);
    await h.tap(tester, find.byKey(kTaskDateClearKey));
    await h.tap(tester, find.byKey(kTaskSaveButtonKey));
    await h.pumpUntilGone(tester, find.byKey(kTaskSheetKey), 'sheet closed');
    await h.settle(tester);
    final readBack = (await real(
      tester,
      () => GetIt.instance<TaskRepository>().readTask(
        accountId: owner,
        taskId: dated.id,
      ),
    )).valueOrNull!;
    expect(readBack.scheduledDate, isNull);
    expect(readBack.placement?.projectId, projectId);

    // Restart: everything is still there.
    final before = await treeOf(tester, projectId);
    await h.restart(tester);
    await h.openTasks(tester, projects: true);
    await h.pumpUntil(tester, find.byKey(projectCardKey(projectId)), 'card');
    final after = await treeOf(tester, projectId);
    expect(
      {for (final t in after.allTasks) t.id: t.title},
      {for (final t in before.allTasks) t.id: t.title},
    );
    expect(after.parentOf(t3), design);
    await h.tap(tester, find.byKey(projectCardKey(projectId)));
    await h.pumpUntil(tester, find.byKey(kProjectPageKey), 'page again');
    if (find.byKey(taskRowKey(dated.id)).evaluate().isEmpty) {
      await h.tap(tester, find.byKey(branchRowKey(code)));
    }
    await h.pumpUntil(tester, find.byKey(taskRowKey(dated.id)), 'dated row');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a dated project task shows on Home and under «اليوم», gives one '
      'XP award when ticked, and is in the Focus picker', (tester) async {
    final h = ProjectsAppHarness();
    await h.open(tester);
    final commands = GetIt.instance<ProjectCommands>();
    final project = (await real(
      tester,
      () => commands.create(name: 'مشروع الإطلاق'),
    )).valueOrNull!;
    final today = DateTime.now();
    final task = (await real(
      tester,
      () => commands.addTask(
        projectId: project.id,
        title: 'مراجعة العقد',
        details: ProjectTaskDetails(
          scheduledDate: DateTime(today.year, today.month, today.day),
          scheduledTime: DateTime(today.year, today.month, today.day, 21, 30),
        ),
      ),
    )).valueOrNull!;
    final undated = (await real(
      tester,
      () => commands.addTask(projectId: project.id, title: 'بلا موعد'),
    )).valueOrNull!;

    // Scrolls the task list until [target] is built; on a phone the
    // all-done card can push the rows below the screen. A miss names what
    // the list holds.
    Future<void> showInList(Finder target, String what) async {
      // The list is found once by its heading: the heading leaves the tree
      // when it scrolls away.
      ScrollPosition? list;
      for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
        await h.settle(tester, 250);
        final heading = find.byType(AppListHeading);
        if (list == null && heading.evaluate().isNotEmpty) {
          list = Scrollable.of(tester.element(heading.first)).position;
        }
        if (target.evaluate().isEmpty && list != null) {
          list.jumpTo(
            (list.pixels + 120).clamp(0, list.maxScrollExtent).toDouble(),
          );
        }
      }
      if (target.evaluate().isNotEmpty) return;
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data)
          .whereType<String>()
          .join(' | ');
      final heading = find.byType(AppListHeading);
      if (heading.evaluate().isEmpty) fail('$what: no task list; $texts');
      final state = tester.element(heading.first).read<TasksCubit>().state;
      fail(
        '$what not shown; ${state is TasksReady ? 'filter ${state.filter} ${state.selectedCategory}, '
                  'today ${state.today}, visible '
                  '${state.visibleTasks.map((t) => '${t.title}/${t.isCompleted}/${t.scheduledDate}').toList()}, '
                  'project ${state.projectTasks.length}' : state}; $texts',
      );
    }

    Future<int> awards() async => (await real(
      tester,
      () => GetIt.instance<FoundationDatabase>()
          .customSelect('SELECT count(*) AS c FROM xp_awards')
          .getSingle(),
    )).read<int>('c');

    // Home lists the dated task, not the undated one, and ticking it there
    // gives one XP award.
    await h.pumpUntil(tester, find.byKey(kTodayScreenKey), 'Home');
    await h.pumpUntil(
      tester,
      find.byKey(ValueKey('today_timeline_task_${task.id}')),
      'the dated project task on Home',
    );
    expect(
      find.byKey(ValueKey('today_timeline_task_${undated.id}')),
      findsNothing,
    );
    expect(await awards(), 0);
    await h.tap(
      tester,
      find.byKey(ValueKey('today_timeline_action_${task.id}')),
    );
    await h.settle(tester, 800);
    final stored = (await real(
      tester,
      () => GetIt.instance<TaskRepository>().readTask(
        accountId: owner,
        taskId: task.id,
      ),
    )).valueOrNull!;
    expect(stored.isCompleted, isTrue);
    expect(await awards(), 1);

    // The finished task shows under «اليوم»; still one award.
    await h.openTasks(tester);
    await h.tap(tester, find.byKey(kTasksTodayFilterKey));
    await showInList(find.text('مراجعة العقد'), 'under today');
    // A dated project task also shows under «المكتملة» and «الكل» by its day,
    // once each (011 FR-017).
    final row = find.byKey(ValueKey<String>('task-${task.id}'));
    await h.tap(tester, find.byKey(kTasksCompletedFilterKey));
    await showInList(row, 'under completed');
    expect(row, findsOneWidget);
    await h.tap(tester, find.byKey(kTasksAllFilterKey));
    await showInList(row, 'under all');
    expect(row, findsOneWidget);
    expect(await awards(), 1);

    // A second dated, unfinished project task: under «اليوم», not «الكل» twice.
    final second = (await real(
      tester,
      () => commands.addTask(
        projectId: project.id,
        title: 'إرسال الفاتورة',
        details: ProjectTaskDetails(
          scheduledDate: DateTime(today.year, today.month, today.day),
        ),
      ),
    )).valueOrNull!;
    await h.tap(tester, find.byKey(kTasksTodayFilterKey));
    await showInList(find.text('إرسال الفاتورة'), 'under today');
    expect(find.byKey(ValueKey<String>('task-${second.id}')), findsOneWidget);

    // The Focus picker offers it.
    await h.tap(tester, find.byKey(h.achieve.tabFor(kFocusRoute)!.key));
    await h.pumpUntil(tester, find.byKey(kFocusScreenKey), 'Focus page');
    await h.tap(tester, find.byKey(kFocusTaskFieldKey));
    await h.pumpUntil(tester, find.byKey(kFocusTaskPickerKey), 'picker');
    expect(find.text('إرسال الفاتورة'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
