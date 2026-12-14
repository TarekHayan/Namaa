import 'dart:convert';

import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/data/supabase_project_sync_adapter.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

/// A failed page invalidates the entire pass; no partial snapshot is
/// published. Projects are read first, then items.
final class SupabaseProjectReader implements ProjectRemoteReaderPort {
  SupabaseProjectReader({
    required SupabaseProjectGateway gateway,
    ProjectPayloadCodec codec = const ProjectPayloadCodec(),
    this.pageSize = kProjectRemotePageSize,
  }) : _gateway = gateway,
       _codec = codec;

  final SupabaseProjectGateway _gateway;
  final ProjectPayloadCodec _codec;
  final int pageSize;

  @override
  Future<AppResult<ProjectRemoteSnapshot>> readAll(String ownerId) async {
    try {
      if (pageSize < 1) throw ArgumentError.value(pageSize, 'pageSize');
      final projects = <Project>[];
      final items = <ProjectItem>[];
      for (final type in [kProjectEntityType, kProjectItemEntityType]) {
        String? cursor;
        final seen = <String>{};
        do {
          final page = await _gateway.fetchPage(
            expectedOwnerId: ownerId,
            entityType: type,
            pageSize: pageSize,
            cursor: cursor,
          );
          if (page.rows.length > pageSize ||
              (page.rows.isEmpty && page.nextCursor != null)) {
            throw StateError('Incomplete Project page');
          }
          for (final row in page.rows) {
            if (row['owner'] != ownerId) {
              throw StateError('Foreign Project owner');
            }
            final payload = Map<String, dynamic>.from(row['payload'] as Map);
            if (payload['ownerId'] != ownerId ||
                payload['id'] != row['id'] ||
                (type == kProjectItemEntityType &&
                    payload['projectId'] != row['project_id']) ||
                !_sameInstant(payload['updatedAt'], row['updated_at']) ||
                !_sameInstant(payload['deletedAt'], row['deleted_at'])) {
              throw StateError('Project page identity or version mismatch');
            }
            if (type == kProjectEntityType) {
              projects.add(_codec.decodeProject(jsonEncode(payload)));
            } else {
              items.add(_codec.decodeItem(jsonEncode(payload)));
            }
          }
          cursor = page.nextCursor;
          if (cursor != null && !seen.add(cursor)) {
            throw StateError('Repeated Project cursor');
          }
        } while (cursor != null);
      }
      return AppResult.success(
        ProjectRemoteSnapshot(projects: projects, items: items),
      );
    } catch (error) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.cloud,
          messageKey: 'projects.sync.failed',
          occurredAt: DateTime.now().toUtc(),
          technicalCause: error.runtimeType.toString(),
        ),
      );
    }
  }

  static bool _sameInstant(Object? first, Object? second) {
    if (first == null || second == null) return first == null && second == null;
    if (first is! String || second is! String) return false;
    final left = DateTime.tryParse(first);
    final right = DateTime.tryParse(second);
    return left != null && right != null && left.toUtc() == right.toUtc();
  }
}
