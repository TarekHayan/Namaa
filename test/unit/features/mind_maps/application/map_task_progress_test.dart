import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

/// A map's progress: a free map counts every idea but notes; a map a project
/// holds counts only its tasks, so it equals the project's (011 FR-027).
void main() {
  final at = DateTime.utc(2026, 10, 19, 8);
  MindMapNode node(
    String id, {
    MindMapNodeKind kind = MindMapNodeKind.task,
    MindMapNodeStatus status = MindMapNodeStatus.notStarted,
  }) => MindMapNode(
    ownerId: 'owner',
    mapId: 'map',
    id: id,
    kind: id == 'center' ? MindMapNodeKind.central : kind,
    title: id,
    x: 0,
    y: 0,
    revisionId: 'v',
    createdAt: at,
    updatedAt: at,
    status: status,
  );
  final graph = MapGraph(
    map: MindMap(
      ownerId: 'owner',
      id: 'map',
      title: 'Map',
      centralNodeId: 'center',
      revisionId: 'v',
      createdAt: at,
      updatedAt: at,
    ),
    nodes: [
      node('center'),
      node('branch', kind: MindMapNodeKind.branch),
      node('t1', status: MindMapNodeStatus.completed),
      node('t2'),
      node('t3', status: MindMapNodeStatus.completed),
      node('t4', status: MindMapNodeStatus.inProgress),
      node('note', kind: MindMapNodeKind.note),
    ],
    parentSlots: const [],
    sideLinks: const [],
  );

  test('a free map counts every idea but notes', () {
    final summary = MapQueries.summary(graph);
    expect(summary.nodeCount, 6);
    expect(summary.completedCount, 2);
    expect(summary.progressPercent, 33);
  });

  test('a map a project holds counts only its tasks', () {
    final summary = MapQueries.summary(
      graph,
      taskIds: const {'t1', 't2', 't3', 't4'},
    );
    expect(summary.nodeCount, 4);
    expect(summary.completedCount, 2);
    expect(summary.progressPercent, 50);
  });

  test('a map a project holds with no tasks has no progress', () {
    expect(MapQueries.summary(graph, taskIds: const {}).progressPercent, 0);
  });

  test('the library gives each map its own project tasks', () {
    final result = MapQueries.search(
      ownerId: 'owner',
      graphs: [graph],
      text: '',
      projectTasks: const {
        'map': {'t1', 't2'},
      },
    );
    expect(result.single.nodeCount, 2);
    expect(result.single.progressPercent, 50);
    expect(
      MapQueries.search(
        ownerId: 'owner',
        graphs: [graph],
        text: '',
        projectTasks: const {
          'other': {'t1'},
        },
      ).single.nodeCount,
      6,
    );
  });
}
