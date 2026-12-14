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

/// A project with no live map, as «خريطة جديدة» offers it (011 FR-030).
final class MapProjectChoice {
  const MapProjectChoice({
    required this.id,
    required this.name,
    required this.taskCount,
  });

  final String id;
  final String name;

  /// How many tasks the project holds, for the line under its name.
  final int taskCount;

  @override
  bool operator ==(Object other) =>
      other is MapProjectChoice &&
      other.id == id &&
      other.name == name &&
      other.taskCount == taskCount;

  @override
  int get hashCode => Object.hash(id, name, taskCount);
}

/// Mind Maps' view of the Projects pair (implemented where both are known).
/// A free map gets `null` and behaves as it always did.
abstract interface class MapProjectPort {
  /// The link of [mapId] while a live project holds it, else null; emits again
  /// when the project's name or its tasks change.
  Stream<MapProjectLink?> watch(String ownerId, String mapId);

  /// The ids of the maps a live project holds, for the library's cards.
  Stream<Set<String>> watchLinkedMaps(String ownerId);

  /// For each map a live project holds, the ids of its tasks: the only ideas
  /// that count towards the map's progress (FR-027).
  Stream<Map<String, Set<String>>> watchLinkedTasks(String ownerId);

  /// The live projects with no live map, oldest first.
  Stream<List<MapProjectChoice>> watchProjectsWithoutMap(String ownerId);

  /// The map made from [projectId], arranged for [rtl] (the live linked map
  /// when there is one).
  Future<AppResult<String>> mapFromProject(
    String ownerId,
    String projectId, {
    required bool rtl,
  });

  /// The project made from [mapId]: the live linked one when there is one
  /// (all or nothing, see `ProjectMapConverter`).
  Future<AppResult<String>> projectOf(String ownerId, String mapId);

  /// Deletes the live project that holds [mapId], with everything in it. The
  /// map itself stays; nothing happens when no project holds it.
  Future<AppResult<void>> deleteProjectOf(String ownerId, String mapId);
}
