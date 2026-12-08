import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/presentation/focus_floating_timer.dart';

import '../../../support/focus_test_support.dart';

class _FakeSessionPort implements CloudSessionPort {
  final StreamController<CloudSessionSnapshot> _controller =
      StreamController<CloudSessionSnapshot>.broadcast(sync: true);

  void emit(CloudSessionSnapshot snapshot) => _controller.add(snapshot);

  @override
  Stream<CloudSessionSnapshot> observeSession() => _controller.stream;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() =>
      throw UnimplementedError();

  Future<void> close() => _controller.close();
}

class _FakeClock implements FocusClockPort {
  _FakeClock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

class _FakeIdentity implements FocusIdentityPort {
  int _sessions = 0;
  int _ops = 0;

  @override
  String newSessionId() => 'session-${++_sessions}';

  @override
  String newOperationId() => 'op-${++_ops}';
}

class _MemoryPreferences implements LocalStorePort {
  final Map<String, String> saved = {};

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult<String?>.success(saved[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCommitPort implements FocusCompletionCommitPort {
  _FakeCommitPort(this._store);

  final PreferenceFocusTimerStore _store;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    await _store.save(request.nextTimer);
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

class _FullScreenToggle extends StatefulWidget {
  const _FullScreenToggle();

  @override
  State<_FullScreenToggle> createState() => _FullScreenToggleState();
}

class _FullScreenToggleState extends State<_FullScreenToggle> {
  bool on = false;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        key: const Key('toggle_full_screen'),
        onPressed: () => setState(() => on = !on),
        child: const Text('toggle'),
      ),
      if (on) const AppFullScreen(child: Text('reader')),
    ],
  );
}

final AppFrameWorld _achieve = AppFrameDestinations.worlds[1];

void main() {
  setUpAll(useLatinDigits);

  Future<
    ({
      FoundationAppRouter router,
      FocusTimerService service,
      FocusFloatingTimerCubit cubit,
      _FakeSessionPort session,
    })
  >
  pumpFrameWithOverlay(
    WidgetTester tester, {
    required Size size,
    Locale locale = const Locale('ar'),
    EdgeInsets viewPadding = EdgeInsets.zero,
    bool singleChildScrollViewHome = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(
      left: viewPadding.left,
      top: viewPadding.top,
      right: viewPadding.right,
      bottom: viewPadding.bottom,
    );
    addTearDown(tester.view.reset);

    final session = _FakeSessionPort();
    final clock = _FakeClock(DateTime.utc(2026, 12, 1, 9));
    final prefs = _MemoryPreferences();
    final store = PreferenceFocusTimerStore(prefs);
    final service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: _FakeIdentity(),
        commit: _FakeCommitPort(store),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: _FakeIdentity(),
      chime: _FakeChime(),
    );
    final cubit = FocusFloatingTimerCubit(service: service, clock: clock);

    final router = FoundationAppRouter(
      overviewSession: const TasksPreviewSession(),
      overviewBuilder: (_, _) => const Scaffold(
        key: Key('overview_page'),
        body: Center(child: Text('overview')),
      ),
      focusSession: const TasksPreviewSession(),
      focusBuilder: (_, _) => const Scaffold(
        key: Key('focus_page'),
        body: Center(child: Text('focus')),
      ),
      rootBuilder: (_) => Scaffold(
        key: const Key('home_page'),
        body: singleChildScrollViewHome
            ? SingleChildScrollView(
                key: const Key('home_scroll'),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FullScreenToggle(),
                    for (var i = 0; i < 40; i++)
                      SizedBox(
                        key: Key('long_row_$i'),
                        height: 48,
                        child: Text('item $i'),
                      ),
                  ],
                ),
              )
            : ListView(
                key: const Key('home_scroll'),
                padding: const EdgeInsets.all(20),
                children: [
                  const _FullScreenToggle(),
                  for (var i = 0; i < 40; i++)
                    SizedBox(
                      key: Key('long_row_$i'),
                      height: 48,
                      child: Text('item $i'),
                    ),
                ],
              ),
      ),
      frame: AppFrameServices(
        focusOverlay: (context) => FocusFloatingTimer(
          cubit: cubit,
          stringsResolver: resolveFocusStrings,
          onOpenFocus: () => GoRouter.of(context).go(kFocusRoute),
        ),
      ),
    );

