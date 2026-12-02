import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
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

import '../../support/focus_test_support.dart';

final class _SignedIn implements CloudSessionPort {
  const _SignedIn(this.accountId);

  final String accountId;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: accountId));

  @override
  Stream<CloudSessionSnapshot> observeSession() => Stream.value(
    CloudSessionSnapshot(
      status: CloudSessionStatus.signedIn,
      accountId: accountId,
    ),
  );
}

final class _SignedOut implements CloudSessionPort {
  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.authorization,
          messageKey: 'session.signed_out',
          occurredAt: DateTime.utc(2026),
        ),
      );

  @override
  Stream<CloudSessionSnapshot> observeSession() => Stream.value(
    const CloudSessionSnapshot(status: CloudSessionStatus.signedOut),
  );
}

final class _CheckingSession implements CloudSessionPort {
  final Completer<AppResult<CloudSyncContext>> _pending = Completer();

  void finishSignedOut() {
    if (!_pending.isCompleted) {
      _pending.complete(
        AppResult.failure(
          AppFailure.recoverable(
            category: AppFailureCategory.authorization,
            messageKey: 'session.signed_out',
            occurredAt: DateTime.utc(2026),
          ),
        ),
      );
    }
  }

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() => _pending.future;

  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();
}

final class _FakeClock implements FocusClockPort {
  final DateTime _now = DateTime.utc(2026, 12, 1, 9);

  @override
  DateTime nowUtc() => _now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 0;

  @override
  String localDateAt(DateTime utc) => '2026-12-01';
}

final class _FakeIdentity implements FocusIdentityPort {
  var _next = 0;

  @override
  String newOperationId() => 'op-${++_next}';

  @override
  String newSessionId() => 'sess-${++_next}';
}

final class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

final class _FakeCommit implements FocusCompletionCommitPort {
  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async => const AppResult.success(FocusCompletionOutcome.recorded(15));
}

final class _MemoryTimerStore implements FocusTimerStatePort {
  FocusTimerSnapshot? _snapshot;
  var _chimeMuted = false;

  @override
  Future<AppResult<void>> clear() async {
    _snapshot = null;
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<FocusTimerSnapshot?>> read() async =>
      AppResult.success(_snapshot);

  @override
  Future<bool> readChimeMuted() async => _chimeMuted;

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
  Future<void> saveChimeMuted(bool value) async {
    _chimeMuted = value;
  }

  @override
  Future<void> saveFloatingTimer(bool value) async {}

  @override
  Future<void> markNotificationsAsked() async {}
}

/// T039: `/focus` is a top-level sibling route behind the same authenticated
/// gate as the other «إنجاز» tabs, inside the real navigation shell, with no
/// «قريبًا» placeholder, no back arrow, and device back returning Home.
void main() {
  late FocusTimerService service;
  late FocusCubit cubit;
  late FoundationAppRouter appRouter;

  const owner = 'focus-route-owner';

  setUp(() {
    final clock = _FakeClock();
    service = FocusTimerService(
      session: const _SignedIn(owner),
      stateStore: _MemoryTimerStore(),
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _FakeIdentity(),
        commit: _FakeCommit(),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: _FakeIdentity(),
      chime: _FakeChime(),
    );
    cubit = FocusCubit(
      ownerId: owner,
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

  Future<void> pumpApp(
    WidgetTester tester, {
    required Size size,
    Locale locale = const Locale('ar'),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    appRouter = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('home page')),
      focusSession: const _SignedIn(owner),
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

  String location() =>
      appRouter.router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('go opens Focus as a sibling with no «قريبًا» label', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));
    expect(location(), kFocusRoute);
    expect(find.byKey(kFocusScreenKey), findsOneWidget);
    expect(find.textContaining('قريبًا'), findsNothing);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator).first).canPop(),
      isFalse,
    );
  });

  testWidgets('there is no back arrow, and Achieve stays highlighted', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(390, 844));
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(
      tester.widget<AppBottomBar>(find.byKey(kFrameBottomBarKey)).selectedIndex,
      1,
    );
  });

  testWidgets('on desktop the sidebar selects Focus with no soon badge', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1500, 900));
    final items = tester
        .widget<AppSideBar>(find.byKey(kFrameSideBarKey))
        .entries
        .whereType<AppSideBarItem>();
    bool selected(String route) => items
        .firstWhere(
          (entry) => entry.item.key == ValueKey<String>('frame_side$route'),
        )
        .selected;
    expect(selected(kFocusRoute), isTrue);
    expect(selected(kTasksRoute), isFalse);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('frame_side$kFocusRoute')),
        matching: find.text('قريبًا'),
      ),
      findsNothing,
    );
  });

  testWidgets('device back from Focus goes Home', (tester) async {
    await pumpApp(tester, size: const Size(390, 844));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(location(), kTodayRoute);
    expect(find.text('home page'), findsOneWidget);
  });

  testWidgets('checking session renders the Focus loading gate', (
    tester,
  ) async {
    final session = _CheckingSession();
    final loadingRouter = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('home page')),
      focusSession: session,
      focusBuilder: (_, accountId) => Scaffold(body: Text('Focus $accountId')),
    );
    addTearDown(loadingRouter.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: loadingRouter.router,
        locale: const Locale('en'),
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      ),
    );
    loadingRouter.go(kFocusRoute);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(kFocusRouteLoadingKey), findsOneWidget);
    expect(find.textContaining('Focus '), findsNothing);
    session.finishSignedOut();
    await tester.pumpAndSettle();
  });

  testWidgets('a signed-out session stays at the Achieve gate', (tester) async {
    final signedOutRouter = FoundationAppRouter(
      rootBuilder: (_) => const Scaffold(body: Text('home page')),
      focusSession: _SignedOut(),
      focusBuilder: (_, accountId) => Scaffold(body: Text('Focus $accountId')),
    );
    addTearDown(signedOutRouter.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: signedOutRouter.router,
        locale: const Locale('en'),
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      ),
    );
    signedOutRouter.go(kFocusRoute);
    await tester.pumpAndSettle();
    expect(find.byKey(kFocusRouteSignedOutKey), findsOneWidget);
    expect(find.text('Sign in to access your tasks.'), findsOneWidget);
    expect(find.textContaining('Focus '), findsNothing);
  });
}
