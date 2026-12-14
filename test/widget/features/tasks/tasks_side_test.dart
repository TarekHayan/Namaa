import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';

import '../../../support/tasks_widget_harness.dart';

/// 011 T024, T025, T028, T030, T033: the «مهام | مشاريع» switch, the add
/// button that follows it, the remembered side, the project page inside the
/// tab, a project task's sheet and the completion sound switch.
void main() {
  late TasksWidgetHarness harness;
  late _FakeProjects projects;
  late _FakeSideStore store;
  late _FakeSound sound;

  setUp(() {
    harness = TasksWidgetHarness();
    projects = _FakeProjects();
    store = _FakeSideStore();
    sound = _FakeSound();
  });

  tearDown(() => harness.dispose());

  void sideTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(name, (tester) async {
        try {
          await body(tester);
        } finally {
          harness.cubit.pause();
        }
      });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool withProjects = true,
    bool withSound = true,
  }) => harness.pump(
    tester,
    size: size,
    locale: locale,
    textScale: textScale,
    projectsSide: withProjects ? projects : null,
    sideStore: store,
    sound: withSound ? sound : null,
  );

  Future<void> chooseProjects(WidgetTester tester) async {
    await tester.tap(find.byKey(kTasksSideProjectsKey));
    await tester.pumpAndSettle();
  }

  group('an open-project request', () {
    sideTest('shows that project on the projects side, as the tab opens', (
      tester,
    ) async {
      await harness.pump(
        tester,
        projectsSide: projects,
        sideStore: store,
        openProject: OpenProjectRequest('p1', scroll: 120),
      );
      expect(find.byKey(_pageKey), findsOneWidget);
      expect(projects.pageProjects, ['p1']);
      await tester.tap(find.byKey(_backKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsNothing);
      expect(find.byKey(_listKey), findsOneWidget);
    });
  });

  group('the switch', () {
    sideTest('is absent without a projects side', (tester) async {
      await pump(tester, withProjects: false);
      expect(find.byKey(kTasksSideSwitchKey), findsNothing);
      expect(find.byKey(kTasksSideAddKey), findsNothing);
      expect(find.byKey(kTaskQuickAddFieldKey), findsOneWidget);
    });

    sideTest('starts on tasks and shows the list, not the projects', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(kTasksSideSwitchKey), findsOneWidget);
      expect(find.byKey(kTaskQuickAddFieldKey), findsOneWidget);
      expect(find.byKey(_listKey), findsNothing);
      expect(projects.listBuilds, 0, reason: 'built on the first visit only');
    });

    sideTest('«Projects» shows the projects and hides the tasks', (
      tester,
    ) async {
      await pump(tester);
      await chooseProjects(tester);
      expect(find.byKey(_listKey), findsOneWidget);
      expect(find.byKey(kTaskQuickAddFieldKey), findsNothing);
      await tester.tap(find.byKey(kTasksSideTasksKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskQuickAddFieldKey), findsOneWidget);
      expect(find.byKey(_listKey), findsNothing);
    });

    sideTest('the add button follows the side', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(kTasksSideAddKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(projects.newProjectCalls, 0);
      await tester.tap(find.byKey(kTaskSheetCloseKey));
      await tester.pumpAndSettle();

      await chooseProjects(tester);
      await tester.tap(find.byKey(kTasksSideAddKey));
      await tester.pumpAndSettle();
      expect(projects.newProjectCalls, 1);
      expect(find.byKey(kTaskSheetKey), findsNothing);
    });

    sideTest('the add button names what it adds from 600 px', (tester) async {
      await pump(tester, size: const Size(1280, 800));
      expect(find.text('New Task'), findsWidgets);
      await chooseProjects(tester);
      expect(
        find.descendant(
          of: find.byKey(kTasksSideAddKey),
          matching: find.text('New project'),
        ),
        findsOneWidget,
      );
    });

    sideTest('remembers the side under tasks.side.v1 and restores it', (
      tester,
    ) async {
      await pump(tester);
      await chooseProjects(tester);
      expect(store.saved, [TasksSide.projects]);
      expect(LocalTasksSideStore.preferenceKey, 'tasks.side.v1');

      // A new visit starts on the remembered side.
      store.initial = TasksSide.projects;
      await tester.pumpWidget(const SizedBox());
      projects = _FakeProjects();
      await pump(tester);
      expect(find.byKey(_listKey), findsOneWidget);
      expect(find.byKey(kTaskQuickAddFieldKey), findsNothing);
    });

    sideTest('both sides keep their scroll', (tester) async {
      harness.repository.replace(<Task>[
        for (var i = 0; i < 30; i++) testTask(id: 't$i'),
      ]);
      await pump(tester);
      await chooseProjects(tester);
      projects.controller!.jumpTo(300);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(kTasksSideTasksKey));
      await tester.pumpAndSettle();
      ScrollableState tasksScroll() => tester
          .stateList<ScrollableState>(
            find.descendant(
              of: find.byKey(kTasksSideTasksPaneKey),
              matching: find.byType(Scrollable),
            ),
          )
          .firstWhere((state) => state.position.axis == Axis.vertical);
      tasksScroll().position.jumpTo(250);
      await tester.pumpAndSettle();

      await chooseProjects(tester);
      expect(projects.controller!.offset, 300);
      await tester.tap(find.byKey(kTasksSideTasksKey));
      await tester.pumpAndSettle();
      expect(tasksScroll().position.pixels, 250);
    });
  });

  group('the project page', () {
    Future<void> openProject(WidgetTester tester) async {
      await chooseProjects(tester);
      await tester.tap(find.byKey(_cardKey));
      await tester.pumpAndSettle();
    }

    sideTest('opens inside the tab and the back link returns to the list', (
      tester,
    ) async {
      await pump(tester);
      await openProject(tester);
      expect(find.byKey(_pageKey), findsOneWidget);
      expect(find.byKey(kTasksSideSwitchKey), findsNothing);
      projects.controller!.jumpTo(0);

      await tester.tap(find.byKey(_backKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsNothing);
      expect(find.byKey(kTasksSideSwitchKey), findsOneWidget);
      expect(find.byKey(_listKey), findsOneWidget);
    });

    sideTest('Esc returns to the list at the same scroll', (tester) async {
      await pump(tester);
      await chooseProjects(tester);
      projects.controller!.jumpTo(120);
      await tester.pumpAndSettle();
      projects.openProject!('p1', null);
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsNothing);
      expect(projects.controller!.offset, 120);
    });

    sideTest('the card grows into the page and the page goes back', (
      tester,
    ) async {
      await pump(tester);
      await chooseProjects(tester);
      await tester.tap(find.byKey(_cardKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      // Halfway: the page is on its way, the list still under it.
      expect(find.byKey(_pageKey), findsOneWidget);
      final halfway = tester.getSize(find.byKey(_pageKey, skipOffstage: false));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsOneWidget);
      expect(find.byKey(_listKey), findsNothing);
      expect(halfway.width, greaterThan(0));

      await tester.tap(find.byKey(_backKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(_listKey, skipOffstage: false), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsNothing);
    });

    sideTest('with reduced motion the page only fades', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester);
      await openProject(tester);
      expect(find.byKey(_pageKey), findsOneWidget);
    });

    sideTest('a project task opens the real sheet with its project line', (
      tester,
    ) async {
      final task = testTask(
        id: 'pt',
        title: 'Book flights',
        noDate: true,
        placement: const TaskPlacement(
          projectId: 'p1',
          branchId: 'b1',
          sortKey: 1,
        ),
      );
      harness.repository.replace(<Task>[task]);
      projects.names = const TaskProjectNames(
        project: 'Trip',
        branch: 'Tickets',
      );
      await pump(tester);
      await openProject(tester);
      await tester.tap(find.byKey(_openTaskKey));
      await tester.pumpAndSettle();
      projects.openTask!(task);
      await tester.pumpAndSettle();

      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.text('Trip › Tickets'), findsOneWidget);
      expect(find.text('No date'), findsOneWidget);
      // A project task has no steps in its sheet either.
      expect(find.text('Add step'), findsNothing);
    });

    sideTest('the date of a project task can be cleared and saved empty', (
      tester,
    ) async {
      final task = testTask(
        id: 'pt',
        title: 'Book flights',
        placement: const TaskPlacement(projectId: 'p1', sortKey: 1),
      );
      harness.repository.replace(<Task>[task]);
      projects.names = const TaskProjectNames(project: 'Trip');
      await pump(tester);
      await openProject(tester);
      projects.openTask!(task);
      await tester.pumpAndSettle();

      expect(find.text('Trip'), findsWidgets);
      expect(find.byKey(kTaskDateClearKey), findsOneWidget);
      await tester.tap(find.byKey(kTaskDateClearKey));
      await tester.pumpAndSettle();
      expect(find.text('No date'), findsOneWidget);
      await tester.tap(find.byKey(kTaskSaveButtonKey));
      await tester.pumpAndSettle();

      final saved = harness.repository.task('pt');
      expect(saved.scheduledDate, isNull);
      expect(saved.placement, isNotNull);
    });

    sideTest('a standalone task has no way to clear its date', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'alone')]);
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey<String>('task-alone')));
      await tester.pumpAndSettle();
      expect(find.byKey(kTaskSheetKey), findsOneWidget);
      expect(find.byKey(kTaskDateClearKey), findsNothing);
      expect(find.byKey(kTaskProjectLineKey), findsNothing);
    });

    sideTest('deleting a project task from its sheet goes through Projects', (
      tester,
    ) async {
      final task = testTask(
        id: 'pt',
        placement: const TaskPlacement(projectId: 'p1', sortKey: 1),
      );
      harness.repository.replace(<Task>[task]);
      await pump(tester);
      await openProject(tester);
      projects.openTask!(task);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(kTaskSheetDeleteKey));
      await tester.tap(find.byKey(kTaskSheetDeleteKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kTaskSheetDeleteConfirmKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskSheetDeleteConfirmKey));
      await tester.pumpAndSettle();

      expect(projects.deleted, ['pt']);
      expect(harness.repository.writes, isEmpty);
      expect(find.byKey(kTaskSheetKey), findsNothing);
    });
  });

  group('no steps and no map in the task UI', () {
    sideTest('the sheet of a task with steps shows none', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'plan')]);
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey<String>('task-plan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kTaskMoreDetailsButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Checklist'), findsNothing);
      expect(find.text('Add step'), findsNothing);
      expect(find.text('Turn into a mind map'), findsNothing);
    });
  });

  group('completion sounds', () {
    sideTest('ticking a standalone task plays the sound once', (tester) async {
      harness.repository.replace(<Task>[testTask(id: 'a')]);
      await pump(tester);
      await tester.tap(find.byKey(const ValueKey<String>('task-complete-a')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sound.ticks, ['a']);
      await tester.pumpAndSettle();
    });

    sideTest('reopen, undo and a change from sync stay silent', (tester) async {
      harness.repository.replace(<Task>[
        testTask(id: 'done', completedAt: DateTime.utc(2026, 10, 8, 8)),
        testTask(id: 'open'),
      ]);
      await pump(tester);
      final all = find.byKey(kTasksAllFilterKey);
      await tester.ensureVisible(all);
      await tester.tap(all);
      await tester.pumpAndSettle();
      // Reopening a completed task.
      await tester.tap(find.byKey(const ValueKey<String>('task-reopen-done')));
      await tester.pumpAndSettle();
      expect(sound.ticks, isEmpty);

      // Completing then undoing: only the tick played.
      await tester.tap(
        find.byKey(const ValueKey<String>('task-complete-open')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(sound.ticks, ['open']);
      await tester.tap(find.byKey(kTaskUndoKey));
      await tester.pumpAndSettle();
      expect(sound.ticks, ['open']);

      // A completion that arrives from another device.
      final current = harness.repository.task('open');
      await harness.repository.applyInboundTask(
        current.copyWith(
          completedAt: DateTime.utc(2026, 10, 8, 10),
          completionChangedAt: DateTime.utc(2026, 10, 8, 10),
          updatedAt: DateTime.utc(2026, 10, 8, 10),
        ),
      );
      await tester.pumpAndSettle();
      expect(sound.ticks, ['open']);
    });

    sideTest('the «⋮» switch is on by default and can be turned off', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(kTasksTabMenuKey));
      await tester.pumpAndSettle();
      expect(find.text('Completion sounds'), findsOneWidget);
      final toggle = find.byKey(kTasksSoundSwitchKey);
      expect(tester.widget<Switch>(toggle).value, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(sound.enabled, isFalse);
      expect(sound.changes, [false]);
    });

    sideTest('without a sound control there is no «⋮»', (tester) async {
      await pump(tester, withSound: false);
      expect(find.byKey(kTasksTabMenuKey), findsNothing);
    });
  });

  group('layout', () {
    for (final (name, size, locale, scale) in [
      ('390 Arabic', const Size(390, 844), const Locale('ar'), 1.0),
      ('1440 Arabic', const Size(1440, 900), const Locale('ar'), 1.0),
      ('390 English', const Size(390, 844), const Locale('en'), 1.0),
      ('320 at 200% text', const Size(320, 700), const Locale('ar'), 2.0),
    ]) {
      sideTest('both sides and the page fit at $name', (tester) async {
        harness.repository.replace(<Task>[
          testTask(id: 'a', title: 'مهمة بعنوان طويل جدا لاختبار الالتفاف'),
        ]);
        await pump(tester, size: size, locale: locale, textScale: scale);
        expect(tester.takeException(), isNull);
        final rtl = locale.languageCode == 'ar';
        final tasks = tester.getCenter(find.byKey(kTasksSideTasksKey)).dx;
        final proj = tester.getCenter(find.byKey(kTasksSideProjectsKey)).dx;
        // «مهام» sits at the start of the switch: right in Arabic.
        expect(tasks < proj, !rtl);

        await chooseProjects(tester);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(_cardKey));
        await tester.pumpAndSettle();
        expect(find.byKey(_pageKey), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

const Key _listKey = Key('fake_projects_list');
const Key _cardKey = Key('fake_project_card');
const Key _pageKey = Key('fake_project_page');
const Key _backKey = Key('fake_project_back');
const Key _openTaskKey = Key('fake_project_open_task');

final class _FakeSideStore implements TasksSideStore {
  TasksSide initial = TasksSide.tasks;
  final List<TasksSide> saved = [];

  @override
  Future<TasksSide> read() async => initial;

  @override
  Future<void> save(TasksSide side) async => saved.add(side);
}

final class _FakeSound implements TasksSoundControl {
  bool enabled = true;
  final List<bool> changes = [];
  final List<String> ticks = [];

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
    changes.add(value);
  }

  @override
  void onUserTicked(String taskId) => ticks.add(taskId);
}

final class _FakeProjects implements TasksProjectsSide {
  int listBuilds = 0;
  int newProjectCalls = 0;
  ScrollController? controller;
  ValueChanged<Task>? openTask;
  void Function(String, Rect?)? openProject;
  TaskProjectNames? names;
  final List<String> deleted = [];
  final List<String> pageProjects = [];

  @override
  Widget buildList(
    BuildContext context, {
    required String accountId,
    required void Function(String projectId, Rect? card) onOpenProject,
    ScrollController? controller,
  }) {
    listBuilds++;
    this.controller = controller;
    openProject = onOpenProject;
    return ListView(
      key: _listKey,
      controller: controller,
      children: [
        Builder(
          builder: (context) => InkWell(
            key: _cardKey,
            onTap: () {
              final box = context.findRenderObject() as RenderBox;
              onOpenProject('p1', box.localToGlobal(Offset.zero) & box.size);
            },
            child: const SizedBox(height: 96, child: Text('Trip')),
          ),
        ),
        for (var i = 0; i < 30; i++) SizedBox(height: 96, child: Text('P$i')),
      ],
    );
  }

  @override
  Widget buildPage(
    BuildContext context, {
    required String accountId,
    required String projectId,
    required VoidCallback onBack,
    required ValueChanged<Task> onOpenTask,
  }) {
    openTask = onOpenTask;
    pageProjects.add(projectId);
    return Column(
      key: _pageKey,
      children: [
        TextButton(key: _backKey, onPressed: onBack, child: const Text('Back')),
        TextButton(
          key: _openTaskKey,
          onPressed: () {},
          child: const Text('Open task'),
        ),
      ],
    );
  }

  @override
  void newProject(BuildContext context, {required String accountId}) =>
      newProjectCalls++;

  @override
  Future<bool> deleteTask(BuildContext context, Task task) async {
    deleted.add(task.id);
    return true;
  }

  @override
  Future<TaskProjectNames?> namesOf(String accountId, Task task) async => names;
}
