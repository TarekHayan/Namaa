import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_editor_history.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_settings_commands.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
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
  late String otherMapId;
  late String nodeId;

  Future<dynamic> read([String? id]) async => (await repo.readGraph(
    ownerId: kMindMapsTestAccountA,
    mapId: id ?? mapId,
  )).valueOrNull!;

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 41),
    );
    session = MindMapsTestSession();
    final ids = MindMapsTestIds();
    final clock = MindMapsTestClock();
    repo = DriftMapRepository(database: db, codec: const MapPayloadCodec());
    final maps = MapCommands(
      repository: repo,
      session: session,
      nextId: ids.nextOperationId,
      nowUtc: clock.nextVersion,
    );
    mapId = (await maps.createMap(title: 'One')).valueOrNull!.id;
    otherMapId = (await maps.createMap(title: 'Two')).valueOrNull!.id;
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
    final center = (await read()).map.centralNodeId as String;
    nodeId = (await graph.addNode(
      mapId: mapId,
      kind: MindMapNodeKind.branch,
      title: 'A',
      parentId: center,
    )).valueOrNull!.nodes.single.after.id;
  });
  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  Future<MapNodeShape?> shapeOf() async =>
      ((await read()).nodes as List<MindMapNode>)
          .singleWhere((n) => n.id == nodeId)
          .appearance
          .shape;

  Future<int> pending() async =>
      (await db.rawScalar('SELECT count(*) FROM pending_changes')) as int;

  test('a new node follows its level (no shape saved)', () async {
    expect(await shapeOf(), isNull);
  });

  test('choosing and resetting a shape is one local queued batch', () async {
    final before = await pending();
    final edit = (await graph.setNodeShape(
      mapId: mapId,
      nodeId: nodeId,
      shape: MapNodeShape.hexagon,
    )).valueOrNull!;
    expect(edit.nodes, hasLength(1));
    expect(edit.maps, isEmpty);
    expect(await shapeOf(), MapNodeShape.hexagon);
    expect(await pending(), before + 1);
    expect(
      (await graph.resetNodeShape(mapId: mapId, nodeId: nodeId)).failureOrNull,
      isNull,
    );
    expect(await shapeOf(), isNull);
    expect(await pending(), before + 2);
  });

  test('a shape change keeps colors, icon, sizes and the node link', () async {
    final old = ((await read()).nodes as List<MindMapNode>).singleWhere(
      (n) => n.id == nodeId,
    );
    await graph.setNodeShape(
      mapId: mapId,
      nodeId: nodeId,
      shape: MapNodeShape.square,
    );
    final now = ((await read()).nodes as List<MindMapNode>).singleWhere(
      (n) => n.id == nodeId,
    );
    expect(now.appearance.argb, old.appearance.argb);
    expect(now.appearance.icon, old.appearance.icon);
    expect(now.appearance.nodeSize, old.appearance.nodeSize);
    expect(now.taskId, old.taskId);
  });

  test('a missing node is rejected', () async {
    expect(
      (await graph.setNodeShape(
        mapId: mapId,
        nodeId: 'nope',
        shape: MapNodeShape.pill,
      )).failureOrNull,
      isNotNull,
    );
  });

  test('line style defaults to curved and saves each style per map', () async {
    expect((await read()).map.settings.lineStyle, MapLineStyle.curved);
    for (final style in MapLineStyle.values) {
      final before = await pending();
      final edit = (await settings.setLineStyle(
        mapId: mapId,
        lineStyle: style,
      )).valueOrNull!;
      expect(edit.maps, hasLength(1));
      expect((await read()).map.settings.lineStyle, style);
      expect(
        (await read(otherMapId)).map.settings.lineStyle,
        MapLineStyle.curved,
      );
      expect(await pending(), before + 1);
    }
  });

  test('line style keeps the other settings and survives a layout', () async {
    await settings.saveSettings(
      mapId: mapId,
      settings: const MindMapSettings(spacing: 200),
    );
    await settings.setLineStyle(mapId: mapId, lineStyle: MapLineStyle.elbow);
    var s = (await read()).map.settings as MindMapSettings;
    expect(s.spacing, 200);
    await settings.applyLayout(
      mapId: mapId,
      layout: MapLayout.tree,
      rtl: false,
    );
    s = (await read()).map.settings as MindMapSettings;
    expect(s.layout, MapLayout.tree);
    expect(s.lineStyle, MapLineStyle.elbow);
  });

  test('line style survives a reopened repository', () async {
    await settings.setLineStyle(mapId: mapId, lineStyle: MapLineStyle.straight);
    final reopened = DriftMapRepository(
      database: db,
      codec: const MapPayloadCodec(),
    );
    final g = (await reopened.readGraph(
      ownerId: kMindMapsTestAccountA,
      mapId: mapId,
    )).valueOrNull!;
    expect(g.map.settings.lineStyle, MapLineStyle.straight);
  });

  test('undo and redo shape change, reset and line style', () async {
    history.record(
      (await graph.setNodeShape(
        mapId: mapId,
        nodeId: nodeId,
        shape: MapNodeShape.circle,
      )).valueOrNull!,
    );
    history.record(
      (await graph.resetNodeShape(mapId: mapId, nodeId: nodeId)).valueOrNull!,
    );
    history.record(
      (await settings.setLineStyle(
        mapId: mapId,
        lineStyle: MapLineStyle.elbow,
      )).valueOrNull!,
    );
    expect((await history.undo()).failureOrNull, isNull);
    expect((await read()).map.settings.lineStyle, MapLineStyle.curved);
    expect((await history.undo()).failureOrNull, isNull);
    expect(await shapeOf(), MapNodeShape.circle);
    expect((await history.undo()).failureOrNull, isNull);
    expect(await shapeOf(), isNull);
    expect((await history.redo()).failureOrNull, isNull);
    expect(await shapeOf(), MapNodeShape.circle);
    expect((await history.redo()).failureOrNull, isNull);
    expect(await shapeOf(), isNull);
    expect((await history.redo()).failureOrNull, isNull);
    expect((await read()).map.settings.lineStyle, MapLineStyle.elbow);
  });
}
