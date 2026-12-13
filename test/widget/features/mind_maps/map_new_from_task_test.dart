import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_new_sheet.dart';

import '../../../support/mind_maps_test_support.dart';
import '../../../support/mind_maps_widget_harness.dart';

/// 010 T140: «خريطة جديدة» asks from scratch or from a task; from a task it
/// lists the open tasks, makes the map and opens it in the editor.
void main() {
  late FakeMapTasks tasks;
  late MindMapsHarness harness;
  late MapLibraryCubit cubit;

  setUp(() {
    tasks = FakeMapTasks()
      ..steps = const [
        MapLinkedStep(id: 'step-a', text: 'Draft', completed: false),
        MapLinkedStep(id: 'step-b', text: 'Review', completed: false),
      ];
    harness = MindMapsHarness(tasks: tasks);
    cubit = harness.library();
  });
  tearDown(() => harness.dispose());

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) => pumpMapsApp(
    tester,
    MapLibraryScreen(
      cubit: cubit,
      ownerId: kMindMapsTestAccountA,
      stringsResolver: resolveMindMapsStrings,
    ),
    locale: locale,
  );

  Future<void> openFromTask(WidgetTester tester) async {
    await open(tester);
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewFromTaskKey));
    await tester.pumpAndSettle();
  }

  testWidgets('asks from scratch or from an existing task', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsOneWidget);
    expect(find.text('From scratch'), findsOneWidget);
    expect(find.text('From an existing task'), findsOneWidget);
    expect(find.byKey(kMapSheetKey), findsNothing);
  });

  testWidgets('the choice is a short sheet with the two options in one row', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    final sheet = tester.getSize(find.byKey(kMapNewSheetKey));
    expect(sheet.height, lessThan(AppLayout.sheetDialogMaxHeight / 2));
    final scratch = tester.getTopLeft(find.byKey(kMapNewFromScratchKey));
    final fromTask = tester.getTopLeft(find.byKey(kMapNewFromTaskKey));
    expect(scratch.dy, fromTask.dy);
    expect(scratch.dx, isNot(fromTask.dx));
  });

  testWidgets('from scratch opens the map sheet', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewFromScratchKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMapSheetKey), findsOneWidget);
  });

  testWidgets('from a task: a searchable list, then the map opens in the '
      'editor with a linked branch per step', (tester) async {
    await openFromTask(tester);
    expect(find.text('Write proposal'), findsOneWidget);
    expect(find.text('Other task'), findsOneWidget);

    await tester.enterText(find.byKey(kMapNewTaskSearchKey), 'other');
    await tester.pumpAndSettle();
    expect(find.text('Write proposal'), findsNothing);
    await tester.enterText(find.byKey(kMapNewTaskSearchKey), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mind-map-new-task-task')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewTaskConfirmKey));
    await tester.pumpAndSettle();

    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    expect(find.text('Write proposal'), findsWidgets);
    expect(find.text('Draft'), findsWidgets);
    expect(find.text('Review'), findsWidgets);
  });

  testWidgets('a failure keeps the sheet open and says so', (tester) async {
    await openFromTask(tester);
    await tester.tap(find.byKey(const ValueKey('mind-map-new-task-task')));
    await tester.pumpAndSettle();
    harness.repo.failCommits = true;
    await tester.tap(find.byKey(kMapNewTaskConfirmKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewFailureKey), findsOneWidget);
    expect(find.byKey(kMapNewSheetKey), findsOneWidget);
    expect(find.byKey(kMindMapEditorKey), findsNothing);
  });

  testWidgets('without a Tasks port «خريطة جديدة» goes straight to the map '
      'sheet', (tester) async {
    final plain = MindMapsHarness();
    addTearDown(plain.dispose);
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: plain.library(),
        ownerId: kMindMapsTestAccountA,
        stringsResolver: resolveMindMapsStrings,
      ),
    );
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMapSheetKey), findsOneWidget);
  });

  testWidgets('works right to left on a phone and a desktop width', (
    tester,
  ) async {
    await open(tester, locale: const Locale('ar'));
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.text('من الصفر'), findsOneWidget);
    expect(find.text('من مهمة موجودة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
