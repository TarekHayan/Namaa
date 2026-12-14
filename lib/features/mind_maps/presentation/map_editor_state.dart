import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../application/linked_map_rules.dart';
import '../application/map_queries.dart';
import '../application/map_reconciliation.dart';
import '../application/map_repository.dart';
import '../application/map_sync_service.dart';

/// Why the current map graph changed, so the canvas chooses the right motion
/// (sync changes glide quietly without entrance/halo/haptic/sound).
enum MapChangeKind {
  initial,
  add,
  delete,
  arrange,
  spacing,
  undo,
  redo,
  edit,
  sync,
}

sealed class MapEditorState {
  const MapEditorState();
}

final class MapEditorLoading extends MapEditorState {
  const MapEditorLoading();
}

final class MapEditorUnavailable extends MapEditorState {
  const MapEditorUnavailable(this.failure);
  final AppFailure? failure;
}

final class MapEditorReady extends MapEditorState {
  MapEditorReady({
    required this.graph,
    this.selectedId,
    required this.canUndo,
    required this.canRedo,
    required this.busy,
    this.failure,
    this.syncStatus = MapSyncStatus.idle,
    this.conflicts = const [],
    this.rules,
    this.changeKind = MapChangeKind.sync,
    this.graphVersion = 0,
  }) : summary = MapQueries.summary(graph, taskIds: rules?.link.tickable);

  final MapGraph graph;

  /// The map's progress; on a map a project holds it is the project's.
  final MapSummary summary;

  /// The selected idea, or null when nothing is selected.
  final String? selectedId;
  final bool canUndo;
  final bool canRedo;
  final bool busy;
  final AppFailure? failure;
  final MapSyncStatus syncStatus;
  final List<MapConflictView> conflicts;

  /// The rules of the project that holds this map; null on a free map.
  final LinkedMapRules? rules;
  final MapChangeKind changeKind;
  final int graphVersion;
}
