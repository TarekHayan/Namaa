import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/data/local/foundation_database.dart'
    show FoundationDatabase;
import 'package:namma_project/features/today/data/xp_today_adapter.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

import '../../../../support/foundation_test_support.dart';
import '../../../../support/today_fixtures.dart';

class _Ledger implements SharedAwardLedgerPort {
  _Ledger(this.values);
  final List<TaskCompletionAward> values;
  @override
  Stream<List<XpAward>> watchSharedAwards(String ownerId) =>
      Stream.value([for (final value in values) _stored(value)]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LiveLedger implements SharedAwardLedgerPort {
  final updates = StreamController<List<XpAward>>.broadcast(sync: true);
  @override
  Stream<List<XpAward>> watchSharedAwards(String ownerId) => updates.stream;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

XpAward _stored(TaskCompletionAward value) => XpAward.fromStored(
  accountId: value.accountId,
  source: value.source,
  sourceId: value.sourceId,
  amount: value.amount,
  awardedAt: value.awardedAt,
);

void main() {
  test(
    'exposes actual owner awards even for deleted and reopened Tasks',
    () async {
      final fixture = TodayOwnerFixture.mixedDates();
      final rows = await XpTodayAdapter(
        _Ledger(fixture.awards),
      ).watchAwards(TodayFixtureAccounts.accountA).first;
      expect(rows.length, 3);
      expect(
        rows.map((a) => a.sourceId),
        contains(TodayOwnerFixture.taskId(14)),
      );
      expect(rows.first.awardedAtUtc, DateTime.utc(2026, 10, 11, 10));
    },
  );
  test(
    'reconciliation emission replaces award evidence without estimating from Tasks',
    () async {
      final fixture = TodayOwnerFixture.mixedDates();
      final ledger = _LiveLedger();
      final emissions = <List<int>>[];
      final subscription = XpTodayAdapter(ledger)
          .watchAwards(TodayFixtureAccounts.accountA)
          .listen((rows) {
            emissions.add(rows.map((row) => row.amount).toList());
          });
      ledger.updates.add([_stored(fixture.awards[1])]);
      final original = fixture.awards[1];
      ledger.updates.add([
        _stored(
          TaskCompletionAward(
            accountId: original.accountId,
            source: original.source,
            sourceId: original.sourceId,
            amount: original.amount + 5,
            awardedAt: original.awardedAt,
          ),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(emissions, [
        [original.amount],
        [original.amount + 5],
      ]);
      await subscription.cancel();
      await ledger.updates.close();
    },
  );
  test('Today includes Prayer XP from the one shared ledger', () async {
    final ledger = _LiveLedger();
    final result = XpTodayAdapter(ledger).watchAwards('owner').first;
    ledger.updates.add([
      XpAward(
        accountId: 'owner',
        source: 'task_done',
        sourceId: 'task',
        amount: 20,
        awardedAt: DateTime.utc(2026, 10, 29),
      ),
      XpAward(
        accountId: 'owner',
        source: 'prayer_done',
        sourceId: 'fajr',
        amount: 10,
        awardedAt: DateTime.utc(2026, 10, 29, 5),
      ),
      XpAward(
        accountId: 'other',
        source: 'prayer_done',
        sourceId: 'fajr',
        amount: 5,
        awardedAt: DateTime.utc(2026, 10, 29, 5),
      ),
    ]);
    final awards = await result;
    expect(awards.map((award) => award.amount), [20, 10]);
    await ledger.updates.close();
  });

  // 010 T011. Today and the side bar both add up this one stream, so the real
  // ledger is used here: a stored row with an unknown source would break it.
  test('stored Focus awards count once, and an award of 0 adds none', () async {
    final temp = TemporaryDatabasePath();
    final database = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (index) => index + 110),
    );
    try {
      final ledger = DriftAwardLedger(database);
      XpAward award(String source, String sourceId, int amount) => XpAward(
        accountId: 'owner',
        source: source,
        sourceId: sourceId,
        amount: amount,
        awardedAt: DateTime.utc(2026, 11, 24, 10, 25),
      );
      for (final value in [
        award('task_done', 'task', 20),
        award(kFocusDoneAwardSource, 'session-1', 15),
        award(kFocusDoneAwardSource, 'session-1', 15),
        award(kFocusDoneAwardSource, 'session-2', 0),
      ]) {
        expect((await ledger.insertSharedOnce(value)).valueOrNull, isNotNull);
      }
      final awards = await XpTodayAdapter(ledger).watchAwards('owner').first;
      expect(awards.map((value) => value.uniqueKey).toSet(), hasLength(3));
      expect(awards, hasLength(3));
      expect(awards.fold<int>(0, (total, value) => total + value.amount), 35);
    } finally {
      await database.close();
      temp.dispose();
    }
  });
}
