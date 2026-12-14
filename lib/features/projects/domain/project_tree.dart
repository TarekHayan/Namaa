import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

enum ProjectNodeKind { branch, task, note }

/// One row under a project or branch: a branch, a task or a note.
final class ProjectNode {
  const ProjectNode._({
    required this.kind,
    required this.id,
    required this.sortKey,
    required this.createdAt,
    this.item,
    this.task,
  });

  factory ProjectNode.ofItem(ProjectItem item) => ProjectNode._(
    kind: item.isBranch ? ProjectNodeKind.branch : ProjectNodeKind.note,
    id: item.id,
    sortKey: item.sortKey,
    createdAt: item.createdAt,
    item: item,
  );

  factory ProjectNode.ofTask(Task task) => ProjectNode._(
    kind: ProjectNodeKind.task,
    id: task.id,
    sortKey: task.placement!.sortKey,
    createdAt: task.createdAt,
    task: task,
  );

  final ProjectNodeKind kind;
  final String id;
  final double sortKey;
  final DateTime createdAt;

  /// Set for a branch or a note.
  final ProjectItem? item;

  /// Set for a task.
  final Task? task;

  /// Order of siblings: sortKey, then createdAt, then id (research R5).
  static int compare(ProjectNode a, ProjectNode b) {
    final byKey = a.sortKey.compareTo(b.sortKey);
    if (byKey != 0) return byKey;
    final byTime = a.createdAt.compareTo(b.createdAt);
    if (byTime != 0) return byTime;
    return a.id.compareTo(b.id);
  }
}

/// The structure of one project, worked out from its records (011). Pure,
/// never stored. Inputs may hold deleted records or records of other
/// projects; only live ones of this project count. A missing, deleted or
/// non-branch parent puts a row at the top level; in a cycle of branches the
/// one with the smallest id goes to the top level (research R9).
final class ProjectTree {
  ProjectTree._({
    required this.project,
    required Map<String, ProjectItem> items,
    required Map<String, Task> tasks,
    required Map<String?, List<ProjectNode>> children,
    required Map<String, String?> parents,
  }) : _items = items,
       _tasks = tasks,
       _children = children,
       _parents = parents;

  factory ProjectTree.build({
    required Project project,
    required Iterable<ProjectItem> items,
    required Iterable<Task> tasks,
  }) {
    final liveItems = <String, ProjectItem>{
      for (final item in items)
        if (item.projectId == project.id && !item.isDeleted) item.id: item,
    };
    final liveTasks = <String, Task>{
      for (final task in tasks)
        if (task.placement?.projectId == project.id && !task.isDeleted)
          task.id: task,
    };

    String? parentOf(String? wanted, String self) {
      if (wanted == null || wanted == self) return null;
      final parent = liveItems[wanted];
      return parent != null && parent.isBranch ? wanted : null;
    }

    final parents = <String, String?>{};
    for (final item in liveItems.values) {
      parents[item.id] = parentOf(item.parentBranchId, item.id);
    }
    _breakCycles(liveItems, parents);
    for (final task in liveTasks.values) {
      parents[task.id] = parentOf(task.placement!.branchId, task.id);
    }

    final children = <String?, List<ProjectNode>>{};
    void add(ProjectNode node) =>
        children.putIfAbsent(parents[node.id], () => <ProjectNode>[]).add(node);
    liveItems.values.map(ProjectNode.ofItem).forEach(add);
    liveTasks.values.map(ProjectNode.ofTask).forEach(add);
    for (final list in children.values) {
      list.sort(ProjectNode.compare);
    }
    return ProjectTree._(
      project: project,
      items: liveItems,
      tasks: liveTasks,
      children: children,
      parents: parents,
    );
  }

