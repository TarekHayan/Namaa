library;

import 'dart:async';

import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Finds the owner's most recently edited map with the same progress the Mind
/// Maps library shows (a map a project holds counts only its tasks).
final class MapsOverviewAdapter implements OverviewMapsPort {
  const MapsOverviewAdapter(this._repository, {MapProjectPort? project})
    : _project = project;

  final MapRepository _repository;
  final MapProjectPort? _project;

  @override
  Stream<OverviewMap?> watchLatest(String ownerId) {
    late StreamController<OverviewMap?> controller;
    StreamSubscription<List<MapGraph>>? graphSub;
    StreamSubscription<Map<String, Set<String>>>? projectSub;
    List<MapGraph>? graphs;
    var projectTasks = const <String, Set<String>>{};
    var stopped = false;

    void emit() {
      final current = graphs;
      if (stopped || current == null) return;
      final latest = MapQueries.search(
        ownerId: ownerId,
        graphs: current,
        text: '',
        projectTasks: projectTasks,
      );
      controller.add(
        latest.isEmpty
            ? null
            : OverviewMap(
                id: latest.first.map.id,
                title: latest.first.map.title,
                nodeCount: latest.first.nodeCount,
                completedCount: latest.first.completedCount,
                progressPercent: latest.first.progressPercent,
              ),
      );
    }

    void fail(Object error, StackTrace stack) {
      if (stopped) return;
      stopped = true;
      controller.addError(error, stack);
      unawaited(graphSub?.cancel());
      unawaited(projectSub?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<OverviewMap?>(
      onListen: () {
        graphSub = _repository.watchGraphs(ownerId).listen((value) {
          graphs = value;
          emit();
        }, onError: fail);
        projectSub = _project
            ?.watchLinkedTasks(ownerId)
            .listen(
              (value) {
                projectTasks = value;
                emit();
              },
              onError: (Object error, StackTrace stack) {
                // A project source that fails only shows the map's own count.
                projectTasks = const {};
                emit();
              },
            );
      },
      onCancel: () async {
        stopped = true;
        await graphSub?.cancel();
        await projectSub?.cancel();
      },
    );
    return controller.stream;
  }
}
