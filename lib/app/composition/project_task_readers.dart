import 'dart:async';

import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/today/application/today_task_sound_port.dart';

/// The names of project tasks for Today, Focus and the Tasks tab, over
/// Projects' name port. Those features import only the neutral port in Tasks.
final class ProjectsTaskNamesSource implements TaskPlacementNamesSource {
  const ProjectsTaskNamesSource(this._names);

  final ProjectNamesPort _names;

  @override
  Stream<TaskPlacementNameIndex> watch(String ownerId) =>
      _names.watch(ownerId).map(_index);

  static TaskPlacementNameIndex _index(ProjectNameIndex index) =>
      TaskPlacementNameIndex((placement) {
        final names = index.forPlacement(placement);
        return names == null
            ? null
            : TaskPlacementNames(
                projectId: names.projectId,
                project: names.projectName,
                branch: names.branchName,
              );
      });
}

/// The completion sound of a tick made on Home.
final class AppTodayTaskSound implements TodayTaskSoundPort {
  const AppTodayTaskSound(this._service);

  final CompletionSoundService _service;

  @override
  void onUserCompleted(String taskId) =>
      unawaited(_service.onUserFinished(taskId));
}
