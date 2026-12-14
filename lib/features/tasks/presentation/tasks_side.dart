import 'package:flutter/widgets.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';

/// Which part of the «المهام» tab is shown: the tasks or the projects.
enum TasksSide { tasks, projects }

/// Remembers the side on this device (never synced). The default is
/// [TasksSide.tasks].
abstract interface class TasksSideStore {
  Future<TasksSide> read();
  Future<void> save(TasksSide side);
}

/// Keeps the side in the local preferences table under `tasks.side.v1`
/// (`tasks` or `projects`). A missing or unreadable value means tasks; a
/// failed write loses the choice for the next run only.
final class LocalTasksSideStore implements TasksSideStore {
  const LocalTasksSideStore(this._store);

  static const String preferenceKey = 'tasks.side.v1';

  final LocalStorePort _store;

  @override
  Future<TasksSide> read() async {
    try {
      final read = await _store.readPreference(preferenceKey);
      return read.valueOrNull == 'projects'
          ? TasksSide.projects
          : TasksSide.tasks;
    } catch (_) {
      return TasksSide.tasks;
    }
  }

  @override
  Future<void> save(TasksSide side) async {
    try {
      await _store.savePreference(
        preferenceKey,
        side == TasksSide.projects ? 'projects' : 'tasks',
      );
    } catch (_) {
      // The side then lasts for this run only.
    }
  }
}

/// The projects half of the tab. Tasks does not know Projects: the app gives
/// the screen an object that builds the projects list and a project's page
/// and does the few writes the tab needs for a project task.
abstract interface class TasksProjectsSide {
  /// The «مشاريع» list. [onOpenProject] runs when a card is tapped, with the
  /// card's rectangle on screen (for the card-to-page motion).
  Widget buildList(
    BuildContext context, {
    required String accountId,
    required void Function(String projectId, Rect? card) onOpenProject,
    ScrollController? controller,
  });

  /// One project's page. [onBack] is its back link; [onOpenTask] opens the
  /// task sheet for one of its tasks.
  Widget buildPage(
    BuildContext context, {
    required String accountId,
    required String projectId,
    required VoidCallback onBack,
    required ValueChanged<Task> onOpenTask,
  });

  /// Opens the «مشروع جديد» sheet; the tab's add button calls it on this side.
  void newProject(BuildContext context, {required String accountId});

  /// Deletes a project task (with its undo toast); resolves to whether it
  /// was deleted.
  Future<bool> deleteTask(BuildContext context, Task task);

  /// The project and branch names of a project task, or null.
  Future<TaskProjectNames?> namesOf(String accountId, Task task);
}

/// The completion sound of the tab: the device switch in the tab's «⋮» and
/// the sound a standalone task's tick plays.
abstract interface class TasksSoundControl {
  Future<bool> isEnabled();
  Future<void> setEnabled(bool enabled);

  /// The person just ticked [taskId]. Never called for a reopen, an undo or a
  /// change that came from sync.
  void onUserTicked(String taskId);
}