    addTearDown(() {
      router.dispose();
      unawaited(service.dispose());
      unawaited(cubit.close());
      unawaited(session.close());
    });

    await tester.pumpWidget(
      MaterialApp.router(
        locale: locale,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        theme: AppTheme.namaa,
        routerConfig: router.router,
      ),
    );

    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await tester.pumpAndSettle();

    return (router: router, service: service, cubit: cubit, session: session);
  }

  group('AppFrame focusOverlay placement and hide rules', () {
    for (final (width, height, expectedInset, navKey) in [
      (390.0, 844.0, 16.0, kFrameBottomBarKey),
      (800.0, 1000.0, 24.0, kFrameRailKey),
      (1440.0, 900.0, 24.0, kFrameSideBarKey),
    ]) {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        testWidgets(
          'places pill in bottom end corner at $width px (${locale.languageCode}) without overlapping nav, header, or tabs',
          (tester) async {
            final h = await pumpFrameWithOverlay(
              tester,
              size: Size(width, height),
              locale: locale,
            );
            await h.service.setFloatingTimer(true);
            await h.service.start();
            await tester.pumpAndSettle();

            // Check on Home first.
            final pillFinder = find.byKey(kFocusFloatingTimerKey);
            expect(pillFinder, findsOneWidget);

            // Navigate to Achieve overview (has world header and tabs at 390/800).
            h.router.go(kAchieveRoute);
            await tester.pumpAndSettle();
            expect(pillFinder, findsOneWidget);

            final pillRect = tester.getRect(pillFinder);
            final areaRect = tester.getRect(
              find
                  .ancestor(
                    of: find.byKey(const Key('overview_page')),
                    matching: find.byType(CustomMultiChildLayout),
                  )
                  .first,
            );
            final pageRect = tester.getRect(
              find.byKey(const Key('overview_page')),
            );
            final navRect = tester.getRect(find.byKey(navKey));

            expect(pillRect.height, greaterThanOrEqualTo(48.0));
            expect(pageRect.bottom, lessThanOrEqualTo(pillRect.top));
            // Above bottom bar / beside rail or sidebar.
            if (navKey == kFrameBottomBarKey) {
              expect(pillRect.bottom, lessThanOrEqualTo(navRect.top));
            } else if (locale.languageCode == 'ar') {
              expect(pillRect.right, lessThanOrEqualTo(navRect.left));
            } else {
              expect(pillRect.left, greaterThanOrEqualTo(navRect.right));
            }

            // Below world header and tabs when shown.
            if (find.byKey(kFrameWorldHeaderKey).evaluate().isNotEmpty) {
              final headerRect = tester.getRect(
                find.byKey(kFrameWorldHeaderKey),
              );
              expect(pillRect.top, greaterThanOrEqualTo(headerRect.bottom));
              for (final tab in _achieve.tabs) {
                final tabRect = tester.getRect(find.byKey(tab.key));
                expect(pillRect.top, greaterThanOrEqualTo(tabRect.bottom));
              }
            }

            // Exact inset at bottom end corner of page area.
            expect(
              areaRect.bottom - pillRect.bottom,
              closeTo(expectedInset, 0.5),
            );
            if (locale.languageCode == 'ar') {
              // RTL bottom-end is bottom-left.
              expect(
                pillRect.left - areaRect.left,
                closeTo(expectedInset, 0.5),
              );
            } else {
              // LTR bottom-end is bottom-right.
              expect(
                areaRect.right - pillRect.right,
                closeTo(expectedInset, 0.5),
              );
            }
            await tester.pumpWidget(const SizedBox.shrink());
            unawaited(h.service.dispose());
          },
        );
      }
    }

    testWidgets('respects device bottom safe area above rail layout', (
      tester,
    ) async {
      final h = await pumpFrameWithOverlay(
        tester,
        size: const Size(800, 1000),
        locale: const Locale('en'),
        viewPadding: const EdgeInsets.only(bottom: 34),
      );
      await h.service.setFloatingTimer(true);
      await h.service.start();
      await tester.pumpAndSettle();

      final pillRect = tester.getRect(find.byKey(kFocusFloatingTimerKey));
      expect(1000.0 - pillRect.bottom, closeTo(24.0 + 34.0, 0.5));
      await tester.pumpWidget(const SizedBox.shrink());
      unawaited(h.service.dispose());
    });

    testWidgets(
      'hides on kFocusRoute, during AppFullScreen, when option is off, and when idle; tap goes to kFocusRoute',
      (tester) async {
        final h = await pumpFrameWithOverlay(
          tester,
          size: const Size(390, 844),
        );

        // Idle + option off -> hidden.
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        // Option on + idle -> hidden.
        await h.service.setFloatingTimer(true);
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        // Running -> visible on Home.
        await h.service.start();
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);

        // AppFullScreen active -> hidden.
        await tester.tap(find.byKey(const Key('toggle_full_screen')));
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        // AppFullScreen closes -> visible again.
        await tester.tap(find.byKey(const Key('toggle_full_screen')));
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);

        // Tap pill -> navigates to kFocusRoute and hides pill.
        await tester.tap(find.byKey(kFocusFloatingTimerKey));
        await tester.pumpAndSettle();
        expect(
          h.router.router.routerDelegate.currentConfiguration.uri.path,
          kFocusRoute,
        );
        expect(find.byKey(const Key('focus_page')), findsOneWidget);
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        // Navigate back to Home -> pill shows again.
        h.router.go(kTodayRoute);
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);

