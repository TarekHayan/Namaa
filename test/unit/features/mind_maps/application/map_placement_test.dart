import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/map_placement.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

void main() {
  final at = DateTime.utc(2026);
  const size = (width: 150.0, height: 44.0);

  MindMapNode node(String id, double x, double y, {bool central = false}) =>
      MindMapNode(
        ownerId: 'o',
        mapId: 'm',
        id: id,
        kind: central ? MindMapNodeKind.central : MindMapNodeKind.branch,
        title: id,
        x: x,
        y: y,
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

  MapGraph graphOf(
    Map<String, (double, double)> at0,
    List<(String, String)> parents,
  ) => MapGraph(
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
      for (final entry in at0.entries)
        node(
          entry.key,
          entry.value.$1,
          entry.value.$2,
          central: entry.key == 'c',
        ),
    ],
    parentSlots: [for (final p in parents) slot(p.$1, p.$2)],
    sideLinks: const [],
  );

  Map<String, MapBox> boxesOf(MapGraph graph) => {
    for (final n in graph.nodes)
      n.id: MapBox(n.x, n.y, size.width, size.height),
  };

  MapPoint place(
    MapGraph graph,
    String parent,
    MapLayout layout, {
    bool rtl = false,
    double spacing = 180,
  }) => MapPlacement.childSlot(
    graph: graph,
    boxes: boxesOf(graph),
    parentId: parent,
    layout: layout,
    spacing: spacing,
    size: size,
    rtl: rtl,
  );

  bool overlapsAny(MapGraph graph, MapPoint p) => boxesOf(graph).values.any(
    (box) => box.overlaps(
      MapBox(p.x, p.y, size.width, size.height),
      margin: MapPlacement.margin,
    ),
  );

  group('a new child sits beside its parent and overlaps nothing', () {
    final lone = graphOf({'c': (0, 0)}, const []);

    test('horizontal grows toward the reading side', () {
      final point = place(lone, 'c', MapLayout.horizontal);
      expect(point.x, greaterThanOrEqualTo(180));
      expect(point.y, 0);
      expect(overlapsAny(lone, point), isFalse);
    });

    test('horizontal mirrors in a right-to-left map', () {
      final point = place(lone, 'c', MapLayout.horizontal, rtl: true);
      expect(point.x, lessThanOrEqualTo(-180));
      expect(point.y, 0);
    });

    test('vertical and tree: vertical grows down, tree goes sideways', () {
      final down = place(lone, 'c', MapLayout.vertical);
      expect(down.y, greaterThan(0));
      expect(down.x, 0);
      final side = place(lone, 'c', MapLayout.tree);
      expect(side.x, greaterThan(0));
      final next = place(
        graphOf({'c': (0, 0), 'a': (180, 0)}, [('a', 'c')]),
        'c',
        MapLayout.tree,
      );
      expect(next.x, lessThan(0));
    });

    test('radial around the center takes the first free direction', () {
      final point = place(lone, 'c', MapLayout.radial);
      expect(point.x, greaterThan(0));
      final taken = graphOf({'c': (0, 0), 'a': (180, 0)}, [('a', 'c')]);
      final second = place(taken, 'c', MapLayout.radial);
      expect(second.x, lessThan(0));
      expect(overlapsAny(taken, second), isFalse);
    });

    test('radial from another idea grows away from the center', () {
      final graph = graphOf({'c': (0, 0), 'a': (0, 200)}, [('a', 'c')]);
      final point = place(graph, 'a', MapLayout.radial);
      expect(point.y, greaterThan(200));
      expect(point.x.abs(), lessThan(1));
    });

    test('a second child takes the next free slot', () {
      final graph = graphOf({'c': (0, 0), 'a': (180, 0)}, [('a', 'c')]);
      final point = place(graph, 'c', MapLayout.horizontal);
      expect(overlapsAny(graph, point), isFalse);
      expect(point.x, greaterThanOrEqualTo(180));
      expect(point.y, isNot(0));
    });

    test('a blocked slot moves out until it is free, for every layout', () {
      for (final layout in MapLayout.values) {
        final graph = graphOf({
          'c': (0, 0),
          for (var i = 0; i < 12; i++)
            'n$i': (200.0 * (i % 4 - 1), 70.0 * (i ~/ 4) - 60),
        }, const []);
        final point = place(graph, 'c', layout);
        expect(overlapsAny(graph, point), isFalse, reason: '$layout');
      }
    });

    test('no other idea is moved: only the new position is returned', () {
      final graph = graphOf({'c': (0, 0), 'a': (180, 0)}, [('a', 'c')]);
      final before = [for (final n in graph.nodes) (n.x, n.y)];
      place(graph, 'c', MapLayout.horizontal);
      expect([for (final n in graph.nodes) (n.x, n.y)], before);
    });
  });

  test('an unknown parent falls back to the origin', () {
    final graph = graphOf({'c': (0, 0)}, const []);
    expect(
      MapPlacement.childSlot(
        graph: graph,
        boxes: boxesOf(graph),
        parentId: 'missing',
        layout: MapLayout.horizontal,
        spacing: 180,
        size: size,
      ),
      const MapPoint(0, 0),
    );
  });
}
