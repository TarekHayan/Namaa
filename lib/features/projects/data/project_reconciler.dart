import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/sync_versions.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/core/domain/values/version_source.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';

/// Writes remote versions locally without queueing. A record with queued local
/// edits is never overwritten silently: the losing version becomes a visible
/// conflict record. Both writes of one pass share one transaction.
final class ProjectReconciler implements ProjectReconciliationPort {
  ProjectReconciler({
    required ProjectReconciliationStorePort store,
    required LocalStorePort localStore,
    ProjectPayloadCodec codec = const ProjectPayloadCodec(),
    DateTime Function()? detectedAt,
  }) : _store = store,
       _localStore = localStore,
       _codec = codec,
       _detectedAt = detectedAt ?? (() => DateTime.now().toUtc());

  final ProjectReconciliationStorePort _store;
  final LocalStorePort _localStore;
  final ProjectPayloadCodec _codec;
  final DateTime Function() _detectedAt;

  @override
  Future<AppResult<ProjectReconciliationSummary>> reconcile({
    required String ownerId,
    required ProjectRemoteSnapshot remote,
  }) async {
    if (remote.projects.any((e) => e.accountId != ownerId) ||
        remote.items.any((e) => e.accountId != ownerId)) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.authorization,
          messageKey: 'projects.sync.failed',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    }
    return _store.runInTransaction(() async {
      var imported = 0;
      var conflicts = 0;
      var equal = 0;
      final records = <_Record>[
        for (final project in remote.projects)
          _Record(
            kProjectEntityType,
            project.id,
            _codec.encodeProject(project),
            project.updatedAt,
          ),
        for (final item in remote.items)
          _Record(
            kProjectItemEntityType,
            item.id,
            _codec.encodeItem(item),
            item.updatedAt,
          ),
      ];
      final pendingRead = await _localStore.readPendingChanges(ownerId);
      if (pendingRead.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final pendingVersions = PendingSyncVersions.index(
        pendingRead.valueOrNull!,
      );
      for (final record in records) {
        final read = await _store.readPayload(
          ownerId: ownerId,
          entityType: record.type,
          entityId: record.id,
        );
        if (read.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        final localPayload = read.valueOrNull;
        if (localPayload == null) {
          final applied = await _store.applyInbound(
            entityType: record.type,
            payload: record.payload,
          );
          if (applied.failureOrNull case final failure?) {
            return AppResult.failure(failure);
          }
          imported++;
          continue;
        }
        if (localPayload == record.payload) continue;
        final localMap = jsonDecode(localPayload) as Map<String, dynamic>;
        final localAt = DateTime.parse(localMap['updatedAt'] as String).toUtc();
        final comparison = record.updatedAt.compareTo(localAt);
        final pending = await _store.hasPendingChange(
          ownerId: ownerId,
          entityType: record.type,
          entityId: record.id,
        );
        if (pending.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        final hasPending = pending.valueOrNull == true;
        if (hasPending &&
            comparison != 0 &&
            (pendingVersions[(record.type, record.id)]?.knows(
                  record.updatedAt,
                ) ??
                false)) {
          // The remote is the base of the queued edit: keep local for upload.
          continue;
        }
        if (!hasPending && comparison > 0 && _sameIdentity(record, localMap)) {
          final applied = await _store.applyInbound(
            entityType: record.type,
            payload: record.payload,
          );
          if (applied.failureOrNull case final failure?) {
            return AppResult.failure(failure);
          }
          imported++;
          continue;
        }
        // A real clash. An item that changed kind or project is never
        // applied (the server refuses it too); the local version stays.
        final remoteWins = comparison > 0 && _sameIdentity(record, localMap);
        final activePayload = remoteWins ? record.payload : localPayload;
        final retainedPayload = remoteWins ? localPayload : record.payload;
        final activeAt = remoteWins ? record.updatedAt : localAt;
        final retainedAt = remoteWins ? localAt : record.updatedAt;
        final recorded = await _localStore.recordConflict(
          ConflictRecordInput(
            conflictId: syncConflictId(
              accountId: ownerId,
              entityType: record.type,
              entityId: record.id,
              activeAt: activeAt,
              retainedAt: retainedAt,
              activePayload: activePayload,
              retainedPayload: retainedPayload,
            ),
            accountId: ownerId,
            entityType: record.type,
            entityId: record.id,
            activeVersion: RecordVersionInput(
              source: remoteWins ? VersionSource.remote : VersionSource.local,
              versionTimestamp: activeAt,
              payload: activePayload,
            ),
            retainedVersion: RecordVersionInput(
              source: remoteWins ? VersionSource.local : VersionSource.remote,
              versionTimestamp: retainedAt,
              payload: retainedPayload,
            ),
            detectedAt: _detectedAt(),
          ),
        );
        if (recorded.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        conflicts++;
        if (comparison == 0) equal++;
        if (remoteWins) {
          final applied = await _store.applyInbound(
            entityType: record.type,
            payload: record.payload,
          );
          if (applied.failureOrNull case final failure?) {
            return AppResult.failure(failure);
          }
          imported++;
        }
      }
      return AppResult.success(
        ProjectReconciliationSummary(
          imported: imported,
          conflictsRecorded: conflicts,
          equalTimestampConflicts: equal,
        ),
      );
    });
  }

  /// An item's kind and project never change; everything else is free.
  bool _sameIdentity(_Record record, Map<String, dynamic> local) {
    if (record.type != kProjectItemEntityType) return true;
    final remote = jsonDecode(record.payload) as Map<String, dynamic>;
    return remote['kind'] == local['kind'] &&
        remote['projectId'] == local['projectId'];
  }
}

final class _Record {
  const _Record(this.type, this.id, this.payload, this.updatedAt);
  final String type;
  final String id;
  final String payload;
  final DateTime updatedAt;
}
