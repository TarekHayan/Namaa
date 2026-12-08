import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';

/// Combined outbound and inbound outcomes of one Focus synchronization pass.
final class FocusSyncSummary {
  const FocusSyncSummary({required this.outbound, required this.inbound});

  final SyncSummary outbound;
  final FocusInboundSummary inbound;
}

/// Coordinates Focus outbound dispatch followed by inbound snapshot sync for
/// the current owner on sign-in and reconnect. A Focus failure stays isolated
/// to Focus and is returned as an [AppResult.failure], never thrown.
final class FocusSyncService {
  FocusSyncService({
    required CloudSessionPort session,
    required ConnectivityPort connectivity,
    required PendingSynchronizationEngine outbound,
    required FocusInboundSyncPort inbound,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _session = session,
       _connectivity = connectivity,
       _outbound = outbound,
       _inbound = inbound {
    _connectivitySubscription = _connectivity.changes.listen((status) {
      if (status == ConnectivityStatus.online) {
        unawaited(synchronize());
      }
    });
    _sessionSubscription = _session.observeSession().listen((snapshot) {
      final next = snapshot.status == CloudSessionStatus.signedIn
          ? snapshot.accountId
          : null;
      if (next != _owner) {
        _owner = next;
        _generation++;
      }
      if (next != null && _connectivity.current == ConnectivityStatus.online) {
        unawaited(synchronize());
      }
    });
  }

  /// A visit-triggered sync is skipped when one succeeded this recently.
  static const Duration visitThrottle = Duration(seconds: 30);

  final DateTime Function() _now;
  DateTime? _lastSuccessAt;
  final CloudSessionPort _session;
  final ConnectivityPort _connectivity;
  final PendingSynchronizationEngine _outbound;
  final FocusInboundSyncPort _inbound;
  late final StreamSubscription<ConnectivityStatus> _connectivitySubscription;
  late final StreamSubscription<CloudSessionSnapshot> _sessionSubscription;
  String? _owner;
  int _generation = 0;
  bool _disposed = false;
  bool _rerun = false;
  Future<AppResult<FocusSyncSummary>>? _active;

  Future<AppResult<FocusSyncSummary>> synchronize() {
    if (_active case final active?) {
      _rerun = true;
      return active;
    }
    final future = _drain();
    _active = future;
    return future;
  }

  /// Synchronizes when the Focus route opens, unless a sync succeeded less
  /// than [visitThrottle] ago. Returns `null` when skipped.
  Future<AppResult<FocusSyncSummary>?> synchronizeOnVisit() async {
    final last = _lastSuccessAt;
    if (_active == null &&
        last != null &&
        _now().difference(last) < visitThrottle) {
      return null;
    }
    return synchronize();
  }

  Future<AppResult<FocusSyncSummary>> _drain() async {
    try {
      late AppResult<FocusSyncSummary> result;
      do {
        _rerun = false;
        result = await _run();
        if (result.failureOrNull == null) _lastSuccessAt = _now();
      } while (_rerun && !_disposed);
      return result;
    } finally {
      _active = null;
    }
  }

  Future<AppResult<FocusSyncSummary>> _run() async {
    try {
      if (_disposed || _connectivity.current == ConnectivityStatus.offline) {
        return AppResult.failure(_failure(AppFailureCategory.network));
      }
      final context = await _session.obtainSyncContext();
      if (context.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final owner = context.valueOrNull!.accountId;
      if (_owner != owner) {
        _owner = owner;
        _generation++;
      }
      final generation = _generation;
      final outbound = await _outbound.synchronize();
      if (!await _stillOwner(owner, generation)) {
        return AppResult.failure(_failure(AppFailureCategory.authorization));
      }
      if (outbound.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final inbound = await _inbound.receive(
        accountId: owner,
        isCurrentScope: () =>
            !_disposed && _generation == generation && _owner == owner,
      );
      if (!await _stillOwner(owner, generation)) {
        return AppResult.failure(_failure(AppFailureCategory.authorization));
      }
      if (inbound.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final summary = outbound.valueOrNull!;
      if (summary.recoverableFailures > 0 ||
          summary.equalTimestampConflicts > 0) {
        return AppResult.failure(_failure(AppFailureCategory.cloud));
      }
      return AppResult.success(
        FocusSyncSummary(outbound: summary, inbound: inbound.valueOrNull!),
      );
    } catch (error) {
      return AppResult.failure(_failure(AppFailureCategory.cloud, error));
    }
  }

  Future<bool> _stillOwner(String owner, int generation) async =>
      !_disposed &&
      generation == _generation &&
      (await _session.obtainSyncContext()).valueOrNull?.accountId == owner;

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    await _connectivitySubscription.cancel();
    await _sessionSubscription.cancel();
  }

  static AppFailure _failure(AppFailureCategory category, [Object? error]) =>
      AppFailure.recoverable(
        category: category,
        messageKey: 'focus.sync.failed',
        occurredAt: DateTime.now().toUtc(),
        technicalCause: error?.runtimeType.toString(),
      );
}
