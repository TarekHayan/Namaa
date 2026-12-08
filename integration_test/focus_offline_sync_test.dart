import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_environment.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_session_adapter.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/data/sync/synchronization_coordinator.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_inbound_synchronizer.dart';
import 'package:namma_project/features/focus/data/focus_remote_models.dart';
import 'package:namma_project/features/focus/data/supabase_focus_gateway.dart';
import 'package:namma_project/features/focus/data/supabase_focus_reader.dart';
import 'package:namma_project/features/focus/data/supabase_focus_sync_adapter.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart'
    show kFocusDoneAwardSource;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test/support/foundation_test_support.dart';
import '../test/support/test_environment.dart';

/// T069: two encrypted stores against the LOCAL Supabase stack (or isolated
/// staging project when hosted) — offline completion + inbound sync
/// (Scenario 15), 100 outbox replays (Scenario 4), cross-device daily 120 XP
/// cap convergence (Scenario 16), lost acknowledgement across DB restart, and
/// owner B RLS + inbound isolation.
///
/// Hosted runs share two accounts across every platform and run (AGENTS.md
/// section 8), so every fixture uses run-tagged session/operation IDs and
/// random past days, and every assertion addresses only this run's records,
/// never an owner-wide total.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('two encrypted devices sync Focus sessions, enforce daily XP '
      'cap, replay idempotently, recover lost ACK, and isolate owners', (
    tester,
  ) async {
    final environment = resolveTestSupabaseEnvironment();
    const localKey = String.fromEnvironment(
      'NAMAA_LOCAL_SUPABASE_PUBLISHABLE_KEY',
    );
    const stagingUrl = String.fromEnvironment('NAMAA_SUPABASE_URL');
    const stagingKey = String.fromEnvironment('NAMAA_SUPABASE_PUBLISHABLE_KEY');
    const emailA = String.fromEnvironment('NAMAA_STAGING_TEST_USER_A_EMAIL');
    const passwordA = String.fromEnvironment(
      'NAMAA_STAGING_TEST_USER_A_PASSWORD',
    );
    const emailB = String.fromEnvironment('NAMAA_STAGING_TEST_USER_B_EMAIL');
    const passwordB = String.fromEnvironment(
      'NAMAA_STAGING_TEST_USER_B_PASSWORD',
    );
    final local = environment == SupabaseEnvironmentKind.localStack;
    late final SupabaseEnvironmentConfig config;
    if (local) {
      if (localKey.isEmpty) fail('Local Supabase publishable key is required');
      config = SupabaseEnvironmentConfig.localStack(
        url: requireLocalStackUrl(kSupabaseLocalUrl),
        publishableKey: localKey,
      );
    } else {
      for (final value in [
        stagingUrl,
        stagingKey,
        emailA,
        passwordA,
        emailB,
        passwordB,
      ]) {
        if (value.isEmpty) fail('Isolated staging credentials are required');
      }
      final uri = Uri.parse(stagingUrl);
      config = SupabaseEnvironmentConfig.isolatedNonProduction(
        url: uri,
        publishableKey: stagingKey,
        approvedHosts: {uri.host},
      );
    }

    // Implicit auth: this isolated test owns its clients end to end.
    SupabaseClient testClient() => SupabaseClient(
      config.url.toString(),
      config.publishableKey,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
    );

    // Clients 0 and 1 are owner A on two devices; client 2 is owner B.
    final clients = <SupabaseClient>[testClient(), testClient(), testClient()];
    final paths = [TemporaryDatabasePath(), TemporaryDatabasePath()];
    final databasePaths = [for (final path in paths) path.allocate()];
    final dbKeys = [
      List<int>.generate(32, (j) => j + 110),
      List<int>.generate(32, (j) => j + 140),
    ];
    final dbs = <FoundationDatabase?>[null, null];

    addTearDown(() async {
      for (final db in dbs) {
        await db?.close();
      }
      for (final path in paths) {
        path.dispose();
      }
      for (final client in clients) {
        await client.dispose();
      }
    });

    const password = 'LocalFocusIntegration2026!';
    late final String owner;
    late final String ownerB;
    if (local) {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final signup = await clients[0].auth.signUp(
        email: 'focus-sync-$stamp@example.test',
        password: password,
      );
      if (signup.session == null || signup.user == null) {
        fail('Local Supabase did not create an authenticated test session');
      }
      owner = signup.user!.id;
      await clients[1].auth.signInWithPassword(
        email: 'focus-sync-$stamp@example.test',
        password: password,
      );
      final signupB = await clients[2].auth.signUp(
        email: 'focus-sync-b-$stamp@example.test',
        password: password,
      );
      if (signupB.session == null || signupB.user == null) {
        fail('Local Supabase did not create the second test owner');
      }
      ownerB = signupB.user!.id;
    } else {
      owner = (await clients[0].auth.signInWithPassword(
        email: emailA,
        password: passwordA,
      )).user!.id;
      final signedInBDevice = await clients[1].auth.signInWithPassword(
        email: emailA,
        password: passwordA,
      );
      expect(signedInBDevice.user!.id, owner);
      ownerB = (await clients[2].auth.signInWithPassword(
        email: emailB,
        password: passwordB,
      )).user!.id;
    }
    expect(ownerB, isNot(owner));

    // Per-run unique tag and distinct random past days within the server's
    // date rule (never more than 2 days ahead).
    final runTag = Random.secure()
        .nextInt(1 << 32)
        .toRadixString(16)
        .padLeft(8, '0');
    final baseDayIndex = Random.secure().nextInt(360000);
    DateTime pastDay(int offsetDays) =>
        DateTime.utc(1000).add(Duration(days: baseDayIndex + offsetDays));

    final day15 = pastDay(0);
    final day4 = pastDay(1);
    final day16 = pastDay(2);
    final dayAck = pastDay(3);
    final dayOwnerB = pastDay(4);

    String isoDay(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';

    DateTime atUtc(DateTime day, int hour, int minute) =>
        DateTime.utc(day.year, day.month, day.day, hour, minute);

    final devices = <_FocusDeviceHarness>[];
    for (var i = 0; i < 2; i++) {
      final db = await FoundationDatabase.openEncrypted(
        path: databasePaths[i],
        key: dbKeys[i],
      );
      dbs[i] = db;
      devices.add(
        _FocusDeviceHarness(
          db: db,
          client: clients[i],
          offsetMinutes: i == 0 ? 120 : 0,
          runTag: runTag,
          inboundPageSize: local ? 1 : 500,
        ),
      );
    }

    Future<List<FocusHistoryEntry>> readAllHistory(
      DriftFocusSessionRepository repository,
      String accountId,
    ) async {
      final all = <FocusHistoryEntry>[];
      final pageSize = local ? 5 : 100;
      final first = await repository
          .watchHistory(accountId, limit: pageSize)
          .first;
      all.addAll(first);
      if (first.length < pageSize) return all;
      var cursor = FocusHistoryCursor.fromEntry(first.last);
      while (true) {
        final page = await repository.historyPage(
          accountId,
          before: cursor,
          limit: pageSize,
        );
        expect(page.failureOrNull, isNull);
        final entries = page.valueOrNull!;
        all.addAll(entries);
        if (entries.length < pageSize) return all;
        cursor = FocusHistoryCursor.fromEntry(entries.last);
      }
    }

    Future<List<Map<String, dynamic>>> fetchServerSessions(
      SupabaseClient client,
      String accountId,
      List<String> sessionIds,
    ) async {
      if (sessionIds.isEmpty) return const [];
      final rows = await client
          .from('focus_sessions')
          .select()
          .eq('owner', accountId)
          .inFilter('session_id', sessionIds);
      return [for (final row in rows) Map<String, dynamic>.from(row as Map)];
    }

    Future<List<Map<String, dynamic>>> fetchServerAwards(
      SupabaseClient client,
      String accountId,
      List<String> sessionIds,
    ) async {
      if (sessionIds.isEmpty) return const [];
      final rows = await client
          .from('xp_awards')
          .select()
          .eq('owner', accountId)
          .eq('source', kFocusDoneAwardSource)
          .inFilter('source_id', sessionIds);
      return [for (final row in rows) Map<String, dynamic>.from(row as Map)];
    }

    final ownerASessionIds = <String>[];

    // --------------------------------------------------------------------
    // 1. Scenario 15: Device A completes 2 sessions offline, then syncs;
    //    Device B (empty store) syncs once and shows the same 2 sessions
    //    with the same per-session XP and no duplicates.
    // --------------------------------------------------------------------
    final s15TaskId = const UuidFocusIdentity().newSessionId();
    final s15a = await devices[0].completeOffline(
      accountId: owner,
      minutes: 25,
      startUtc: atUtc(day15, 8, 0),
      taskId: s15TaskId,
      taskTitle: 'Offline focus $runTag',
    );
    final s15b = await devices[0].completeOffline(
      accountId: owner,
      minutes: 50,
      startUtc: atUtc(day15, 9, 0),
    );
    ownerASessionIds.addAll([s15a, s15b]);

    expect(
      (await devices[0].localStore.readPendingChanges(owner)).valueOrNull!,
      hasLength(2),
      reason: 'nothing dispatched while offline',
    );
    expect(
      await devices[1].repository.watchTotals(owner).first,
      FocusTotals.zero,
      reason: 'device B starts with an empty store',
    );
    expect(await fetchServerSessions(clients[0], owner, [s15a, s15b]), isEmpty);

    final out15 = await devices[0].outbound.synchronize();
    expect(out15.failureOrNull, isNull);
    expect(out15.valueOrNull!.acknowledged, 2);
    expect(out15.valueOrNull!.recoverableFailures, 0);
    expect(
      (await devices[0].localStore.readPendingChanges(owner)).valueOrNull!,
      isEmpty,
    );

    final in15B = await devices[1].inbound.receive(
      accountId: owner,
      isCurrentScope: () => true,
    );
    expect(in15B.failureOrNull, isNull);

    final entryA15a = (await devices[0].repository.read(
      owner,
      s15a,
    )).valueOrNull!;
    final entryA15b = (await devices[0].repository.read(
      owner,
      s15b,
    )).valueOrNull!;
    final entryB15a = (await devices[1].repository.read(
      owner,
      s15a,
    )).valueOrNull!;
    final entryB15b = (await devices[1].repository.read(
      owner,
      s15b,
    )).valueOrNull!;
    expect(entryB15a, entryA15a);
    expect(entryB15b, entryA15b);
    expect(entryB15a.xp, 15);
    expect(entryB15b.xp, 30);

    final historyB15 = (await readAllHistory(
      devices[1].repository,
      owner,
    )).where((e) => e.session.sessionId == s15a || e.session.sessionId == s15b);
    expect(historyB15.map((e) => e.session.sessionId).toList(), [s15b, s15a]);

    if (local) {
      expect(
        await devices[1].repository.watchTotals(owner).first,
        const FocusTotals(sessions: 2, minutes: 75, xp: 45),
      );
    }

    // --------------------------------------------------------------------
    // 2. Scenario 4: Replay the same outbox operation of one session 100
    //    times against the server and run inbound twice more on both
    //    devices: still one session row and one award; the 2nd+ calls are
    //    replayed.
    // --------------------------------------------------------------------
    final s4 = await devices[0].completeOffline(
      accountId: owner,
      minutes: 25,
      startUtc: atUtc(day4, 10, 0),
    );
    ownerASessionIds.add(s4);
    final pending4 = (await devices[0].localStore.readPendingChanges(
      owner,
    )).valueOrNull!;
    final row4 = pending4.singleWhere((row) => row.entityId == s4);
    final change4 = OutboundChange(
      operationId: row4.operationId,
      accountId: owner,
      entityType: row4.entityType,
      entityId: row4.entityId,
      kind: row4.kind,
      payload: row4.serializedChange,
      versionTimestamp: row4.versionTimestamp,
      baseUpdatedAt: row4.baseUpdatedAt,
    );

    devices[0].gateway.receipts.clear();
    final firstOut4 = await devices[0].outbound.synchronize();
    expect(firstOut4.failureOrNull, isNull);
    expect(firstOut4.valueOrNull!.acknowledged, 1);
    expect(devices[0].gateway.receipts, hasLength(1));
    expect(devices[0].gateway.receipts.single.replayed, isFalse);

    for (var i = 0; i < 100; i++) {
      final replay = await devices[0].router.dispatchChange(change4);
      expect(replay.failureOrNull, isNull, reason: 'replay #$i');
      expect(replay.valueOrNull, isA<DispatchAcknowledged>());
    }
    expect(devices[0].gateway.receipts, hasLength(101));
    for (var i = 1; i < devices[0].gateway.receipts.length; i++) {
      expect(
        devices[0].gateway.receipts[i].replayed,
        isTrue,
        reason: 'call #${i + 1} must be marked replayed',
      );
    }

    for (var pass = 0; pass < 2; pass++) {
      for (final device in devices) {
        final res = await device.inbound.receive(
          accountId: owner,
          isCurrentScope: () => true,
        );
        expect(res.failureOrNull, isNull);
      }
    }

    expect(await fetchServerSessions(clients[0], owner, [s4]), hasLength(1));
    expect(await fetchServerAwards(clients[0], owner, [s4]), hasLength(1));
    for (final device in devices) {
      final read4 = (await device.repository.read(owner, s4)).valueOrNull;
      expect(read4, isNotNull);
      expect(read4!.xp, 15);
      final hist4 = (await readAllHistory(
        device.repository,
        owner,
      )).where((e) => e.session.sessionId == s4).toList();
      expect(hist4, hasLength(1));
      final award4 = (await device.awards.readSharedAward(
        accountId: owner,
        source: kFocusDoneAwardSource,
        sourceId: s4,
      )).valueOrNull;
      expect(award4, isNotNull);
      expect(award4!.amount, 15);
    }

    // watchTotals aggregates the whole shared staging account, and other CI
    // jobs write to it concurrently. Subtract sessions that do not carry this
    // run's tag so only this run's contribution is compared.
    Future<FocusTotals> ownTotals(_FocusDeviceHarness device) async {
      final totals = await device.repository.watchTotals(owner).first;
      var sessions = totals.sessions;
      var minutes = totals.minutes;
      var xp = totals.xp;
      for (final e in await readAllHistory(device.repository, owner)) {
        if (e.session.sessionId.startsWith('$runTag-')) continue;
        sessions -= 1;
        minutes -= e.session.durationMinutes;
        xp -= e.xp;
      }
      return FocusTotals(sessions: sessions, minutes: minutes, xp: xp);
    }

    final totalsBefore16A = await ownTotals(devices[0]);
    final totalsBefore16B = await ownTotals(devices[1]);
    expect(totalsBefore16A, totalsBefore16B);

    // --------------------------------------------------------------------
    // 3. Scenario 16: On one new random past day, A and B each complete
    //    6 x 25-minute sessions offline (90 XP each provisionally).
    //    A syncs first, then B, then both pull inbound: both stores show
    //    the same 12 sessions, the same per-session XP as the server's
    //    canonical awards, and the Focus XP of that day is 120 on both.
    // --------------------------------------------------------------------
    final day16Iso = isoDay(day16);
    final sessionsA16 = <String>[];
    final sessionsB16 = <String>[];
    for (var i = 0; i < 6; i++) {
      sessionsA16.add(
        await devices[0].completeOffline(
          accountId: owner,
          minutes: 25,
          startUtc: atUtc(day16, 8 + i, 0),
        ),
      );
      sessionsB16.add(
        await devices[1].completeOffline(
          accountId: owner,
          minutes: 25,
          startUtc: atUtc(day16, 8 + i, 30),
        ),
      );
    }
    final all16Ids = [...sessionsA16, ...sessionsB16];
    ownerASessionIds.addAll(all16Ids);

    // Offline provisional XP is 90 on each device independently.
    for (final id in sessionsA16) {
      expect((await devices[0].repository.read(owner, id)).valueOrNull!.xp, 15);
    }
    for (final id in sessionsB16) {
      expect((await devices[1].repository.read(owner, id)).valueOrNull!.xp, 15);
    }

    // A syncs outbound first (takes 90 of 120), then B syncs outbound.
    final outA16 = await devices[0].outbound.synchronize();
    expect(outA16.failureOrNull, isNull);
    expect(outA16.valueOrNull!.acknowledged, 6);

    final outB16 = await devices[1].outbound.synchronize();
    expect(outB16.failureOrNull, isNull);
    expect(outB16.valueOrNull!.acknowledged, 6);

    // Both pull inbound to converge on all 12 sessions and canonical awards.
    for (final device in devices) {
      final pull16 = await device.inbound.receive(
        accountId: owner,
        isCurrentScope: () => true,
      );
      expect(pull16.failureOrNull, isNull);
    }

    final serverAwards16 = await fetchServerAwards(clients[0], owner, all16Ids);
    expect(serverAwards16, hasLength(12));
    final serverAmountById = <String, int>{
      for (final row in serverAwards16)
        row['source_id'] as String: row['amount'] as int,
    };
    expect(
      serverAmountById.values.fold<int>(0, (sum, xp) => sum + xp),
      120,
      reason: 'server daily cap for $day16Iso is 120',
    );
    expect(
      [for (final id in sessionsB16) serverAmountById[id]],
      [15, 15, 0, 0, 0, 0],
      reason: 'B\'s later sessions receive lowered canonical amounts (0)',
    );

    List<FocusHistoryEntry>? prevDeviceEntries;
    for (var d = 0; d < 2; d++) {
      final dayEntries = (await readAllHistory(
        devices[d].repository,
        owner,
      )).where((e) => e.session.localDate == day16Iso).toList();
      expect(dayEntries, hasLength(12));
      var dayXp = 0;
      for (final entry in dayEntries) {
        final expectedXp = serverAmountById[entry.session.sessionId];
        expect(expectedXp, isNotNull);
        expect(entry.xp, expectedXp);
        dayXp += entry.xp;

        final ledgerAward = (await devices[d].awards.readSharedAward(
          accountId: owner,
          source: kFocusDoneAwardSource,
          sourceId: entry.session.sessionId,
        )).valueOrNull;
        expect(ledgerAward, isNotNull);
        expect(ledgerAward!.amount, expectedXp);
      }
      expect(dayXp, 120, reason: 'device $d Focus XP on $day16Iso must be 120');
      if (prevDeviceEntries != null) {
        expect(dayEntries, prevDeviceEntries);
      }
      prevDeviceEntries = dayEntries;

      final totalsAfter16 = await ownTotals(devices[d]);
      final baseline = d == 0 ? totalsBefore16A : totalsBefore16B;
      expect(totalsAfter16.sessions - baseline.sessions, 12);
      expect(totalsAfter16.minutes - baseline.minutes, 300);
      expect(totalsAfter16.xp - baseline.xp, 120);
    }

    // --------------------------------------------------------------------
    // 4. Lost acknowledgement with restart: dispatch one operation directly
    //    without acknowledging the outbox, close and reopen that encrypted
    //    store, then sync again -> 1 session, 1 award, outbox drained.
    // --------------------------------------------------------------------
    final sAck = await devices[0].completeOffline(
      accountId: owner,
      minutes: 25,
      startUtc: atUtc(dayAck, 11, 0),
    );
    ownerASessionIds.add(sAck);
    final opAckRow = (await devices[0].localStore.readPendingChanges(
      owner,
    )).valueOrNull!.singleWhere((row) => row.entityId == sAck);
    final ackChange = OutboundChange(
      operationId: opAckRow.operationId,
      accountId: owner,
      entityType: opAckRow.entityType,
      entityId: opAckRow.entityId,
      kind: opAckRow.kind,
      payload: opAckRow.serializedChange,
      versionTimestamp: opAckRow.versionTimestamp,
      baseUpdatedAt: opAckRow.baseUpdatedAt,
    );

    // Server commits, but the client loses the ACK before acknowledging.
    devices[0].gateway.receipts.clear();
    final lostAckDispatch = await devices[0].router.dispatchChange(ackChange);
    expect(lostAckDispatch.failureOrNull, isNull);
    expect(lostAckDispatch.valueOrNull, isA<DispatchAcknowledged>());
    expect(devices[0].gateway.receipts.single.replayed, isFalse);
    expect(
      (await devices[0].localStore.readPendingChanges(
        owner,
      )).valueOrNull!.any((row) => row.operationId == opAckRow.operationId),
      isTrue,
      reason: 'outbox stays pending when acknowledgement is lost',
    );
    expect(await fetchServerSessions(clients[0], owner, [sAck]), hasLength(1));

    // Close and reopen device A's encrypted store, rebuild its components.
    await dbs[0]!.close();
    dbs[0] = null;
    final reopenedDb = await FoundationDatabase.openEncrypted(
      path: databasePaths[0],
      key: dbKeys[0],
    );
    dbs[0] = reopenedDb;
    devices[0] = _FocusDeviceHarness(
      db: reopenedDb,
      client: clients[0],
      offsetMinutes: 120,
      runTag: runTag,
      inboundPageSize: local ? 1 : 500,
    );
    expect(
      (await devices[0].localStore.readPendingChanges(
        owner,
      )).valueOrNull!.any((row) => row.operationId == opAckRow.operationId),
      isTrue,
      reason: 'pending outbox row survives encrypted store restart',
    );

    final retryOut = await devices[0].outbound.synchronize();
    expect(retryOut.failureOrNull, isNull);
    expect(retryOut.valueOrNull!.acknowledged, 1);
    expect(devices[0].gateway.receipts.single.replayed, isTrue);
    expect(
      (await devices[0].localStore.readPendingChanges(owner)).valueOrNull!,
      isEmpty,
      reason: 'outbox drained after restart sync',
    );

    final retryIn = await devices[0].inbound.receive(
      accountId: owner,
      isCurrentScope: () => true,
    );
    expect(retryIn.failureOrNull, isNull);

    expect(await fetchServerSessions(clients[0], owner, [sAck]), hasLength(1));
    expect(await fetchServerAwards(clients[0], owner, [sAck]), hasLength(1));
    final ackEntry = (await devices[0].repository.read(
      owner,
      sAck,
    )).valueOrNull;
    expect(ackEntry, isNotNull);
    expect(ackEntry!.xp, 15);
    expect(
      (await readAllHistory(
        devices[0].repository,
        owner,
      )).where((e) => e.session.sessionId == sAck),
      hasLength(1),
    );
    expect(
      (await devices[0].awards.readSharedAward(
        accountId: owner,
        source: kFocusDoneAwardSource,
        sourceId: sAck,
      )).valueOrNull?.amount,
      15,
    );

    // --------------------------------------------------------------------
    // 5. Owner B isolation: owner B's client reads none of A's sessions or
    //    Focus awards through RLS, and B's inbound pass imports none of
    //    A's rows (and vice versa).
    // --------------------------------------------------------------------
    expect(
      await fetchServerSessions(clients[2], owner, ownerASessionIds),
      isEmpty,
      reason: 'RLS hides owner A sessions from owner B',
    );
    expect(
      await fetchServerSessions(clients[2], ownerB, ownerASessionIds),
      isEmpty,
    );
    expect(
      await fetchServerAwards(clients[2], owner, ownerASessionIds),
      isEmpty,
      reason: 'RLS hides owner A Focus awards from owner B',
    );
    expect(
      await fetchServerAwards(clients[2], ownerB, ownerASessionIds),
      isEmpty,
    );
    expect(
      await SupabaseFocusGatewayImpl(
        clients[2],
      ).fetchSession(expectedAccountId: ownerB, sessionId: s15a),
      isNull,
    );

    final ownerBDevice = _FocusDeviceHarness(
      db: dbs[1]!,
      client: clients[2],
      offsetMinutes: 0,
      runTag: runTag,
      inboundPageSize: local ? 1 : 500,
    );
    final sOwnerB = await ownerBDevice.completeOffline(
      accountId: ownerB,
      minutes: 25,
      startUtc: atUtc(dayOwnerB, 14, 0),
    );
    final outOwnerB = await ownerBDevice.outbound.synchronize();
    expect(outOwnerB.failureOrNull, isNull);
    expect(outOwnerB.valueOrNull!.acknowledged, 1);

    final inOwnerB = await ownerBDevice.inbound.receive(
      accountId: ownerB,
      isCurrentScope: () => true,
    );
    expect(inOwnerB.failureOrNull, isNull);

    for (final aId in ownerASessionIds) {
      expect(
        (await ownerBDevice.repository.read(ownerB, aId)).valueOrNull,
        isNull,
        reason: 'owner B inbound imports none of owner A\'s sessions',
      );
      expect(
        (await ownerBDevice.awards.readSharedAward(
          accountId: ownerB,
          source: kFocusDoneAwardSource,
          sourceId: aId,
        )).valueOrNull,
        isNull,
      );
    }
    expect(
      (await readAllHistory(
        ownerBDevice.repository,
        ownerB,
      )).where((e) => ownerASessionIds.contains(e.session.sessionId)),
      isEmpty,
    );
    expect(
      (await ownerBDevice.repository.read(ownerB, sOwnerB)).valueOrNull?.xp,
      15,
    );

    // Owner A's client and inbound pass never see owner B's session or award.
    expect(await fetchServerSessions(clients[0], ownerB, [sOwnerB]), isEmpty);
    expect(await fetchServerAwards(clients[0], ownerB, [sOwnerB]), isEmpty);
    final inOwnerA = await devices[0].inbound.receive(
      accountId: owner,
      isCurrentScope: () => true,
    );
    expect(inOwnerA.failureOrNull, isNull);
    expect(
      (await devices[0].repository.read(owner, sOwnerB)).valueOrNull,
      isNull,
    );
    expect(
      (await devices[0].awards.readSharedAward(
        accountId: owner,
        source: kFocusDoneAwardSource,
        sourceId: sOwnerB,
      )).valueOrNull,
      isNull,
    );
  });
}

