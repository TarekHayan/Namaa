import '../domain/map_graph.dart';
import '../domain/mind_map_node.dart';
import 'map_project_port.dart';

/// The editor's rules on a map a project holds (011 FR-025 to FR-027), worked
/// out from the graph and the project's link. Free maps never build one.
///
/// - Only an idea whose project record is a task can be ticked.
/// - No idea goes under a task, nor under a finished idea that stands for one.
///   The note a task takes follows the rule of every map.
/// - A branch has no tick of its own: it is finished exactly when it has at
///   least one task at any depth, every task under it is finished and no
///   branch under it is empty (FR-005).
final class LinkedMapRules {
  LinkedMapRules(this.graph, this.link) {
    final live = <String, MindMapNode>{
      for (final node in graph.nodes)
        if (!node.isDeleted) node.id: node,
    };
    _nodes = live;
    for (final slot in graph.parentSlots) {
      if (slot.isDeleted) continue;
      if (!live.containsKey(slot.childNodeId) ||
          !live.containsKey(slot.parentNodeId)) {
        continue;
      }
      _children
          .putIfAbsent(slot.parentNodeId, () => <String>[])
          .add(slot.childNodeId);
    }
  }

  final MapGraph graph;
  final MapProjectLink link;
  late final Map<String, MindMapNode> _nodes;
  final Map<String, List<String>> _children = {};
  final Map<String, MindMapNodeStatus> _statusCache = {};

  String get projectId => link.projectId;
  String get projectName => link.projectName;

  /// Whether the idea stands for a task, so it can be ticked.
  bool canTick(String id) {
    final node = _nodes[id];
    return node != null &&
        node.kind != MindMapNodeKind.central &&
        link.tickable.contains(id);
  }

  /// Whether the idea is a branch: a main idea or a branch that stands for no
  /// task. Its state is worked out, never set by hand.
  bool isBranch(String id) {
    final node = _nodes[id];
    if (node == null) return false;
    return (node.kind == MindMapNodeKind.mainIdea ||
            node.kind == MindMapNodeKind.branch) &&
        !link.tickable.contains(id);
  }

  /// Whether an idea other than a note may go under [id]: the central idea and a branch.
  bool canHold(String id) {
    final node = _nodes[id];
    if (node == null) return false;
    return node.kind == MindMapNodeKind.central || isBranch(id);
  }

  /// The state of a branch worked out from its tasks, or null for any other
  /// idea.
  MindMapNodeStatus? branchStatus(String id) {
    if (!isBranch(id)) return null;
    return _statusCache.putIfAbsent(id, () {
      final tally = _tally(id, <String>{});
      if (tally.tasks > 0 && tally.done == tally.tasks && !tally.empty) {
        return MindMapNodeStatus.completed;
      }
      return tally.started
          ? MindMapNodeStatus.inProgress
          : MindMapNodeStatus.notStarted;
    });
  }

  /// Every live idea under [id], at any depth, not [id] itself.
  Set<String> below(String id) {
    final found = <String>{};
    final stack = [...?_children[id]];
    while (stack.isNotEmpty) {
      final next = stack.removeLast();
      if (!found.add(next)) continue;
      stack.addAll(_children[next] ?? const <String>[]);
    }
    return found;
  }

  /// How many tasks sit under [id], for the question before a delete.
  int tasksBelow(String id) => below(id).where(link.tickable.contains).length;

  ({int tasks, int done, bool started, bool empty}) _tally(
    String id,
    Set<String> path,
  ) {
    var tasks = 0;
    var done = 0;
    var started = false;
    var empty = false;
    if (!path.add(id)) return (tasks: 0, done: 0, started: false, empty: false);
    for (final child in _children[id] ?? const <String>[]) {
      final node = _nodes[child]!;
      if (link.tickable.contains(child)) {
        tasks++;
        if (node.status == MindMapNodeStatus.completed) done++;
        if (node.status != MindMapNodeStatus.notStarted) started = true;
      } else if (isBranch(child)) {
        final inner = _tally(child, path);
        tasks += inner.tasks;
        done += inner.done;
        if (inner.started) started = true;
        if (inner.empty || inner.tasks == 0) empty = true;
      }
    }
    path.remove(id);
    return (tasks: tasks, done: done, started: started, empty: empty);
  }

  /// The status the idea shows: a branch shows its worked-out state, every
  /// other idea its own.
  MindMapNodeStatus visibleStatus(MindMapNode node) =>
      branchStatus(node.id) ?? node.status;
}
