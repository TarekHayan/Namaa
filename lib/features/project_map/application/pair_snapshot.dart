import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// One live pair as stored right now: the project with every item and task
/// (deleted ones too) and the map with every record (deleted ones too).
final class PairSnapshot {
  PairSnapshot({
    required this.project,
    required Iterable<ProjectItem> items,
    required Iterable<Task> tasks,
    required this.graph,
  }) : items = {for (final item in items) item.id: item},
       tasks = {for (final task in tasks) task.id: task},
       nodes = {for (final node in graph.nodes) node.id: node},
       slots = {for (final slot in graph.parentSlots) slot.childNodeId: slot},
       sideLinks = List.unmodifiable(graph.sideLinks) {
    tree = ProjectTree.build(
      project: project,
      items: this.items.values,
      tasks: this.tasks.values,
    );
  }

  final Project project;
  final Map<String, ProjectItem> items;
  final Map<String, Task> tasks;
  final MapGraph graph;
  final Map<String, MindMapNode> nodes;

  /// Stored parent slots by child id (deleted ones included).
  final Map<String, ParentSlot> slots;
  final List<SideLink> sideLinks;

  /// The live part of the project, with the repairs of research R9.
  late final ProjectTree tree;

  String get ownerId => project.accountId;
  String get centralId => graph.map.centralNodeId;
  MindMapNode? get central => nodes[centralId];

  /// The record that stands for [id] on the project side: a live item, else a
  /// live task, else a deleted item, else a deleted task, else null.
  ({ProjectItem? item, Task? task})? recordOf(String id) {
    final item = items[id];
    final task = tasks[id];
    if (item != null && !item.isDeleted) return (item: item, task: null);
    if (task != null && !task.isDeleted) return (item: null, task: task);
    if (item != null) return (item: item, task: null);
    if (task != null) return (item: null, task: task);
    return null;
  }

  bool isLiveRecord(String id) {
    final record = recordOf(id);
    if (record == null) return false;
    return !(record.item?.isDeleted ?? record.task!.isDeleted);
  }

  /// The version time of the record behind [id].
  DateTime? recordUpdatedAt(String id) {
    final record = recordOf(id);
    return record == null
        ? null
        : record.item?.updatedAt ?? record.task!.updatedAt;
  }

  ParentSlot? liveSlot(String childId) {
    final slot = slots[childId];
    return slot == null || slot.isDeleted ? null : slot;
  }

  MindMapNode? liveNode(String id) {
    final node = nodes[id];
    return node == null || node.isDeleted ? null : node;
  }
}
