import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_from_task_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_reconciliation.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_sync_service.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';

import 'map_library_state.dart';

final class MapLibraryCubit extends Cubit<MapLibraryState> {
  MapLibraryCubit({
    required MapRepository repository,
    required MapCommands commands,
    this.session,
    this.tasks,
    this.syncService,
    this.conflictReader,
    this.fromTask,
  }) : _repository = repository,
       _commands = commands,
       super(const MapLibraryInitial());

  final MapRepository _repository;
  final MapCommands _commands;
  MapRepository get repository => _repository;
  final CloudSessionPort? session;
  final MapTaskLinkPort? tasks;
  final MapSyncService? syncService;
  final MapConflictReaderPort? conflictReader;

  /// Makes a map from a Task («خريطة جديدة» from a task).
  final MapFromTaskCommands? fromTask;
  StreamSubscription<List<MapGraph>>? _subscription;
  StreamSubscription<List<MapLinkedTask>>? _taskSubscription;
  StreamSubscription<MapSyncSnapshot>? _syncSubscription;
  final Map<String, StreamSubscription<List<MapConflictView>>>
  _conflictSubscriptions = {};
  final Map<String, List<MapConflictView>> _conflicts = {};
  Map<String, MapLinkedTask> _linkedTasks = {};
  String? _ownerId;
  String _search = '';
  List<MapGraph>? _graphs;

  Future<void> load(String ownerId) async {
    if (_ownerId == ownerId && _subscription != null) return;
    await _subscription?.cancel();
    await _taskSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _cancelConflicts();
    _ownerId = ownerId;
    _graphs = null;
    _search = '';
    _linkedTasks = {};
    emit(const MapLibraryLoading());
    if (syncService case final service?) {
      _syncSubscription = service.snapshots.listen((_) {
        if (!isClosed && _ownerId == ownerId) _emitReady();
      });
      unawaited(service.synchronizeOnMapsEntry());
    }
    if (tasks != null) {
      _taskSubscription = tasks!.watchAccessibleTasks(ownerId).listen((items) {
        if (isClosed || _ownerId != ownerId) return;
        _linkedTasks = indexMapLinkedTasks(items);
        _emitReady();
      });
    }
    _subscription = _repository
        .watchGraphs(ownerId)
        .listen(
          (graphs) {
            if (isClosed || _ownerId != ownerId) return;
            _graphs = graphs;
            _watchConflicts(ownerId, graphs);
            _emitReady();
          },
          onError: (Object error, StackTrace stack) {
            if (isClosed || _ownerId != ownerId) return;
            emit(MapLibraryFailure(_failure('mind_maps.error.load')));
          },
        );
  }

  Future<void> retry() async {
    final owner = _ownerId;
    if (owner == null) return;
    await _subscription?.cancel();
    _subscription = null;
    await load(owner);
  }

  void search(String text) {
    _search = text;
    _emitReady();
  }

  Future<AppResult<MindMap>> create(String title, String? description) =>
      _capture(
        _commands.createMap(
          title: title,
          description: description,
          expectedOwnerId: _ownerId,
        ),
      );

  /// Creates a map from [taskId]: the Task is the central idea and its steps
  /// are branches linked to them. [rtl] is the text direction it is arranged
  /// for.
  Future<AppResult<MindMap>> createFromTask(
    String taskId, {
    required bool rtl,
  }) {
    final commands = fromTask;
    final owner = _ownerId;
    if (commands == null || owner == null) {
      return Future.value(
        AppResult.failure(_failure('mind_maps.error.task_link')),
      );
    }
    return _capture(
      commands.createFromTask(ownerId: owner, taskId: taskId, rtl: rtl),
    );
  }

  Future<AppResult<MindMap>> rename(String mapId, String title) => _capture(
    _commands.renameMap(mapId: mapId, title: title, expectedOwnerId: _ownerId),
  );

  Future<AppResult<MindMap>> describe(String mapId, String? description) =>
      _capture(
        _commands.describeMap(
          mapId: mapId,
          description: description,
          expectedOwnerId: _ownerId,
        ),
      );

  Future<AppResult<MindMap>> duplicate(String mapId) =>
      _capture(_commands.duplicateMap(mapId: mapId, expectedOwnerId: _ownerId));

  Future<AppResult<MindMap>> delete(String mapId, {required bool confirmed}) =>
      _capture(
        _commands.deleteMap(
          mapId: mapId,
          confirmed: confirmed,
          expectedOwnerId: _ownerId,
        ),
      );

  Future<AppResult<MindMap>> _capture(Future<AppResult<MindMap>> action) async {
    final owner = _ownerId;
    final result = await action;
    if (!isClosed && owner == _ownerId) {
      if (result.failureOrNull == null && syncService != null) {
        unawaited(syncService!.synchronize());
      }
    }
    return result;
  }

  /// Conflicts are recorded per map, so each visible map is watched.
  void _watchConflicts(String ownerId, List<MapGraph> graphs) {
    final reader = conflictReader;
    if (reader == null) return;
    final ids = {
      for (final graph in graphs)
        if (!graph.map.isDeleted) graph.map.id,
    };
    for (final id in _conflictSubscriptions.keys.toList()) {
      if (ids.contains(id)) continue;
      unawaited(_conflictSubscriptions.remove(id)!.cancel());
      _conflicts.remove(id);
    }
    for (final id in ids) {
      if (_conflictSubscriptions.containsKey(id)) continue;
      _conflictSubscriptions[id] = reader.watchConflicts(ownerId, id).listen((
        items,
      ) {
        if (isClosed || _ownerId != ownerId) return;
        _conflicts[id] = items;
        _emitReady();
      });
    }
  }

  Future<void> _cancelConflicts() async {
    for (final subscription in _conflictSubscriptions.values) {
      await subscription.cancel();
    }
    _conflictSubscriptions.clear();
    _conflicts.clear();
  }

  void _emitReady() {
    if (isClosed || _ownerId == null || _graphs == null) return;
    final all = MapQueries.search(
      ownerId: _ownerId!,
      graphs: _graphs!,
      text: '',
      tasks: _linkedTasks,
    );
    emit(
      MapLibraryReady(
        ownerId: _ownerId!,
        hasMaps: all.isNotEmpty,
        maps: MapQueries.search(
          ownerId: _ownerId!,
          graphs: _graphs!,
          text: _search,
          tasks: _linkedTasks,
        ),
        searchText: _search,
        syncStatus: syncService?.snapshot.status ?? MapSyncStatus.idle,
        conflicts: [for (final items in _conflicts.values) ...items],
      ),
    );
  }

  AppFailure _failure(String key) => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: key,
    occurredAt: DateTime.now().toUtc(),
  );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await _taskSubscription?.cancel();
    await _syncSubscription?.cancel();
    await _cancelConflicts();
    await super.close();
  }
}
