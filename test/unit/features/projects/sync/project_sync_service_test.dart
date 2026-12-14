import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/application/project_sync_service.dart';

const _a = 'account-a';
const _b = 'account-b';

void main() {
  late List<String> log;
  late _Session session;
  late _Outbound outbound;
  late _Reader reader;
  late _Reconciler reconciler;
  late _Cleanup cleanup;

  ProjectSyncService make({List<ProjectCompletePassHook> hooks = const []}) {
    final service = ProjectSyncService(
      session: session,
      connectivity: const _Connectivity(),
      outbound: outbound,
      remoteReader: reader,
      reconciler: reconciler,
      cleanup: cleanup,
      completePassHooks: hooks,
    );
    addTearDown(service.dispose);
    return service;
  }

  setUp(() {
    log = [];
    session = _Session(_a);
    outbound = _Outbound(log);
    reader = _Reader(log);
    reconciler = _Reconciler(log);
    cleanup = _Cleanup(log);
  });

  test('outbox first, then read, reconcile, cleanup, hooks, ready', () async {
    final service = make(
      hooks: [
        (owner) async {
          log.add('hook:$owner');
          return const AppResult.success(null);
        },
      ],
    );
    expect(service.snapshot.status, ProjectSyncStatus.idle);
    expect((await service.synchronize()).failureOrNull, isNull);
    expect(log, ['outbound', 'read', 'reconcile', 'cleanup', 'hook:$_a']);
    expect(service.snapshot.status, ProjectSyncStatus.ready);
  });

  test('a changed account blocks every later step', () async {
    outbound.onSync = () => session.owner = _b;
    final service = make();
    expect(
      (await service.synchronize()).failureOrNull?.category,
      AppFailureCategory.authorization,
    );
    expect(log, ['outbound']);
    expect(service.snapshot.status, ProjectSyncStatus.failed);
  });

  test('a changed account after the read blocks reconciliation', () async {
    reader.onRead = () => session.owner = _b;
    final service = make();
    await service.synchronize();
    expect(log, ['outbound', 'read']);
  });

  test('a changed account after reconciliation blocks cleanup', () async {
    reconciler.onReconcile = () => session.owner = _b;
    final service = make();
    await service.synchronize();
    expect(log, ['outbound', 'read', 'reconcile']);
    expect(service.snapshot.status, ProjectSyncStatus.failed);
  });

  test('a changed account after cleanup skips the hooks', () async {
    cleanup.onRun = () => session.owner = _b;
    final service = make(
      hooks: [
        (owner) async {
          log.add('hook');
          return const AppResult.success(null);
        },
      ],
    );
    await service.synchronize();
    expect(log, ['outbound', 'read', 'reconcile', 'cleanup']);
  });

  test('an incomplete pass runs no cleanup and no hook', () async {
    outbound.recoverable = 1;
    final service = make(
      hooks: [
        (owner) async {
          log.add('hook');
          return const AppResult.success(null);
        },
      ],
    );
    expect((await service.synchronize()).failureOrNull, isNotNull);
    expect(log, ['outbound', 'read', 'reconcile']);
    expect(service.snapshot.status, ProjectSyncStatus.failed);
  });

  test('a failed read imports nothing and the next pass recovers', () async {
    reader.fail = true;
    final service = make();
    expect((await service.synchronize()).failureOrNull, isNotNull);
    expect(log, ['outbound', 'read']);
    reader.fail = false;
    expect((await service.synchronize()).failureOrNull, isNull);
    expect(log.last, 'cleanup');
  });

  test('a failing hook fails the pass', () async {
    final service = make(
      hooks: [
        (owner) async => AppResult.failure(
          AppFailure.recoverable(
            category: AppFailureCategory.cloud,
            messageKey: 'x',
            occurredAt: DateTime.utc(2026),
          ),
        ),
      ],
    );
    expect((await service.synchronize()).failureOrNull, isNotNull);
    expect(service.snapshot.status, ProjectSyncStatus.failed);
  });
}

final class _Session implements CloudSessionPort {
  _Session(this.owner);
  String owner;
  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);
  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();
  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: owner));
}

final class _Connectivity implements ConnectivityPort {
  const _Connectivity();
  @override
  ConnectivityStatus get current => ConnectivityStatus.online;
  @override
  Stream<ConnectivityStatus> get changes => const Stream.empty();
}

final class _Outbound implements PendingSynchronizationEngine {
  _Outbound(this.log);
  final List<String> log;
  void Function()? onSync;
  int recoverable = 0;
  @override
  Future<AppResult<SyncSummary>> synchronize() async {
    log.add('outbound');
    onSync?.call();
    return AppResult.success(
      SyncSummary(
        acknowledged: 1,
        conflictsRecorded: 0,
        equalTimestampConflicts: 0,
        recoverableFailures: recoverable,
      ),
    );
  }
}

final class _Reader implements ProjectRemoteReaderPort {
  _Reader(this.log);
  final List<String> log;
  bool fail = false;
  void Function()? onRead;
  @override
  Future<AppResult<ProjectRemoteSnapshot>> readAll(String ownerId) async {
    log.add('read');
    onRead?.call();
    if (fail) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.cloud,
          messageKey: 'projects.sync.failed',
          occurredAt: DateTime.utc(2026, 12, 14),
        ),
      );
    }
    return AppResult.success(ProjectRemoteSnapshot(projects: [], items: []));
  }
}

final class _Reconciler implements ProjectReconciliationPort {
  _Reconciler(this.log);
  final List<String> log;
  void Function()? onReconcile;
  @override
  Future<AppResult<ProjectReconciliationSummary>> reconcile({
    required String ownerId,
    required ProjectRemoteSnapshot remote,
  }) async {
    log.add('reconcile');
    onReconcile?.call();
    return const AppResult.success(
      ProjectReconciliationSummary(
        imported: 0,
        conflictsRecorded: 0,
        equalTimestampConflicts: 0,
      ),
    );
  }
}

final class _Cleanup implements DeletedProjectCleanupPort {
  _Cleanup(this.log);
  final List<String> log;
  void Function()? onRun;
  @override
  Future<AppResult<DeletedProjectCleanupSummary>> run({
    required String ownerId,
    required Future<bool> Function() verifyOwner,
  }) async {
    log.add('cleanup');
    onRun?.call();
    return const AppResult.success(DeletedProjectCleanupSummary.none);
  }
}
