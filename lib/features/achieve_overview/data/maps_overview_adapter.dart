library;

import 'dart:async';

import 'package:namma_project/features/mind_maps/application/map_queries.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_task_link_port.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Finds the owner's most recently edited map with the same progress the Mind
/// Maps library shows (a node linked to a task follows that task).
final class MapsOverviewAdapter implements OverviewMapsPort {
  const MapsOverviewAdapter(this._repository, {MapTaskLinkPort? tasks})
    : _tasks = tasks;

  final MapRepository _repository;
  final MapTaskLinkPort? _tasks;

  @override
  Stream<OverviewMap?> watchLatest(String ownerId) {
    late StreamController<OverviewMap?> controller;
    StreamSubscription<List<MapGraph>>? graphSub;
    StreamSubscription<List<MapLinkedTask>>? taskSub;
    List<MapGraph>? graphs;
    var linked = const <String, MapLinkedTask>{};
    var stopped = false;

    void emit() {
      final current = graphs;
      if (stopped || current == null) return;
      final latest = MapQueries.search(
        ownerId: ownerId,
        graphs: current,
        text: '',
        tasks: linked,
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
      unawaited(taskSub?.cancel());
      unawaited(controller.close());
    }

    controller = StreamController<OverviewMap?>(
      onListen: () {
        graphSub = _repository.watchGraphs(ownerId).listen((value) {
          graphs = value;
          emit();
        }, onError: fail);
        taskSub = _tasks
            ?.watchAccessibleTasks(ownerId)
            .listen(
              (items) {
                linked = {for (final task in items) task.id: task};
                emit();
              },
              onError: (Object error, StackTrace stack) {
                // A task source that fails only hides linked progress.
                linked = const {};
                emit();
              },
            );
      },
      onCancel: () async {
        stopped = true;
        await graphSub?.cancel();
        await taskSub?.cancel();
      },
    );
    return controller.stream;
  }
}
