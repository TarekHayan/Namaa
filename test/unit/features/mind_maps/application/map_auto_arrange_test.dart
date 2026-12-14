import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/mind_maps/application/map_auto_arrange.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_editor_history.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_settings_commands.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/mind_maps_test_support.dart';

void main() {
  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late MindMapsTestSession session;
  late DriftMapRepository repo;
  late MapGraphCommands graph;
  late MapSettingsCommands settings;
  late MapEditorHistory history;
  late String mapId;
  late String center;
  const MapAutoArrange arrange = (rtl: false, sizeOf: null);

  Future<MapGraph> read() async => (await repo.readGraph(
    ownerId: kMindMapsTestAccountA,
    mapId: mapId,
  )).valueOrNull!;

  Future<Map<String, (double, double)>> positions() async => {
    for (final n in (await read()).nodes)
      if (!n.isDeleted) n.id: (n.x, n.y),
  };

  /// What the map's current layout puts each live idea at.
  Future<Map<String, (double, double)>> arranged() async {
    final g = await read();
    final placed = MapLayoutEngine.place(
      g,
      layout: g.map.settings.layout,
      spacing: g.map.settings.spacing,
    );
    return {for (final e in placed.entries) e.key: (e.value.x, e.value.y)};
  }

  /// A manual drag, recorded like the editor records it.
  Future<void> drag(String id, double x, double y) async {
    history.record(
      (await graph.editNode(mapId: mapId, nodeId: id, x: x, y: y)).valueOrNull!,
    );
  }

  Future<String> add(
    String title, {
    String? parent,
    MapAutoArrange? withArrange,
    double x = 0,
    double y = 0,
  }) async {
    final edit = (await graph.addNode(
      mapId: mapId,
      kind: MindMapNodeKind.branch,
      title: title,
      parentId: parent ?? center,
      x: x,
      y: y,
      arrange: withArrange,
    )).valueOrNull!;
    history.record(edit);
    return edit.nodes.first.after.id;
  }

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 61),
    );
    session = MindMapsTestSession();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    repo = DriftMapRepository(database: db, codec: const MapPayloadCodec());
    mapId = (await MapCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    ).createMap(title: 'One')).valueOrNull!.id;
    graph = MapGraphCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    settings = MapSettingsCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    history = MapEditorHistory(
      repository: repo,
      session: session,
      ownerId: kMindMapsTestAccountA,
      mapId: mapId,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    center = (await read()).map.centralNodeId;
  });
  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  test('a new map arranges itself by default', () async {
    expect((await read()).map.settings.autoArrange, isTrue);
  });

  test('adding an idea arranges the whole map in its current layout', () async {
    final a = await add('A', x: 700, y: 700);
    final b = await add('B', x: 10, y: 10, withArrange: arrange);
    final placed = await positions();
    expect(placed, await arranged());
    expect(placed[b], isNot((10.0, 10.0)), reason: 'the new idea is placed');
    expect(placed[a], isNot((700.0, 700.0)), reason: 'the others moved');
  });

  test(
    'the new idea stays first in the edit so the editor selects it',
    () async {
      await add('A');
      final edit = (await graph.addNode(
        mapId: mapId,
        kind: MindMapNodeKind.branch,
        title: 'B',
        parentId: center,
        arrange: arrange,
      )).valueOrNull!;
      expect(edit.nodes.first.before, isNull);
      expect(edit.nodes.first.after.title, 'B');
      expect(edit.nodes.length, greaterThan(1));
    },
  );

  test('with auto-arrange off an add keeps every position', () async {
    final a = await add('A', x: 700, y: 700);
    expect(
      (await settings.setAutoArrange(
        mapId: mapId,
        autoArrange: false,
      )).failureOrNull,
      isNull,
    );
    expect((await read()).map.settings.autoArrange, isFalse);
    final b = await add('B', x: 10, y: 20, withArrange: arrange);
    final placed = await positions();
    expect(placed[a], (700.0, 700.0));
    expect(placed[b], (10.0, 20.0));
  });

  test(
    'turning it on or off only saves the choice and moves nothing',
    () async {
      await add('A', x: 700, y: 700);
      final before = await positions();
      await settings.setAutoArrange(mapId: mapId, autoArrange: false);
      await settings.setAutoArrange(mapId: mapId, autoArrange: true);
      expect(await positions(), before);
      expect((await read()).map.settings.autoArrange, isTrue);
    },
  );

  test('without a screen context nothing is arranged', () async {
    final a = await add('A', x: 700, y: 700);
    await add('B', x: 5, y: 5);
    expect((await positions())[a], (700.0, 700.0));
  });

  test('free arrangement never moves anything', () async {
    await settings.applyLayout(
      mapId: mapId,
      layout: MapLayout.freeform,
      rtl: false,
    );
    final a = await add('A', x: 700, y: 700, withArrange: arrange);
    final b = await add('B', x: 5, y: 5, withArrange: arrange);
    final placed = await positions();
    expect(placed[a], (700.0, 700.0));
    expect(placed[b], (5.0, 5.0));
  });

  test('deleting an idea arranges the rest again', () async {
    final a = await add('A', withArrange: arrange);
    final b = await add('B', withArrange: arrange);
    await add('C', withArrange: arrange);
    // A manual drag lasts until the next add or delete.
    await drag(b, 900, 900);
    expect((await positions())[b], (900.0, 900.0));
    final deleted = (await graph.deleteNode(
      mapId: mapId,
      nodeId: a,
      confirmed: true,
      arrange: arrange,
    )).valueOrNull!;
    history.record(deleted);
    final placed = await positions();
    expect(placed.containsKey(a), isFalse);
    expect(placed, await arranged());
    expect(placed[b], isNot((900.0, 900.0)));
  });

  test('changing the parent arranges the map again', () async {
    final a = await add('A', withArrange: arrange);
    final b = await add('B', withArrange: arrange);
    final c = await add('C', parent: a, withArrange: arrange);
    await drag(c, 900, 900);
    final moved = (await graph.setParent(
      mapId: mapId,
      childId: c,
      parentId: b,
      arrange: arrange,
    )).valueOrNull!;
    history.record(moved);
    expect(await positions(), await arranged());
  });

  test('undo of an add puts every idea back where it was', () async {
    final a = await add('A', withArrange: arrange);
    await drag(a, 320, -140);
    final before = await positions();
    final b = await add('B', withArrange: arrange);
    expect(await positions(), isNot(before));
    expect((await history.undo()).failureOrNull, isNull);
    final restored = await positions();
    expect(restored.containsKey(b), isFalse);
    expect(restored, before);
    expect((await history.redo()).failureOrNull, isNull);
    expect(await positions(), await arranged());
  });

  test(
    'undo of a delete restores the deleted idea and every position',
    () async {
      final a = await add('A', withArrange: arrange);
      await add('B', withArrange: arrange);
      await drag(a, 320, -140);
      final before = await positions();
      final deleted = (await graph.deleteNode(
        mapId: mapId,
        nodeId: a,
        confirmed: true,
        arrange: arrange,
      )).valueOrNull!;
      history.record(deleted);
      expect((await history.undo()).failureOrNull, isNull);
      expect(await positions(), before);
    },
  );

  Future<void> setFlag(bool value, {MapAutoArrange? withArrange}) async {
    history.record(
      (await settings.setAutoArrange(
        mapId: mapId,
        autoArrange: value,
        arrange: withArrange,
      )).valueOrNull!,
    );
  }

  test('turning it on arranges at once and one undo reverts both', () async {
    final a = await add('A', withArrange: arrange);
    await add('B', withArrange: arrange);
    await setFlag(false);
    await drag(a, 320, -140);
    final before = await positions();
    await setFlag(true, withArrange: arrange);
    expect((await read()).map.settings.autoArrange, isTrue);
    expect(await positions(), await arranged());
    expect(await positions(), isNot(before));
    expect((await history.undo()).failureOrNull, isNull);
    expect((await read()).map.settings.autoArrange, isFalse);
    expect(await positions(), before);
  });

  test('turning it off keeps every position', () async {
    await add('A', withArrange: arrange);
    final before = await positions();
    await setFlag(false, withArrange: arrange);
    expect((await read()).map.settings.autoArrange, isFalse);
    expect(await positions(), before);
  });

  test(
    'ideas that only move get the same version ids whatever their stored order',
    () async {
      await add('A', x: 700, y: 700);
      await add('B', x: -500, y: 400);
      await add('C', x: 30, y: -800);
      final g = await read();
      Map<String, String> revisions(List<MindMapNode> order) {
        var counter = 0;
        final edit = autoArranged(
          MapGraph(
            map: g.map,
            nodes: order,
            parentSlots: g.parentSlots,
            sideLinks: g.sideLinks,
          ),
          GraphEdit(ownerId: g.map.ownerId, mapId: g.map.id),
          arrange: arrange,
          nextId: () => 'revision-${counter++}',
          now: DateTime.utc(2026, 12, 14, 12),
        );
        return {for (final d in edit.nodes) d.after.id: d.after.revisionId};
      }

      final forward = revisions(g.nodes);
      expect(forward, isNotEmpty);
      expect(revisions(g.nodes.reversed.toList()), forward);
    },
  );
}