final class _FocusDeviceHarness {
  _FocusDeviceHarness({
    required this.db,
    required SupabaseClient client,
    required int offsetMinutes,
    required String runTag,
    required int inboundPageSize,
  }) : localStore = DriftLocalStore(db),
       awards = DriftAwardLedger(db),
       clock = _ScriptClock(DateTime.utc(2026), offsetMinutes: offsetMinutes),
       identity = _RunTaggedFocusIdentity(runTag) {
    repository = DriftFocusSessionRepository(db, awards: awards);
    unitOfWork = DriftFocusUnitOfWork(database: db, awards: awards);
    final cloudSession = SupabaseSessionAdapter(
      gateway: SupabaseAuthGatewayImpl(client),
    );
    final tasksAdapter = TasksFocusAdapter(
      repository: DriftTaskRepository(
        database: db,
        codec: const TaskPayloadCodec(),
      ),
      session: cloudSession,
    );
    completeSession = CompleteFocusSession(
      clock: clock,
      identity: identity,
      commit: unitOfWork,
      tasks: tasksAdapter,
    );
    gateway = _RecordingFocusGateway(SupabaseFocusGatewayImpl(client));
    final focusAdapter = SupabaseFocusSyncAdapter(
      gateway: gateway,
      repository: repository,
    );
    router = EntityDispatchRouter(
      foundationAdapter: _UnusedCloudSync(),
      taskAdapter: _UnusedCloudSync(),
      focusAdapter: focusAdapter,
    );
    outbound = SynchronizationCoordinator(
      localStore: localStore,
      cloudSession: cloudSession,
      cloudSync: router,
    );
    inbound = FocusInboundSynchronizer(
      reader: SupabaseFocusReader(client, pageSize: inboundPageSize),
      database: db,
      awards: awards,
    );
  }

