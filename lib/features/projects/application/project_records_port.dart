import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

/// Raw project and item records, deleted ones included, for the pair bridge
/// (011 research R6 to R8).
abstract interface class ProjectRecordsPort {
  /// Every stored branch and note of [projectId], live or deleted.
  Future<AppResult<List<ProjectItem>>> readItemsOf(
    String ownerId,
    String projectId,
  );

  /// The live projects whose `linkedMapId` is [mapId], oldest `createdAt`
  /// first, then the smaller id.
  Future<AppResult<List<Project>>> readLiveProjectsLinkedTo(
    String ownerId,
    String mapId,
  );

  /// The deleted projects whose `linkedMapId` is [mapId], the newest deletion
  /// first, then the smaller id (011 research R8, a map converted again).
  Future<AppResult<List<Project>>> readDeletedProjectsLinkedTo(
    String ownerId,
    String mapId,
  );
}
