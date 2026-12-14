import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';

enum ProjectSyncStatus { idle, synchronizing, ready, failed }

final class ProjectSyncSnapshot {
  const ProjectSyncSnapshot({required this.status, this.lastFailure});
  final ProjectSyncStatus status;
  final AppFailure? lastFailure;
}

/// A success result means the pass was complete: the outbox had no
/// recoverable failure and no open clash, and both record types were read to
/// the end and reconciled.
final class ProjectSyncSummary {
  const ProjectSyncSummary({
    required this.outbound,
    required this.inbound,
    required this.cleanup,
  });
  final SyncSummary outbound;
  final ProjectReconciliationSummary inbound;
  final DeletedProjectCleanupSummary cleanup;
}

/// A step that may run only after a complete pass (for example the linked
/// pair reconciler); a failure fails the pass.
typedef ProjectCompletePassHook =
    Future<AppResult<void>> Function(String owner);

/// Stable outbox first, then one complete owner snapshot (projects, items).
/// Every await that can touch owner data is followed by a session check.
final class ProjectSyncService {
  ProjectSyncService({
    required CloudSessionPort session,
    required ConnectivityPort connectivity,
    required PendingSynchronizationEngine outbound,
    required ProjectRemoteReaderPort remoteReader,
    required ProjectReconciliationPort reconciler,
    required DeletedProjectCleanupPort cleanup,
    List<ProjectCompletePassHook> completePassHooks = const [],
  }) : _session = session,
       _connectivity = connectivity,
       _outbound = outbound,
       _remoteReader = remoteReader,
       _reconciler = reconciler,
       _cleanup = cleanup,
       _hooks = List.unmodifiable(completePassHooks) {
    _connectivitySubscription = _connectivity.changes.listen((status) {
      if (status == ConnectivityStatus.online) unawaited(synchronize());
    });
    _sessionSubscription = _session.observeSession().listen((snapshot) {
      final account = snapshot.status == CloudSessionStatus.signedIn
          ? snapshot.accountId
          : null;
      if (account != _currentOwnerId) {
        _currentOwnerId = account;
        _emit(const ProjectSyncSnapshot(status: ProjectSyncStatus.idle));
      }
      if (account != null &&
          _connectivity.current == ConnectivityStatus.online) {
        unawaited(synchronize());
      }
    });
  }

  final CloudSessionPort _session;
  final ConnectivityPort _connectivity;
  final PendingSynchronizationEngine _outbound;
  final ProjectRemoteReaderPort _remoteReader;
  final ProjectReconciliationPort _reconciler;
  final DeletedProjectCleanupPort _cleanup;
  final List<ProjectCompletePassHook> _hooks;
  final StreamController<ProjectSyncSnapshot> _snapshots =
      StreamController.broadcast(sync: true);
  late final StreamSubscription<ConnectivityStatus> _connectivitySubscription;
  late final StreamSubscription<CloudSessionSnapshot> _sessionSubscription;
  ProjectSyncSnapshot _snapshot = const ProjectSyncSnapshot(
    status: ProjectSyncStatus.idle,
  );
  String? _currentOwnerId;
  Future<AppResult<ProjectSyncSummary>>? _active;
  bool _rerun = false;
  bool _disposed = false;

  ProjectSyncSnapshot get snapshot => _snapshot;
  Stream<ProjectSyncSnapshot> get snapshots => _snapshots.stream;

  Future<AppResult<ProjectSyncSummary>> synchronize() {
    if (_active case final current?) {
      _rerun = true;
      return current;
    }
    final result = _drain();
    _active = result;
    return result;
  }

  Future<AppResult<ProjectSyncSummary>> _drain() async {
    try {
      late AppResult<ProjectSyncSummary> result;
      do {
        _rerun = false;
        result = await _run();
      } while (_rerun && !_disposed);
      return result;
    } finally {
      _active = null;
    }
  }

  Future<AppResult<ProjectSyncSummary>> _run() async {
    if (_disposed) return _fail(_failure(AppFailureCategory.configuration));
    _emit(const ProjectSyncSnapshot(status: ProjectSyncStatus.synchronizing));
    final context = await _session.obtainSyncContext();
    if (context.failureOrNull case final failure?) return _fail(failure);
    final owner = context.valueOrNull!.accountId;
    _currentOwnerId = owner;
    if (_connectivity.current == ConnectivityStatus.offline) {
      return _fail(_failure(AppFailureCategory.network));
    }
    final outbound = await _outbound.synchronize();
    if (!await _stillOwner(owner)) return _lostSession();
    if (outbound.failureOrNull case final failure?) return _fail(failure);
    final remote = await _remoteReader.readAll(owner);
    if (!await _stillOwner(owner)) return _lostSession();
    if (remote.failureOrNull case final failure?) return _fail(failure);
    final inbound = await _reconciler.reconcile(
      ownerId: owner,
      remote: remote.valueOrNull!,
    );
    if (!await _stillOwner(owner)) return _lostSession();
    if (inbound.failureOrNull case final failure?) return _fail(failure);
    final sent = outbound.valueOrNull!;
    if (sent.recoverableFailures > 0 ||
        sent.equalTimestampConflicts > 0 ||
        inbound.valueOrNull!.equalTimestampConflicts > 0) {
      // Not a complete pass: nothing below may rely on the data.
      return _fail(_failure(AppFailureCategory.cloud));
    }
    final cleaned = await _cleanup.run(
      ownerId: owner,
      verifyOwner: () => _stillOwner(owner),
    );
    if (!await _stillOwner(owner)) return _lostSession();
    if (cleaned.failureOrNull case final failure?) return _fail(failure);
    for (final hook in _hooks) {
      final result = await hook(owner);
      if (!await _stillOwner(owner)) return _lostSession();
      if (result.failureOrNull case final failure?) return _fail(failure);
    }
    _emit(const ProjectSyncSnapshot(status: ProjectSyncStatus.ready));
    return AppResult.success(
      ProjectSyncSummary(
        outbound: sent,
        inbound: inbound.valueOrNull!,
        cleanup: cleaned.valueOrNull!,
      ),
    );
  }

  AppResult<ProjectSyncSummary> _lostSession() =>
      _fail(_failure(AppFailureCategory.authorization));

  Future<bool> _stillOwner(String owner) async =>
      !_disposed &&
      (await _session.obtainSyncContext()).valueOrNull?.accountId == owner;

  AppResult<ProjectSyncSummary> _fail(AppFailure failure) {
    _emit(
      ProjectSyncSnapshot(
        status: ProjectSyncStatus.failed,
        lastFailure: failure,
      ),
    );
    return AppResult.failure(failure);
  }

  void _emit(ProjectSyncSnapshot value) {
    _snapshot = value;
    if (!_snapshots.isClosed) _snapshots.add(value);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _connectivitySubscription.cancel();
    await _sessionSubscription.cancel();
    await _snapshots.close();
  }

  static AppFailure _failure(AppFailureCategory category) =>
      AppFailure.recoverable(
        category: category,
        messageKey: 'projects.sync.failed',
        occurredAt: DateTime.now().toUtc(),
      );
}
