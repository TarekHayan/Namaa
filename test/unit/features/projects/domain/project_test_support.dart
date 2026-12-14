import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

final DateTime baseTime = DateTime.utc(2026, 12, 1, 8);

Project makeProject({DateTime? start, DateTime? deadline, int? offset}) =>
    Project.create(
      id: 'p1',
      accountId: 'a',
      name: 'Project',
      createdAt: baseTime,
      startDate: start,
      deadline: deadline,
      deadlineUtcOffsetMinutes: offset,
    );

ProjectItem branch(
  String id, {
  String? parent,
  double key = 1,
  String projectId = 'p1',
  DateTime? created,
  DateTime? start,
  DateTime? deadline,
  int? offset,
}) => ProjectItem.create(
  id: id,
  accountId: 'a',
  projectId: projectId,
  kind: ProjectItemKind.branch,
  title: id,
  sortKey: key,
  createdAt: created ?? baseTime,
  parentBranchId: parent,
  startDate: start,
  deadline: deadline,
  deadlineUtcOffsetMinutes: offset,
);

ProjectItem note(String id, {String? parent, double key = 1}) =>
    ProjectItem.create(
      id: id,
      accountId: 'a',
      projectId: 'p1',
      kind: ProjectItemKind.note,
      title: id,
      sortKey: key,
      createdAt: baseTime,
      parentBranchId: parent,
    );

Task task(
  String id, {
  String? parent,
  double key = 1,
  String projectId = 'p1',
  bool done = false,
  DateTime? day,
  DateTime? deadline,
  int? offset,
  DateTime? created,
}) => Task.create(
  id: id,
  accountId: 'a',
  title: id,
  scheduledDate: day,
  createdAt: created ?? baseTime,
  targetDeadline: deadline,
  targetDeadlineUtcOffsetMinutes: offset,
  placement: TaskPlacement(
    projectId: projectId,
    branchId: parent,
    sortKey: key,
  ),
  completedAt: done ? DateTime.utc(2026, 12, 3) : null,
  updatedAt: done ? DateTime.utc(2026, 12, 3) : null,
);

Task standaloneTask(String id) => Task.create(
  id: id,
  accountId: 'a',
  title: id,
  scheduledDate: DateTime(2026, 12, 3),
  createdAt: baseTime,
);
