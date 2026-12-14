import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/pair_versioning.dart';
import 'package:namma_project/features/project_map/application/project_side_planner.dart';

/// Decorates the map store. A batch for a map that a live project holds is
/// also written to the project in the same transaction: add, rename, move,
/// delete, bring back, and finishing or reopening a task idea (through the
/// completion unit of work, so the XP, the outbox row and the task are one
/// transaction). Dragging, colors, side links and "in progress" change
/// nothing on the project, so they cost no write there. Deleting the whole map
/// writes nothing on the project. A batch for a free map passes straight
/// through.
final class MirroringMapRepository implements MapRepository {
  MirroringMapRepository({
    required MapRepository inner,
    required PairStore store,
    required String Function() nextId,
  }) : _inner = inner,
       _store = store,
       _nextId = nextId;

  final MapRepository _inner;
  final PairStore _store;
  final String Function() _nextId;

  @override
  Future<AppResult<void>> commit(MapWriteBatch batch) async {
    final owner = batch.ownerId;
    final changed = <String, Set<String>>{};
    for (final change in batch.maps) {
      if (change.value.isDeleted) continue;
      changed.putIfAbsent(change.value.id, () => <String>{});
    }
    final deletedMaps = {
      for (final change in batch.maps)
        if (change.value.isDeleted) change.value.id,
    };
    for (final change in batch.nodes) {
      changed
          .putIfAbsent(change.value.mapId, () => <String>{})
          .add(change.value.id);
    }
    for (final change in batch.parentSlots) {
      changed
          .putIfAbsent(change.value.mapId, () => <String>{})
          .add(change.value.childNodeId);
    }
    for (final change in batch.sideLinks) {
      changed.putIfAbsent(change.value.mapId, () => <String>{});
    }
    final linked = <String>[];
    for (final mapId in changed.keys.toList()..sort()) {
      if (deletedMaps.contains(mapId)) continue;
      final holders = await _store.projectRecords.readLiveProjectsLinkedTo(
        owner,
        mapId,
      );
      if (holders.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      if (holders.valueOrNull!.isNotEmpty) linked.add(mapId);
    }
    if (linked.isEmpty) return _inner.commit(batch);

    return _store.transaction<void>(() async {
      final saved = await _inner.commit(batch);
      if (saved.failureOrNull != null) return saved;
      for (final mapId in linked) {
        final pair = await _store.loadForMap(owner, mapId);
        if (pair.failureOrNull case final failure?) {
          return AppResult<void>.failure(failure);
        }
        final snapshot = pair.valueOrNull;
        if (snapshot == null) continue;
        final v = MirrorVersioning(_nextId);
        final plan = ProjectSidePlanner(snapshot, v).plan(changed[mapId]!);
        final written = await _store.applyProjectPlan(plan, v, owner);
        if (written.failureOrNull != null) return written;
      }
      return const AppResult<void>.success(null);
    });
  }

  @override
  Future<AppResult<MapGraph?>> readGraph({
    required String ownerId,
    required String mapId,
  }) => _inner.readGraph(ownerId: ownerId, mapId: mapId);

  @override
  Stream<List<MapGraph>> watchGraphs(String ownerId) =>
      _inner.watchGraphs(ownerId);

  @override
  Stream<MapGraph?> watchGraph({
    required String ownerId,
    required String mapId,
  }) => _inner.watchGraph(ownerId: ownerId, mapId: mapId);
}
