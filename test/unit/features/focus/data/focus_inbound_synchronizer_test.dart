import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    hide XpAward;
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_inbound_synchronizer.dart';
import 'package:namma_project/features/focus/data/focus_utc_text.dart';
import 'package:namma_project/features/focus/data/supabase_focus_reader.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

import '../../../../support/foundation_test_support.dart';

/// T067: Focus inbound reader and synchronizer over the real encrypted DB.
void main() {
  const owner = 'owner-a';
  const s1 = '11111111-1111-4111-8111-111111111111';
  const s2 = '11111111-1111-4111-8111-111111111112';
  const s3 = '11111111-1111-4111-8111-111111111113';
  const s4 = '11111111-1111-4111-8111-111111111114';
  const s5 = '11111111-1111-4111-8111-111111111115';
  const taskId = '22222222-2222-4222-8222-222222222222';
  final baseAt = DateTime.utc(2026, 11, 24, 10, 0, 0, 123, 456);

  late TemporaryDatabasePath temp;
  late FoundationDatabase db;
  late DriftAwardLedger ledger;
  late DriftFocusSessionRepository repository;
  late DriftFocusUnitOfWork unitOfWork;
  late FakeFocusPageSource source;

  setUp(() async {
    temp = TemporaryDatabasePath();
    db = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (i) => i + 90),
    );
    ledger = DriftAwardLedger(db);
    repository = DriftFocusSessionRepository(db, awards: ledger);
    unitOfWork = DriftFocusUnitOfWork(database: db, awards: ledger);
    source = FakeFocusPageSource(currentAccountId: owner);
  });

  tearDown(() async {
    await db.close();
    temp.dispose();
  });

  FocusSession makeSession(
    String id, {
    String accountId = owner,
    int minutes = 25,
    String? linkedTaskId = taskId,
    String? linkedTaskTitle = 'Study',
    DateTime? at,
    int offsetMinutes = 120,
  }) {
    final instant = at ?? baseAt;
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

  XpAward makeAward(
    String sourceId, {
    String accountId = owner,
    String sourceName = kFocusDoneAwardSource,
    int amount = 15,
    DateTime? at,
  }) => XpAward(
    accountId: accountId,
    source: sourceName,
    sourceId: sourceId,
    amount: amount,
    awardedAt: at ?? baseAt,
  );

  Map<String, dynamic> sessionRow(
    String id, {
    String accountId = owner,
    int minutes = 25,
    String? linkedTaskId = taskId,
    String? linkedTaskTitle = 'Study',
    DateTime? at,
    int offsetMinutes = 120,
  }) {
    final instant = at ?? baseAt;
    return <String, dynamic>{
      'owner': accountId,
      'session_id': id,
      'local_date': FocusSession.localDateFor(instant, offsetMinutes),
      'duration_minutes': minutes,
      'task_id': linkedTaskId,
      'task_title': linkedTaskTitle,
      'completed_at': focusUtcText(instant),
      'local_offset_minutes': offsetMinutes,
      'received_at': focusUtcText(instant.add(const Duration(seconds: 1))),
    };
  }

  Map<String, dynamic> awardRow(
    String sourceId, {
    String accountId = owner,
    String sourceName = kFocusDoneAwardSource,
    int amount = 15,
    DateTime? at,
  }) => <String, dynamic>{
    'owner': accountId,
    'source': sourceName,
    'source_id': sourceId,
    'amount': amount,
    'awarded_at': focusUtcText(at ?? baseAt),
  };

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

  FocusInboundSynchronizer synchronizer({
    int pageSize = 100,
    int maxPagesPerPass = 1000,
  }) => FocusInboundSynchronizer(
    reader: SupabaseFocusReader.fromSource(
      source,
      pageSize: pageSize,
      maxPagesPerPass: maxPagesPerPass,
    ),
    database: db,
    awards: ledger,
  );

  Future<AppResult<FocusInboundSummary>> receive({
    int pageSize = 100,
    int maxPagesPerPass = 1000,
    bool Function()? isCurrentScope,
  }) => synchronizer(
    pageSize: pageSize,
    maxPagesPerPass: maxPagesPerPass,
  ).receive(accountId: owner, isCurrentScope: isCurrentScope ?? () => true);

  group('SupabaseFocusReader keyset paging', () {
    test('reads owner-scoped keyset pages of focus_sessions by session_id and '
        'focus_done awards by source_id, restarting from the start each '
        'pass', () async {
      source
        ..sessions = [
          sessionRow(s3),
          sessionRow(s1),
          sessionRow(s5),
          sessionRow(s2),
          sessionRow(s4),
          sessionRow(
            '99999999-9999-4999-8999-999999999999',
            accountId: 'other',
          ),
        ]
        ..awards = [
          awardRow(s2),
          awardRow(s1, amount: 30),
          awardRow(s3, amount: 0),
          awardRow(s1, sourceName: 'qiyam_done', amount: 30),
          awardRow('99999999-9999-4999-8999-999999999999', accountId: 'other'),
        ];

      final reader = SupabaseFocusReader.fromSource(source, pageSize: 2);
      final first = await reader.readAll(owner);
      expect(first.sessions.map((s) => s.sessionId), [s1, s2, s3, s4, s5]);
      expect(first.awards.map((a) => a.sourceId), [s1, s2, s3]);
      expect(source.sessionCursors, [null, s2, s4]);
      expect(source.awardCursors, [null, s2]);

      await reader.readAll(owner);
      expect(source.sessionCursors, [null, s2, s4, null, s2, s4]);
      expect(source.awardCursors, [null, s2, null, s2]);
    });

    test('bounds pages per pass and fails without partial writes when '
        'exceeded', () async {
      source.sessions = [
        sessionRow(s1),
        sessionRow(s2),
        sessionRow(s3),
        sessionRow(s4),
        sessionRow(s5),
      ];

      final failed = await receive(pageSize: 2, maxPagesPerPass: 2);
      expect(failed.failureOrNull, isNotNull);
      expect(failed.failureOrNull!.recoverable, isTrue);
      expect(await db.select(db.focusSessions).get(), isEmpty);
    });

    test('failed page retries from the start without advancing cursor and '
        'leaves no partial rows', () async {
      source
        ..sessions = [sessionRow(s1), sessionRow(s2), sessionRow(s3)]
        ..awards = [awardRow(s1), awardRow(s2), awardRow(s3)]
        ..failSessionCall = 2;

      final failed = await receive(pageSize: 2);
      expect(failed.failureOrNull, isNotNull);
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);
      expect(source.sessionCursors, [null, s2]);

      source
        ..failSessionCall = null
        ..sessionCursors.clear()
        ..awardCursors.clear();
      final recovered = await receive(pageSize: 2);
      expect(recovered.failureOrNull, isNull);
      expect(recovered.valueOrNull!.importedSessions, 3);
      expect(recovered.valueOrNull!.importedAwards, 3);
      expect(source.sessionCursors.first, isNull);
      expect(source.awardCursors.first, isNull);
    });

    test('rejects duplicate or non-advancing pages, oversized pages, and '
        'foreign-owner rows', () async {
      // Duplicate page (source ignores cursor and repeats s1..s2).
      source
        ..sessions = [sessionRow(s1), sessionRow(s2), sessionRow(s3)]
        ..ignoreCursor = true;
      final repeated = await receive(pageSize: 2);
      expect(repeated.failureOrNull, isNotNull);
      expect(await db.select(db.focusSessions).get(), isEmpty);

      // Oversized page.
      source
        ..ignoreCursor = false
        ..ignoreLimit = true;
      final oversized = await receive(pageSize: 1);
      expect(oversized.failureOrNull, isNotNull);
      expect(await db.select(db.focusSessions).get(), isEmpty);

      // Foreign owner in returned rows.
      source
        ..ignoreLimit = false
        ..sessions = [sessionRow(s1, accountId: 'foreign-owner')];
      final foreign = await receive(pageSize: 2);
      expect(foreign.failureOrNull, isNotNull);
      expect(await db.select(db.focusSessions).get(), isEmpty);

      // Account switch between pages.
      source
        ..resetCalls()
        ..sessions = [sessionRow(s1), sessionRow(s2)]
        ..switchAccountAfterFirstPage = true;
      final switched = await receive(pageSize: 1);
      expect(switched.failureOrNull, isNotNull);
      expect(await db.select(db.focusSessions).get(), isEmpty);
    });
  });

  group('FocusInboundSynchronizer reconciliation', () {
    test('duplicate full passes import once and leave no duplicate sessions or '
        'awards', () async {
      source
        ..sessions = [
          sessionRow(s1, at: baseAt),
          sessionRow(
            s2,
            linkedTaskId: null,
            linkedTaskTitle: null,
            at: baseAt.add(const Duration(minutes: 30)),
          ),
        ]
        ..awards = [
          awardRow(s1, at: baseAt),
          awardRow(s2, at: baseAt.add(const Duration(minutes: 30))),
        ];

      final first = (await receive(pageSize: 1)).valueOrNull!;
      expect(first.importedSessions, 2);
      expect(first.importedAwards, 2);
      expect(first.integrityWarnings, 0);

      final second = (await receive(pageSize: 1)).valueOrNull!;
      expect(second.importedSessions, 0);
      expect(second.importedAwards, 2);
      expect(second.integrityWarnings, 0);
      expect(await db.select(db.focusSessions).get(), hasLength(2));
      expect(await db.select(db.xpAwards).get(), hasLength(2));
      expect(
        await repository.watchTotals(owner).first,
        const FocusTotals(sessions: 2, minutes: 50, xp: 30),
      );
    });

    test('a session arriving before its award settles to the canonical XP '
        'when the award arrives', () async {
      source
        ..sessions = [sessionRow(s1, minutes: 50, at: baseAt)]
        ..awards = [];
      final pass1 = (await receive()).valueOrNull!;
      expect(pass1.importedSessions, 1);
      expect(pass1.importedAwards, 0);
      expect((await repository.read(owner, s1)).valueOrNull!.xp, 0);
      expect(
        await repository.watchTotals(owner).first,
        const FocusTotals(sessions: 1, minutes: 50, xp: 0),
      );

      source.awards = [awardRow(s1, amount: 30, at: baseAt)];
      final pass2 = (await receive()).valueOrNull!;
      expect(pass2.importedSessions, 0);
      expect(pass2.importedAwards, 1);
      expect((await repository.read(owner, s1)).valueOrNull!.xp, 30);
      expect(
        await repository.watchTotals(owner).first,
        const FocusTotals(sessions: 1, minutes: 50, xp: 30),
      );
    });

    test('an award arriving before its session converges when the session '
        'arrives', () async {
      source
        ..sessions = []
        ..awards = [awardRow(s1, at: baseAt)];
      final pass1 = (await receive()).valueOrNull!;
      expect(pass1.importedSessions, 0);
      expect(pass1.importedAwards, 1);
      expect((await repository.read(owner, s1)).valueOrNull, isNull);

      source.sessions = [sessionRow(s1, at: baseAt)];
      final pass2 = (await receive()).valueOrNull!;
      expect(pass2.importedSessions, 1);
      expect(pass2.importedAwards, 1);
      final read = (await repository.read(owner, s1)).valueOrNull!;
      expect(read.session, makeSession(s1));
      expect(read.xp, 15);
      expect(
        await repository.watchTotals(owner).first,
        const FocusTotals(sessions: 1, minutes: 25, xp: 15),
      );
    });

    test('replaces a local provisional award with the server canonical '
        'award', () async {
      final session = makeSession(s1, minutes: 50);
      final committed = await unitOfWork.commit(
        FocusCompletionRequest(
          session: session,
          operationId: 'op-1',
          nextTimer: breakIdle(),
        ),
      );
      expect(committed.valueOrNull, isA<FocusCompletionRecorded>());
      expect((await repository.read(owner, s1)).valueOrNull!.xp, 30);

      source
        ..sessions = [sessionRow(s1, minutes: 50)]
        ..awards = [awardRow(s1, amount: 10)];
      final summary = (await receive()).valueOrNull!;
      expect(summary.importedSessions, 0);
      expect(summary.importedAwards, 1);
      expect(summary.integrityWarnings, 0);
      expect((await repository.read(owner, s1)).valueOrNull!.xp, 10);
      expect(await db.select(db.xpAwards).get(), hasLength(1));
    });

    test('local row with same ID and different content is left unchanged and '
        'counted as an integrity warning', () async {
      final local = makeSession(s1, linkedTaskTitle: 'Local');
      await unitOfWork.commit(
        FocusCompletionRequest(
          session: local,
          operationId: 'op-1',
          nextTimer: breakIdle(),
        ),
      );

      source
        ..sessions = [
          sessionRow(s1, minutes: 50, linkedTaskTitle: 'Tampered'),
          sessionRow(s2, at: baseAt.add(const Duration(minutes: 40))),
        ]
        ..awards = [awardRow(s2, at: baseAt.add(const Duration(minutes: 40)))];

      final summary = (await receive()).valueOrNull!;
      expect(summary.integrityWarnings, 1);
      expect(summary.importedSessions, 1);
      expect(summary.importedAwards, 1);

      final kept = (await repository.read(owner, s1)).valueOrNull!;
      expect(kept.session, local);
      expect(kept.xp, 15);
      expect(
        (await repository.read(owner, s2)).valueOrNull!.session,
        makeSession(s2, at: baseAt.add(const Duration(minutes: 40))),
      );
    });

    test('refuses foreign-owner rows from a remote reader without writing '
        'anything', () async {
      final fakeReader = _StubFocusReader(
        FocusRemoteSnapshot(
          sessions: [makeSession(s1, accountId: 'other-owner')],
          awards: [makeAward(s1)],
        ),
      );
      final sync = FocusInboundSynchronizer(
        reader: fakeReader,
        database: db,
        awards: ledger,
      );

      final result = await sync.receive(
        accountId: owner,
        isCurrentScope: () => true,
      );
      expect(result.failureOrNull?.category, AppFailureCategory.authorization);
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);
    });

    test('checks isCurrentScope before and during the write transaction so a '
        'previous owner receives zero writes', () async {
      source
        ..sessions = [sessionRow(s1)]
        ..awards = [awardRow(s1)];

      final staleBefore = await receive(isCurrentScope: () => false);
      expect(
        staleBefore.failureOrNull?.category,
        AppFailureCategory.authorization,
      );
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);

      // Flips false once the write transaction starts checking scope during
      // writes (after the initial pre-read and post-read checks).
      var checks = 0;
      final fakeReader = _StubFocusReader(
        FocusRemoteSnapshot(
          sessions: [
            makeSession(s1),
            makeSession(s2, at: baseAt.add(const Duration(minutes: 30))),
          ],
          awards: [makeAward(s1), makeAward(s2)],
        ),
      );
      final sync = FocusInboundSynchronizer(
        reader: fakeReader,
        database: db,
        awards: ledger,
      );
      final lostMidWrite = await sync.receive(
        accountId: owner,
        isCurrentScope: () {
          checks++;
          return checks <= 3;
        },
      );
      expect(
        lostMidWrite.failureOrNull?.category,
        AppFailureCategory.authorization,
      );
      expect(
        await db.select(db.focusSessions).get(),
        isEmpty,
        reason: 'transaction must roll back on mid-write scope loss',
      );
      expect(await db.select(db.xpAwards).get(), isEmpty);
    });

    test('award write failure rolls back sessions inserted in the same '
        'transaction', () async {
      await db.customStatement(
        'CREATE TRIGGER fail_focus_inbound_award BEFORE INSERT ON xp_awards '
        "BEGIN SELECT RAISE(ABORT, 'simulated award failure'); END",
      );
      addTearDown(
        () => db.customStatement(
          'DROP TRIGGER IF EXISTS fail_focus_inbound_award',
        ),
      );
      source
        ..sessions = [sessionRow(s1)]
        ..awards = [awardRow(s1)];

      final result = await receive();
      expect(result.failureOrNull?.recoverable, isTrue);
      expect(await db.select(db.focusSessions).get(), isEmpty);
      expect(await db.select(db.xpAwards).get(), isEmpty);
    });
  });
}

