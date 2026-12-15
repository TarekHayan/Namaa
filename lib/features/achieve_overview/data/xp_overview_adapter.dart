library;

import 'package:namma_project/features/xp/application/award_ledger.dart';

import '../application/overview_ports.dart';
import '../domain/overview_models.dart';

/// Reads the owner's XP awards from the shared ledger for the read-only
/// overview.
final class XpOverviewAdapter implements OverviewXpPort {
  const XpOverviewAdapter(this._ledger);

  final SharedAwardLedgerPort _ledger;

  @override
  Stream<List<OverviewXpAward>> watchAwards(String ownerId) =>
      _ledger.watchSharedAwards(ownerId).map((awards) {
        return List.unmodifiable([
          for (final award in awards)
            if (award.accountId == ownerId)
              OverviewXpAward(
                amount: award.amount,
                awardedAtUtc: award.awardedAt,
              ),
        ]);
      });
}
