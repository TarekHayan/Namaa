import '../domain/map_connection.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_repository.dart';

final class MapSummary {
  const MapSummary({
    required this.map,
    required this.nodeCount,
    required this.completedCount,
    required this.progressPercent,
    this.graph,
  });
  final MindMap map;
  final int nodeCount;
  final int completedCount;
  final int progressPercent;

  /// The live graph of this map when produced by [MapQueries], so the library
  /// card can render a cached live thumbnail.
  final MapGraph? graph;
}

final class MapGraphView {
  factory MapGraphView(MapGraph source) {
    final nodes = List<MindMapNode>.unmodifiable(
      source.nodes.where((node) => !node.isDeleted),
    );
    final ids = nodes.map((node) => node.id).toSet();
    return MapGraphView._(
      nodes,
      List<ParentSlot>.unmodifiable(
        source.parentSlots.where(
          (slot) =>
              !slot.isDeleted &&
              ids.contains(slot.childNodeId) &&
              ids.contains(slot.parentNodeId),
        ),
      ),
      List<SideLink>.unmodifiable(
        source.sideLinks.where(
          (link) =>
              !link.isDeleted &&
              ids.contains(link.firstNodeId) &&
              ids.contains(link.secondNodeId),
        ),
      ),
    );
  }

  const MapGraphView._(this.nodes, this.parentSlots, this.sideLinks);

  final List<MindMapNode> nodes;
  final List<ParentSlot> parentSlots;
  final List<SideLink> sideLinks;

  ParentSlot? parentOf(String childId) {
    for (final slot in parentSlots) {
      if (slot.childNodeId == childId) {
        return slot;
      }
    }
    return null;
  }

  SideLink? sideBetween(String a, String b) {
    for (final link in sideLinks) {
      if ((link.firstNodeId == a && link.secondNodeId == b) ||
          (link.firstNodeId == b && link.secondNodeId == a)) {
        return link;
      }
    }
    return null;
  }
}

abstract final class MapQueries {
  static MapGraphView graph(MapGraph source) => MapGraphView(source);

  /// The map's task progress: tasks only (`done / total`), matching the
  /// central idea, top bar and library card. On a map a project holds, [taskIds]
  /// limits the count to the project's tasks (011 FR-027).
  static MapSummary summary(MapGraph graph, {Set<String>? taskIds}) {
    final liveTasks = [
      for (final node in MapGraphView(graph).nodes)
        if (node.kind == MindMapNodeKind.task &&
            (taskIds == null || taskIds.contains(node.id)))
          node,
    ];
    final completed = liveTasks
        .where((node) => node.status == MindMapNodeStatus.completed)
        .length;
    final count = liveTasks.length;
    return MapSummary(
      map: graph.map,
      nodeCount: count,
      completedCount: completed,
      progressPercent: count == 0
          ? 0
          : ((100 * completed / count) + 0.5).floor(),
      graph: graph,
    );
  }

  static List<MapSummary> search({
    required String ownerId,
    required Iterable<MapGraph> graphs,
    required String text,
    Map<String, Set<String>> projectTasks = const {},
  }) {
    final query = text.trim().toLowerCase();
    final result = [
      for (final graph in graphs)
        if (graph.map.ownerId == ownerId &&
            !graph.map.isDeleted &&
            (query.isEmpty ||
                graph.map.title.toLowerCase().contains(query) ||
                (graph.map.description ?? '').toLowerCase().contains(query)))
          summary(graph, taskIds: projectTasks[graph.map.id]),
    ];
    result.sort((a, b) {
      final time = b.map.updatedAt.compareTo(a.map.updatedAt);
      return time != 0 ? time : a.map.id.compareTo(b.map.id);
    });
    return List.unmodifiable(result);
  }
}
