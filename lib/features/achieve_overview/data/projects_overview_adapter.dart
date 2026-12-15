library;

import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project_dates.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's live project trees and maps each with [ProjectProgress].
final class ProjectsOverviewAdapter implements OverviewProjectsPort {
  const ProjectsOverviewAdapter(this._repository);

  final ProjectRepository _repository;

  @override
  Stream<List<OverviewProject>> watchProjects(String ownerId) =>
      _repository.watchTrees(ownerId).map((trees) {
        return List.unmodifiable([
          for (final tree in trees)
            if (tree.project.accountId == ownerId && !tree.project.isDeleted)
              _mapTree(tree),
        ]);
      });

  static OverviewProject _mapTree(ProjectTree tree) {
    final progress = ProjectProgress.of(tree);
    DateTime? finishedAtUtc;
    if (progress.isProjectFinished) {
      for (final task in tree.allTasks) {
        final at = task.completedAt;
        if (at != null &&
            (finishedAtUtc == null || at.isAfter(finishedAtUtc))) {
          finishedAtUtc = at;
        }
      }
    }

    String? nextOpenTaskTitle;
    final stack = <ProjectNode>[...tree.nodesIn(null).reversed];
    while (stack.isNotEmpty) {
      final node = stack.removeLast();
      if (node.kind == ProjectNodeKind.task) {
        final task = node.task!;
        if (!task.isDeleted && !task.isCompleted) {
          nextOpenTaskTitle = task.title;
          break;
        }
      } else if (node.kind == ProjectNodeKind.branch) {
        stack.addAll(tree.nodesIn(node.id).reversed);
      }
    }

    final openDates = <DateTime>[];
    for (final task in tree.allTasks) {
      if (task.isDeleted || task.isCompleted) continue;
      if (task.scheduledDate != null) {
        openDates.add(ProjectDates.dayOf(task.scheduledDate!));
      }
      if (task.targetDeadline != null) {
        openDates.add(
          ProjectDates.deadlineDay(
            task.targetDeadline!,
            task.targetDeadlineUtcOffsetMinutes,
          ),
        );
      }
    }
    for (final branch in tree.allBranches) {
      if (branch.deadline != null && !progress.isBranchFinished(branch.id)) {
        openDates.add(
          ProjectDates.deadlineDay(
            branch.deadline!,
            branch.deadlineUtcOffsetMinutes,
          ),
        );
      }
    }

    return OverviewProject(
      id: tree.project.id,
      name: tree.project.name,
      doneTasks: progress.progress.done,
      totalTasks: progress.progress.total,
      isFinished: progress.isProjectFinished,
      createdAtUtc: tree.project.createdAt,
      finishedAtUtc: finishedAtUtc,
      deadlineDay: tree.project.deadline == null
          ? null
          : ProjectDates.deadlineDay(
              tree.project.deadline!,
              tree.project.deadlineUtcOffsetMinutes,
            ),
      nextOpenTaskTitle: nextOpenTaskTitle,
      openDates: List.unmodifiable(openDates),
    );
  }
}
