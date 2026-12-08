import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';
import 'package:namma_project/features/focus/application/focus_sync_service.dart';
import 'package:namma_project/features/qiyam/application/qiyam_inbound_sync_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_sync_service.dart';

/// T067: `FocusSyncService` runs outbound then inbound for the current owner on
/// sign-in and reconnect, respects owner scope, and isolates failures without
/// throwing or blocking other features' sync.
void main() {
  test('runs outbound before inbound and returns both summaries', () async {
    final log = <String>[];
    final session = _FakeSession();
    final connectivity = _FakeConnectivity();
    final service = FocusSyncService(
      session: session,
      connectivity: connectivity,
      outbound: _FakeOutbound(log),
      inbound: _FakeFocusInbound(log),
    );
    addTearDown(service.dispose);

    final result = await service.synchronize();
    expect(result.failureOrNull, isNull);
    expect(log, ['outbound', 'inbound:owner-a']);
    final summary = result.valueOrNull!;
    expect(summary.outbound.acknowledged, 1);
    expect(summary.inbound.importedSessions, 2);
    expect(summary.inbound.importedAwards, 2);
    expect(summary.inbound.integrityWarnings, 0);
  });

  test('triggers automatically on sign-in and on reconnect', () async {
    final log = <String>[];
    final session = _FakeSession(initialAccount: null);
    final connectivity = _FakeConnectivity();
    final inbound = _FakeFocusInbound(log);
    final service = FocusSyncService(
      session: session,
      connectivity: connectivity,
      outbound: _FakeOutbound(log),
      inbound: inbound,
    );
    addTearDown(service.dispose);

    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(log, ['outbound', 'inbound:owner-a']);

    connectivity.emit(ConnectivityStatus.offline);
    await Future<void>.delayed(Duration.zero);
    expect(log, ['outbound', 'inbound:owner-a']);

    connectivity.emit(ConnectivityStatus.online);
    await Future<void>.delayed(Duration.zero);
    expect(log, ['outbound', 'inbound:owner-a', 'outbound', 'inbound:owner-a']);
  });

  test('does not sync while offline and returns recoverable network '
      'failure', () async {
    final log = <String>[];
    final service = FocusSyncService(
      session: _FakeSession(),
      connectivity: _FakeConnectivity(ConnectivityStatus.offline),
      outbound: _FakeOutbound(log),
      inbound: _FakeFocusInbound(log),
    );
    addTearDown(service.dispose);

    final result = await service.synchronize();
    expect(result.failureOrNull?.category, AppFailureCategory.network);
    expect(result.failureOrNull?.recoverable, isTrue);
    expect(log, isEmpty);
  });

  test('sign-out during outbound aborts before inbound and reports '
      'authorization failure', () async {
    final log = <String>[];
    final session = _FakeSession();
    final outboundCompleter = Completer<AppResult<SyncSummary>>();
    final service = FocusSyncService(
      session: session,
      connectivity: _FakeConnectivity(),
      outbound: _CompleterOutbound(outboundCompleter.future, log),
      inbound: _FakeFocusInbound(log),
    );
    addTearDown(service.dispose);

    final pending = service.synchronize();
    await Future<void>.delayed(Duration.zero);
    session.emit(
      const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
    );
    outboundCompleter.complete(
      const AppResult.success(
        SyncSummary(
          acknowledged: 0,
          conflictsRecorded: 0,
          equalTimestampConflicts: 0,
          recoverableFailures: 0,
        ),
      ),
    );

    final result = await pending;
    expect(result.failureOrNull?.category, AppFailureCategory.authorization);
    expect(log, ['outbound']);
  });

  test('owner switch during outbound drops owner-a inbound and runs a fresh '
      'pass for owner-b', () async {
    final log = <String>[];
    final session = _FakeSession();
    final firstOutbound = Completer<AppResult<SyncSummary>>();
    final outbound = _QueuedOutbound([
      firstOutbound.future,
      Future.value(
        const AppResult.success(
          SyncSummary(
            acknowledged: 1,
            conflictsRecorded: 0,
            equalTimestampConflicts: 0,
            recoverableFailures: 0,
          ),
        ),
      ),
    ], log);
    final service = FocusSyncService(
      session: session,
      connectivity: _FakeConnectivity(),
      outbound: outbound,
      inbound: _FakeFocusInbound(log),
    );
    addTearDown(service.dispose);

    final pending = service.synchronize();
    await Future<void>.delayed(Duration.zero);
    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-b',
      ),
    );
    firstOutbound.complete(
      const AppResult.success(
        SyncSummary(
          acknowledged: 0,
          conflictsRecorded: 0,
          equalTimestampConflicts: 0,
          recoverableFailures: 0,
        ),
      ),
    );

    final result = await pending;
    expect(result.failureOrNull, isNull);
    expect(log, ['outbound', 'outbound', 'inbound:owner-b']);
  });

  test('Focus failure (returned or thrown) is isolated: returned as failure, '
      'never thrown, and other features still sync', () async {
    final session = _FakeSession();
    final connectivity = _FakeConnectivity();
    final focusService = FocusSyncService(
      session: session,
      connectivity: connectivity,
      outbound: _FakeOutbound([]),
      inbound: _FakeFocusInbound([], throwError: StateError('boom')),
    );
    final qiyamLog = <String>[];
    final qiyamService = QiyamSyncService(
      session: session,
      connectivity: connectivity,
      outbound: _FakeOutbound(qiyamLog),
      inbound: _FakeQiyamInbound(qiyamLog),
    );
    addTearDown(focusService.dispose);
    addTearDown(qiyamService.dispose);

    final focusResult = await focusService.synchronize();
    expect(focusResult.failureOrNull?.recoverable, isTrue);
    expect(focusResult.failureOrNull?.messageKey, 'focus.sync.failed');

    final qiyamResult = await qiyamService.synchronize();
    expect(qiyamResult.failureOrNull, isNull);
    expect(qiyamLog, ['outbound', 'inbound']);
    expect(qiyamResult.valueOrNull!.inbound.importedNights, 1);
  });

  test('outbound recoverable failure fails the Focus summary after '
      'inbound', () async {
    final log = <String>[];
    final service = FocusSyncService(
      session: _FakeSession(),
      connectivity: _FakeConnectivity(),
      outbound: _FakeOutbound(log, recoverableFailures: 1),
      inbound: _FakeFocusInbound(log),
    );
    addTearDown(service.dispose);

    final result = await service.synchronize();
    expect(result.failureOrNull?.category, AppFailureCategory.cloud);
    expect(log, ['outbound', 'inbound:owner-a']);
  });

  test('coalesces overlapping calls into one follow-up pass and stops on '
      'dispose', () async {
    final log = <String>[];
    final session = _FakeSession();
    final connectivity = _FakeConnectivity();
    final firstOutbound = Completer<AppResult<SyncSummary>>();
    final outbound = _QueuedOutbound([
      firstOutbound.future,
      Future.value(
        const AppResult.success(
          SyncSummary(
            acknowledged: 1,
            conflictsRecorded: 0,
            equalTimestampConflicts: 0,
            recoverableFailures: 0,
          ),
        ),
      ),
    ], log);
    final service = FocusSyncService(
      session: session,
      connectivity: connectivity,
      outbound: outbound,
      inbound: _FakeFocusInbound(log),
    );

    final first = service.synchronize();
    final second = service.synchronize();
    expect(identical(first, second), isTrue);

    firstOutbound.complete(
      const AppResult.success(
        SyncSummary(
          acknowledged: 1,
          conflictsRecorded: 0,
          equalTimestampConflicts: 0,
          recoverableFailures: 0,
        ),
      ),
    );
    await first;
    expect(log, ['outbound', 'inbound:owner-a', 'outbound', 'inbound:owner-a']);

    await service.dispose();
    connectivity.emit(ConnectivityStatus.online);
    await Future<void>.delayed(Duration.zero);
    expect(log, ['outbound', 'inbound:owner-a', 'outbound', 'inbound:owner-a']);
  });

  test('a visit sync is skipped within 30 s of a successful sync', () async {
    final log = <String>[];
    var now = DateTime.utc(2026, 12, 9, 10);
    final service = FocusSyncService(
      session: _FakeSession(),
      connectivity: _FakeConnectivity(),
      outbound: _FakeOutbound(log),
      inbound: _FakeFocusInbound(log),
      now: () => now,
    );
    addTearDown(service.dispose);

    expect((await service.synchronizeOnVisit())?.failureOrNull, isNull);
    expect(log, ['outbound', 'inbound:owner-a']);

    now = now.add(const Duration(seconds: 10));
    expect(await service.synchronizeOnVisit(), isNull);
    expect(log, hasLength(2));

    now = now.add(const Duration(seconds: 25));
    expect(await service.synchronizeOnVisit(), isNotNull);
    expect(log, hasLength(4));
  });
}

