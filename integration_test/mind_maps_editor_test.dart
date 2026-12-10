import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_editor_history.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_settings_commands.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_node_view.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_sticky_border.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';

import '../test/support/foundation_test_support.dart';
import '../test/support/mind_maps_test_support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('offline graph edits, detach, delete and undo survive restart', (
    tester,
  ) async {
    final temp = TemporaryDatabasePath();
    final path = temp.allocate();
    final key = List<int>.generate(32, (i) => 0xa0 + i);
    var db = await FoundationDatabase.openEncrypted(path: path, key: key);
    DriftMapRepository store() =>
        DriftMapRepository(database: db, codec: const MapPayloadCodec());
    var repo = store();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    const session = TasksPreviewSession();
    final map = (await MapCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    ).createMap(title: 'Project')).valueOrNull!;
    final commands = MapGraphCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    final history = MapEditorHistory(
      repository: repo,
      session: session,
      ownerId: kTasksPreviewAccountId,
      mapId: map.id,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    addTearDown(() async {
      await db.close();
      temp.dispose();
    });
    Future<String> add(
      String title,
      MindMapNodeKind kind, [
      String? parent,
    ]) async => (await commands.addNode(
      mapId: map.id,
      kind: kind,
      title: title,
      parentId: parent,
    )).valueOrNull!.nodes.single.after.id;
    final a = await add('A', MindMapNodeKind.mainIdea, map.centralNodeId);
    final b = await add('B', MindMapNodeKind.branch, a);
    final c = await add('C', MindMapNodeKind.note, b);
    final d = await add('D', MindMapNodeKind.mainIdea, map.centralNodeId);
    final e = await add('E', MindMapNodeKind.branch, a);
    expect(
      (await commands.setParent(
        mapId: map.id,
        childId: e,
        parentId: b,
      )).failureOrNull,
      isNull,
    );
    history.record(
      (await commands.setParent(
        mapId: map.id,
        childId: b,
        parentId: d,
      )).valueOrNull!,
    );
    expect(
      (await commands.setParent(
        mapId: map.id,
        childId: d,
        parentId: c,
      )).failureOrNull,
      isNotNull,
    );
    history.record(
      (await commands.setParent(
        mapId: map.id,
        childId: b,
        parentId: null,
      )).valueOrNull!,
    );
    expect((await history.undo()).failureOrNull, isNull);
    expect((await history.redo()).failureOrNull, isNull);
    expect((await history.undo()).failureOrNull, isNull);
    history.record(
      (await commands.setSideLink(
        mapId: map.id,
        firstId: a,
        secondId: c,
        connected: true,
      )).valueOrNull!,
    );
    history.record(
      (await commands.editNode(
        mapId: map.id,
        nodeId: c,
        x: 230,
        y: -40,
        status: MindMapNodeStatus.completed,
      )).valueOrNull!,
    );
    expect(
      (await commands.editNode(
        mapId: map.id,
        nodeId: a,
        status: MindMapNodeStatus.inProgress,
      )).failureOrNull,
      isNull,
    );
    history.record(
      (await commands.deleteNode(
        mapId: map.id,
        nodeId: d,
        confirmed: true,
      )).valueOrNull!,
    );
    expect((await history.undo()).failureOrNull, isNull);
    expect((await history.redo()).failureOrNull, isNull);
    await db.close();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    repo = store();
    final graph = (await repo.readGraph(
      ownerId: kTasksPreviewAccountId,
      mapId: map.id,
    )).valueOrNull!;
    expect(
      graph.nodes.map((node) => node.id),
      containsAll([map.centralNodeId, a, b, c, e]),
    );
    expect(graph.nodes.any((node) => node.id == d), false);
    expect(graph.parentSlots.any((slot) => slot.childNodeId == b), false);
    expect(
      graph.parentSlots
          .singleWhere((slot) => slot.childNodeId == c)
          .parentNodeId,
      b,
    );
    expect(
      graph.parentSlots
          .singleWhere((slot) => slot.childNodeId == e)
          .parentNodeId,
      b,
    );
    expect(graph.sideLinks.single.id, MindMapsTestIds.sideLinkId(a, c));
    final note = graph.nodes.singleWhere((node) => node.id == c);
    expect(
      (note.x, note.y, note.status),
      (230, -40, MindMapNodeStatus.completed),
    );
    expect(
      graph.nodes.singleWhere((node) => node.id == a).status,
      MindMapNodeStatus.inProgress,
    );
    expect(
      graph.nodes.singleWhere((node) => node.id == b).status,
      MindMapNodeStatus.notStarted,
    );
    expect(MapQueries.summary(graph).progressPercent, 20);
    expect(await db.rawScalar('SELECT count(*) FROM task_records'), 0);
    expect(await db.rawScalar('SELECT count(*) FROM xp_awards'), 0);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        supportedLocales: FoundationLocalizations.supportedLocales,
        home: MapEditorScreen(
          cubit: MapEditorCubit(
            repository: repo,
            commands: commands,
            history: history,
            session: session,
            ownerId: kTasksPreviewAccountId,
            mapId: map.id,
          ),
          stringsResolver: resolveMindMapsStrings,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(kMindMapCanvasKey), findsOneWidget);
    for (final id in [a, b, c, e]) {
      expect(find.byKey(ValueKey('mind-map-canvas-node-$id')), findsOneWidget);
    }
    expect(find.byKey(ValueKey('mind-map-canvas-node-$d')), findsNothing);
    expect(find.text('C'), findsOneWidget);
  });

  testWidgets('layouts, kind and level looks, line style and central look '
      'work in the editor and survive a restart', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final temp = TemporaryDatabasePath();
    final path = temp.allocate();
    final key = List<int>.generate(32, (i) => 0xb0 + i);
    var db = await FoundationDatabase.openEncrypted(path: path, key: key);
    DriftMapRepository store() =>
        DriftMapRepository(database: db, codec: const MapPayloadCodec());
    var repo = store();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    const session = TasksPreviewSession();
    final map = (await MapCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    ).createMap(title: 'Looks')).valueOrNull!;
    MapGraphCommands graphCommands() => MapGraphCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    final commands = graphCommands();
    Future<String> add(
      String title,
      MindMapNodeKind kind,
      String parent,
    ) async => (await commands.addNode(
      mapId: map.id,
      kind: kind,
      title: title,
      parentId: parent,
    )).valueOrNull!.nodes.single.after.id;
    final main = await add('Main', MindMapNodeKind.mainIdea, map.centralNodeId);
    final main2 = await add(
      'Other',
      MindMapNodeKind.mainIdea,
      map.centralNodeId,
    );
    final branch = await add('Branch', MindMapNodeKind.branch, main);
    final task = await add('Task', MindMapNodeKind.task, main);
    final note = await add('Note', MindMapNodeKind.note, main2);
    final redArgb = AppMapColors.stored[2];
    expect(
      (await commands.editNode(
        mapId: map.id,
        nodeId: map.centralNodeId,
        appearance: MapNodeAppearance(argb: redArgb),
      )).failureOrNull,
      isNull,
    );
    addTearDown(() async {
      await db.close();
      temp.dispose();
    });

    MapEditorCubit cubit() => MapEditorCubit(
      repository: repo,
      commands: graphCommands(),
      history: MapEditorHistory(
        repository: repo,
        session: session,
        ownerId: kTasksPreviewAccountId,
        mapId: map.id,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      settingsCommands: MapSettingsCommands(
        repository: repo,
        session: session,
        nextId: ids.nextOperationId,
        nowUtc: clock.nextVersion,
      ),
      session: session,
      ownerId: kTasksPreviewAccountId,
      mapId: map.id,
    );
    Future<void> mount() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
          supportedLocales: FoundationLocalizations.supportedLocales,
          home: MapEditorScreen(
            cubit: cubit(),
            stringsResolver: resolveMindMapsStrings,
          ),
        ),
      );
      await waitForCanvas(tester);
      await tester.pumpAndSettle();
    }

    Finder viewOf(String id) => find.descendant(
      of: find.byKey(ValueKey('mind-map-canvas-node-$id')),
      matching: find.byType(MapNodeView),
    );
    BoxDecoration decorationOf(String id) =>
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: viewOf(id),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    Future<Map<String, Offset>> positions() async {
      final graph = (await repo.readGraph(
        ownerId: kTasksPreviewAccountId,
        mapId: map.id,
      )).valueOrNull!;
      return {for (final n in graph.nodes) n.id: Offset(n.x, n.y)};
    }

    Future<Map<String, Offset>> arrange(String name) async {
      await tester.tap(find.byKey(kMindMapApplyLayoutKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('mind_map_arrange_$name')));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapArrangeMenuKey), findsNothing);
      return positions();
    }

    await mount();

    // Kind and level looks: shape follows the kind, size follows the level.
    final central = tester.getSize(viewOf(map.centralNodeId));
    expect(central.width, central.height, reason: 'the central idea is round');
    expect(central.width, inInclusiveRange(148, 214));
    final mainSize = tester.getSize(viewOf(main));
    expect(mainSize.width, inInclusiveRange(96, 180));
    expect(decorationOf(main).borderRadius, BorderRadius.circular(4));
    final branchSize = tester.getSize(viewOf(branch));
    expect(branchSize.width, inInclusiveRange(72, 150));
    expect(
      decorationOf(branch).borderRadius,
      BorderRadius.circular(branchSize.height / 2),
    );
    expect(decorationOf(task).borderRadius, BorderRadius.circular(12));
    expect(decorationOf(task).border, isNotNull);
    // A note is a sticky note (its own outline with a folded corner), not a
    // dashed rounded rectangle.
    final noteDecoration =
        tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: viewOf(note),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration
            as ShapeDecoration;
    expect(noteDecoration.shape, isA<MapStickyBorder>());
    for (final id in [note, task]) {
      expect(
        find.descendant(of: viewOf(id), matching: find.byType(AppDashedBorder)),
        findsNothing,
      );
    }
    // No idea shows an icon, the central one included.
    for (final id in [map.centralNodeId, main, main2, branch, task, note]) {
      expect(
        find.descendant(of: viewOf(id), matching: find.byType(Icon)),
        findsNothing,
        reason: id,
      );
    }
    // With no color chosen each kind draws its own: main idea blue, branch
    // purple, task green; the note is yellow.
    final palette = AppColors.of(tester.element(viewOf(main)));
    Color outlineOf(String id) =>
        (decorationOf(id).border! as Border).top.color;
    expect(outlineOf(main), palette.mapNodes[AppMapColors.blue]);
    expect(outlineOf(branch), palette.mapNodes[AppMapColors.purple]);
    expect(outlineOf(task), palette.mapNodes[AppMapColors.green]);
    expect(
      noteDecoration.color,
      Color.alphaBlend(
        palette.mapNodes[AppMapColors.yellow].withValues(
          alpha: AppMapSizes.noteFillShare,
        ),
        palette.surface,
      ),
    );
    // The central idea shows its chosen color, not the theme's default.
    final defaultCentral = decorationOf(main).color;
    expect(decorationOf(map.centralNodeId).color, isNot(defaultCentral));

    // Layouts: each arrangement places the map differently and by its rule.
    final tree = await arrange('tree');
    final horizontal = await arrange('horizontal');
    final vertical = await arrange('vertical');
    final radial = await arrange('radial');
    final sets = [tree, horizontal, vertical, radial];
    for (var i = 0; i < sets.length; i++) {
      for (var j = i + 1; j < sets.length; j++) {
        expect(sets[i], isNot(equals(sets[j])), reason: 'layouts $i and $j');
      }
    }
    expect(horizontal[branch]!.dx, greaterThan(horizontal[main]!.dx));
    expect(
      horizontal[main]!.dx,
      greaterThan(horizontal[map.centralNodeId]!.dx),
    );
    expect(vertical[branch]!.dy, greaterThan(vertical[main]!.dy));
    expect(vertical[main]!.dy, greaterThan(vertical[map.centralNodeId]!.dy));
    expect(tree[main]!.dy, greaterThan(tree[map.centralNodeId]!.dy));
    expect(
      (radial[main]! - radial[map.centralNodeId]!).distance,
      greaterThan(0),
    );

    // Auto-arrange is on by default and is switched off in the arrange menu.
    Future<MindMapSettings> savedSettings() async => (await repo.readGraph(
      ownerId: kTasksPreviewAccountId,
      mapId: map.id,
    )).valueOrNull!.map.settings;
    expect((await savedSettings()).autoArrange, isTrue);
    await tester.tap(find.byKey(kMindMapApplyLayoutKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(kMindMapAutoArrangeKey));
    await tester.pumpAndSettle();
    expect((await savedSettings()).autoArrange, isFalse);
    await tester.tap(find.byKey(kMindMapArrangeBarrierKey));
    await tester.pumpAndSettle();

    // Line style: curved by default, elbow chosen in the settings sheet.
    expect(
      (await repo.readGraph(
        ownerId: kTasksPreviewAccountId,
        mapId: map.id,
      )).valueOrNull!.map.settings.lineStyle,
      MapLineStyle.curved,
    );
    await tester.tap(find.byKey(kMindMapSettingsKey));
    await tester.pumpAndSettle();
    expect(find.byKey(kMapAppearanceSheetKey), findsOneWidget);
    for (final name in const ['curved', 'straight', 'elbow']) {
      expect(find.byKey(ValueKey('mind_map_line_shape_$name')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('mind_map_line_shape_elbow')));
    await tester.pumpAndSettle();
    expect(
      (await repo.readGraph(
        ownerId: kTasksPreviewAccountId,
        mapId: map.id,
      )).valueOrNull!.map.settings.lineStyle,
      MapLineStyle.elbow,
    );

    // Restart: line style, layout, positions and the central color persist.
    await tester.pumpWidget(const SizedBox.shrink());
    await db.close();
    db = await FoundationDatabase.openEncrypted(path: path, key: key);
    repo = store();
    final after = (await repo.readGraph(
      ownerId: kTasksPreviewAccountId,
      mapId: map.id,
    )).valueOrNull!;
    expect(after.map.settings.lineStyle, MapLineStyle.elbow);
    expect(after.map.settings.autoArrange, isFalse);
    expect(after.map.settings.layout, MapLayout.radial);
    expect(
      after.nodes.singleWhere((n) => n.id == map.centralNodeId).appearance.argb,
      redArgb,
    );
    expect({for (final n in after.nodes) n.id: Offset(n.x, n.y)}, radial);
    await mount();
    expect(find.byKey(kMindMapEdgesKey), findsOneWidget);
    for (final id in [main, main2, branch, task, note]) {
      expect(find.byKey(ValueKey('mind-map-canvas-node-$id')), findsOneWidget);
    }
    expect(
      decorationOf(map.centralNodeId).color,
      isNot(decorationOf(main).color),
    );
  });
}

/// A slow machine can settle before the reopened editor's first frame lands
/// (the graph loads asynchronously); poll up to 10 s before asserting.
Future<void> waitForCanvas(WidgetTester tester) async {
  for (var i = 0; i < 100; i++) {
    if (find.byKey(kMindMapCanvasKey).evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 100));
  }
}
