/// Safe-fail test-double registration surface for the Foundation composition
/// root.
///
/// Every adapter reports a blocking configuration failure instead of touching
/// infrastructure, so an unconfigured or misconfigured app still boots into a
/// safe startup state
/// (specs/001-namaa-foundation/contracts/application-boundaries.md).
library;

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_state.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_reconciliation.dart';
import 'package:namma_project/features/tasks/application/task_remote_reader.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

/// Message key reported by every unconfigured adapter.
const String kFoundationUnconfiguredMessageKey = kMessageKeyUnconfigured;

AppFailure _unconfiguredFailure() => AppFailure.blocking(
  category: AppFailureCategory.configuration,
  messageKey: kFoundationUnconfiguredMessageKey,
  // Fixed deterministic instant; the unconfigured double has no clock.
  occurredAt: DateTime.utc(1970),
);

class UnconfiguredLocalStore implements LocalStorePort {
  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult<String?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> savePreference(String key, String value) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> commitLocalChange(
    LocalRecordChange change,
    PendingChangeRequest pending,
  ) async => AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<List<PendingChangeRecord>>> readPendingChanges(
    String accountId,
  ) async =>
      AppResult<List<PendingChangeRecord>>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> acknowledgeChange(
    String operationId,
    String acknowledgementId,
    DateTime acknowledgedVersion,
  ) async => AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> recordRecoverableFailure(
    String operationId,
    String summary,
  ) async => AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> markChangeConflicted(String operationId) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> recordConflict(ConflictRecordInput conflict) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> recordConflictAndFinalize({
    required ConflictRecordInput conflict,
    required String operationId,
  }) async => AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<MigrationOutcome>> runMigration(
    int targetSchemaVersion,
  ) async => AppResult<MigrationOutcome>.failure(_unconfiguredFailure());
}

class UnconfiguredCloudSession implements CloudSessionPort {
  @override
  Future<AppResult<void>> initialize() async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult<CloudSyncContext>.failure(_unconfiguredFailure());
}

class UnconfiguredCloudSync implements CloudSyncPort {
  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(
    OutboundChange change,
  ) async => AppResult<DispatchOutcome>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) async => AppResult<RemoteVersion?>.failure(_unconfiguredFailure());
}

class UnconfiguredCredentialVault implements CredentialVaultPort {
  @override
  Future<AppResult<String?>> readSecret(String key) async =>
      AppResult<String?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> writeSecret(String key, String secret) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> deleteSecret(String key) async =>
      AppResult<void>.failure(_unconfiguredFailure());
}

class UnconfiguredConnectivity implements ConnectivityPort {
  @override
  ConnectivityStatus get current => ConnectivityStatus.offline;

  @override
  Stream<ConnectivityStatus> get changes => const Stream.empty();
}

class UnconfiguredPlatformCapability implements PlatformCapabilityPort {
  @override
  Future<AppResult<List<PlatformCapability>>> report() async =>
      AppResult<List<PlatformCapability>>.failure(_unconfiguredFailure());
}

/// Safe-fail synchronization engine for the unconfigured environment.
class UnconfiguredEngine implements PendingSynchronizationEngine {
  @override
  Future<AppResult<SyncSummary>> synchronize() async =>
      AppResult<SyncSummary>.failure(_unconfiguredFailure());
}

class UnconfiguredTaskRepository implements TaskRepository {
  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) async => AppResult<T>.failure(_unconfiguredFailure());
  @override
  Future<AppResult<void>> applyInboundTask(Task task) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> commitTask(TaskWriteRequest request) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<bool>> hasPendingChange({
    required String accountId,
    required String taskId,
  }) async => AppResult<bool>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<Task?>> readTask({
    required String accountId,
    required String taskId,
  }) async => AppResult<Task?>.failure(_unconfiguredFailure());

  @override
  Stream<List<Task>> watchProjectTasks(String accountId) =>
      Stream<List<Task>>.error(_unconfiguredFailure());

  @override
  Stream<List<Task>> watchTasks(String accountId) =>
      Stream<List<Task>>.error(_unconfiguredFailure());

  @override
  Stream<List<TaskConflictRecord>> watchConflicts(String accountId) =>
      Stream<List<TaskConflictRecord>>.error(_unconfiguredFailure());
}