  final FoundationDatabase db;
  final DriftLocalStore localStore;
  final DriftAwardLedger awards;
  final _ScriptClock clock;
  final _RunTaggedFocusIdentity identity;
  late final DriftFocusSessionRepository repository;
  late final DriftFocusUnitOfWork unitOfWork;
  late final CompleteFocusSession completeSession;
  late final _RecordingFocusGateway gateway;
  late final EntityDispatchRouter router;
  late final SynchronizationCoordinator outbound;
  late final FocusInboundSynchronizer inbound;

  Future<String> completeOffline({
    required String accountId,
    required int minutes,
    required DateTime startUtc,
    String? taskId,
    String? taskTitle,
  }) async {
    clock.now = startUtc;
    final preset = switch (minutes) {
      25 => FocusPreset.p25x5,
      50 => FocusPreset.p50x10,
      _ => FocusPreset.custom,
    };
    final lengths =
        preset.lengths ??
        FocusLengths(
          focusMinutes: minutes,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        );
    final link = taskId == null || taskTitle == null
        ? null
        : FocusTaskLink.snapshot(taskId: taskId, title: taskTitle);
    final sessionId = identity.newSessionId();
    final running = FocusTimer(
      mode: FocusMode.focus,
      preset: preset,
      lengths: lengths,
      status: FocusTimerStatus.idle,
      plannedEndUtc: null,
      remaining: Duration(minutes: minutes),
      sessionId: null,
      taskLink: link,
    ).start(startUtc, sessionId);
    clock.now = running.plannedEndUtc!;
    final result = await completeSession.execute(
      owner: accountId,
      timer: running,
      isCurrentOwner: (id) => id == accountId,
    );
    expect(result.failureOrNull, isNull);
    expect(result.valueOrNull, isA<FocusCompletionRecorded>());
    return sessionId;
  }
}