final class _FakeSession implements CloudSessionPort {
  _FakeSession({String? initialAccount = 'owner-a'})
    : _account = initialAccount;

  String? _account;
  final _controller = StreamController<CloudSessionSnapshot>.broadcast(
    sync: true,
  );

  void emit(CloudSessionSnapshot snapshot) {
    _account = snapshot.status == CloudSessionStatus.signedIn
        ? snapshot.accountId
        : null;
    _controller.add(snapshot);
  }

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Stream<CloudSessionSnapshot> observeSession() => _controller.stream;

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async {
    final account = _account;
    if (account == null) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.authorization,
          messageKey: 'focus.sync.failed',
          occurredAt: DateTime.now().toUtc(),
        ),
      );
    }
    return AppResult.success(CloudSyncContext(accountId: account));
  }
}

final class _FakeConnectivity implements ConnectivityPort {
  _FakeConnectivity([this._current = ConnectivityStatus.online]);

  ConnectivityStatus _current;
  final _controller = StreamController<ConnectivityStatus>.broadcast(
    sync: true,
  );

  @override
  ConnectivityStatus get current => _current;

  @override
  Stream<ConnectivityStatus> get changes => _controller.stream;

  void emit(ConnectivityStatus status) {
    _current = status;
    _controller.add(status);
  }
}

