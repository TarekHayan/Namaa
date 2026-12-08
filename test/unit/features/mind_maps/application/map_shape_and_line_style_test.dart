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
    await graph.addNode(
      mapId: mapId,
      kind: MindMapNodeKind.branch,
      title: 'A',
      parentId: center,
    );
  });
  tearDown(() async {
    await session.dispose();
    await db.close();
    temp.dispose();
  });

  Future<int> pending() async =>
      (await db.rawScalar('SELECT count(*) FROM pending_changes')) as int;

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

  test('undo and redo the line style', () async {
    history.record(
      (await settings.setLineStyle(
        mapId: mapId,
        lineStyle: MapLineStyle.elbow,
      )).valueOrNull!,
    );
    expect((await history.undo()).failureOrNull, isNull);
    expect((await read()).map.settings.lineStyle, MapLineStyle.curved);
    expect((await history.redo()).failureOrNull, isNull);
    expect((await read()).map.settings.lineStyle, MapLineStyle.elbow);
  });
}
