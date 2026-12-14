import 'package:namma_project/features/mind_maps/application/map_graph_commands.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';

/// Before a linked project is deleted its branches' finished states are
/// written into the ideas of the map (contracts/projects-application.md,
/// "Mirror rules"): after the deletion the map is free, and a branch there is
/// finished only by its own state. A finished branch becomes `completed`; an
/// unfinished one that was `completed` goes back to `notStarted`; "in
/// progress" stays.
GraphEdit? branchFinishedStates(
  PairSnapshot before,
  PairVersioning v,
  DateTime source,
) {
  final progress = ProjectProgress.of(before.tree);
  final deltas = <GraphDelta<MindMapNode>>[];
  final branches = before.tree.allBranches.toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  for (final branch in branches) {
    final node = before.liveNode(branch.id);
    if (node == null) continue;
    final finished = progress.isBranchFinished(branch.id);
    final MindMapNodeStatus? wanted;
    if (finished && node.status != MindMapNodeStatus.completed) {
      wanted = MindMapNodeStatus.completed;
    } else if (!finished && node.status == MindMapNodeStatus.completed) {
      wanted = MindMapNodeStatus.notStarted;
    } else {
      wanted = null;
    }
    if (wanted == null) continue;
    final stamp = v.updatedAt(source: source, current: node.updatedAt);
    deltas.add(
      GraphDelta(
        node,
        copyMapNode(
          node,
          revisionId: v.revisionId(
            'node/${node.id}/${stamp.microsecondsSinceEpoch}',
          ),
          updatedAt: stamp,
          status: wanted,
        ),
      ),
    );
  }
  if (deltas.isEmpty) return null;
  return GraphEdit(
    ownerId: before.ownerId,
    mapId: before.graph.map.id,
    nodes: deltas,
  );
}
