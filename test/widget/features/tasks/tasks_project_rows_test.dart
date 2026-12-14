import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';

import '../../../support/placement_names_fake.dart';
import '../../../support/tasks_widget_harness.dart';

const Key _pageKey = Key('fake-project-page');

/// 011 T039: a project task's row under «اليوم»: its names, the name that
/// opens the project, the menu and the sound.
void main() {
  late TasksWidgetHarness harness;
  late _Projects projects;
  late _Sound sound;

  setUp(() {
    harness = TasksWidgetHarness(
      projectNames: FakePlacementNames(
        projects: {'p1': 'Alpha'},
        branches: {'b1': 'Design'},
      ),
    );
    projects = _Projects();
    sound = _Sound();
    // 2026-10-08 is the test clock's day.
    harness.repository.replaceProjectTasks([
      testTask(
        id: 'pt',
        title: 'Draw logo',
        placement: placementIn('p1', branchId: 'b1'),
      ),
    ]);
    harness.repository.replace([testTask(id: 'solo', title: 'Buy milk')]);
  });

  tearDown(() => harness.dispose());

  void projectTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          harness.cubit.pause();
        }
      });

  Future<void> pump(WidgetTester tester) =>
      harness.pump(tester, projectsSide: projects, sound: sound);

  projectTest('shows «Alpha › Design» and opens the project from the name', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Draw logo'), findsOneWidget);
    expect(find.text('Alpha › Design'), findsOneWidget);
    expect(find.byKey(const ValueKey('task-project-solo')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('task-project-pt')));
    await tester.pumpAndSettle();
    expect(find.byKey(_pageKey), findsOneWidget);
    expect(projects.openedProject, 'p1');
  });

  projectTest('the menu of a project task has no «Move priority»', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('task-menu-pt')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('task-edit-pt')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-menu-complete-pt')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-delete-pt')), findsOneWidget);
    expect(find.byKey(const ValueKey('task-move-pt')), findsNothing);
  });

  projectTest('a standalone task keeps «Move priority»', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('task-menu-solo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('task-move-solo')), findsOneWidget);
  });

  projectTest('delete goes through the projects side', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('task-menu-pt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-delete-pt')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('task-delete-confirm-pt')));
    await tester.pumpAndSettle();
    expect(projects.deleted, ['pt']);
    expect(harness.repository.writes, isEmpty);
  });

  projectTest('a tick plays the sound once, a reopen does not', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const ValueKey('task-complete-pt')));
    await tester.pumpAndSettle();
    expect(sound.ticks, ['pt']);
    expect(harness.repository.writes.length, 1);

    await tester.tap(find.byKey(const ValueKey('task-reopen-pt')));
    await tester.pumpAndSettle();
    expect(sound.ticks, ['pt'], reason: 'a reopen is silent');
    expect(harness.repository.writes.length, 2);
  });
}

final class _Projects implements TasksProjectsSide {
  String? openedProject;
  final deleted = <String>[];

  @override
  Widget buildList(
    BuildContext context, {
    required String accountId,
    required void Function(String projectId, Rect? card) onOpenProject,
    ScrollController? controller,
  }) => const SizedBox();

  @override
  Widget buildPage(
    BuildContext context, {
    required String accountId,
    required String projectId,
    required VoidCallback onBack,
    required ValueChanged<Task> onOpenTask,
  }) {
    openedProject = projectId;
    return const SizedBox(key: _pageKey);
  }

  @override
  void newProject(BuildContext context, {required String accountId}) {}

  @override
  Future<bool> deleteTask(BuildContext context, Task task) async {
    deleted.add(task.id);
    return true;
  }

  @override
  Future<TaskProjectNames?> namesOf(String accountId, Task task) async => null;
}

final class _Sound implements TasksSoundControl {
  final ticks = <String>[];

  @override
  Future<bool> isEnabled() async => true;

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  void onUserTicked(String taskId) => ticks.add(taskId);
}