class UnconfiguredProjectRepository implements ProjectRepository {
  @override
  Stream<List<Project>> watchProjects(String ownerId) =>
      Stream<List<Project>>.error(_unconfiguredFailure());

  @override
  Stream<ProjectTree?> watchTree(String ownerId, String projectId) =>
      Stream<ProjectTree?>.error(_unconfiguredFailure());

  @override
  Stream<List<ProjectTree>> watchTrees(String ownerId) =>
      Stream<List<ProjectTree>>.error(_unconfiguredFailure());

  @override
  Stream<ProjectNameIndex> watchNameIndex(String ownerId) =>
      Stream<ProjectNameIndex>.error(_unconfiguredFailure());

  @override
  Future<AppResult<ProjectNameIndex>> readNameIndex(String ownerId) async =>
      AppResult<ProjectNameIndex>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<ProjectTree?>> readTree(
    String ownerId,
    String projectId,
  ) async => AppResult<ProjectTree?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<Project?>> readProject(
    String ownerId,
    String projectId,
  ) async => AppResult<Project?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<ProjectItem?>> readItem(
    String ownerId,
    String itemId,
  ) async => AppResult<ProjectItem?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<Task?>> readTask(String ownerId, String taskId) async =>
      AppResult<Task?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<ProjectTree?>> treeOfTask(
    String ownerId,
    String taskId,
  ) async => AppResult<ProjectTree?>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> commit(ProjectWriteBatch batch) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) async => AppResult<T>.failure(_unconfiguredFailure());
}

class UnconfiguredTaskRemoteReader
    implements TaskRemoteReaderPort, TaskAwardRemoteReaderPort {
  @override
  Future<AppResult<List<Task>>> readAllTasks(String accountId) async =>
      AppResult<List<Task>>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<List<TaskCompletionAward>>> readAllTaskAwards(
    String accountId,
  ) async =>
      AppResult<List<TaskCompletionAward>>.failure(_unconfiguredFailure());
}

class UnconfiguredTaskReconciler implements TaskReconciliationPort {
  @override
  Future<AppResult<TaskReconciliationSummary>> reconcile({
    required String accountId,
    required List<Task> remoteTasks,
  }) async =>
      AppResult<TaskReconciliationSummary>.failure(_unconfiguredFailure());
}

class UnconfiguredAwardLedger
    implements AwardLedgerPort, SharedAwardLedgerPort {
  @override
  Future<AppResult<AwardInsertOutcome>> insertOnce(
    TaskCompletionAward award,
  ) async => AppResult<AwardInsertOutcome>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> applyRemoteAward(TaskCompletionAward award) async =>
      AppResult<void>.failure(_unconfiguredFailure());

  @override
  Future<AppResult<TaskCompletionAward?>> readAward({
    required String accountId,
    required String source,
    required String sourceId,
  }) async => AppResult<TaskCompletionAward?>.failure(_unconfiguredFailure());

  @override
  Stream<List<TaskCompletionAward>> watchAwards(String accountId) =>
      Stream<List<TaskCompletionAward>>.error(_unconfiguredFailure());

  @override
  Future<AppResult<AwardInsertOutcome>> insertSharedOnce(XpAward award) async =>
      AppResult.failure(_unconfiguredFailure());

  @override
  Future<AppResult<void>> applyRemoteSharedAward(XpAward award) async =>
      AppResult.failure(_unconfiguredFailure());

  @override
  Future<AppResult<XpAward?>> readSharedAward({
    required String accountId,
    required String source,
    required String sourceId,
  }) async => AppResult.failure(_unconfiguredFailure());

  @override
  Stream<List<XpAward>> watchSharedAwards(String accountId) =>
      Stream.error(_unconfiguredFailure());
}

class UnconfiguredTaskCompletionUnitOfWork implements TaskCompletionUnitOfWork {
  @override
  Future<AppResult<void>> commit(TaskCompletionCommit request) async =>
      AppResult<void>.failure(_unconfiguredFailure());
}
