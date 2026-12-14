import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';

import '../../../support/mind_maps_test_support.dart';
import '../../../support/mind_maps_widget_harness.dart';

/// The library's project entries and the return from a project's map (011
/// T051, T052).
void main() {
  late MindMapsHarness harness;
  setUp(() => harness = MindMapsHarness());
  tearDown(() => harness.dispose());

  testWidgets('a card of a linked map says so and opens the project', (
    tester,
  ) async {
    final linked = await harness.createMap('Launch plan');
    final free = await harness.createMap('Free plan');
    final project = FakeMapProject(
      projectId: 'p9',
      projectName: 'Launch',
      linkedMaps: {linked.id},
    );
    final opened = <String>[];
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: harness.library(),
        ownerId: kMindMapsTestAccountA,
        stringsResolver: resolveMindMapsStrings,
        project: project,
        onOpenProject: opened.add,
      ),
    );
    expect(
      find.byKey(ValueKey('mind-map-linked-${linked.id}')),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey('mind-map-linked-${free.id}')), findsNothing);
    await tester.tap(find.byKey(ValueKey('mind-map-menu-${linked.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Open the project'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('mind-map-project-${linked.id}')));
    await tester.pumpAndSettle();
    expect(opened, ['p9']);
    await tester.tap(find.byKey(ValueKey('mind-map-menu-${free.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Turn into a project'), findsOneWidget);
  });

  testWidgets('without a way to projects the card has no project entry', (
    tester,
  ) async {
    final map = await harness.createMap('Plan');
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: harness.library(),
        ownerId: kMindMapsTestAccountA,
        stringsResolver: resolveMindMapsStrings,
      ),
    );
    await tester.tap(find.byKey(ValueKey('mind-map-menu-${map.id}')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('mind-map-project-${map.id}')), findsNothing);
  });

  testWidgets('a map opened from a project goes back to it with its place', (
    tester,
  ) async {
    final map = await harness.createMap('Launch plan');
    final project = FakeMapProject(projectId: 'p9', projectName: 'Launch');
    final back = <(String, double)>[];
    await pumpMapsApp(
      tester,
      MapLibraryScreen(
        cubit: harness.library(),
        ownerId: kMindMapsTestAccountA,
        stringsResolver: resolveMindMapsStrings,
        project: project,
        onOpenProject: (_) {},
        onReturnToProject: (id, scroll) => back.add((id, scroll)),
        openLatest: OpenLatestMapRequest(
          mapId: map.id,
          fromProjectId: 'p9',
          fromScroll: 240,
        ),
      ),
    );
    expect(find.byKey(kMindMapEditorKey), findsOneWidget);
    expect(find.byKey(kMindMapLinkedStripKey), findsOneWidget);
    await tester.tap(find.byKey(kMindMapBackKey));
    await tester.pumpAndSettle();
    expect(back, [('p9', 240.0)]);
  });
}