final class _ScriptClock implements FocusClockPort {
  _ScriptClock(this.now, {required this.offsetMinutes});

  DateTime now;
  final int offsetMinutes;

  @override
  DateTime nowUtc() => now;

  @override
  int localOffsetMinutesAt(DateTime utc) => offsetMinutes;

  @override
  String localDateAt(DateTime utc) =>
      FocusSession.localDateFor(utc, offsetMinutes);
}

final class _RunTaggedFocusIdentity implements FocusIdentityPort {
  _RunTaggedFocusIdentity(this._runTag);

  final String _runTag;
  static const UuidFocusIdentity _uuid = UuidFocusIdentity();

  @override
  String newSessionId() => '$_runTag-${_uuid.newSessionId().substring(9)}';

  @override
  String newOperationId() => 'focus-$_runTag-${_uuid.newOperationId()}';
}

final class _RecordingFocusGateway implements SupabaseFocusGateway {
  _RecordingFocusGateway(this._inner);

  final SupabaseFocusGateway _inner;
  final List<FocusDispatchReceipt> receipts = <FocusDispatchReceipt>[];

  @override
  String? get currentAccountId => _inner.currentAccountId;

  @override
  Future<FocusSession?> fetchSession({
    required String expectedAccountId,
    required String sessionId,
  }) => _inner.fetchSession(
    expectedAccountId: expectedAccountId,
    sessionId: sessionId,
  );

  @override
  Future<FocusDispatchReceipt> applySession({
    required String expectedAccountId,
    required FocusSession session,
    required String operationId,
  }) async {
    final receipt = await _inner.applySession(
      expectedAccountId: expectedAccountId,
      session: session,
      operationId: operationId,
    );
    receipts.add(receipt);
    return receipt;
  }
}

final class _UnusedCloudSync implements CloudSyncPort {
  @override
  Future<AppResult<DispatchOutcome>> dispatchChange(OutboundChange change) =>
      Future.value(
        AppResult.failure(
          AppFailure.recoverable(
            category: AppFailureCategory.cloud,
            messageKey: 'focus.sync.failed',
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );

  @override
  Future<AppResult<RemoteVersion?>> obtainRemoteVersion({
    required String entityType,
    required String entityId,
  }) => Future.value(const AppResult.success(null));
}
