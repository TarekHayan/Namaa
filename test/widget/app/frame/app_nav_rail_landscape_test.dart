import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';

import '../../../support/focus_test_support.dart';

final class _SignedIn implements CloudSessionPort {
  const _SignedIn();

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(const CloudSyncContext(accountId: 'rail-owner'));

  @override
  Stream<CloudSessionSnapshot> observeSession() => Stream.value(
    const CloudSessionSnapshot(
      status: CloudSessionStatus.signedIn,
      accountId: 'rail-owner',
    ),
  );
}

final class _Clock implements FocusClockPort {
  final DateTime _now = DateTime.utc(2026, 12, 1, 9);

  @override
  DateTime nowUtc() => _now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 0;

  @override
  String localDateAt(DateTime utc) => '2026-12-01';
}

final class _Identity implements FocusIdentityPort {
  var _next = 0;

  @override
  String newOperationId() => 'op-${++_next}';

  @override
  String newSessionId() => 'sess-${++_next}';
}

final class _Chime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

final class _Commit implements FocusCompletionCommitPort {
  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async => const AppResult.success(FocusCompletionOutcome.recorded(15));
}

final class _Store implements FocusTimerStatePort {
  FocusTimerSnapshot? _snapshot;

  @override
  Future<AppResult<void>> clear() async {
    _snapshot = null;
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<FocusTimerSnapshot?>> read() async =>
      AppResult.success(_snapshot);

  @override
  Future<bool> readChimeMuted() async => false;

  @override
  Future<bool> readFloatingTimer() async => false;

  @override
  Future<bool> readNotificationsAsked() async => false;

  @override
  Future<AppResult<void>> save(FocusTimerSnapshot snapshot) async {
    _snapshot = snapshot;
    return const AppResult.success(null);
  }

  @override
  Future<void> saveChimeMuted(bool value) async {}

  @override
  Future<void> saveFloatingTimer(bool value) async {}

  @override
  Future<void> markNotificationsAsked() async {}
}

/// The rail of middle widths must not overflow on a phone in landscape: it
/// scrolls when short and keeps the trailing slot at the bottom when tall.
void main() {
  late FocusTimerService service;
  late FocusCubit cubit;
  late FoundationAppRouter appRouter;

  setUp(() {
    final clock = _Clock();
    service = FocusTimerService(
      session: const _SignedIn(),
      stateStore: _Store(),
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _Identity(),
        commit: _Commit(),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: _Identity(),
      chime: _Chime(),
    );
    cubit = FocusCubit(
      ownerId: 'rail-owner',
      service: service,
      clock: clock,
      tasks: const EmptyFocusTasksPort(),
      sessions: const EmptyFocusSessionRepository(),
    );
  });

  tearDown(() async {
    await cubit.close();
    await service.dispose();
  });

  /// [logical] is the window in logical pixels; [inset] is in logical pixels
  /// and is converted to the physical pixels the view expects.
  Future<void> pumpApp(
    WidgetTester tester, {
    required Size logical,
    required double dpr,
    required Locale locale,
    double inset = 0,
  }) async {
    tester.view.devicePixelRatio = dpr;
    tester.view.physicalSize = logical * dpr;
    final physicalInset = inset * dpr;
    final padding = FakeViewPadding(top: physicalInset, bottom: physicalInset);
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    appRouter = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('home page')),
      focusSession: const _SignedIn(),
      focusBuilder: (context, accountId) =>
          FocusScreen(cubit: cubit, stringsResolver: resolveFocusStrings),
    );
    addTearDown(appRouter.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: appRouter.router,
        locale: locale,
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      ),
    );
    appRouter.go(kFocusRoute);
    await tester.pumpAndSettle();
  }

  const heights = <(double, double)>[(412, 24), (392, 24), (380, 24), (340, 0)];

  for (final locale in [const Locale('ar'), const Locale('en')]) {
    for (final (height, inset) in heights) {
      testWidgets('phone landscape 915x${height.toInt()} (insets $inset) '
          '${locale.languageCode}: the rail shows with no overflow', (
        tester,
      ) async {
        await pumpApp(
          tester,
          logical: Size(915, height),
          dpr: 2.625,
          locale: locale,
          inset: inset,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(AppNavRail), findsOneWidget);
      });
    }

    testWidgets('tall window 1000x800 ${locale.languageCode}: the trailing '
        'slot stays at the bottom of the rail', (tester) async {
      await pumpApp(
        tester,
        logical: const Size(1000, 800),
        dpr: 1,
        locale: locale,
      );
      expect(tester.takeException(), isNull);
      final rail = find.byType(AppNavRail);
      expect(rail, findsOneWidget);
      final railRect = tester.getRect(rail);
      final trailing = tester.getRect(
        find.descendant(of: rail, matching: find.byType(InkWell)).last,
      );
      final gap = railRect.bottom - trailing.bottom;
      expect(gap, inInclusiveRange(11, 13));
    });
  }
}
