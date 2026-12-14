import 'dart:async';

import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/domain/task_placement.dart';

/// A [TaskPlacementNamesSource] with names set by the test: projects by id,
/// branches by id. Changing them emits a new index.
final class FakePlacementNames implements TaskPlacementNamesSource {
  FakePlacementNames({
    Map<String, String> projects = const {},
    Map<String, String> branches = const {},
  }) : _projects = Map.of(projects),
       _branches = Map.of(branches);

  final Map<String, String> _projects;
  final Map<String, String> _branches;
  final _changes = StreamController<void>.broadcast();

  TaskPlacementNameIndex get _index => TaskPlacementNameIndex((placement) {
    final project = _projects[placement.projectId];
    if (project == null) return null;
    final branchId = placement.branchId;
    return TaskPlacementNames(
      projectId: placement.projectId,
      project: project,
      branch: branchId == null ? null : _branches[branchId],
    );
  });

  void removeProject(String id) {
    _projects.remove(id);
    _changes.add(null);
  }

  @override
  Stream<TaskPlacementNameIndex> watch(String ownerId) {
    late StreamController<TaskPlacementNameIndex> controller;
    StreamSubscription<void>? subscription;
    controller = StreamController<TaskPlacementNameIndex>(
      onListen: () {
        controller.add(_index);
        subscription = _changes.stream.listen((_) => controller.add(_index));
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }
}

TaskPlacement placementIn(
  String projectId, {
  String? branchId,
  double key = 1,
}) => TaskPlacement(projectId: projectId, branchId: branchId, sortKey: key);
