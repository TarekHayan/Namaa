import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';

/// Mind Maps' [MapProjectPort], answered from the pair: the link of a map is
/// the live project that holds it (research R8), and the ideas that can be
/// ticked are the ones whose project record is a task.
final class MapProjectBridge implements MapProjectPort {
  MapProjectBridge({
    required ProjectRepository projects,
    required ProjectMapLinks links,
    required ProjectMapConverter converter,
  }) : _projects = projects,
       _links = links,
       _converter = converter;

  final ProjectRepository _projects;
  final ProjectMapLinks _links;
  final ProjectMapConverter _converter;

  @override
  Stream<MapProjectLink?> watch(String ownerId, String mapId) =>
      _projects.watchTrees(ownerId).asyncMap((trees) async {
        final links = await _links.readLinks(ownerId);
        String? projectId;
        for (final entry in links.entries) {
          if (entry.value == mapId) {
            projectId = entry.key;
            break;
          }
        }
        if (projectId == null) return null;
        for (final tree in trees) {
          if (tree.project.id != projectId) continue;
          return MapProjectLink(
            projectId: projectId,
            projectName: tree.project.name,
            tickable: {for (final task in tree.allTasks) task.id},
          );
        }
        return null;
      }).distinct();

  @override
  Stream<Set<String>> watchLinkedMaps(String ownerId) =>
      _links.watchLinks(ownerId).map((links) => links.values.toSet());

  @override
  Stream<Map<String, Set<String>>> watchLinkedTasks(String ownerId) =>
      _projects.watchTrees(ownerId).asyncMap((trees) async {
        final links = await _links.readLinks(ownerId);
        return {
          for (final tree in trees)
            ?links[tree.project.id]: {
              for (final task in tree.allTasks) task.id,
            },
        };
      });

  @override
  Stream<List<MapProjectChoice>> watchProjectsWithoutMap(String ownerId) =>
      _projects
          .watchTrees(ownerId)
          .asyncMap((trees) async {
            final links = await _links.readLinks(ownerId);
            return [
              for (final tree in trees)
                if (!links.containsKey(tree.project.id))
                  MapProjectChoice(
                    id: tree.project.id,
                    name: tree.project.name,
                    taskCount: tree.allTasks.length,
                  ),
            ];
          })
          .distinct(_sameChoices);

  static bool _sameChoices(List<MapProjectChoice> a, List<MapProjectChoice> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Future<AppResult<String>> mapFromProject(
    String ownerId,
    String projectId, {
    required bool rtl,
  }) =>
      _converter.mapFromProject(projectId, rtl: rtl, expectedOwnerId: ownerId);

  @override
  Future<AppResult<String>> projectOf(String ownerId, String mapId) =>
      _converter.projectFromMap(mapId, expectedOwnerId: ownerId);
}
