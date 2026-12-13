import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/data/sync/synchronization_coordinator.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_remote_models.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/supabase_focus_gateway.dart';
import 'package:namma_project/features/focus/data/supabase_focus_sync_adapter.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart' as domain_xp;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../support/foundation_test_support.dart';

/// T065: Focus outbound dispatch, strict remote model parsing, one-transaction
/// settlement, recoverable RPC errors, and remote version lookup.
void main() {
  const owner = 'owner-a';
  const sessionId = '11111111-1111-4111-8111-111111111111';
  const taskId = '22222222-2222-4222-8222-222222222222';
  const operationId = '33333333-3333-4333-8333-333333333333';
  final completedAt = DateTime.utc(2026, 11, 24, 10, 25, 0, 123, 456);
  const localDate = '2026-11-24';
  const offsetMinutes = 120;

  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late DriftAwardLedger awards;
  late DriftFocusSessionRepository repository;
  late DriftFocusUnitOfWork unitOfWork;
  late FakeFocusGateway gateway;
  late SupabaseFocusSyncAdapter adapter;

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 80),
    );
    awards = DriftAwardLedger(db);
    repository = DriftFocusSessionRepository(db, awards: awards);
    unitOfWork = DriftFocusUnitOfWork(database: db, awards: awards);
    gateway = FakeFocusGateway(accountId: owner);
    adapter = SupabaseFocusSyncAdapter(
      gateway: gateway,
      repository: repository,
    );
  });

  tearDown(() async {
    await db.close();
    temp.dispose();
  });

  FocusSession buildSession({
    String accountId = owner,
    String id = sessionId,
    int minutes = 25,
    String? linkedTaskId = taskId,
    String? linkedTaskTitle = 'Draft Focus sync',
    DateTime? at,
  }) {
    final instant = at ?? completedAt;
    return FocusSession(
      accountId: accountId,
      sessionId: id,
      durationMinutes: minutes,
      taskId: linkedTaskId,
      taskTitle: linkedTaskTitle,
      completedAtUtc: instant,
      localDate: FocusSession.localDateFor(instant, offsetMinutes),
      localOffsetMinutes: offsetMinutes,
    );
  }

  FocusTimerSnapshot breakIdle({String account = owner}) => FocusTimerSnapshot(
    owner: account,
    timer: FocusTimer(
      mode: FocusMode.shortBreak,
      preset: FocusPreset.p25x5,
      lengths: FocusPreset.p25x5.lengths!,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: const Duration(minutes: 5),
      sessionId: null,
    ),
  );

  Future<OutboundChange> commitAndReadOutbox(
    FocusSession session, {
    String opId = operationId,
  }) async {
    final committed = await unitOfWork.commit(
      FocusCompletionRequest(
        session: session,
        operationId: opId,
        nextTimer: breakIdle(account: session.accountId),
      ),
    );
    expect(committed.failureOrNull, isNull);
    final pending = (await DriftLocalStore(
      db,
    ).readPendingChanges(session.accountId)).valueOrNull!;
    final record = pending.lastWhere((row) => row.operationId == opId);
    return OutboundChange(
      operationId: record.operationId,
      accountId: record.accountId,
      entityType: record.entityType,
      entityId: record.entityId,
      kind: record.kind,
      payload: record.serializedChange,
      versionTimestamp: record.versionTimestamp,
      baseUpdatedAt: record.baseUpdatedAt,
    );
  }

  Map<String, dynamic> validPayloadMap({
    String id = sessionId,
    int minutes = 25,
    String? linkedTaskId = taskId,
    String? linkedTaskTitle = 'Draft Focus sync',
    String? completedAtText,
    String date = localDate,
    int offset = offsetMinutes,
  }) => <String, dynamic>{
    'session_id': id,
    'local_date': date,
    'duration_minutes': minutes,
    'task_id': linkedTaskId,
    'task_title': linkedTaskTitle,
    'completed_at': completedAtText ?? focusUtcText(completedAt),
    'local_offset_minutes': offset,
  };

  Map<String, dynamic> validOutcomeMap({
    String opId = operationId,
    String id = sessionId,
    int amount = 15,
    bool replayed = false,
  }) => <String, dynamic>{
    'operation_id': opId,
    'session_id': id,
    'session': validPayloadMap(
      id: id,
      completedAtText: '2026-11-24T10:25:00.123456+00:00',
    ),
    'canonical_award': <String, dynamic>{
      'source': domain_xp.kFocusDoneAwardSource,
      'source_id': id,
      'amount': amount,
      'awarded_at': '2026-11-24T10:25:00.123456+00:00',
    },
    'replayed': replayed,
  };

  group('FocusRemoteModels', () {
    test('maps outbox payload to apply_focus_session_v1 parameters with no '
        'owner and no XP', () {
      final params = FocusRemoteModels.applyParams(
        session: FocusRemoteModels.session(validPayloadMap(), owner),
        operationId: operationId,
      );

      expect(params, <String, Object?>{
        'p_session_id': sessionId,
        'p_local_date': localDate,
        'p_duration_minutes': 25,
        'p_task_id': taskId,
        'p_task_title': 'Draft Focus sync',
        'p_completed_at': '2026-11-24T10:25:00.123456Z',
        'p_local_offset_minutes': 120,
        'p_operation_id': operationId,
      });
      for (final key in params.keys) {
        expect(key.contains('owner'), isFalse);
        expect(key.contains('xp'), isFalse);
        expect(key.contains('amount'), isFalse);
      }

      final unlinked = FocusRemoteModels.applyParams(
        session: FocusRemoteModels.session(
          validPayloadMap(linkedTaskId: null, linkedTaskTitle: null),
          owner,
        ),
        operationId: operationId,
      );
      expect(unlinked['p_task_id'], isNull);
      expect(unlinked['p_task_title'], isNull);
    });

    test('parses response including replayed flag and 0 XP award', () {
      final receipt = FocusRemoteModels.receipt(
        validOutcomeMap(amount: 0, replayed: true),
        accountId: owner,
        operationId: operationId,
        sessionId: sessionId,
      );

      expect(receipt.operationId, operationId);
      expect(receipt.replayed, isTrue);
      expect(receipt.session, buildSession());
      expect(
        receipt.canonicalAward,
        domain_xp.XpAward(
          accountId: owner,
          source: domain_xp.kFocusDoneAwardSource,
          sourceId: sessionId,
          amount: 0,
          awardedAt: completedAt,
        ),
      );
    });

    test('parses a remote focus_sessions row with server bookkeeping', () {
      final row =
          validPayloadMap(completedAtText: '2026-11-24T10:25:00.123456+00:00')
            ..['owner'] = owner
            ..['received_at'] = '2026-11-24T10:26:00+00:00';

      final parsed = FocusRemoteModels.session(row, owner);
      expect(parsed, buildSession());

      final foreign = Map<String, dynamic>.from(row)..['owner'] = 'other-owner';
      expect(
        () => FocusRemoteModels.session(foreign, owner),
        throwsFormatException,
      );
    });

    test('strictly rejects missing or malformed payload and response fields '
        'without defaulting', () {
      final badPayloads = <Map<String, dynamic>>[
        validPayloadMap()..remove('session_id'),
        validPayloadMap()..['session_id'] = '  ',
        validPayloadMap()..remove('local_date'),
        validPayloadMap()..['local_date'] = '2026-11-25',
        validPayloadMap()..['duration_minutes'] = 0,
        validPayloadMap()..['duration_minutes'] = 181,
        validPayloadMap()..['duration_minutes'] = 25.5,
        validPayloadMap(linkedTaskTitle: null),
        validPayloadMap(linkedTaskId: null),
        validPayloadMap(linkedTaskTitle: '   '),
        validPayloadMap(linkedTaskTitle: 'a' * (kFocusTaskTitleMaxLength + 1)),
        validPayloadMap(completedAtText: '2026-11-24T10:25:00'),
        validPayloadMap()..remove('completed_at'),
        validPayloadMap()..['local_offset_minutes'] = 1081,
        validPayloadMap()..['local_offset_minutes'] = -1081,
      ];
      for (final broken in badPayloads) {
        expect(
          () => FocusRemoteModels.applyParams(
            session: FocusRemoteModels.session(broken, owner),
            operationId: operationId,
          ),
          throwsFormatException,
        );
      }
      expect(
        () => FocusRemoteModels.applyParams(
          session: FocusRemoteModels.session(validPayloadMap(), owner),
          operationId: '   ',
        ),
        throwsFormatException,
      );
      expect(
        () => FocusRemoteModels.applyParams(
          session: FocusRemoteModels.session(validPayloadMap(), owner),
          operationId: 'x' * 129,
        ),
        throwsFormatException,
      );

      final badResponses = <Map<String, dynamic>>[
        validOutcomeMap()..remove('operation_id'),
        validOutcomeMap(opId: 'wrong-op'),
        validOutcomeMap()..remove('replayed'),
        validOutcomeMap()..['replayed'] = null,
        validOutcomeMap()..['replayed'] = 'false',
        validOutcomeMap()..remove('session'),
        validOutcomeMap()..['session'] = 'not-a-map',
        validOutcomeMap()..remove('canonical_award'),
        validOutcomeMap()..['canonical_award'] = <String, dynamic>{},
        validOutcomeMap()..['owner'] = 'foreign-owner',
        validOutcomeMap()..['session_id'] = 'different-session',
        validOutcomeMap()
          ..['canonical_award'] = <String, dynamic>{
            'source': 'qiyam_done',
            'source_id': sessionId,
            'amount': 15,
            'awarded_at': '2026-11-24T10:25:00+00:00',
          },
        validOutcomeMap()
          ..['canonical_award'] = <String, dynamic>{
            'source': domain_xp.kFocusDoneAwardSource,
            'source_id': 'different-session',
            'amount': 15,
            'awarded_at': '2026-11-24T10:25:00+00:00',
          },
        validOutcomeMap(amount: -1),
        validOutcomeMap(amount: 109),
        validOutcomeMap()
          ..['canonical_award'] = <String, dynamic>{
            'source': domain_xp.kFocusDoneAwardSource,
            'source_id': sessionId,
            'amount': 15,
            'awarded_at': '2026-11-24T10:25:00',
          },
      ];
      for (final broken in badResponses) {
        expect(
          () => FocusRemoteModels.receipt(
            broken,
            accountId: owner,
            operationId: operationId,
            sessionId: sessionId,
          ),
          throwsFormatException,
        );
      }
    });
  });

  group('SupabaseFocusSyncAdapter.dispatchChange', () {
    test('maps outbox payload onto apply_focus_session_v1 and settles once '
        'before returning DispatchAcknowledged', () async {
      final session = buildSession();
      final change = await commitAndReadOutbox(session);
      final canonicalAwardedAt = completedAt.add(const Duration(seconds: 1));
      gateway.receipt = FocusDispatchReceipt(
        operationId: operationId,
        session: session,
        canonicalAward: domain_xp.XpAward(
          accountId: owner,
          source: domain_xp.kFocusDoneAwardSource,
          sourceId: sessionId,
          amount: 15,
          awardedAt: canonicalAwardedAt,
        ),
        replayed: false,
      );

      final result = await adapter.dispatchChange(change);

      expect(result.failureOrNull, isNull);
      final params = gateway.capturedParams!;
      expect(params, <String, Object?>{
        'p_session_id': sessionId,
        'p_local_date': localDate,
        'p_duration_minutes': 25,
        'p_task_id': taskId,
        'p_task_title': 'Draft Focus sync',
        'p_completed_at': '2026-11-24T10:25:00.123456Z',
        'p_local_offset_minutes': 120,
        'p_operation_id': operationId,
      });
      final ack = result.valueOrNull! as DispatchAcknowledged;
      expect(ack.acknowledgementId, operationId);
      expect(ack.remoteVersionTimestamp, completedAt);

      final storedAwards = await db.select(db.xpAwards).get();
      expect(storedAwards, hasLength(1));
      expect(storedAwards.single.amount, 15);
      expect(storedAwards.single.awardedAt.toUtc(), canonicalAwardedAt);
      expect(await db.select(db.focusSessions).get(), hasLength(1));
    });

    test('replayed response with lower canonical award (including 0) replaces '
        'the provisional award and keeps one session row', () async {
      final session = buildSession(minutes: 50);
      final change = await commitAndReadOutbox(session);
      expect(
        (await repository.read(owner, sessionId)).valueOrNull!.xp,
        30,
        reason: 'provisional award starts at 30 XP',
      );

      gateway.receipt = FocusDispatchReceipt(
        operationId: operationId,
        session: session,
        canonicalAward: domain_xp.XpAward(
          accountId: owner,
          source: domain_xp.kFocusDoneAwardSource,
          sourceId: sessionId,
          amount: 0,
          awardedAt: completedAt,
        ),
        replayed: true,
      );

      final result = await adapter.dispatchChange(change);

      expect(result.valueOrNull, isA<DispatchAcknowledged>());
      final readBack = (await repository.read(owner, sessionId)).valueOrNull!;
      expect(readBack.xp, 0);
      expect(readBack.session, session);
      expect(await db.select(db.focusSessions).get(), hasLength(1));
      expect(await db.select(db.xpAwards).get(), hasLength(1));
    });

    test('settlement inserts session via INSERT OR IGNORE when missing '
        'locally', () async {
      final session = buildSession(linkedTaskId: null, linkedTaskTitle: null);
      final change = OutboundChange(
        operationId: operationId,
        accountId: owner,
        entityType: kFocusSessionEntityType,
        entityId: sessionId,
        kind: ChangeKind.create,
        payload: FocusRemoteModels.payload(session),
        versionTimestamp: completedAt,
      );
      gateway.receipt = FocusDispatchReceipt(
        operationId: operationId,
        session: session,
        canonicalAward: domain_xp.XpAward(
          accountId: owner,
          source: domain_xp.kFocusDoneAwardSource,
          sourceId: sessionId,
          amount: 15,
          awardedAt: completedAt,
        ),
        replayed: false,
      );

      final result = await adapter.dispatchChange(change);

      expect(result.valueOrNull, isA<DispatchAcknowledged>());
      expect(
        (await repository.read(owner, sessionId)).valueOrNull,
        FocusHistoryEntry(session: session, xp: 15),
      );
    });

    test('failure of the local settlement step rolls back and leaves the '
        'operation pending', () async {
      final session = buildSession();
      await commitAndReadOutbox(session);
      gateway.receipt = FocusDispatchReceipt(
        operationId: operationId,
        session: session,
        canonicalAward: domain_xp.XpAward(
          accountId: owner,
          source: domain_xp.kFocusDoneAwardSource,
          sourceId: sessionId,
          amount: 5,
          awardedAt: completedAt,
        ),
        replayed: false,
      );

      await db.customStatement(
        'CREATE TRIGGER fail_focus_settle_award BEFORE UPDATE ON xp_awards '
        "BEGIN SELECT RAISE(ABORT, 'simulated settlement failure'); END",
      );
      addTearDown(
        () => db.customStatement(
          'DROP TRIGGER IF EXISTS fail_focus_settle_award',
        ),
      );

      final coordinator = SynchronizationCoordinator(
        localStore: DriftLocalStore(db),
        cloudSession: _FixedCloudSession(owner),
        cloudSync: EntityDispatchRouter(
          foundationAdapter: _UnusedCloudSync(),
          taskAdapter: _UnusedCloudSync(),
          focusAdapter: adapter,
        ),
      );
      final summary = (await coordinator.synchronize()).valueOrNull!;

      expect(summary.acknowledged, 0);
      expect(summary.recoverableFailures, 1);
      final pending = (await DriftLocalStore(
        db,
      ).readPendingChanges(owner)).valueOrNull!;
      expect(pending.single.state, PendingChangeState.pending);
      expect(pending.single.attemptCount, 1);
      expect(
        (await repository.read(owner, sessionId)).valueOrNull!.xp,
        15,
        reason: 'provisional award stays untouched on rollback',
      );
    });

    test('every RPC error becomes a recoverable focus.sync.failed and is never '
        'acknowledged', () async {
      final session = buildSession();
      final change = await commitAndReadOutbox(session);

      final rpcErrors = <Object>[
        const SocketException('network unreachable'),
        TimeoutException('rpc timeout'),
        const PostgrestException(message: 'Internal server error', code: '500'),
        const PostgrestException(message: 'Not authenticated', code: '42501'),
        const PostgrestException(
          message: 'Focus session outside its day',
          code: '22023',
        ),
      ];

      for (final err in rpcErrors) {
        gateway.error = err;
        final result = await adapter.dispatchChange(change);
        final failure = result.failureOrNull;
        expect(failure, isNotNull, reason: 'expected failure for $err');
        expect(
          failure!.recoverable,
          isTrue,
          reason: '$err must be recoverable',
        );
        expect(
          failure.messageKey,
          'focus.sync.failed',
          reason: '$err must report focus.sync.failed',
        );
        expect(
          await db.rawScalar(
            'SELECT count(*) FROM pending_changes WHERE state = 0',
          ),
          1,
        );
        expect(
          (await repository.read(owner, sessionId)).valueOrNull!.xp,
          15,
          reason: 'local provisional award stays intact',
        );
      }
    });

    test('rejects unsupported entity type, kind, version mismatch, or owner '
        'change as recoverable focus.sync.failed', () async {
      final session = buildSession();
      final change = await commitAndReadOutbox(session);

      final badChanges = <OutboundChange>[
        OutboundChange(
          operationId: change.operationId,
          accountId: change.accountId,
          entityType: kTaskEntityType,
          entityId: change.entityId,
          kind: ChangeKind.create,
          payload: change.payload,
          versionTimestamp: change.versionTimestamp,
        ),
        OutboundChange(
          operationId: change.operationId,
          accountId: change.accountId,
          entityType: kFocusSessionEntityType,
          entityId: change.entityId,
          kind: ChangeKind.update,
          payload: change.payload,
          versionTimestamp: change.versionTimestamp,
        ),
        OutboundChange(
          operationId: change.operationId,
          accountId: change.accountId,
          entityType: kFocusSessionEntityType,
          entityId: change.entityId,
          kind: ChangeKind.create,
          payload: '{not json',
          versionTimestamp: change.versionTimestamp,
        ),
        OutboundChange(
          operationId: change.operationId,
          accountId: change.accountId,
          entityType: kFocusSessionEntityType,
          entityId: change.entityId,
          kind: ChangeKind.create,
          payload: change.payload,
          versionTimestamp: change.versionTimestamp.add(
            const Duration(seconds: 1),
          ),
        ),
        OutboundChange(
          operationId: change.operationId,
          accountId: change.accountId,
          entityType: kFocusSessionEntityType,
          entityId: 'different-session-id',
          kind: ChangeKind.create,
          payload: change.payload,
          versionTimestamp: change.versionTimestamp,
        ),
      ];

      for (final bad in badChanges) {
        final result = await adapter.dispatchChange(bad);
        expect(result.failureOrNull?.recoverable, isTrue);
        expect(result.failureOrNull?.messageKey, 'focus.sync.failed');
        expect(gateway.capturedParams, isNull);
      }

      // Owner change right after the RPC returns must abort before settlement.
      gateway.onApply = () {
        gateway.accountId = 'other-owner';
        return FocusDispatchReceipt(
          operationId: operationId,
          session: session,
          canonicalAward: domain_xp.XpAward(
            accountId: owner,
            source: domain_xp.kFocusDoneAwardSource,
            sourceId: sessionId,
            amount: 5,
            awardedAt: completedAt,
          ),
          replayed: false,
        );
      };
      final switched = await adapter.dispatchChange(change);
      expect(switched.failureOrNull?.recoverable, isTrue);
      expect(switched.failureOrNull?.messageKey, 'focus.sync.failed');
      expect((await repository.read(owner, sessionId)).valueOrNull!.xp, 15);
    });

    test('outbox keeps chronological order across retries via '
        'SynchronizationCoordinator', () async {
      final firstAt = completedAt;
      final secondAt = completedAt.add(const Duration(minutes: 35));
      const id1 = '11111111-1111-4111-8111-111111111111';
      const id2 = '11111111-1111-4111-8111-111111111112';
      const op1 = 'op-1';
      const op2 = 'op-2';
      final s1 = buildSession(at: firstAt);
      final s2 = buildSession(id: id2, at: secondAt);

      await commitAndReadOutbox(s1, opId: op1);
      await commitAndReadOutbox(s2, opId: op2);

      final order = <String>[];
      gateway.onApplyWith = (session, opId) {
        order.add('${session.sessionId}:$opId');
        return FocusDispatchReceipt(
          operationId: opId,
          session: session,
          canonicalAward: domain_xp.XpAward(
            accountId: owner,
            source: domain_xp.kFocusDoneAwardSource,
            sourceId: session.sessionId,
            amount: 15,
            awardedAt: session.completedAtUtc,
          ),
          replayed: false,
        );
      };

      final coordinator = SynchronizationCoordinator(
        localStore: DriftLocalStore(db),
        cloudSession: _FixedCloudSession(owner),
        cloudSync: EntityDispatchRouter(
          foundationAdapter: _UnusedCloudSync(),
          taskAdapter: _UnusedCloudSync(),
          focusAdapter: adapter,
        ),
      );
      final summary = (await coordinator.synchronize()).valueOrNull!;
      expect(summary.acknowledged, 2);
      expect(order, ['$id1:$op1', '$id2:$op2']);
    });
  });

  group('SupabaseFocusSyncAdapter.obtainRemoteVersion', () {
    test(
      'returns RemoteVersion with versionTimestamp = completed_at',
      () async {
        final session = buildSession();
        gateway.fetchedSession = session;

        final result = await adapter.obtainRemoteVersion(
          entityType: kFocusSessionEntityType,
          entityId: sessionId,
        );

        final version = result.valueOrNull!;
        expect(version.entityType, kFocusSessionEntityType);
        expect(version.entityId, sessionId);
        expect(version.versionTimestamp, completedAt);
        expect(
          jsonDecode(version.payload!),
          jsonDecode(FocusRemoteModels.payload(session)),
        );
      },
    );

    test('returns null when remote session does not exist', () async {
      gateway.fetchedSession = null;

      final result = await adapter.obtainRemoteVersion(
        entityType: kFocusSessionEntityType,
        entityId: sessionId,
      );

      expect(result.failureOrNull, isNull);
      expect(result.valueOrNull, isNull);
    });

    test('returns recoverable focus.sync.failed on gateway error or missing '
        'owner', () async {
      gateway.error = const SocketException('offline');
      final failed = await adapter.obtainRemoteVersion(
        entityType: kFocusSessionEntityType,
        entityId: sessionId,
      );
      expect(failed.failureOrNull?.recoverable, isTrue);
      expect(failed.failureOrNull?.messageKey, 'focus.sync.failed');

      gateway.error = null;
      gateway.accountId = null;
      final signedOut = await adapter.obtainRemoteVersion(
        entityType: kFocusSessionEntityType,
        entityId: sessionId,
      );
      expect(signedOut.failureOrNull?.recoverable, isTrue);
      expect(signedOut.failureOrNull?.messageKey, 'focus.sync.failed');
    });
  });
}

