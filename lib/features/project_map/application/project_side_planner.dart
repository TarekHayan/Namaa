import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_order.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// What the project side must write after a map change.
final class ProjectSidePlan {
  ProjectSidePlan({
    this.projects = const [],
    this.items = const [],
    this.tasks = const [],
    this.completions = const [],
  });

  final List<ProjectChange<Project>> projects;
  final List<ProjectChange<ProjectItem>> items;
  final List<TaskWriteRequest> tasks;

  /// Task versions that change finished state: each goes through the
  /// completion unit of work, which keeps the XP, the outbox row and the task
  /// in one transaction (FR-020).
  final List<Task> completions;

  bool get isEmpty =>
      projects.isEmpty && items.isEmpty && tasks.isEmpty && completions.isEmpty;
}

/// Works out the project writes that follow changes of ideas on a linked map:
/// add, rename, move, delete, bring back, finish and reopen. Dragging, colors,
/// side links and "in progress" change nothing here.
final class ProjectSidePlanner {
  ProjectSidePlanner(this._s, this._v);

  final PairSnapshot _s;
  final PairVersioning _v;

  /// Live ideas with no project record at all, not even a deleted one: the
  /// repair adds them to the project instead of removing them (R7).
  Set<String> orphans() => {
    for (final node in _s.nodes.values)
      if (!node.isDeleted &&
          node.kind != MindMapNodeKind.central &&
          _s.recordOf(node.id) == null)
        node.id,
  };

  /// The nearest ancestor idea that is a branch of the project, or null for
  /// the top level. A task or a note holds nothing, so what sits under one
  /// goes next to it.
  String? _parentBranch(String nodeId, Set<String> beingCreatedAsBranch) {
    final seen = <String>{nodeId};
    var cursor = nodeId;
    while (true) {
      final slot = _s.liveSlot(cursor);
      if (slot == null) return null;
      final parent = slot.parentNodeId;
      if (parent == _s.centralId) return null;
      if (!seen.add(parent) || _s.liveNode(parent) == null) return null;
      final record = _s.recordOf(parent);
      if (record != null) {
        final item = record.item;
        if (item != null && item.isBranch && !item.isDeleted) return parent;
      } else if (beingCreatedAsBranch.contains(parent)) {
        return parent;
      }
      cursor = parent;
    }
  }

