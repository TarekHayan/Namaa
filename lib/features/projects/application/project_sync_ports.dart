import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

/// Published only after every page of both record types has been read.
final class ProjectRemoteSnapshot {
  ProjectRemoteSnapshot({
    required Iterable<Project> projects,
    required Iterable<ProjectItem> items,
  }) : projects = List.unmodifiable(projects),
       items = List.unmodifiable(items);

  final List<Project> projects;
  final List<ProjectItem> items;
}

abstract interface class ProjectRemoteReaderPort {
  /// Every project, then every item of [ownerId]; a failed page fails the
  /// whole read and nothing partial is returned.
  Future<AppResult<ProjectRemoteSnapshot>> readAll(String ownerId);
}

final class ProjectReconciliationSummary {
  const ProjectReconciliationSummary({
    required this.imported,
    required this.conflictsRecorded,
    required this.equalTimestampConflicts,
  });
  final int imported;
  final int conflictsRecorded;
  final int equalTimestampConflicts;
}

abstract interface class ProjectReconciliationPort {
  Future<AppResult<ProjectReconciliationSummary>> reconcile({
    required String ownerId,
    required ProjectRemoteSnapshot remote,
  });
}

/// Raw records (deleted ones too) for inbound reconciliation.
abstract interface class ProjectReconciliationStorePort {
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  );

  /// The stored record encoded as its payload, or null when there is none.
  Future<AppResult<String?>> readPayload({
    required String ownerId,
    required String entityType,
    required String entityId,
  });

  /// Writes a remote version locally without queueing anything.
  Future<AppResult<void>> applyInbound({
    required String entityType,
    required String payload,
  });

  Future<AppResult<bool>> hasPendingChange({
    required String ownerId,
    required String entityType,
    required String entityId,
  });
}

/// Reads for the cleanup of records under a deleted project (research R9).
abstract interface class ProjectCleanupStorePort {
  /// Deleted projects of [ownerId]: project id to its `deletedAt`.
  Future<AppResult<Map<String, DateTime>>> readDeletedProjects(String ownerId);

  /// Live items whose project is deleted, oldest id first.
  Future<AppResult<List<ProjectItem>>> readLiveItemsOfDeletedProjects(
    String ownerId,
  );
}

final class DeletedProjectCleanupSummary {
  const DeletedProjectCleanupSummary({
    required this.deletedTasks,
    required this.deletedItems,
  });
  static const none = DeletedProjectCleanupSummary(
    deletedTasks: 0,
    deletedItems: 0,
  );
  final int deletedTasks;
  final int deletedItems;
}

abstract interface class DeletedProjectCleanupPort {
  /// Deletes the live tasks and items under deleted projects through the
  /// ordinary writes and keeps each live version as a conflict record.
  /// Deterministic: the same inputs write the same versions on any device,
  /// and a second run has nothing to do.
  Future<AppResult<DeletedProjectCleanupSummary>> run({
    required String ownerId,
    required Future<bool> Function() verifyOwner,
  });
}
