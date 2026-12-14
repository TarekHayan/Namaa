import 'dart:async';

import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';

/// Which project and map are a pair right now (research R6, R8): a project's
/// `linkedMapId` counts only while the project and that map are both live.
/// When two live projects name one map, the older `createdAt` (then the
/// smaller id) keeps it and the other is an ordinary project.
final class ProjectMapLinks {
  ProjectMapLinks({
    required ProjectRepository projects,
    required MapRepository maps,
  }) : _projects = projects,
       _maps = maps;

  final ProjectRepository _projects;
  final MapRepository _maps;

  /// Project id to map id, live pairs only.
  static Map<String, String> pairsOf(
    Iterable<Project> liveProjects,
    Set<String> liveMapIds,
  ) {
    final ordered = liveProjects.where((p) => !p.isDeleted).toList()
      ..sort((a, b) {
        final byTime = a.createdAt.compareTo(b.createdAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    final taken = <String>{};
    final result = <String, String>{};
    for (final project in ordered) {
      final mapId = project.linkedMapId;
      if (mapId == null || !liveMapIds.contains(mapId)) continue;
      if (!taken.add(mapId)) continue;
      result[project.id] = mapId;
    }
    return Map.unmodifiable(result);
  }

  Stream<Map<String, String>> watchLinks(String ownerId) {
    late StreamController<Map<String, String>> controller;
    StreamSubscription<List<Project>>? projectsSub;
    StreamSubscription<List<MapGraph>>? mapsSub;
    List<Project>? projects;
    Set<String>? mapIds;
    Map<String, String>? last;

    void emit() {
      if (projects == null || mapIds == null) return;
      final next = pairsOf(projects!, mapIds!);
      if (last != null && _same(last!, next)) return;
      last = next;
      controller.add(next);
    }

    controller = StreamController<Map<String, String>>(
      onListen: () {
        projectsSub = _projects.watchProjects(ownerId).listen((value) {
          projects = value;
          emit();
        }, onError: controller.addError);
        mapsSub = _maps.watchGraphs(ownerId).listen((value) {
          mapIds = {for (final graph in value) graph.map.id};
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await projectsSub?.cancel();
        await mapsSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// The pairs as they are now.
  Future<Map<String, String>> readLinks(String ownerId) =>
      watchLinks(ownerId).first;

  static bool _same(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}
