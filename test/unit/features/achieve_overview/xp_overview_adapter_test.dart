import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/achieve_overview/data/xp_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

class _FakeLedger implements SharedAwardLedgerPort {
  final controller = StreamController<List<XpAward>>.broadcast(sync: true);

  @override
  Stream<List<XpAward>> watchSharedAwards(String accountId) =>
      controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('watches awards for owner only', () async {
    final ledger = _FakeLedger();
    addTearDown(ledger.controller.close);

    final adapter = XpOverviewAdapter(ledger);
    final emissions = <List<OverviewXpAward>>[];
    final sub = adapter.watchAwards('owner-1').listen(emissions.add);
    addTearDown(sub.cancel);

    final t = DateTime.utc(2026, 12, 15, 10);
    ledger.controller.add([
      XpAward(
        accountId: 'owner-1',
        source: 'task_done',
        sourceId: 't1',
        amount: 20,
        awardedAt: t,
      ),
      XpAward(
        accountId: 'owner-2',
        source: 'task_done',
        sourceId: 't2',
        amount: 20,
        awardedAt: t,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(emissions.single, hasLength(1));
    expect(emissions.single.single.amount, 20);
    expect(emissions.single.single.awardedAtUtc, t);
  });
}