final class FakeFocusGateway implements SupabaseFocusGateway {
  FakeFocusGateway({this.accountId});

  String? accountId;
  FocusDispatchReceipt? receipt;
  FocusSession? fetchedSession;
  Object? error;
  Map<String, Object?>? capturedParams;
  FocusDispatchReceipt Function()? onApply;
  FocusDispatchReceipt Function(FocusSession session, String operationId)?
  onApplyWith;

  @override
  String? get currentAccountId => accountId;

  @override
  Future<FocusSession?> fetchSession({
    required String expectedAccountId,
    required String sessionId,
  }) async {
    final err = error;
    if (err != null) throw err;
    return fetchedSession;
  }

  @override
  Future<FocusDispatchReceipt> applySession({
    required String expectedAccountId,
    required FocusSession session,
    required String operationId,
  }) async {
    capturedParams = FocusRemoteModels.applyParams(
      session: session,
      operationId: operationId,
    );
    final err = error;
    if (err != null) throw err;
    if (onApplyWith case final handler?) {
      return handler(session, operationId);
    }
    if (onApply case final handler?) {
      return handler();
    }
    return receipt!;
  }
}

final class _FixedCloudSession implements CloudSessionPort {
  const _FixedCloudSession(this.accountId);

  final String accountId;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: accountId));
}

final class _UnusedCloudSync implements CloudSyncPort {
  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(OutboundChange change) =>
      throw UnimplementedError();

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) => throw UnimplementedError();
}
