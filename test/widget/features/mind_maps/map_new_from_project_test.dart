import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_new_sheet.dart';

import '../../../support/mind_maps_test_support.dart';
import '../../../support/mind_maps_widget_harness.dart';

/// 011 FR-030: «خريطة جديدة» offers an empty map, or an existing project that
/// has no map; with no such project it goes straight to the map sheet.
void main() {
  late MindMapsHarness harness;

  const projects = [
    MapProjectChoice(id: 'p1', name: 'Launch', taskCount: 3),
    MapProjectChoice(id: 'p2', name: 'Garden', taskCount: 0),
  ];

  setUp(() => harness = MindMapsHarness());
  tearDown(() => harness.dispose());

  /// A project port whose conversion makes a real map in the harness store.
  FakeMapProject port({List<MapProjectChoice> without = projects}) =>
      FakeMapProject(
        projectId: 'p1',
        projectName: 'Launch',
        withoutMap: without,
        onMapFromProject: (projectId, rtl) async {
          final map = await harness.createMap('From $projectId');
          return AppResult.success(map.id);
        },
      );

  Future<void> open(
    WidgetTester tester,
    FakeMapProject project, {
    Locale locale = const Locale('en'),
  }) => pumpMapsApp(
    tester,
    MapLibraryScreen(
      cubit: harness.library(project: project),
      ownerId: kMindMapsTestAccountA,
      stringsResolver: resolveMindMapsStrings,
      project: project,
    ),
    locale: locale,
  );

  Future<void> openFromProject(
    WidgetTester tester,
    FakeMapProject project,
  ) async {
    await open(tester, project);
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewFromProjectKey));
    await tester.pumpAndSettle();
  }

  testWidgets('asks empty or from a project', (tester) async {
    await open(tester, port());
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsOneWidget);
    expect(find.text('From scratch'), findsOneWidget);
    expect(find.text('From a project'), findsOneWidget);
    expect(find.text('From an existing task'), findsNothing);
    expect(find.byKey(kMapSheetKey), findsNothing);
  });

  testWidgets('the choice is a compact vertical menu with the two options', (
    tester,
  ) async {
    await open(tester, port());
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    final menu = tester.getSize(find.byKey(kMapNewSheetKey));
    expect(menu.width, lessThanOrEqualTo(AppMapSizes.newMapMenuWidth + 1));
    expect(menu.height, lessThan(AppLayout.sheetDialogMaxHeight / 2));
    final scratch = tester.getTopLeft(find.byKey(kMapNewFromScratchKey));
    final fromProject = tester.getTopLeft(find.byKey(kMapNewFromProjectKey));
    expect(scratch.dx, fromProject.dx);
    expect(scratch.dy, lessThan(fromProject.dy));
  });

  testWidgets('empty opens the map sheet', (tester) async {
    await open(tester, port());
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewFromScratchKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMapSheetKey), findsOneWidget);
  });

  testWidgets('from a project: a searchable list, then the map opens in the '
      'editor', (tester) async {
    final project = port();
    await openFromProject(tester, project);
    expect(find.text('Launch'), findsOneWidget);
    expect(find.text('Garden'), findsOneWidget);

    await tester.enterText(find.byKey(kMapNewProjectSearchKey), 'gar');
    await tester.pumpAndSettle();
    expect(find.text('Launch'), findsNothing);
    await tester.enterText(find.byKey(kMapNewProjectSearchKey), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No projects'), findsOneWidget);
    await tester.enterText(find.byKey(kMapNewProjectSearchKey), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('mind-map-new-project-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewProjectConfirmKey));
    await tester.pumpAndSettle();

    expect(project.converted, ['p1']);
    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
  });

  testWidgets('a failure keeps the sheet open and says so', (tester) async {
    final project = FakeMapProject(
      projectId: 'p1',
      projectName: 'Launch',
      withoutMap: projects,
    );
    await openFromProject(tester, project);
    await tester.tap(find.byKey(const ValueKey('mind-map-new-project-p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMapNewProjectConfirmKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewFailureKey), findsOneWidget);
    expect(find.byKey(kMapNewSheetKey), findsOneWidget);
    expect(find.byKey(kMindMapEditorKey), findsNothing);
  });

  testWidgets('with no project without a map «خريطة جديدة» goes straight to '
      'the map sheet, as it always did', (tester) async {
    await open(tester, port(without: const []));
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapNewSheetKey), findsNothing);
    expect(find.byKey(kMapSheetKey), findsOneWidget);
  });

  testWidgets('without a project port «خريطة جديدة» goes straight to the map '
      'sheet', (tester) async {
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: harness.library(),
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
    await open(tester, port(), locale: const Locale('ar'));
    await tester.tap(find.byKey(kMapLibraryCreateKey));
    await tester.pumpAndSettle();
    expect(find.text('من الصفر'), findsOneWidget);
    expect(find.text('من مشروع'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
