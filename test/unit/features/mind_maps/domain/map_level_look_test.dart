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

  test('the shape comes from the kind, whatever the level', () {
    const expected = {
      MindMapNodeKind.central: MapNodeShape.circle,
      MindMapNodeKind.mainIdea: MapNodeShape.rectangle,
      MindMapNodeKind.branch: MapNodeShape.pill,
      MindMapNodeKind.task: MapNodeShape.roundedRectangle,
      MindMapNodeKind.note: MapNodeShape.square,
    };
    for (final entry in expected.entries) {
      for (final level in [0, 1, 2, 5]) {
        final n = node('n', kind: entry.key);
        expect(MapLevelLook.effective(n, level).shape, entry.value);
      }
    }
  });

  test('a note keeps its own small square-ish card size at every level', () {
    final note = node('n', kind: MindMapNodeKind.note);
    final task = node('t', kind: MindMapNodeKind.task);
    for (final level in [1, 2, 5]) {
      final noteLook = MapLevelLook.effective(note, level).look;
      final taskLook = MapLevelLook.effective(task, level).look;
      expect(noteLook.minWidth, noteLook.minHeight, reason: 'square-ish');
      expect(noteLook.maxWidth, lessThan(taskLook.maxWidth));
      expect(noteLook.titleSize, taskLook.titleSize, reason: 'text by level');
    }
    // The central level is never a note.
    expect(MapLevelLook.effective(note, 0).look.level, 0);
  });

  test('a stored shape is ignored; the level only sizes the node', () {
    final stored = node('s', shape: MapNodeShape.glass);
    final l2 = MapLevelLook.effective(stored, 2);
    expect(l2.shape, MapNodeShape.pill);
    expect(l2.look.maxWidth, MapLevelLook.forLevel(2).maxWidth);
    final l1 = MapLevelLook.effective(stored, 1);
    expect(l1.shape, MapNodeShape.pill);
    expect(l1.look.maxWidth, MapLevelLook.forLevel(1).maxWidth);
  });

  test('moving under another parent changes the size, not the shape', () {
    final nodes = [
      center,
      node('a'),
      node('b'),
      node('t', kind: MindMapNodeKind.task),
    ];
    final before = graph(nodes, [
      slot('a', 'c'),
      slot('b', 'c'),
      slot('t', 'c'),
    ]);
    final after = graph(nodes, [
      slot('a', 'c'),
      slot('b', 'c'),
      slot('t', 'a'),
    ]);
    MapNodeLook lookOf(MapGraph g, String id) {
      final levels = MapLevelLook.levelsOf(g);
      return MapLevelLook.effective(
        g.nodes.singleWhere((n) => n.id == id),
        levels[id]!,
      );
    }

    expect(lookOf(before, 't').shape, MapNodeShape.roundedRectangle);
    expect(lookOf(after, 't').shape, MapNodeShape.roundedRectangle);
    expect(lookOf(before, 't').look.level, 1);
    expect(lookOf(after, 't').look.level, 2);
  });

  test('a Task-linked node keeps its link whatever its kind', () {
    for (final kind in MindMapNodeKind.values) {
      final n = node('t', kind: kind, taskId: 'task-1');
      expect(
        MapLevelLook.effective(n, 2).shape,
        MapLevelLook.shapeOfKind(kind),
      );
      expect(n.taskId, 'task-1');
    }
  });
}
