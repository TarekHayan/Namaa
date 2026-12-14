import 'package:namma_project/core/domain/results/app_result.dart';

/// What the editor knows about the project a map is linked to (011 FR-024 to
/// FR-027). Only the facts the editor's rules need: the project, and which
/// ideas stand for a task on the project side.
final class MapProjectLink {
  const MapProjectLink({
    required this.projectId,
    required this.projectName,
    required this.tickable,
  });

  final String projectId;
  final String projectName;

  /// The ideas whose project record is a task: the only ones that can be
  /// ticked. A branch is worked out from its tasks, a note is never ticked.
  final Set<String> tickable;

  @override
  bool operator ==(Object other) =>
      other is MapProjectLink &&
      other.projectId == projectId &&
      other.projectName == projectName &&
      other.tickable.length == tickable.length &&
      other.tickable.containsAll(tickable);

  @override
  int get hashCode => Object.hash(projectId, projectName, tickable.length);
}

/// Mind Maps' view of the Projects pair (implemented where both are known).
/// A free map gets `null` and behaves as it always did.
abstract interface class MapProjectPort {
  /// The link of [mapId] while a live project holds it, else null; emits again
  /// when the project's name or its tasks change.
  Stream<MapProjectLink?> watch(String ownerId, String mapId);

  /// The ids of the maps a live project holds, for the library's cards.
  Stream<Set<String>> watchLinkedMaps(String ownerId);

  /// The project made from [mapId]: the live linked one when there is one
  /// (all or nothing, see `ProjectMapConverter`).
  Future<AppResult<String>> projectOf(String ownerId, String mapId);
}
