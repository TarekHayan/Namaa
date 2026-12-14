import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_step_records_port.dart';
import 'package:namma_project/features/tasks/domain/legacy_task_step.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

final class DetachSummary {
  const DetachSummary({required this.ideas, required this.tasks});

  static const none = DetachSummary(ideas: 0, tasks: 0);

  /// Ideas that lost their link to a task or a step.
  final int ideas;

  /// Tasks that lost their stored steps.
  final int tasks;

  bool get isEmpty => ideas == 0 && tasks == 0;
}

/// Ends the old link between ideas and tasks (011 FR-029, FR-029a, FR-031,
/// research R11).
///
/// In one local transaction: every live idea with a `taskId` or a `stepId`
/// keeps its own name, takes the state it last showed (that of its task or its
/// step; an idea whose task or step is gone keeps the state it has) and loses
/// the link, through the ordinary map write. Then every live task that still
/// holds steps is written once with an empty list through the ordinary task
/// write, losing nothing else: its completion, its time of completion and its
/// XP stay as they were. No task and no map is deleted.
///
/// Every id and time is a function of the stored versions ([RepairVersioning]),
/// so two devices write the same records and meet as one version, and a second
/// run finds nothing to do. It writes through the inner stores, so the
/// mirroring decorators never see it. A record that arrives later from an
/// older device with steps or links is cleaned again by the next run.
final class DetachTaskLinks {
  DetachTaskLinks({
    required PairStore store,
    required TaskRepository tasks,
    required TaskStepRecordsPort steps,
  }) : _store = store,
       _tasks = tasks,
       _steps = steps;

  final PairStore _store;
  final TaskRepository _tasks;
  final TaskStepRecordsPort _steps;

  /// Runs while no other writer of tasks or maps is mid-pass: at start, and
  /// after a complete pull.
  Future<AppResult<DetachSummary>> run(String owner) async {
    if (!await _store.stillOwner(owner)) {
      return const AppResult.success(DetachSummary.none);
    }
    const v = RepairVersioning();
    // The list of maps is read before the transaction opens (a watch is not
    // opened inside one); each map is read again inside it.
    final mapIds = [
      for (final graph in await _store.maps.watchGraphs(owner).first)
        if (!graph.map.isDeleted) graph.map.id,
    ]..sort();
    return _store.guarded<DetachSummary>(() async {
      final read = await _steps.readLiveTasksWithSteps(owner);
      if (read.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final withSteps = read.valueOrNull!;
      final stepOf = <String, LegacyTaskStep>{
        for (final task in withSteps)
          for (final step in task.legacySteps) step.id: step,
      };

      var ideas = 0;
      for (final mapId in mapIds) {
        final graphRead = await _store.maps.readGraph(
          ownerId: owner,
          mapId: mapId,
        );
        if (graphRead.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        final graph = graphRead.valueOrNull;
        if (graph == null || graph.map.isDeleted) continue;
        final linked = [
          for (final node in graph.nodes)
            if (!node.isDeleted && (node.taskId != null || node.stepId != null))
              node,
        ]..sort((a, b) => a.id.compareTo(b.id));
        if (linked.isEmpty) continue;
        final deltas = <GraphDelta<MindMapNode>>[];
        for (final node in linked) {
          final task = node.stepId == null && node.taskId != null
              ? await _tasks.readTask(accountId: owner, taskId: node.taskId!)
              : null;
          if (task?.failureOrNull case final failure?) {
            return AppResult.failure(failure);
          }
          final shown = _shown(
            node,
            task: task?.valueOrNull,
            step: node.stepId == null ? null : stepOf[node.stepId],
          );
          final stamp = v.updatedAt(
            source: node.updatedAt,
            current: node.updatedAt,
          );
          deltas.add(
            GraphDelta(
              node,
              copyMapNode(
                node,
                revisionId: v.revisionId(
                  'detach/node/${node.id}/${stamp.microsecondsSinceEpoch}',
                ),
                updatedAt: stamp,
                status: shown != null && shown != node.status ? shown : null,
                taskId: null,
                stepId: null,
              ),
            ),
          );
        }
        final saved = await _store.applyMapEdit(
          GraphEdit(ownerId: owner, mapId: graph.map.id, nodes: deltas),
          v,
          owner,
        );
        if (saved.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        ideas += deltas.length;
      }

      final ordered = [...withSteps]..sort((a, b) => a.id.compareTo(b.id));
      for (final task in ordered) {
        final stamp = v.updatedAt(
          source: task.updatedAt,
          current: task.updatedAt,
        );
        final saved = await _tasks.commitTask(
          TaskWriteRequest(
            task: task.copyWith(
              legacySteps: const <LegacyTaskStep>[],
              updatedAt: stamp,
            ),
            operationId: v.operationId('task', task.id, stamp),
            kind: ChangeKind.update,
            queuedAt: stamp,
          ),
        );
        if (saved.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
      }
      return AppResult.success(
        DetachSummary(ideas: ideas, tasks: ordered.length),
      );
    });
  }

  /// The state the idea showed while it was linked, or null when its task or
  /// step is not there (it showed none, and keeps the state it holds).
  static MindMapNodeStatus? _shown(
    MindMapNode node, {
    Task? task,
    LegacyTaskStep? step,
  }) {
    if (node.stepId != null) {
      if (step == null) return null;
      return step.completed
          ? MindMapNodeStatus.completed
          : MindMapNodeStatus.notStarted;
    }
    if (task == null || task.isDeleted) return null;
    if (task.isCompleted) return MindMapNodeStatus.completed;
    final changed = node.statusChangedAt;
    return node.status == MindMapNodeStatus.inProgress &&
            changed != null &&
            changed.isAfter(task.completionChangedAt)
        ? MindMapNodeStatus.inProgress
        : MindMapNodeStatus.notStarted;
  }
}
