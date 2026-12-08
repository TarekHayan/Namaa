import 'dart:convert';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import 'drift_focus_session_repository.dart';
import 'focus_remote_models.dart';
import 'supabase_focus_gateway.dart';

/// The Focus outbound dispatcher (contracts/focus-sync.md): maps the outbox
/// `focus_session` / `create` operation onto `apply_focus_session_v1`, checks
/// the signed-in owner, then settles the canonical award and session locally in
/// one transaction before acknowledging.
final class SupabaseFocusSyncAdapter implements CloudSyncPort {
  const SupabaseFocusSyncAdapter({
    required SupabaseFocusGateway gateway,
    required DriftFocusSessionRepository repository,
  }) : _gateway = gateway,
       _repository = repository;

  final SupabaseFocusGateway _gateway;
  final DriftFocusSessionRepository _repository;

  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(
    OutboundChange change,
  ) async {
    try {
      if (change.entityType != kFocusSessionEntityType ||
          change.kind != ChangeKind.create) {
        throw const FormatException('Unsupported Focus operation');
      }
      if (change.operationId.trim().isEmpty ||
          change.operationId.length > 128) {
        throw const FormatException('Invalid Focus operation_id');
      }
      final decoded = jsonDecode(change.payload);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Focus operation payload must be an object',
        );
      }
      final session = FocusRemoteModels.session(decoded, change.accountId);
      if (session.sessionId != change.entityId) {
        throw const FormatException('Focus outbox entityId mismatch');
      }
      if (session.completedAtUtc != change.versionTimestamp) {
        throw const FormatException('Focus outbox versionTimestamp mismatch');
      }
      final receipt = await _gateway.applySession(
        expectedAccountId: change.accountId,
        session: session,
        operationId: change.operationId,
      );
      if (_gateway.currentAccountId != change.accountId) {
        throw StateError('Focus owner changed before settlement');
      }
      final settled = await _repository.finalizeReceipt(
        accountId: change.accountId,
        receipt: receipt,
      );
      if (settled.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      // The generic coordinator performs the only outbox acknowledgement.
      return AppResult.success(
        DispatchAcknowledged(
          acknowledgementId: receipt.operationId,
          remoteVersionTimestamp: receipt.session.completedAtUtc,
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
      if (entityType != kFocusSessionEntityType) {
        throw const FormatException('Unsupported Focus entity');
      }
      final owner = _gateway.currentAccountId;
      if (owner == null) {
        throw StateError('Focus owner missing');
      }
      final session = await _gateway.fetchSession(
        expectedAccountId: owner,
        sessionId: entityId,
      );
      return AppResult.success(
        session == null
            ? null
            : RemoteVersion(
                entityType: entityType,
                entityId: entityId,
                versionTimestamp: session.completedAtUtc,
                payload: FocusRemoteModels.payload(session),
              ),
      );
    } catch (error) {
      return AppResult.failure(_failure(error));
    }
  }

  AppFailure _failure(Object error) => AppFailure.recoverable(
    category: AppFailureCategory.cloud,
    messageKey: 'focus.sync.failed',
    occurredAt: DateTime.now().toUtc(),
    technicalCause: error.runtimeType.toString(),
  );
}