  ProjectSidePlan plan(Iterable<String> ids, {bool createOnly = false}) {
    final sorted = ids.toSet().toList()..sort();
    final projects = <ProjectChange<Project>>[];
    final items = <ProjectChange<ProjectItem>>[];
    final tasks = <TaskWriteRequest>[];
    final completions = <Task>[];
    final endKeys = <String?, double>{};

    // Ideas about to become branches (no record yet, kind mainIdea/branch).
    final newBranches = <String>{
      for (final id in sorted)
        if (_s.liveNode(id) != null &&
            _s.recordOf(id) == null &&
            (_s.nodes[id]!.kind == MindMapNodeKind.mainIdea ||
                _s.nodes[id]!.kind == MindMapNodeKind.branch))
          id,
    };

    double nextKey(String? parent) {
      final last =
          endKeys[parent] ??
          (_s.tree.nodesIn(parent).isEmpty
              ? null
              : _s.tree.nodesIn(parent).last.sortKey);
      final key = ProjectOrder.between(last, null).key!;
      endKeys[parent] = key;
      return key;
    }

    void completion(Task base, MindMapNode node) {
      final wants = node.status == MindMapNodeStatus.completed;
      if (wants == base.isCompleted) return;
      final stamp = _v.updatedAt(
        source: node.updatedAt,
        current: base.updatedAt,
      );
      completions.add(wants ? base.complete(stamp) : base.reopen(stamp));
    }

    for (final id in sorted) {
      final node = _s.nodes[id];
      if (node == null) continue;
      if (node.kind == MindMapNodeKind.central) {
        if (!createOnly && !node.isDeleted && node.title != _s.project.name) {
          final stamp = _v.updatedAt(
            source: node.updatedAt,
            current: _s.project.updatedAt,
          );
          projects.add(
            ProjectChange(
              value: _s.project.copyWith(name: node.title, updatedAt: stamp),
              operationId: _v.operationId('project', _s.project.id, stamp),
              kind: ChangeKind.update,
              queuedAt: stamp,
            ),
          );
        }
        continue;
      }
      final record = _s.recordOf(id);
      if (node.isDeleted) {
        if (createOnly || record == null) continue;
        final item = record.item;
        final task = record.task;
        if (item?.isDeleted ?? task!.isDeleted) continue;
        final stamp = _v.updatedAt(
          source: node.updatedAt,
          current: item?.updatedAt ?? task!.updatedAt,
        );
        if (item != null) {
          items.add(
            ProjectChange(
              value: item.markDeleted(stamp),
              operationId: _v.operationId('project_item', id, stamp),
              kind: ChangeKind.delete,
              queuedAt: stamp,
            ),
          );
        } else {
          tasks.add(
            TaskWriteRequest(
              task: task!.markDeleted(stamp),
              operationId: _v.operationId('task', id, stamp),
              kind: ChangeKind.delete,
              queuedAt: stamp,
            ),
          );
        }
        continue;
      }
      final parent = _parentBranch(id, newBranches);
      if (record == null) {
        final stamp = _v.updatedAt(source: node.updatedAt);
        if (node.kind == MindMapNodeKind.task) {
          final task = Task.create(
            id: id,
            accountId: _s.ownerId,
            title: node.title,
            description: node.description,
            scheduledDate: null,
            createdAt: stamp,
            placement: TaskPlacement(
              projectId: _s.project.id,
              branchId: parent,
              sortKey: nextKey(parent),
            ),
          );
          tasks.add(
            TaskWriteRequest(
              task: task,
              operationId: _v.operationId('task', id, stamp),
              kind: ChangeKind.create,
              queuedAt: stamp,
            ),
          );
          completion(task, node);
        } else {
          items.add(
            ProjectChange(
              value: ProjectItem.create(
                id: id,
                accountId: _s.ownerId,
                projectId: _s.project.id,
                kind: node.kind == MindMapNodeKind.note
                    ? ProjectItemKind.note
                    : ProjectItemKind.branch,
                title: node.title,
                parentBranchId: parent,
                sortKey: nextKey(parent),
                createdAt: stamp,
              ),
              operationId: _v.operationId('project_item', id, stamp),
              kind: ChangeKind.create,
              queuedAt: stamp,
            ),
          );
        }
        continue;
      }
      if (createOnly) continue;
      final item = record.item;
      final task = record.task;
      final deleted = item?.isDeleted ?? task!.isDeleted;
      final currentParent = deleted ? null : _s.tree.parentOf(id);
      final parentChanged = deleted || currentParent != parent;
      final title = item?.title ?? task!.title;
      final titleChanged = title != node.title;
      final stamp = _v.updatedAt(
        source: node.updatedAt,
        current: item?.updatedAt ?? task!.updatedAt,
      );
      if (item != null) {
        if (!deleted && !titleChanged && !parentChanged) continue;
        items.add(
          ProjectChange(
            value: item.copyWith(
              title: node.title,
              parentBranchId: parent,
              sortKey: parentChanged ? nextKey(parent) : null,
              updatedAt: stamp,
              deletedAt: null,
            ),
            operationId: _v.operationId('project_item', id, stamp),
            kind: ChangeKind.update,
            queuedAt: stamp,
          ),
        );
        continue;
      }
      var current = task!;
      if (deleted || titleChanged || parentChanged) {
        current = current.copyWith(
          title: node.title,
          placement: current.placement!.moved(
            branchId: parent,
            sortKey: parentChanged ? nextKey(parent) : null,
          ),
          updatedAt: stamp,
          deletedAt: null,
        );
        tasks.add(
          TaskWriteRequest(
            task: current,
            operationId: _v.operationId('task', id, stamp),
            kind: ChangeKind.update,
            queuedAt: stamp,
          ),
        );
      }
      completion(current, node);
    }
    return ProjectSidePlan(
      projects: projects,
      items: items,
      tasks: tasks,
      completions: completions,
    );
  }
}
