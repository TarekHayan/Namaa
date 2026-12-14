import 'dart:async';

import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/project_map/application/detach_task_links.dart';
import 'package:namma_project/features/project_map/application/map_side_planner.dart';
import 'package:namma_project/features/project_map/application/pair_snapshot.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/project_map/application/project_side_planner.dart';

final class PairRepairSummary {
  const PairRepairSummary({
    required this.pairs,
    required this.repairedOnMap,
    required this.repairedOnProject,
    required this.waiting,
  });

  static const none = PairRepairSummary(
    pairs: 0,
    repairedOnMap: 0,
    repairedOnProject: 0,
    waiting: 0,
  );

  final int pairs;

  /// Ideas written to agree with the project.
  final int repairedOnMap;

  /// Ideas with no project record at all that were added to the project.
  final int repairedOnProject;

  /// Gaps seen for the first time; they are repaired if the next complete
  /// pass still sees them.
  final int waiting;
}

/// Repairs the gaps a pair can show after a complete pull (research R7).
///
/// The project side is right about existence, name, parent and finished
/// state; the map is right about everything FR-026 gives it. An idea with no
/// project record at all (not even a deleted one) is added to the project
/// instead of being removed.
///
/// A gap is repaired only when two complete passes in a row see the same gap
/// (the sync engine goes on after a failed row, so half an action can be
/// uploaded). Repairs are deterministic: the same stored versions make the
/// same writes on every device, so two devices repairing at once meet as one
/// version and no false conflict appears; a second run finds nothing.
final class LinkedPairReconciler {
  LinkedPairReconciler({
    required PairStore store,
    required ProjectMapLinks links,
  }) : _store = store,
       _links = links;

  final PairStore _store;
  final ProjectMapLinks _links;

  /// The gaps of the previous complete pass, by owner.
  final Map<String, Set<String>> _seen = {};

  /// Call it only after a complete pass of projects, maps, project items and
  /// tasks.
  Future<AppResult<PairRepairSummary>> run(String owner) async {
    const v = RepairVersioning();
    final pairs = await _links.readLinks(owner);
    final previous = _seen[owner] ?? const <String>{};
    final stillOpen = <String>{};
    var onMap = 0;
    var onProject = 0;
    var waiting = 0;
    for (final projectId in pairs.keys.toList()..sort()) {
      if (!await _store.stillOwner(owner)) {
        return AppResult.success(PairRepairSummary.none);
      }
      final loaded = await _store.loadForProject(owner, projectId);
      if (loaded.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final snapshot = loaded.valueOrNull;
      if (snapshot == null) continue;
      final mapSide = MapSidePlanner(snapshot, v);
      final projectSide = ProjectSidePlanner(snapshot, v);
      final ids = <String>{
        snapshot.project.id,
        ...snapshot.items.keys,
        ...snapshot.tasks.keys,
      };
      final mapGaps = mapSide.gaps(ids);
      final orphans = projectSide.orphans();
      final repairMap = <String>{};
      final repairProject = <String>{};
      for (final id in mapGaps) {
        final key = _key('map', snapshot, id);
        if (previous.contains(key)) {
          repairMap.add(id);
        } else {
          stillOpen.add(key);
          waiting++;
        }
      }
      for (final id in orphans) {
        final key = _key('project', snapshot, id);
        if (previous.contains(key)) {
          repairProject.add(id);
        } else {
          stillOpen.add(key);
          waiting++;
        }
      }
      if (repairMap.isEmpty && repairProject.isEmpty) continue;
      final written = await _store.guarded<void>(() async {
        final edit = mapSide.plan(repairMap);
        if (edit != null) {
          final saved = await _store.applyMapEdit(edit, v, owner);
          if (saved.failureOrNull != null) return saved;
        }
        final plan = projectSide.plan(repairProject, createOnly: true);
        return _store.applyProjectPlan(plan, v, owner);
      });
      if (written.failureOrNull case final failure?) {
        _seen[owner] = {...stillOpen, ...previous};
        return AppResult.failure(failure);
      }
      onMap += repairMap.length;
      onProject += repairProject.length;
    }
    _seen[owner] = stillOpen;
    return AppResult.success(
      PairRepairSummary(
        pairs: pairs.length,
        repairedOnMap: onMap,
        repairedOnProject: onProject,
        waiting: waiting,
      ),
    );
  }

  /// A gap is "the same" while neither side of it was written again.
  String _key(String side, PairSnapshot s, String id) {
    final node = s.nodes[id];
    final slot = s.slots[id];
    return [
      side,
      s.project.id,
      id,
      s.project.updatedAt.microsecondsSinceEpoch,
      s.recordUpdatedAt(id)?.microsecondsSinceEpoch,
      node?.revisionId,
      slot?.revisionId,
      s.graph.map.revisionId,
    ].join('|');
  }
}

enum PairPassSource { projects, maps, tasks }

/// Lets the reconciler run only after a complete pass of all three sync
/// services (projects with their items, maps, tasks): each service reports its
/// complete pass here, and the reconciler runs when all three have. Hooks
/// passed to the services are [hook]s of this gate. [detach], when given,
/// runs right after the repair on the same complete pass (011 R11).
final class LinkedPairPassGate {
  /// [run] replaces the repair, for tests of the queue.
  LinkedPairPassGate(
    LinkedPairReconciler reconciler, {
    Future<AppResult<PairRepairSummary>> Function(String owner)? run,
    DetachTaskLinks? detach,
  }) : _run = run ?? reconciler.run,
       _detach = detach;

  final Future<AppResult<PairRepairSummary>> Function(String owner) _run;
  final DetachTaskLinks? _detach;
  final Set<PairPassSource> _done = {};
  String? _owner;
  Future<void> _queue = Future<void>.value();

  Future<AppResult<void>> Function(String owner) hook(PairPassSource source) =>
      (owner) => complete(source, owner);

  Future<AppResult<void>> complete(PairPassSource source, String owner) {
    final completer = Completer<AppResult<void>>();
    // A throw inside the repair must neither leave the caller waiting nor
    // break the queue for the passes after it.
    _queue = _queue.then((_) async {
      try {
        if (_owner != owner) {
          _owner = owner;
          _done.clear();
        }
        _done.add(source);
        if (_done.length < PairPassSource.values.length) {
          completer.complete(const AppResult.success(null));
          return;
        }
        _done.clear();
        final result = await _run(owner);
        final detached = await _detach?.run(owner);
        final failure = result.failureOrNull ?? detached?.failureOrNull;
        completer.complete(
          failure == null
              ? const AppResult.success(null)
              : AppResult.failure(failure),
        );
      } on Object catch (error) {
        if (!completer.isCompleted) {
          completer.complete(
            AppResult.failure(
              AppFailure.recoverable(
                category: AppFailureCategory.persistence,
                messageKey: 'project_map.error.repair',
                occurredAt: DateTime.now().toUtc(),
                technicalCause: error.runtimeType.toString(),
              ),
            ),
          );
        }
      }
    });
    return completer.future;
  }
}
