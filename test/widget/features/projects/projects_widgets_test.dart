import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/presentation/project_page_state.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';

import '../../../support/projects_ui_support.dart';
import '../../../support/projects_widget_harness.dart';

/// A realistic project: two branches (one nested), direct tasks, a note and an
/// overdue task.
Future<({String project, String design, String code, String inner, String t1})>
_seed(ProjectsUiEnv env) async {
  final p = await env.project('أعمل أبلكيشن');
  final design = await env.branch(p, 'التصميم');
  final code = await env.branch(p, 'البرمجة');
  final inner = await env.branch(p, 'الواجهات', parent: code);
  final t1 = await env.task(p, 'رسم الشاشات', branch: design);
  await env.task(p, 'اختيار الألوان', branch: design);
  await env.task(p, 'بناء الشاشة الأولى', branch: inner);
  await env.task(
    p,
    'مراجعة العقد',
    details: ProjectTaskDetails(scheduledDate: DateTime(2026, 12, 10)),
  );
  await env.note(p, 'نذكّر الفريق بالموعد');
  return (project: p, design: design, code: code, inner: inner, t1: t1);
}

Future<void> typeAndSubmit(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(kProjectAddFieldKey), text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  late ProjectsUiEnv env;

  setUp(() => env = ProjectsUiEnv());

  group('projects list', () {
    testWidgets('empty: the invitation with «مشروع جديد» opens the sheet', (
      tester,
    ) async {
      await pumpProjectsList(tester, env);
      expect(find.byKey(kProjectsEmptyKey), findsOneWidget);
      expect(find.text('لا مشاريع بعد'), findsOneWidget);
      await tester.tap(find.byKey(kProjectsNewKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectSheetKey), findsOneWidget);
      await tester.enterText(find.byKey(kProjectNameFieldKey), 'مشروعي');
      await tester.tap(find.byKey(kProjectSaveKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectSheetKey), findsNothing);
      expect(find.text('مشروعي'), findsOneWidget);
    });

    testWidgets('cards, a finished heading and an open tap', (tester) async {
      final seeded = await _seed(env);
      final done = await env.project('منتهي');
      await env.finish(await env.task(done, 'واحدة'));
      final log = ProjectsWidgetLog();
      await pumpProjectsList(tester, env, log: log);
      expect(find.byKey(projectCardKey(seeded.project)), findsOneWidget);
      expect(find.text('مشاريع مكتملة'), findsOneWidget);
      expect(find.text('مكتمل'), findsOneWidget);
      await tester.tap(find.byKey(projectCardKey(seeded.project)));
      expect(log.openedProjects, [seeded.project]);
      await tester.tap(find.byKey(kProjectsFinishedHeadingKey));
      await tester.pumpAndSettle();
      expect(find.byKey(projectCardKey(done)), findsNothing);
    });

    testWidgets('the error state retries', (tester) async {
      env.repository.failReads = true;
      await pumpProjectsList(tester, env);
      expect(find.byKey(kProjectsErrorKey), findsOneWidget);
      env.repository.failReads = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectsEmptyKey), findsOneWidget);
    });
  });

  group('project page', () {
    testWidgets('shows the header, branches, tasks and the note', (
      tester,
    ) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      expect(find.text('أعمل أبلكيشن'), findsOneWidget);
      expect(find.byKey(kProjectProgressKey), findsOneWidget);
      expect(find.byKey(branchRowKey(s.design)), findsOneWidget);
      expect(find.byKey(branchRowKey(s.code)), findsOneWidget);
      // The first unfinished branch is open, the second is folded.
      expect(find.text('رسم الشاشات'), findsOneWidget);
      expect(find.text('بناء الشاشة الأولى'), findsNothing);
      expect(find.text('نذكّر الفريق بالموعد'), findsOneWidget);
      expect(find.text('متأخرة'), findsOneWidget);
    });

    testWidgets('a branch has no check; tapping opens and closes it', (
      tester,
    ) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(branchRowKey(s.code)));
      await tester.pumpAndSettle();
      expect(find.text('الواجهات'), findsOneWidget);
      await tester.tap(find.byKey(branchRowKey(s.design)));
      await tester.pumpAndSettle();
      expect(find.text('رسم الشاشات'), findsNothing);
    });

    testWidgets('a branch reads its name, count and state', (tester) async {
      final s = await _seed(env);
      final handle = tester.ensureSemantics();
      await pumpProjectPage(tester, env, s.project);
      expect(
        find.bySemanticsLabel(RegExp('التصميم، 0 من 2، مفتوحة')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('البرمجة، 0 من 1، مغلقة')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('ticking finishes a task; the count follows', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(taskCheckKey(s.t1)));
      await tester.pumpAndSettle();
      expect(env.completed, [s.t1]);
      expect(find.text('1 من 2'), findsWidgets);
      await tester.tap(find.byKey(taskCheckKey(s.t1)));
      await tester.pumpAndSettle();
      expect(env.reopened, [s.t1]);
    });

    testWidgets('tapping a task asks the Tasks side to open it', (
      tester,
    ) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(tester, env, s.project, log: log);
      await tester.tap(find.text('رسم الشاشات'));
      expect(log.openedTasks, [s.t1]);
    });

    testWidgets('add in place: Enter adds and stays, empty closes', (
      tester,
    ) async {
      final s = await _seed(env);
      final cubit = await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(addLineKey(s.design)));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectAddFieldKey), findsOneWidget);
      await typeAndSubmit(tester, 'مهمة جديدة');
      expect(find.text('مهمة جديدة'), findsOneWidget);
      expect(find.byKey(kProjectAddFieldKey), findsOneWidget);
      expect((cubit.state as ProjectPageReady).adding?.branchId, s.design);
      // A kind button changes what Enter adds.
      await tester.tap(find.byKey(addKindKey('branch')));
      await typeAndSubmit(tester, 'فرع داخل التصميم');
      expect(find.text('فرع داخل التصميم'), findsOneWidget);
      // Empty Enter closes the field, and only one field is ever open.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectAddFieldKey), findsNothing);
      await tester.tap(find.byKey(addLineKey(s.design)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(addLineKey(null)));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectAddFieldKey), findsOneWidget);
    });

    testWidgets('a mouse click on a kind button keeps the empty add field open '
        '(desktop: a click outside a text field unfocuses it)', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      try {
        final s = await _seed(env);
        final cubit = await pumpProjectPage(
          tester,
          env,
          s.project,
          size: const Size(1280, 800),
        );
        await tester.tap(find.byKey(addLineKey(s.design)));
        await tester.pumpAndSettle();
        final mouse = await tester.startGesture(
          tester.getCenter(find.byKey(addKindKey('branch'))),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pump();
        await mouse.up();
        await tester.pumpAndSettle();
        expect(find.byKey(kProjectAddFieldKey), findsOneWidget);
        expect(
          (cubit.state as ProjectPageReady).adding?.kind,
          ProjectAddKind.branch,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets(
      'a note belongs to a task: an icon on its row shows and hides it',
      (tester) async {
        final p = await env.project('مشروع');
        final t = await env.task(p, 'مهمة');
        await pumpProjectPage(tester, env, p);
        expect(find.byKey(taskNoteIconKey(t)), findsNothing);
        await tester.tap(find.byKey(taskMenuKey(t)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(taskMenuNoteKey(t)));
        await tester.pumpAndSettle();
        expect(find.text('إضافة ملاحظة'), findsOneWidget);
        await env.editTaskNote(t, 'اتصل قبلها');
        await tester.pumpAndSettle();
        expect(find.byKey(taskNoteIconKey(t)), findsOneWidget);
        expect(find.byKey(noteRowKey(t)), findsNothing);
      },
    );

    testWidgets('the note icon opens the note under the task', (tester) async {
      final p = await env.project('مشروع');
      final t = await env.task(p, 'مهمة');
      await env.editTaskNote(t, 'اتصل قبلها');
      await pumpProjectPage(tester, env, p);
      await tester.tap(find.byKey(taskNoteIconKey(t)));
      await tester.pumpAndSettle();
      expect(find.text('اتصل قبلها'), findsOneWidget);
      await tester.tap(find.byKey(taskNoteIconKey(t)));
      await tester.pumpAndSettle();
      expect(find.text('اتصل قبلها'), findsNothing);
    });

    testWidgets('the project menu lists edit, map and delete', (tester) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(tester, env, s.project, log: log);
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectMenuEditKey), findsOneWidget);
      expect(find.byKey(kProjectMenuMapKey), findsOneWidget);
      await tester.tap(find.byKey(kProjectMenuMapKey));
      await tester.pumpAndSettle();
      expect(log.maps, ['convert:${s.project}']);
    });

    testWidgets('no map entry without a callback', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project, maps: false);
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectMenuMapKey), findsNothing);
    });

    testWidgets('edit sheet saves a new name', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kProjectMenuEditKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(kProjectNameFieldKey), 'اسم جديد');
      await tester.tap(find.byKey(kProjectSaveKey));
      await tester.pumpAndSettle();
      expect(find.text('اسم جديد'), findsOneWidget);
    });

    testWidgets('deleting a branch asks with the count of tasks', (
      tester,
    ) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(branchMenuKey(s.design)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(branchMenuDeleteKey(s.design)));
      await tester.pumpAndSettle();
      expect(find.textContaining('مهمتان'), findsOneWidget);
      await tester.tap(find.byKey(kProjectDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(find.byKey(branchRowKey(s.design)), findsNothing);
    });

    testWidgets('deleting the project asks with the count, then goes back', (
      tester,
    ) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(tester, env, s.project, log: log);
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kProjectMenuDeleteKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('(4 مهام)'), findsOneWidget);
      await tester.tap(find.byKey(kProjectDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(log.backs, 1);
    });

    testWidgets('a project with a map asks which to delete; «both» deletes '
        'the map too', (tester) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(
        tester,
        env,
        s.project,
        log: log,
        linkedMapId: 'map-1',
      );
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kProjectMenuDeleteKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectDeleteBothKey), findsOneWidget);
      expect(find.byKey(kProjectDeleteConfirmKey), findsOneWidget);
      await tester.tap(find.byKey(kProjectDeleteBothKey));
      await tester.pumpAndSettle();
      expect(log.maps, ['delete:map-1']);
      expect(log.backs, 1);
    });

    testWidgets('a project with a map: «from here only» keeps the map', (
      tester,
    ) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(
        tester,
        env,
        s.project,
        log: log,
        linkedMapId: 'map-1',
      );
      await tester.tap(find.byKey(kProjectMenuKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kProjectMenuDeleteKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kProjectDeleteConfirmKey));
      await tester.pumpAndSettle();
      expect(log.maps, isEmpty);
      expect(log.backs, 1);
    });

    testWidgets('a deleted task has an undo toast; undo brings it back', (
      tester,
    ) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(taskMenuKey(s.t1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(taskMenuDeleteKey(s.t1)));
      await tester.pumpAndSettle();
      expect(find.text('رسم الشاشات'), findsNothing);
      expect(find.byKey(kProjectUndoKey), findsOneWidget);
      await tester.tap(find.byKey(kProjectUndoKey));
      await tester.pumpAndSettle();
      expect(find.text('رسم الشاشات'), findsOneWidget);
    });

    testWidgets('the menu moves a task under another sub-task', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      await tester.tap(find.byKey(taskMenuKey(s.t1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(taskMenuMoveKey(s.t1)));
      await tester.pumpAndSettle();
      expect(find.byKey(kMoveSheetKey), findsOneWidget);
      await tester.tap(find.byKey(moveOptionKey(s.code)));
      await tester.pumpAndSettle();
      expect(env.repository.tasks[s.t1]!.placement!.branchId, s.code);
    });

    testWidgets('long press lifts a row and a drop moves it', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      final from = tester.getCenter(find.text('رسم الشاشات'));
      final to = tester.getCenter(find.byKey(branchRowKey(s.code)));
      final gesture = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.moveTo(to);
      await tester.pump();
      await gesture.moveTo(to + const Offset(0, 4));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(env.repository.tasks[s.t1]!.placement!.branchId, s.code);
    });

    testWidgets('the project deleted elsewhere shows the gone state', (
      tester,
    ) async {
      final s = await _seed(env);
      final log = ProjectsWidgetLog();
      await pumpProjectPage(tester, env, s.project, log: log);
      env.repository.projects.remove(s.project);
      env.repository.changed();
      await tester.pumpAndSettle();
      expect(find.byKey(kProjectGoneKey), findsOneWidget);
      await tester.tap(find.byKey(kProjectBackKey));
      expect(log.backs, 1);
    });

    testWidgets('an empty project invites the first task', (tester) async {
      final p = await env.project('فاضي');
      await pumpProjectPage(tester, env, p);
      expect(find.byKey(kProjectEmptyKey), findsOneWidget);
      expect(find.byKey(addLineKey(null)), findsOneWidget);
    });
  });

  group('layout', () {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final size in const [Size(390, 844), Size(1440, 900)]) {
        testWidgets('page and list: ${locale.languageCode} $size', (
          tester,
        ) async {
          final s = await _seed(env);
          await pumpProjectPage(
            tester,
            env,
            s.project,
            size: size,
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          final direction = Directionality.of(
            tester.element(find.byKey(kProjectPageKey)),
          );
          expect(
            direction,
            locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          await pumpProjectsList(tester, env, size: size, locale: locale);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('320 px at 200% text: no overflow on the page or the list', (
      tester,
    ) async {
      final s = await _seed(env);
      await pumpProjectPage(
        tester,
        env,
        s.project,
        size: const Size(320, 700),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(addLineKey(s.design)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await pumpProjectsList(
        tester,
        env,
        size: const Size(320, 700),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('checks, arrows and menus are at least 48 px', (tester) async {
      final s = await _seed(env);
      await pumpProjectPage(tester, env, s.project);
      for (final key in [
        taskCheckKey(s.t1),
        taskMenuKey(s.t1),
        branchMenuKey(s.design),
        kProjectMenuKey,
        addLineKey(s.design),
      ]) {
        final size = tester.getSize(find.byKey(key).first);
        expect(size.height, greaterThanOrEqualTo(48), reason: '$key');
      }
    });
  });
}