final class _StubFocusReader implements FocusRemoteReader {
  const _StubFocusReader(this.snapshot);

  final FocusRemoteSnapshot snapshot;

  @override
  Future<FocusRemoteSnapshot> readAll(String accountId) async => snapshot;
}

final class FakeFocusPageSource implements FocusPageSource {
  FakeFocusPageSource({this.currentAccountId});

  @override
  String? currentAccountId;

  List<Map<String, dynamic>> sessions = const [];
  List<Map<String, dynamic>> awards = const [];

  final sessionCursors = <String?>[];
  final awardCursors = <String?>[];
  int? failSessionCall;
  int _sessionCallCount = 0;
  bool ignoreCursor = false;
  bool ignoreLimit = false;
  bool switchAccountAfterFirstPage = false;

  void resetCalls() {
    _sessionCallCount = 0;
    sessionCursors.clear();
    awardCursors.clear();
  }

  @override
  Future<List<Map<String, dynamic>>> sessionPage({
    required String accountId,
    required int limit,
    String? after,
  }) async {
    sessionCursors.add(after);
    _sessionCallCount++;
    if (failSessionCall == _sessionCallCount) {
      throw StateError('session page $_sessionCallCount failed');
    }
    if (switchAccountAfterFirstPage && _sessionCallCount == 1) {
      currentAccountId = 'switched-owner';
    }
    return _slice(
      sessions,
      accountId: accountId,
      keyField: 'session_id',
      limit: limit,
      after: after,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> awardPage({
    required String accountId,
    required int limit,
    String? after,
  }) async {
    awardCursors.add(after);
    return _slice(
      awards,
      accountId: accountId,
      keyField: 'source_id',
      limit: limit,
      after: after,
      sourceFilter: kFocusDoneAwardSource,
    );
  }

  List<Map<String, dynamic>> _slice(
    List<Map<String, dynamic>> rows, {
    required String accountId,
    required String keyField,
    required int limit,
    required String? after,
    String? sourceFilter,
  }) {
    final effectiveAfter = ignoreCursor ? null : after;
    final filtered = [
      for (final row in rows)
        if ((row['owner'] == accountId || row['owner'] == 'foreign-owner') &&
            (sourceFilter == null || row['source'] == sourceFilter) &&
            (effectiveAfter == null ||
                (row[keyField] as String).compareTo(effectiveAfter) > 0))
          Map<String, dynamic>.from(row),
    ]..sort((a, b) => (a[keyField] as String).compareTo(b[keyField] as String));
    if (ignoreLimit) {
      return filtered;
    }
    return filtered.take(limit).toList();
  }
}
