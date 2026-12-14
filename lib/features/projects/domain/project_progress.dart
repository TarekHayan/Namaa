import 'package:namma_project/features/projects/domain/project_dates.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';

/// Finished tasks out of all tasks.
final class ProjectCount {
  const ProjectCount(this.done, this.total);

  final int done;
  final int total;

  /// 0 when there are no tasks.
  double get fraction => total == 0 ? 0 : done / total;
}

/// Finished states, progress and the date hint of one project, always worked
/// out from the tasks of a [ProjectTree] (FR-005 to FR-009). Nothing here is
/// stored or set by hand. Notes and branches never count as tasks.
final class ProjectProgress {
  ProjectProgress._(this._counts, this._finished, this._empty, this._project);

  factory ProjectProgress.of(ProjectTree tree) {
    // Parents come before their children in this order; walk it backwards.
    final order = <String>[];
    final stack = <String>[...tree.topBranches.map((b) => b.id)];
    while (stack.isNotEmpty) {
      final id = stack.removeLast();
      order.add(id);
      stack.addAll(tree.branchesIn(id).map((b) => b.id));
    }
    final counts = <String, ProjectCount>{};
    final emptyBelow = <String, bool>{};
    final finished = <String, bool>{};
    final empty = <String, bool>{};
    for (final id in order.reversed) {
      var done = 0;
      var total = 0;
      var hasEmptyBelow = false;
      for (final task in tree.tasksIn(id)) {
        total += 1;
        if (task.isCompleted) done += 1;
      }
      for (final child in tree.branchesIn(id)) {
        final c = counts[child.id]!;
        done += c.done;
        total += c.total;
        if (empty[child.id]! || emptyBelow[child.id]!) hasEmptyBelow = true;
      }
      counts[id] = ProjectCount(done, total);
      empty[id] = total == 0;
      emptyBelow[id] = hasEmptyBelow;
      finished[id] = total >= 1 && done == total && !hasEmptyBelow;
    }
    var done = 0;
    var total = 0;
    var directDone = true;
    var branchesDone = true;
    for (final task in tree.topTasks) {
      total += 1;
      if (task.isCompleted) {
        done += 1;
      } else {
        directDone = false;
      }
    }
    for (final branch in tree.topBranches) {
      final c = counts[branch.id]!;
      done += c.done;
      total += c.total;
      if (!finished[branch.id]!) branchesDone = false;
    }
    return ProjectProgress._(
      counts,
      finished,
      empty,
      _ProjectState(
        count: ProjectCount(done, total),
        finished: total >= 1 && directDone && branchesDone,
        hints: _dateHints(tree),
      ),
    );
  }

  final Map<String, ProjectCount> _counts;
  final Map<String, bool> _finished;
  final Map<String, bool> _empty;
  final _ProjectState _project;

  /// The project is finished (FR-006).
  bool get isProjectFinished => _project.finished;

  /// Finished tasks out of all tasks at any depth (FR-008).
  ProjectCount get progress => _project.count;

  /// Ids of branches and tasks that have a date after the project's deadline.
  Set<String> get dateHintIds => _project.hints;

  /// Whether anything in the project has a date after its deadline (FR-009).
  bool get hasDateHint => _project.hints.isNotEmpty;

  bool hasDateHintFor(String id) => _project.hints.contains(id);

  /// A branch is finished (FR-005). False for an unknown id.
  bool isBranchFinished(String branchId) => _finished[branchId] ?? false;

  /// A branch with no task at any depth; it is never finished.
  bool isBranchEmpty(String branchId) => _empty[branchId] ?? false;

  /// Finished tasks out of all tasks under a branch at any depth.
  ProjectCount branchProgress(String branchId) =>
      _counts[branchId] ?? const ProjectCount(0, 0);

  static Set<String> _dateHints(ProjectTree tree) {
    final deadline = tree.project.deadline;
    if (deadline == null) return const <String>{};
    final limit = ProjectDates.deadlineDay(
      deadline,
      tree.project.deadlineUtcOffsetMinutes,
    );
    bool after(DateTime? day) =>
        day != null && ProjectDates.dayOf(day).isAfter(limit);
    final hints = <String>{};
    for (final branch in tree.allBranches) {
      final end = branch.deadline == null
          ? null
          : ProjectDates.deadlineDay(
              branch.deadline!,
              branch.deadlineUtcOffsetMinutes,
            );
      if (after(branch.startDate) || after(end)) hints.add(branch.id);
    }
    for (final task in tree.allTasks) {
      final end = task.targetDeadline == null
          ? null
          : ProjectDates.deadlineDay(
              task.targetDeadline!,
              task.targetDeadlineUtcOffsetMinutes,
            );
      if (after(task.scheduledDate) || after(end)) hints.add(task.id);
    }
    return Set<String>.unmodifiable(hints);
  }
}

final class _ProjectState {
  const _ProjectState({
    required this.count,
    required this.finished,
    required this.hints,
  });

  final ProjectCount count;
  final bool finished;
  final Set<String> hints;
}
