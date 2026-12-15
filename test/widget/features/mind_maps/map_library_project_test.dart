import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/widgets/map_library_card.dart';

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

  for (final both in [true, false]) {
    testWidgets(
      'deleting a linked map asks which: ${both ? '«both» deletes the '
                'project too' : '«this map only» keeps the project'}',
      (tester) async {
        final linked = await harness.createMap('Launch plan');
        final project = FakeMapProject(
          projectId: 'p9',
          projectName: 'Launch',
          linkedMaps: {linked.id},
        );
        await pumpMapsApp(
          tester,
          MapLibraryScreen(
            cubit: harness.library(),
            ownerId: kMindMapsTestAccountA,
            stringsResolver: resolveMindMapsStrings,
            project: project,
            onOpenProject: (_) {},
          ),
        );
        await tester.tap(find.byKey(ValueKey('mind-map-menu-${linked.id}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('mind-map-delete-${linked.id}')));
        await tester.pumpAndSettle();
        expect(find.byKey(kMapLibraryDeleteMapOnlyKey), findsOneWidget);
        await tester.tap(
          find.byKey(
            both ? kMapLibraryConfirmDeleteKey : kMapLibraryDeleteMapOnlyKey,
          ),
        );
        await tester.pumpAndSettle();
        expect(project.deletedWithMap, both ? [linked.id] : isEmpty);
        expect(
          find.byKey(ValueKey('mind-map-menu-${linked.id}')),
          findsNothing,
        );
      },
    );
  }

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

  testWidgets(
    'a linked map shows its project\'s progress, a free map its own',
    (tester) async {
      final linked = await harness.createMap('Launch plan');
      final free = await harness.createMap('Free plan');
      final tasks = <String>{};
      for (final (mapId, done) in [
        (linked.id, true),
        (linked.id, false),
        (linked.id, false),
        (free.id, true),
        (free.id, false),
      ]) {
        final edit = (await harness.graph.addNode(
          mapId: mapId,
          kind: MindMapNodeKind.task,
          title: 'T',
          parentId: mapId == linked.id
              ? linked.centralNodeId
              : free.centralNodeId,
          status: done
              ? MindMapNodeStatus.completed
              : MindMapNodeStatus.notStarted,
        )).valueOrNull!;
        if (mapId == linked.id) tasks.add(edit.nodes.single.after.id);
      }
      // A branch of the linked map is not a task of the project.
      await harness.graph.addNode(
        mapId: linked.id,
        kind: MindMapNodeKind.branch,
        title: 'Branch',
        parentId: linked.centralNodeId,
        status: MindMapNodeStatus.completed,
      );
      final project = FakeMapProject(
        projectId: 'p9',
        projectName: 'Launch',
        linkedMaps: {linked.id},
        linkedTasks: {linked.id: tasks},
      );
      await pumpMapsApp(
        tester,
        MapLibraryScreen(
          cubit: harness.library(project: project),
          ownerId: kMindMapsTestAccountA,
          stringsResolver: resolveMindMapsStrings,
          project: project,
        ),
      );
      final linkedCard = find.byKey(ValueKey('mind-map-card-${linked.id}'));
      final freeCard = find.byKey(ValueKey('mind-map-card-${free.id}'));
      // One of the project's three tasks is done: 33%, whatever else is in the
      // map. The free map counts only its two tasks: 1 of 2 -> 50%.
      expect(
        find.descendant(of: linkedCard, matching: find.text('1 of 3')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppLinearProgress>(
              find.descendant(
                of: linkedCard,
                matching: find.byType(AppLinearProgress),
              ),
            )
            .progress,
        closeTo(0.33, 0.01),
      );
      expect(
        find.descendant(of: freeCard, matching: find.text('1 of 2')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppLinearProgress>(
              find.descendant(
                of: freeCard,
                matching: find.byType(AppLinearProgress),
              ),
            )
            .progress,
        closeTo(0.50, 0.01),
      );

      // Deleting the map of a project says that the project stays.
      await tester.tap(find.byKey(ValueKey('mind-map-menu-${linked.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind-map-delete-${linked.id}')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Delete it alone and the project keeps all its tasks',
        ),
        findsOneWidget,
      );
    },
  );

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