        // Option off -> hidden.
        await h.service.setFloatingTimer(false);
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        // Option back on, then reset to idle -> hidden.
        await h.service.setFloatingTimer(true);
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);
        await h.service.reset();
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);
      },
    );

    for (final useSingleChildScrollView in [false, true]) {
      testWidgets(
        'adds bottom padding = pill height + inset while visible so long list clears the pill, and removes it when hidden (singleChildScrollView=$useSingleChildScrollView)',
        (tester) async {
          final h = await pumpFrameWithOverlay(
            tester,
            size: const Size(390, 844),
            singleChildScrollViewHome: useSingleChildScrollView,
          );

          final scrollable = tester.state<ScrollableState>(
            find.descendant(
              of: find.byKey(const Key('home_scroll')),
              matching: find.byType(Scrollable),
            ),
          );

          // Hidden: scroll to bottom -> last row sits near bottom bar.
          scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
          await tester.pumpAndSettle();
          final bottomWhenHidden = tester
              .getRect(find.byKey(const Key('long_row_39')))
              .bottom;
          final barTop = tester.getRect(find.byKey(kFrameBottomBarKey)).top;
          expect(barTop - bottomWhenHidden, closeTo(20.0, 1.0));

          // Show pill: page bottom padding = pill height + inset (48 + 16 = 64).
          await h.service.setFloatingTimer(true);
          await h.service.start();
          await tester.pumpAndSettle();

          scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
          await tester.pumpAndSettle();

          final pillRect = tester.getRect(find.byKey(kFocusFloatingTimerKey));
          final bottomWhenShown = tester
              .getRect(find.byKey(const Key('long_row_39')))
              .bottom;

          expect(
            bottomWhenHidden - bottomWhenShown,
            closeTo(pillRect.height + 16.0, 1.0),
          );
          expect(bottomWhenShown, lessThan(pillRect.top));

          // Hide pill again -> extra bottom padding disappears.
          await h.service.setFloatingTimer(false);
          await tester.pumpAndSettle();

          scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
          await tester.pumpAndSettle();
          final bottomAfterHide = tester
              .getRect(find.byKey(const Key('long_row_39')))
              .bottom;
          expect(bottomAfterHide, closeTo(bottomWhenHidden, 1.0));
          await tester.pumpWidget(const SizedBox.shrink());
          unawaited(h.service.dispose());
        },
      );
    }
  });
}
