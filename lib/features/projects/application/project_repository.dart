import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// One project or item record of a batch, with its outbox operation.
final class ProjectChange<T> {
  ProjectChange({
    required this.value,
    required this.operationId,
    required this.kind,
    required this.queuedAt,
    this.baseUpdatedAt,
  }) {
    if (operationId.trim().isEmpty) {
      throw ArgumentError.value(
        operationId,
        'operationId',
        'must not be blank',
      );
    }
    if (!queuedAt.isUtc) {
      throw ArgumentError.value(queuedAt, 'queuedAt', 'must be UTC');
    }
  }

  final T value;
  final String operationId;
  final ChangeKind kind;
  final DateTime queuedAt;

  /// The server version this write was made on. When null the store uses the
  /// `updatedAt` of the row it replaces (the way the Task and Map stores do).
  final DateTime? baseUpdatedAt;
}

/// Tasks, items and projects written together: one local transaction, one
/// outbox row per record. The store writes tasks first, then items, then the
/// project (research: contracts/projects-sync.md, Order).
final class ProjectWriteBatch {
  ProjectWriteBatch({
    required this.ownerId,
    required this.verifyOwner,
    Iterable<ProjectChange<Project>> projects = const [],
    Iterable<ProjectChange<ProjectItem>> items = const [],
    Iterable<TaskWriteRequest> tasks = const [],
  }) : projects = List.unmodifiable(projects),
       items = List.unmodifiable(items),
       tasks = List.unmodifiable(tasks);

  final String ownerId;

  /// Asked once inside the transaction, after everything was read.
  final Future<bool> Function() verifyOwner;
  final List<ProjectChange<Project>> projects;
  final List<ProjectChange<ProjectItem>> items;
  final List<TaskWriteRequest> tasks;

  bool get isEmpty => projects.isEmpty && items.isEmpty && tasks.isEmpty;
}

/// Account-scoped Projects persistence boundary.
abstract interface class ProjectRepository {
  /// Live projects, oldest first.
  Stream<List<Project>> watchProjects(String ownerId);

  /// The tree of one live project, or null when it is missing or deleted.
  /// Re-emits when its project, its items or any project task changes, and
  /// never shows a half-applied transaction.
  Stream<ProjectTree?> watchTree(String ownerId, String projectId);

  /// The tree of every live project (the list page).
  Stream<List<ProjectTree>> watchTrees(String ownerId);

  /// Project and branch names, for the readers of project tasks.
  Stream<ProjectNameIndex> watchNameIndex(String ownerId);
  Future<AppResult<ProjectNameIndex>> readNameIndex(String ownerId);

  Future<AppResult<ProjectTree?>> readTree(String ownerId, String projectId);

  /// The stored project, deleted or not; null when there is none.
  Future<AppResult<Project?>> readProject(String ownerId, String projectId);

  /// The stored branch or note, deleted or not; null when there is none.
  Future<AppResult<ProjectItem?>> readItem(String ownerId, String itemId);

  /// The stored task (through the Tasks port), deleted or not.
  Future<AppResult<Task?>> readTask(String ownerId, String taskId);

  /// The tree of the project that holds [taskId]; null for a standalone or
  /// unknown task. Usable as the sound service's `treeOfTask` callback once
  /// the owner is bound.
  Future<AppResult<ProjectTree?>> treeOfTask(String ownerId, String taskId);

  Future<AppResult<void>> commit(ProjectWriteBatch batch);

  /// Runs [action] as one local transaction; a failure result rolls it back.
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  );
}
