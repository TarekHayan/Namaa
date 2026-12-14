import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';

/// The current tree of the project that holds [taskId], or null for a
/// standalone task. Read after the tick was saved.
typedef ProjectTreeOfTask = Future<ProjectTree?> Function(String taskId);

/// Chooses and plays the one completion sound of a user tick (011 FR-012b).
///
/// Only presentation calls [onUserFinished], and only when the user ticked a
/// task: after the save for a project task (its tree must hold the tick), at
/// once for a standalone one. Reopening, undo and changes from another device never call it.
final class CompletionSoundService {
  CompletionSoundService({
    required CompletionSoundPort sound,
    required CompletionSoundPreferencePort preference,
    required ProjectTreeOfTask treeOfTask,
  }) : _sound = sound,
       _preference = preference,
       _treeOfTask = treeOfTask;

  final CompletionSoundPort _sound;
  final CompletionSoundPreferencePort _preference;
  final ProjectTreeOfTask _treeOfTask;

  Future<bool> isEnabled() async {
    try {
      return await _preference.isEnabled();
    } catch (_) {
      return true;
    }
  }

  Future<void> setEnabled({required bool enabled}) async {
    try {
      await _preference.setEnabled(enabled: enabled);
    } catch (_) {
      // The choice then lasts for this run only, in the adapter's memory.
    }
  }

  /// Gets the sounds ready when they are on. Never throws.
  Future<void> prepare() async {
    try {
      if (await isEnabled()) await _sound.prepare();
    } catch (_) {
      // The first sound then loads when it plays.
    }
  }

  /// Plays the largest thing the tick on [taskId] finished: the project, else
  /// the outermost finished branch around it, else the task. Silent when the
  /// sounds are off. Never throws.
  Future<void> onUserFinished(String taskId) async {
    try {
      if (!await isEnabled()) return;
      await _sound.play(await _choose(taskId));
    } catch (_) {
      // A sound must never disturb the check.
    }
  }

  Future<CompletionSound> _choose(String taskId) async {
    ProjectTree? tree;
    try {
      tree = await _treeOfTask(taskId);
    } catch (_) {
      return CompletionSound.task;
    }
    if (tree == null || tree.taskById(taskId) == null) {
      return CompletionSound.task;
    }
    // The task is done, so every branch around it and the project were
    // unfinished while it was open (a finished one needs every task done).
    // Whatever is finished now was therefore finished by this tick.
    final progress = ProjectProgress.of(tree);
    if (progress.isProjectFinished) return CompletionSound.project;
    for (final branch in tree.ancestorsOf(taskId)) {
      if (progress.isBranchFinished(branch.id)) return CompletionSound.branch;
    }
    return CompletionSound.task;
  }
}
