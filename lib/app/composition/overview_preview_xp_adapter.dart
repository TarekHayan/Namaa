library;

import 'dart:async';

import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/domain/overview_models.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';

/// Joins the local preview XP ledgers (Tasks, Prayer, Focus) for the overview's
/// read-only XP card in debug preview mode.
final class OverviewPreviewXpAdapter implements OverviewXpPort {
  const OverviewPreviewXpAdapter(this._ledger);

  final SharedAwardLedgerPort _ledger;

  @override
  Stream<List<OverviewXpAward>> watchAwards(String ownerId) {
    if (ownerId != kTasksPreviewAccountId) {
      return _ledger
          .watchSharedAwards(ownerId)
          .map(
            (rows) => List.unmodifiable([
              for (final award in rows)
                if (award.accountId == ownerId)
                  OverviewXpAward(
                    amount: award.amount,
                    awardedAtUtc: award.awardedAt,
                  ),
            ]),
          );
    }

    late StreamController<List<OverviewXpAward>> controller;
    StreamSubscription<List<XpAward>>? taskSub;
    StreamSubscription<List<XpAward>>? prayerSub;
    StreamSubscription<List<XpAward>>? focusSub;
    List<XpAward>? taskRows;
    List<XpAward>? prayerRows;
    List<XpAward>? focusRows;

    void emitWhenReady() {
      final tasks = taskRows;
      final prayers = prayerRows;
      final focus = focusRows;
      if (tasks == null ||
          prayers == null ||
          focus == null ||
          controller.isClosed) {
        return;
      }
      controller.add(
        List.unmodifiable([
          for (final award in tasks)
            if (award.accountId == kTasksPreviewAccountId)
              OverviewXpAward(
                amount: award.amount,
                awardedAtUtc: award.awardedAt,
              ),
          for (final award in prayers)
            if (award.accountId == kPrayerPreviewAccountId)
              OverviewXpAward(
                amount: award.amount,
                awardedAtUtc: award.awardedAt,
              ),
          for (final award in focus)
            if (award.accountId == kFocusPreviewAccountId)
              OverviewXpAward(
                amount: award.amount,
                awardedAtUtc: award.awardedAt,
              ),
        ]),
      );
    }

    controller = StreamController<List<OverviewXpAward>>(
      onListen: () {
        taskSub = _ledger.watchSharedAwards(kTasksPreviewAccountId).listen((
          rows,
        ) {
          taskRows = rows;
          emitWhenReady();
        }, onError: controller.addError);
        prayerSub = _ledger.watchSharedAwards(kPrayerPreviewAccountId).listen((
          rows,
        ) {
          prayerRows = rows;
          emitWhenReady();
        }, onError: controller.addError);
        focusSub = _ledger.watchSharedAwards(kFocusPreviewAccountId).listen((
          rows,
        ) {
          focusRows = rows;
          emitWhenReady();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await taskSub?.cancel();
        await prayerSub?.cancel();
        await focusSub?.cancel();
      },
    );
    return controller.stream;
  }
}
