import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

import '../../../../support/mind_maps_test_support.dart';

void main() {
  const codec = MapPayloadCodec();
  final created = DateTime.utc(2026, 10, 18, 9);
  final updated = created.add(const Duration(minutes: 2));
  const connectionStyle = MapConnectionAppearance(
    argb: 0xff123456,
    width: 3.5,
    pattern: MapLinePattern.dashed,
  );
  const nodeStyle = MapNodeAppearance(
    argb: 0xffabcdef,
    icon: 'star',
    shape: MapNodeShape.hexagon,
    nodeSize: MapSize.large,
    textSize: MapSize.small,
  );

  test('map settings, identity and tombstone survive independent payload', () {
    final map = MindMap(
      ownerId: kMindMapsTestAccountA,
      id: kMindMapsTestMapId,
      title: '  Planning  ',
      description: 'A description',
      centralNodeId: kMindMapsTestNodeId,
      settings: const MindMapSettings(
        layout: MapLayout.freeform,
        backgroundArgb: 0xff112233,
        backgroundPattern: MapCanvasPattern.grid,
        defaultNode: nodeStyle,
        defaultConnection: connectionStyle,
        spacing: 180,
      ),
      revisionId: 'revision-map',
      createdAt: created,
      updatedAt: updated,
      deletedAt: updated,
    );
    final restored = codec.decodeMap(codec.encodeMap(map));
    expect(restored.ownerId, map.ownerId);
    expect(restored.id, map.id);
    expect(restored.title, 'Planning');
    expect(restored.centralNodeId, map.centralNodeId);
    expect(restored.settings.layout, MapLayout.freeform);
    expect(restored.settings.backgroundPattern, MapCanvasPattern.grid);
    expect(restored.settings.defaultNode.shape, MapNodeShape.hexagon);
    // The map-level color and the link look are still stored and read, even
    // though nothing draws them any more.
    expect(restored.settings.defaultNode.argb, nodeStyle.argb);
    expect(restored.settings.defaultConnection.width, 3.5);
    expect(restored.settings.defaultConnection.pattern, MapLinePattern.dashed);
    expect(restored.settings.spacing, 180);
    expect(restored.revisionId, 'revision-map');
    expect(restored.deletedAt, updated);
  });

  test('older map payloads use original canvas and connection styles', () {
    final map = MindMap(
      ownerId: kMindMapsTestAccountA,
      id: kMindMapsTestMapId,
      title: 'Old map',
      centralNodeId: kMindMapsTestNodeId,
      revisionId: 'old-revision',
      createdAt: created,
      updatedAt: updated,
    );
    final payload = jsonDecode(codec.encodeMap(map)) as Map<String, dynamic>;
    final settings = payload['settings'] as Map<String, dynamic>;
    settings.remove('backgroundPattern');
    (settings['defaultConnection'] as Map<String, dynamic>).remove('pattern');

    final restored = codec.decodeMap(jsonEncode(payload));
    expect(restored.settings.backgroundPattern, MapCanvasPattern.theme);
    expect(restored.settings.defaultConnection.pattern, MapLinePattern.solid);
  });

  test('node status, appearance and Task reference survive payload', () {
    final node = MindMapNode(
      ownerId: kMindMapsTestAccountA,
      mapId: kMindMapsTestMapId,
      id: kMindMapsTestNodeId,
      kind: MindMapNodeKind.task,
      title: 'Linked task',
      x: 12.5,
      y: -8.25,
      status: MindMapNodeStatus.inProgress,
      statusChangedAt: updated,
      priority: MindMapNodePriority.high,
      appearance: nodeStyle,
      taskId: kMindMapsTestTaskId,
      revisionId: 'revision-node',
      createdAt: created,
      updatedAt: updated,
    );
    final restored = codec.decodeNode(codec.encodeNode(node));
    expect(restored.ownerId, node.ownerId);
    expect(restored.mapId, node.mapId);
    expect(restored.id, node.id);
    expect(restored.x, 12.5);
    expect(restored.y, -8.25);
    expect(restored.status, MindMapNodeStatus.inProgress);
    expect(restored.statusChangedAt, updated);
    expect(restored.priority, MindMapNodePriority.high);
    expect(restored.appearance.argb, nodeStyle.argb);
    expect(restored.taskId, kMindMapsTestTaskId);
    expect(restored.revisionId, 'revision-node');
  });

  test('a step link survives the payload, and a missing key reads as null', () {
    final node = MindMapNode(
      ownerId: kMindMapsTestAccountA,
      mapId: kMindMapsTestMapId,
      id: kMindMapsTestNodeId,
      kind: MindMapNodeKind.mainIdea,
      title: 'Draft',
      x: 1,
      y: 2,
      stepId: 'step-1',
      revisionId: 'revision-node',
      createdAt: created,
      updatedAt: updated,
    );
    final payload = codec.encodeNode(node);
    expect(jsonDecode(payload)['stepId'], 'step-1');
    final restored = codec.decodeNode(payload);
    expect(restored.stepId, 'step-1');
    expect(restored.taskId, isNull);
    // An older payload (and an older client's) has no stepId.
    final old = jsonDecode(payload) as Map<String, dynamic>..remove('stepId');
    expect(codec.decodeNode(jsonEncode(old)).stepId, isNull);
  });

  test(
    'parent and side relationships preserve stable identities and style',
    () {
      final ids = MindMapsTestIds();
      final child = ids.nextNodeId();
      final parentId = ids.nextNodeId();
      final slot = ParentSlot(
        ownerId: kMindMapsTestAccountA,
        mapId: kMindMapsTestMapId,
        childNodeId: child,
        parentNodeId: parentId,
        appearance: connectionStyle,
        revisionId: 'revision-slot',
        updatedAt: updated,
        deletedAt: updated,
      );
      final restoredSlot = codec.decodeParentSlot(codec.encodeParentSlot(slot));
      expect(restoredSlot.id, 'parent:$child');
      expect(restoredSlot.parentNodeId, parentId);
      expect(restoredSlot.appearance.width, 3.5);
      expect(restoredSlot.deletedAt, updated);

      final link = SideLink(
        ownerId: kMindMapsTestAccountA,
        mapId: kMindMapsTestMapId,
        firstNodeId: parentId,
        secondNodeId: child,
        appearance: connectionStyle,
        revisionId: 'revision-side',
        updatedAt: updated,
      );
      final restoredLink = codec.decodeSideLink(codec.encodeSideLink(link));
      expect(
        restoredLink.firstNodeId.compareTo(restoredLink.secondNodeId),
        lessThan(0),
      );
      expect(restoredLink.id, link.id);
      expect(restoredLink.appearance.argb, connectionStyle.argb);
      expect(restoredLink.revisionId, 'revision-side');
    },
  );

  test(
    'rejects invalid owner, blank title, self-link and malformed payload',
    () {
      expect(
        () => MindMap(
          ownerId: '',
          id: kMindMapsTestMapId,
          title: 'Name',
          centralNodeId: kMindMapsTestNodeId,
          revisionId: 'r',
          createdAt: created,
          updatedAt: updated,
        ),
        throwsArgumentError,
      );
      expect(
        () => MindMapNode(
          ownerId: kMindMapsTestAccountA,
          mapId: kMindMapsTestMapId,
          id: kMindMapsTestNodeId,
          kind: MindMapNodeKind.note,
          title: '  ',
          x: 0,
          y: 0,
          revisionId: 'r',
          createdAt: created,
          updatedAt: updated,
        ),
        throwsArgumentError,
      );
      expect(
        () => SideLink(
          ownerId: kMindMapsTestAccountA,
          mapId: kMindMapsTestMapId,
          firstNodeId: kMindMapsTestNodeId,
          secondNodeId: kMindMapsTestNodeId,
          revisionId: 'r',
          updatedAt: updated,
        ),
        throwsArgumentError,
      );
      expect(() => codec.decodeNode('{}'), throwsFormatException);
    },
  );

  group('Phase 7d: line style and node shape mode', () {
    MindMapNode nodeWith(MapNodeAppearance appearance) => MindMapNode(
      ownerId: kMindMapsTestAccountA,
      mapId: kMindMapsTestMapId,
      id: kMindMapsTestNodeId,
      kind: MindMapNodeKind.note,
      title: 'Idea',
      x: 0,
      y: 0,
      appearance: appearance,
      revisionId: 'r',
      createdAt: created,
      updatedAt: updated,
    );

    Map<String, dynamic> nodeAppearanceJson(MindMapNode node) =>
        (jsonDecode(codec.encodeNode(node))
                as Map<String, dynamic>)['appearance']
            as Map<String, dynamic>;

    MindMap mapWith(MindMapSettings settings) => MindMap(
      ownerId: kMindMapsTestAccountA,
      id: kMindMapsTestMapId,
      title: 'Map',
      centralNodeId: kMindMapsTestNodeId,
      settings: settings,
      revisionId: 'r',
      createdAt: created,
      updatedAt: updated,
    );

    test('every line style round-trips and old maps default to curved', () {
      for (final style in MapLineStyle.values) {
        final restored = codec.decodeMap(
          codec.encodeMap(mapWith(MindMapSettings(lineStyle: style))),
        );
        expect(restored.settings.lineStyle, style);
      }
      final payload =
          jsonDecode(codec.encodeMap(mapWith(const MindMapSettings())))
              as Map<String, dynamic>;
      (payload['settings'] as Map<String, dynamic>).remove('lineStyle');
      expect(
        codec.decodeMap(jsonEncode(payload)).settings.lineStyle,
        MapLineStyle.curved,
      );
      (payload['settings'] as Map<String, dynamic>)['lineStyle'] = 'zigzag';
      expect(
        codec.decodeMap(jsonEncode(payload)).settings.lineStyle,
        MapLineStyle.curved,
      );
    });

    test('auto-arrange round-trips, and a map with no stored value is on', () {
      for (final value in [true, false]) {
        final restored = codec.decodeMap(
          codec.encodeMap(mapWith(MindMapSettings(autoArrange: value))),
        );
        expect(restored.settings.autoArrange, value);
      }
      const defaults = MindMapSettings();
      expect(defaults.autoArrange, isTrue);
      final payload =
          jsonDecode(codec.encodeMap(mapWith(const MindMapSettings())))
              as Map<String, dynamic>;
      final settings = payload['settings'] as Map<String, dynamic>;
      expect(settings['autoArrange'], isTrue);
      settings.remove('autoArrange');
      expect(codec.decodeMap(jsonEncode(payload)).settings.autoArrange, isTrue);
    });

    test('a node following its level round-trips as null shape', () {
      final node = nodeWith(const MapNodeAppearance());
      expect(node.appearance.shape, isNull);
      expect(codec.decodeNode(codec.encodeNode(node)).appearance.shape, isNull);
      final json = nodeAppearanceJson(node);
      expect(json['shapeFollowsLevel'], true);
      expect(json['shape'], 'roundedRectangle');
    });

    test('a chosen shape, including rounded and square, round-trips', () {
      for (final shape in MapNodeShape.values) {
        final node = nodeWith(MapNodeAppearance(shape: shape));
        expect(
          codec.decodeNode(codec.encodeNode(node)).appearance.shape,
          shape,
        );
        expect(nodeAppearanceJson(node)['shapeFollowsLevel'], false);
      }
      expect(MapNodeShape.values.last, MapNodeShape.square);
    });

    test('old node payloads without the new key map by saved shape', () {
      Map<String, dynamic> old(String shape) {
        final payload =
            jsonDecode(codec.encodeNode(nodeWith(const MapNodeAppearance())))
                as Map<String, dynamic>;
        final appearance = payload['appearance'] as Map<String, dynamic>
          ..remove('shapeFollowsLevel')
          ..['shape'] = shape;
        expect(appearance.containsKey('shapeFollowsLevel'), isFalse);
        return payload;
      }

      MapNodeShape? decode(String shape) =>
          codec.decodeNode(jsonEncode(old(shape))).appearance.shape;
      expect(decode('roundedRectangle'), isNull);
      expect(decode('pill'), MapNodeShape.pill);
      expect(decode('glass'), MapNodeShape.glass);
      expect(decode('hexagon'), MapNodeShape.hexagon);
      expect(decode('rectangle'), MapNodeShape.rectangle);
    });

    test('an unknown shape name decodes to follows-level, not a throw', () {
      final payload =
          jsonDecode(codec.encodeNode(nodeWith(const MapNodeAppearance())))
              as Map<String, dynamic>;
      (payload['appearance'] as Map<String, dynamic>)
        ..['shape'] = 'star'
        ..['shapeFollowsLevel'] = false;
      expect(codec.decodeNode(jsonEncode(payload)).appearance.shape, isNull);
    });
  });
}