final class _FakeOutbound implements PendingSynchronizationEngine {
  _FakeOutbound(this.log, {this.recoverableFailures = 0});

  final List<String> log;
  final int recoverableFailures;

  @override
  Future<AppResult<SyncSummary>> synchronize() async {
    log.add('outbound');
    return AppResult.success(
      SyncSummary(
        acknowledged: recoverableFailures == 0 ? 1 : 0,
        conflictsRecorded: 0,
        equalTimestampConflicts: 0,
        recoverableFailures: recoverableFailures,
      ),
    );
  }
}

final class _CompleterOutbound implements PendingSynchronizationEngine {
  _CompleterOutbound(this.future, this.log);

  final Future<AppResult<SyncSummary>> future;
  final List<String> log;

  @override
  Future<AppResult<SyncSummary>> synchronize() {
    log.add('outbound');
    return future;
  }
}

final class _QueuedOutbound implements PendingSynchronizationEngine {
  _QueuedOutbound(this._futures, this.log);

  final List<Future<AppResult<SyncSummary>>> _futures;
  final List<String> log;
  int _index = 0;

  @override
  Future<AppResult<SyncSummary>> synchronize() {
    log.add('outbound');
    return _futures[_index++];
  }
}

final class _FakeFocusInbound implements FocusInboundSyncPort {
  _FakeFocusInbound(this.log, {this.throwError});

  final List<String> log;
  final Object? throwError;

  @override
  Future<AppResult<FocusInboundSummary>> receive({
    required String accountId,
    required bool Function() isCurrentScope,
  }) async {
    if (throwError case final err?) {
      throw err;
    }
    log.add('inbound:$accountId');
    return const AppResult.success(
      FocusInboundSummary(importedSessions: 2, importedAwards: 2),
    );
  }
}

final class _FakeQiyamInbound implements QiyamInboundSyncPort {
  _FakeQiyamInbound(this.log);

  final List<String> log;

  @override
  Future<AppResult<QiyamInboundSummary>> receive({
    required String accountId,
    required bool Function() isCurrentScope,
  }) async {
    log.add('inbound');
    return const AppResult.success(
      QiyamInboundSummary(
        importedNights: 1,
        importedConflicts: 0,
        importedAwards: 1,
      ),
    );
  }
}
