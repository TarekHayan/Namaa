import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph.dart';
import 'package:namma_project/features/mind_maps/domain/map_level_look.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

void main() {
  final at = DateTime.utc(2026);
  MindMapNode node(
    String id, {
    MindMapNodeKind kind = MindMapNodeKind.branch,
    MapNodeShape? shape,
    String? taskId,
  }) => MindMapNode(
    ownerId: 'o',
    mapId: 'm',
    id: id,
    kind: kind,
    title: id,
    x: 0,
    y: 0,
    revisionId: 'v',
    createdAt: at,
    updatedAt: at,
    taskId: taskId,
    appearance: MapNodeAppearance(shape: shape),
  );
  ParentSlot slot(String child, String parent) => ParentSlot(
    ownerId: 'o',
    mapId: 'm',
    childNodeId: child,
    parentNodeId: parent,
    revisionId: 'v',
    updatedAt: at,
  );
  MapGraph graph(List<MindMapNode> nodes, List<ParentSlot> slots) => MapGraph(
    map: MindMap(
      ownerId: 'o',
      id: 'm',
      title: 'M',
      centralNodeId: 'c',
      revisionId: 'v',
      createdAt: at,
      updatedAt: at,
    ),
    nodes: nodes,
    parentSlots: slots,
    sideLinks: const [],
  );
  final center = node('c', kind: MindMapNodeKind.central);

  test(
    'levels follow the hierarchy: center 0, children 1, deeper 2 and up',
    () {
      final g = graph(
        [center, node('a'), node('b'), node('a1'), node('a11')],
        [slot('a', 'c'), slot('b', 'c'), slot('a1', 'a'), slot('a11', 'a1')],
      );
      final levels = MapLevelLook.levelsOf(g);
      expect(levels, {'c': 0, 'a': 1, 'b': 1, 'a1': 2, 'a11': 3});
    },
  );

  test('a node with no parent is level 1; its children are level 2', () {
    final g = graph([center, node('lone'), node('kid')], [slot('kid', 'lone')]);
    final levels = MapLevelLook.levelsOf(g);
    expect(levels['lone'], 1);
    expect(levels['kid'], 2);
  });

  test('deleted slots and cycles do not hang or count', () {
    final deletedSlot = ParentSlot(
      ownerId: 'o',
      mapId: 'm',
      childNodeId: 'a',
      parentNodeId: 'c',
      revisionId: 'v',
      updatedAt: at,
      deletedAt: at,
    );
    final g = graph(
      [center, node('a'), node('x'), node('y')],
      [deletedSlot, slot('x', 'y'), slot('y', 'x')],
    );
    final levels = MapLevelLook.levelsOf(g);
    expect(levels['a'], 1);
    expect(levels['x'], greaterThanOrEqualTo(1));
    expect(levels['y'], greaterThanOrEqualTo(1));
  });

  test(
    'three looks are distinct and decrease; deeper levels use the third',
    () {
      final l0 = MapLevelLook.forLevel(0);
      final l1 = MapLevelLook.forLevel(1);
      final l2 = MapLevelLook.forLevel(2);
      final l5 = MapLevelLook.forLevel(5);
      expect(l0.shape, MapNodeShape.circle);
      expect(l1.shape, MapNodeShape.rectangle);
      expect(l2.shape, MapNodeShape.pill);
      expect(l5.shape, l2.shape);
      expect(l5.maxWidth, l2.maxWidth);
      expect(l0.maxWidth, 214);
      expect(l0.minWidth, 148);
      expect((l1.minWidth, l1.maxWidth, l1.minHeight), (96, 180, 48));
      expect((l2.minWidth, l2.maxWidth, l2.minHeight), (72, 150, 36));
      expect(l0.titleSize, greaterThan(l1.titleSize));
      expect(l1.titleSize, greaterThan(l2.titleSize));
      expect(l2.minHeight, greaterThanOrEqualTo(36));
    },
  );

  test('circle and square grow 96 to 156 at level 1, 76 to 128 deeper', () {
    expect(MapLevelLook.forLevel(0).squareRange, (148.0, 214.0));
    expect(MapLevelLook.forLevel(1).squareRange, (96.0, 156.0));
    expect(MapLevelLook.forLevel(2).squareRange, (76.0, 128.0));
    expect(MapLevelLook.forLevel(4).squareRange, (76.0, 128.0));
  });

  test('chosen shape wins; null follows the level', () {
    final follower = node('a');
    final chosen = node('b', shape: MapNodeShape.glass);
    final l1 = MapLevelLook.effective(follower, 1);
    expect(l1.shape, MapNodeShape.rectangle);
    expect(l1.followsLevel, true);
    final l2 = MapLevelLook.effective(follower, 2);
    expect(l2.shape, MapNodeShape.pill);
    final c = MapLevelLook.effective(chosen, 2);
    expect(c.shape, MapNodeShape.glass);
    expect(c.followsLevel, false);
    expect(MapLevelLook.effective(center, 0).shape, MapNodeShape.circle);
  });

  test('moving under another parent changes only followers', () {
    final nodes = [
      center,
      node('a'),
      node('b'),
      node('follow'),
      node('keep', shape: MapNodeShape.hexagon),
      node('other'),
    ];
    MapNodeShape shapeOf(MapGraph g, String id) {
      final levels = MapLevelLook.levelsOf(g);
      return MapLevelLook.effective(
        g.nodes.singleWhere((n) => n.id == id),
        levels[id]!,
      ).shape;
    }

    final before = graph(nodes, [
      slot('a', 'c'),
      slot('b', 'c'),
      slot('follow', 'c'),
      slot('keep', 'c'),
      slot('other', 'c'),
    ]);
    final after = graph(nodes, [
      slot('a', 'c'),
      slot('b', 'c'),
      slot('follow', 'a'),
      slot('keep', 'a'),
      slot('other', 'c'),
    ]);
    expect(shapeOf(before, 'follow'), MapNodeShape.rectangle);
    expect(shapeOf(after, 'follow'), MapNodeShape.pill);
    expect(shapeOf(before, 'keep'), MapNodeShape.hexagon);
    expect(shapeOf(after, 'keep'), MapNodeShape.hexagon);
    expect(shapeOf(after, 'other'), MapNodeShape.rectangle);
  });

  test('a Task-linked node keeps its link in every shape', () {
    for (final shape in [null, ...MapNodeShape.values]) {
      final n = node('t', shape: shape, taskId: 'task-1');
      expect(MapLevelLook.effective(n, 2).shape, shape ?? MapNodeShape.pill);
      expect(n.taskId, 'task-1');
    }
  });
}
