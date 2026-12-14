import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const kProjectRemotePageSize = 100;
const kProjectEntityTypes = <String>{
  kProjectEntityType,
  kProjectItemEntityType,
};

final class ProjectRemotePage {
  const ProjectRemotePage({required this.rows, this.nextCursor});
  final List<Map<String, dynamic>> rows;
  final String? nextCursor;
}

abstract interface class SupabaseProjectGateway {
  String? get currentAccountId;

  Future<Map<String, dynamic>> applyChange({
    required String expectedOwnerId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required String operationId,
    required String kind,
    required DateTime updatedAt,
    DateTime? baseUpdatedAt,
  });

  /// One page of the owner's rows of [entityType], ordered by id. With
  /// [onlyId] the page holds that record or nothing.
  Future<ProjectRemotePage> fetchPage({
    required String expectedOwnerId,
    required String entityType,
    required int pageSize,
    String? cursor,
    String? onlyId,
  });
}

final class SupabaseProjectGatewayImpl implements SupabaseProjectGateway {
  SupabaseProjectGatewayImpl(this._client);
  final SupabaseClient _client;

  @override
  String? get currentAccountId => _client.auth.currentUser?.id;

  void _checkOwner(String expected) {
    if (currentAccountId != expected) {
      throw StateError('Project sync account changed');
    }
  }

  @override
  Future<Map<String, dynamic>> applyChange({
    required String expectedOwnerId,
    required String entityType,
    required String entityId,
    required Map<String, dynamic> payload,
    required String operationId,
    required String kind,
    required DateTime updatedAt,
    DateTime? baseUpdatedAt,
  }) async {
    _checkOwner(expectedOwnerId);
    final result = await _client.rpc<dynamic>(
      'apply_project_change_v1',
      params: {
        'p_entity_type': entityType,
        'p_id': entityId,
        'p_payload': payload,
        'p_operation_id': operationId,
        'p_updated_at': updatedAt.toUtc().toIso8601String(),
        'p_kind': kind,
        'p_base_updated_at': baseUpdatedAt?.toUtc().toIso8601String(),
      },
    );
    _checkOwner(expectedOwnerId);
    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first as Map);
    }
    if (result is Map) return Map<String, dynamic>.from(result);
    throw StateError('Project mutation returned no receipt');
  }

  @override
  Future<ProjectRemotePage> fetchPage({
    required String expectedOwnerId,
    required String entityType,
    required int pageSize,
    String? cursor,
    String? onlyId,
  }) async {
    _checkOwner(expectedOwnerId);
    final table = switch (entityType) {
      kProjectEntityType => 'projects',
      kProjectItemEntityType => 'project_items',
      _ => throw const FormatException('Unsupported Project entity type'),
    };
    final offset = cursor == null ? 0 : int.parse(cursor);
    if (offset < 0 || pageSize < 1) throw const FormatException('Invalid page');
    var filter = _client.from(table).select().eq('owner', expectedOwnerId);
    if (onlyId != null) filter = filter.eq('id', onlyId);
    final result = await filter
        .order('id')
        .range(offset, offset + pageSize - 1);
    _checkOwner(expectedOwnerId);
    final rows = [
      for (final row in result) Map<String, dynamic>.from(row as Map),
    ];
    return ProjectRemotePage(
      rows: rows,
      nextCursor: rows.length == pageSize ? '${offset + rows.length}' : null,
    );
  }
}

