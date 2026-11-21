import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/map_drop_rules.dart';
import 'package:namma_project/features/mind_maps/application/map_keyboard_nav.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

void main() {
  final at = DateTime.utc(2026);
  MindMapNode node(String id) => MindMapNode(
    ownerId: 'o',
    mapId: 'm',
    id: id,
    kind: id == 'c' ? MindMapNodeKind.central : MindMapNodeKind.branch,
    title: id,
    x: 0,
    y: 0,
    revisionId: 'v',
    createdAt: at,
    updatedAt: at,
  );
  ParentSlot slot(String child, String parent) => ParentSlot(
    ownerId: 'o',
    mapId: 'm',
    childNodeId: child,
    parentNodeId: parent,
    revisionId: 'v',
    updatedAt: at,
  );

  // c -> a -> b, c -> d, and a visual link between b and d.
  final graph = MapGraph(
    map: MindMap(
      ownerId: 'o',
      id: 'm',
      title: 'Map',
      centralNodeId: 'c',
      revisionId: 'v',
      createdAt: at,
      updatedAt: at,
    ),
    nodes: [
      for (final id in ['c', 'a', 'b', 'd', 'e']) node(id),
    ],
    parentSlots: [slot('a', 'c'), slot('b', 'a'), slot('d', 'c')],
    sideLinks: [
      SideLink(
        ownerId: 'o',
        mapId: 'm',
        firstNodeId: 'b',
        secondNodeId: 'd',
        revisionId: 'v',
        updatedAt: at,
      ),
    ],
  );

  MapDropVerdict verdict(String dragged, String? target) =>
      MapDropRules.evaluate(graph, draggedId: dragged, targetId: target);

  group('drop rules', () {
    test('empty canvas and the idea itself only move it', () {
      expect(verdict('a', null), MapDropVerdict.none);
      expect(verdict('a', 'a'), MapDropVerdict.none);
    });

    test('its own parent is not a target', () {
      expect(verdict('a', 'c'), MapDropVerdict.none);
    });

    test('another idea is a valid parent, and so is the central idea', () {
      expect(verdict('b', 'd'), MapDropVerdict.invalidLinked);
      expect(verdict('e', 'a'), MapDropVerdict.valid);
      expect(verdict('b', 'c'), MapDropVerdict.valid);
    });

    test('a descendant is not a valid parent', () {
      expect(verdict('a', 'b'), MapDropVerdict.invalidBranch);
    });

    test('the central idea cannot be dropped under anything', () {
      expect(verdict('c', 'a'), MapDropVerdict.invalidCentral);
    });
  });

  group('keyboard navigation', () {
    const centers = {
      'a': MapPoint(0, 0),
      'right': MapPoint(200, 10),
      'left': MapPoint(-200, 0),
      'below': MapPoint(0, 150),
      'far': MapPoint(400, 0),
      'near-off-axis': MapPoint(120, 300),
    };

    String? go(String from, MapArrow arrow) =>
        MapKeyboardNav.nearest(centers: centers, from: from, arrow: arrow);

    test('picks the nearest idea in the direction', () {
      expect(go('a', MapArrow.right), 'right');
      expect(go('a', MapArrow.left), 'left');
      expect(go('a', MapArrow.down), 'below');
      expect(go('right', MapArrow.right), 'far');
    });

    test('an idea straight ahead beats a closer one off to the side', () {
      expect(go('a', MapArrow.down), 'below');
    });

    test('returns null when nothing lies that way', () {
      expect(go('a', MapArrow.up), isNull);
      expect(go('far', MapArrow.right), isNull);
      expect(
        MapKeyboardNav.nearest(
          centers: centers,
          from: 'missing',
          arrow: MapArrow.up,
        ),
        isNull,
      );
    });
  });
}