  /// In a loop of branches the smallest id becomes top level. Each branch has
  /// one parent, so a walk with three states is linear.
  static void _breakCycles(
    Map<String, ProjectItem> items,
    Map<String, String?> parents,
  ) {
    final state = <String, int>{}; // 1 on the current walk, 2 finished
    for (final start in items.keys) {
      if (state[start] != null) continue;
      final path = <String>[];
      String? node = start;
      while (node != null && state[node] == null) {
        state[node] = 1;
        path.add(node);
        node = parents[node];
      }
      if (node != null && state[node] == 1) {
        final cycle = path.sublist(path.indexOf(node));
        final smallest = cycle.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
        parents[smallest] = null;
      }
      for (final id in path) {
        state[id] = 2;
      }
    }
  }

  final Project project;
  final Map<String, ProjectItem> _items;
  final Map<String, Task> _tasks;
  final Map<String?, List<ProjectNode>> _children;
  final Map<String, String?> _parents;

  static const List<ProjectNode> _none = <ProjectNode>[];

  /// Every row directly under [branchId] (null: the project), in order.
  List<ProjectNode> nodesIn(String? branchId) =>
      List<ProjectNode>.unmodifiable(_children[branchId] ?? _none);

  List<ProjectItem> branchesIn(String? branchId) => <ProjectItem>[
    for (final node in _children[branchId] ?? _none)
      if (node.kind == ProjectNodeKind.branch) node.item!,
  ];

  List<Task> tasksIn(String? branchId) => <Task>[
    for (final node in _children[branchId] ?? _none)
      if (node.kind == ProjectNodeKind.task) node.task!,
  ];

  List<ProjectItem> notesIn(String? branchId) => <ProjectItem>[
    for (final node in _children[branchId] ?? _none)
      if (node.kind == ProjectNodeKind.note) node.item!,
  ];

  List<ProjectItem> get topBranches => branchesIn(null);
  List<Task> get topTasks => tasksIn(null);
  List<ProjectItem> get topNotes => notesIn(null);

  /// A live branch or note of this project, or null.
  ProjectItem? itemById(String id) => _items[id];

  /// A live branch of this project, or null.
  ProjectItem? branchById(String id) {
    final item = _items[id];
    return item != null && item.isBranch ? item : null;
  }

  Task? taskById(String id) => _tasks[id];

  bool contains(String id) => _items.containsKey(id) || _tasks.containsKey(id);

  /// Every live branch, in no particular order.
  Iterable<ProjectItem> get allBranches =>
      _items.values.where((item) => item.isBranch);

  Iterable<Task> get allTasks => _tasks.values;

  int get itemCount => _items.length + _tasks.length;

  /// The branch a row really hangs under after the repairs, or null.
  String? parentOf(String id) => _parents[id];

  /// The branches above a row (branch, note or task), nearest first.
  List<ProjectItem> ancestorsOf(String id) {
    final result = <ProjectItem>[];
    var parent = _parents[id];
    while (parent != null) {
      result.add(_items[parent]!);
      parent = _parents[parent];
    }
    return result;
  }

  /// Every row under a branch at any depth (branches, tasks, notes), each
  /// branch followed by what is in it, in order.
  List<ProjectNode> descendantsOf(String branchId) {
    final result = <ProjectNode>[];
    final stack = <ProjectNode>[...(_children[branchId] ?? _none).reversed];
    while (stack.isNotEmpty) {
      final node = stack.removeLast();
      result.add(node);
      if (node.kind == ProjectNodeKind.branch) {
        stack.addAll((_children[node.id] ?? _none).reversed);
      }
    }
    return result;
  }

  /// Every task under a branch at any depth, in tree order.
  List<Task> tasksUnder(String branchId) => <Task>[
    for (final node in descendantsOf(branchId))
      if (node.kind == ProjectNodeKind.task) node.task!,
  ];

  /// Whether [branchId] is [candidateId] or lies under it; used to refuse a
  /// move of a branch under itself or its descendants.
  bool isSameOrDescendant(String branchId, String candidateId) {
    String? cursor = branchId;
    while (cursor != null) {
      if (cursor == candidateId) return true;
      cursor = _parents[cursor];
    }
    return false;
  }
}