/// Sends `project` and `project_item` outbox rows to
/// `apply_project_change_v1` (contracts/projects-sync.md).
final class SupabaseProjectSyncAdapter implements CloudSyncPort {
  SupabaseProjectSyncAdapter({required SupabaseProjectGateway gateway})
    : _gateway = gateway;
  final SupabaseProjectGateway _gateway;
  final ProjectPayloadCodec _codec = const ProjectPayloadCodec();

  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(
    OutboundChange change,
  ) async {
    try {
      if (!kProjectEntityTypes.contains(change.entityType)) {
        throw const FormatException('Unsupported Project entity type');
      }
      final payload = Map<String, dynamic>.from(
        jsonDecode(change.payload) as Map,
      );
      final ({String id, String owner, DateTime at, DateTime? deleted}) head;
      if (change.entityType == kProjectEntityType) {
        final value = _codec.decodeProject(change.payload);
        head = (
          id: value.id,
          owner: value.accountId,
          at: value.updatedAt,
          deleted: value.deletedAt,
        );
      } else {
        final value = _codec.decodeItem(change.payload);
        head = (
          id: value.id,
          owner: value.accountId,
          at: value.updatedAt,
          deleted: value.deletedAt,
        );
      }
      if (head.owner != change.accountId ||
          head.id != change.entityId ||
          head.at != change.versionTimestamp ||
          (head.deleted != null) != (change.kind == ChangeKind.delete)) {
        throw const FormatException('Project operation identity mismatch');
      }
      final row = await _gateway.applyChange(
        expectedOwnerId: change.accountId,
        entityType: change.entityType,
        entityId: change.entityId,
        payload: payload,
        operationId: change.operationId,
        kind: change.kind.name,
        updatedAt: change.versionTimestamp,
        baseUpdatedAt: change.baseUpdatedAt,
      );
      if (row['owner'] != change.accountId ||
          row['operation_id'] != change.operationId ||
          row['entity_type'] != change.entityType ||
          row['id'] != change.entityId) {
        throw StateError('Project receipt identity mismatch');
      }
      if (row['payload'] case final Map<String, dynamic> receiptPayload) {
        if (receiptPayload['ownerId'] != change.accountId) {
          throw StateError('Foreign Project receipt payload');
        }
      } else {
        throw StateError('Project receipt payload missing');
      }
      if (row['conflict_detected'] == true) {
        final resultAt = DateTime.parse(row['updated_at'] as String).toUtc();
        final retainedAt = row['retained_updated_at'] == null
            ? null
            : DateTime.parse(row['retained_updated_at'] as String).toUtc();
        final weWon = resultAt == change.versionTimestamp;
        final competingAt = weWon ? retainedAt : resultAt;
        final competing = weWon ? row['retained_payload'] : row['payload'];
        if (competingAt != null) {
          return AppResult.success(
            DispatchVersionConflict(
              remoteVersionTimestamp: competingAt,
              remotePayload: competing == null ? null : jsonEncode(competing),
            ),
          );
        }
      }
      return AppResult.success(
        DispatchAcknowledged(
          acknowledgementId: change.operationId,
          remoteVersionTimestamp: DateTime.parse(
            row['updated_at'] as String,
          ).toUtc(),
        ),
      );
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) async {
    try {
      if (!kProjectEntityTypes.contains(entityType)) {
        throw const FormatException('Unsupported Project entity type');
      }
      final owner = _gateway.currentAccountId;
      if (owner == null) throw StateError('Not authenticated');
      final page = await _gateway.fetchPage(
        expectedOwnerId: owner,
        entityType: entityType,
        pageSize: 1,
        onlyId: entityId,
      );
      for (final row in page.rows) {
        if (row['owner'] != owner) throw StateError('Foreign Project owner');
        if (row['id'] != entityId) continue;
        final payload = Map<String, dynamic>.from(row['payload'] as Map);
        if (payload['ownerId'] != owner ||
            payload['id'] != entityId ||
            DateTime.parse(payload['updatedAt'] as String).toUtc() !=
                DateTime.parse(row['updated_at'] as String).toUtc() ||
            (payload['deletedAt'] == null) != (row['deleted_at'] == null)) {
          throw StateError('Project remote version identity mismatch');
        }
        return AppResult.success(
          RemoteVersion(
            entityType: entityType,
            entityId: entityId,
            versionTimestamp: DateTime.parse(
              row['updated_at'] as String,
            ).toUtc(),
            payload: jsonEncode(payload),
          ),
        );
      }
      return const AppResult.success(null);
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }
}

AppFailure _failure(Object error) => AppFailure.recoverable(
  category: AppFailureCategory.cloud,
  messageKey: 'projects.sync.failed',
  occurredAt: DateTime.now().toUtc(),
  technicalCause: error.runtimeType.toString(),
);
