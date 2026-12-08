import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/app.dart';
import 'package:namma_project/app/composition/configure_dependencies.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/frame/app_intro_content.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/today/presentation/today_dashboard_view.dart';
import '../test/support/focus_test_support.dart' show findCountdown;

/// T042 & T077: the Focus route on the real debug-preview graph (real encrypted
/// database, no network), in Arabic and English, by touch and keyboard.
///
/// From «إنجاز», tapping the «التركيز» tab then Start — and tapping the
/// overview Focus card (`kOverviewFocusCardKey`) then Start — yield a running
/// 25:00 countdown in 2 taps (SC-001), verify RTL/LTR app directionality, keep
/// `mm:ss` left-to-right with Latin digits, check device back to Home, and
/// verify the signed-out gate.
///
/// Run locally on Windows:
/// `flutter test integration_test/focus_localized_route_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> runTwoTapStartVariant(
    WidgetTester tester,
    _Variant variant, {
    required bool viaOverviewCard,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = variant.wide
        ? const Size(1280, 900)
        : const Size(390, 900);
    addTearDown(tester.view.reset);

    final temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('namaa_focus_route_'),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await GetIt.instance.reset();
      await tester.runAsync(() => temp.delete(recursive: true));
    });

    await tester.runAsync(() async {
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: [
          temp.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator),
        focusNotificationsClientOverride: const NoopFocusNotificationsClient(),
      );
      final achieveIntro = AppIntroContent.of(AppWorld.achieve)!;
      await GetIt.instance<IntroStorePort>().dismiss([
        achieveIntro.welcomeId,
        for (final route in achieveIntro.cards.keys) achieveIntro.cardId(route),
      ]);
      await GetIt.instance<LocaleCubit>().selectLanguage(variant.languageCode);
      if (viaOverviewCard) {
        // An empty account sees the «خطوتك الأولى» overview, which has no
        // cards (canvas); one task makes it a returning user.
        final created = await GetIt.instance<TaskCommands>().createTask(
          const CreateTaskInput(title: 'Overview Focus card'),
        );
        expect(created.failureOrNull, isNull);
      }
    });

    Future<void> pumpUntilTrue(bool Function() done, String what) async {
      for (var i = 0; i < 200; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
        if (done()) return;
      }
      fail('timed out waiting for $what');
    }

    Future<void> pumpUntil(Finder finder, [String? what]) =>
        pumpUntilTrue(() => finder.evaluate().isNotEmpty, what ?? 'a widget');

    bool focusIsOn(Finder target) {
      final focus = FocusManager.instance.primaryFocus?.context;
      if (focus == null || !focus.mounted) return false;
      for (final element in target.evaluate()) {
        var inside = false;
        focus.visitAncestorElements((ancestor) {
          if (identical(ancestor, element)) {
            inside = true;
            return false;
          }
          return true;
        });
        if (inside) return true;
      }
      return false;
    }

    // The side bar's list builds lazily: scroll an item below its visible part
    // into the list first.
    Future<void> revealInSidebar(Finder item) async {
      final sideBar = find.byKey(kFrameSideBarKey);
      if (item.evaluate().isNotEmpty || sideBar.evaluate().isEmpty) return;
      await tester.scrollUntilVisible(
        item,
        120,
        scrollable: find
            .descendant(of: sideBar, matching: find.byType(Scrollable))
            .first,
        duration: const Duration(milliseconds: 40),
      );
    }

    Future<void> activate(Finder target) async {
      await revealInSidebar(target);
      await pumpUntil(target);
      await Scrollable.ensureVisible(
        tester.element(target.first),
        alignment: 0.5,
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (!variant.keyboard) {
        await tester.tap(target.first);
        await tester.pump(const Duration(milliseconds: 100));
        return;
      }
      for (var attempt = 0; attempt < 200; attempt++) {
        if (focusIsOn(target)) {
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pump(const Duration(milliseconds: 100));
          return;
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump(const Duration(milliseconds: 20));
      }
      fail('Keyboard could not focus $target');
    }

    await tester.pumpWidget(const FoundationApp());
    await pumpUntil(find.byKey(kDashboardProgressGroup), 'Home dashboard');

    final copy = FoundationLocalizations.of(
      tester.element(find.byKey(kDashboardProgressGroup)),
    );
    expect(copy.localeName, variant.languageCode);
    final expectedDirection = variant.languageCode == 'ar'
        ? TextDirection.rtl
        : TextDirection.ltr;
    expect(
      Directionality.of(tester.element(find.byKey(kDashboardProgressGroup))),
      expectedDirection,
    );

    // Navigate into «إنجاز» (starting hub for the 2-tap Focus flow).
    final achieve = AppFrameDestinations.worlds[1];
    final openAchieve = variant.wide
        ? find.byKey(achieve.tabs.first.sideBarKey)
        : find.byKey(achieve.slotKey);
    await activate(openAchieve);
    await pumpUntil(find.byKey(kOverviewScreenKey), 'Achieve overview');

    // Tap 1: open «التركيز» (via tab or overview Focus card).
    if (viaOverviewCard) {
      await activate(find.byKey(kOverviewFocusCardKey));
    } else {
      final focusTab = achieve.tabFor(kFocusRoute)!;
      final openFocus = variant.wide
          ? find.byKey(focusTab.sideBarKey)
          : find.byKey(focusTab.key);
      await activate(openFocus);
    }
    await pumpUntil(find.byKey(kFocusStartPauseKey), 'Focus page');
    expect(find.byKey(kFocusScreenKey), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(
      Directionality.of(tester.element(find.byKey(kFocusScreenKey))),
      expectedDirection,
    );

    // Verify mm:ss stays LTR with Latin digits inside RTL and LTR.
    final countdown = find.byKey(kFocusCountdownKey);
    expect(countdown, findsOneWidget);
    expect(findCountdown('25:00'), findsOneWidget);
    expect(
      Directionality.of(
        tester.element(
          find
              .descendant(
                of: find.descendant(
                  of: countdown,
                  matching: findCountdown('25:00'),
                  matchRoot: true,
                ),
                matching: find.byType(Text),
              )
              .first,
        ),
      ),
      TextDirection.ltr,
    );

    // Tap 2: Start -> 25:00 countdown running.
    await activate(find.byKey(kFocusStartPauseKey));
    final timerService = GetIt.instance<FocusTimerService>();
    await pumpUntilTrue(
      () => timerService.current.timer.status == FocusTimerStatus.running,
      'Focus timer running',
    );
    await pumpUntil(
      find.descendant(
        of: find.byKey(kFocusStartPauseKey),
        matching: find.text(copy.focusPause),
      ),
      'Pause button label',
    );
    final runningDigits = find.descendant(
      of: countdown,
      matching: find.byType(FocusCountdownText),
      matchRoot: true,
    );
    expect(runningDigits, findsOneWidget);
    // Any value of a running 25-minute timer started moments ago: a slow
    // first frame on a busy machine can take tens of seconds.
    expect(
      tester.widget<FocusCountdownText>(runningDigits).text,
      matches(RegExp(r'^(25:00|2[0-4]:[0-5]\d)$')),
    );
    expect(
      Directionality.of(
        tester.element(
          find.descendant(of: runningDigits, matching: find.byType(Text)).first,
        ),
      ),
      TextDirection.ltr,
    );

    // Device back returns Home cleanly.
    await tester.binding.handlePopRoute();
    await pumpUntilTrue(
      () => find.byKey(kFocusScreenKey).evaluate().isEmpty,
      'Home after device back',
    );
    await pumpUntil(find.byKey(kDashboardProgressGroup));
  }

  for (final variant in const [
    _Variant('ar', keyboard: false, wide: false),
    _Variant('ar', keyboard: true, wide: false),
    _Variant('en', keyboard: false, wide: false),
    _Variant('ar', keyboard: false, wide: true),
    _Variant('en', keyboard: true, wide: true),
  ]) {
    testWidgets('Focus localized route & 2-tap start: $variant', (
      tester,
    ) async {
      await runTwoTapStartVariant(tester, variant, viaOverviewCard: false);
    });
  }

  for (final variant in const [
    _Variant('ar', keyboard: false, wide: false),
    _Variant('en', keyboard: false, wide: false),
    _Variant('ar', keyboard: true, wide: true),
    _Variant('en', keyboard: true, wide: true),
  ]) {
    testWidgets('Overview Focus card -> Focus -> Start in 2 taps: $variant', (
      tester,
    ) async {
      await runTwoTapStartVariant(tester, variant, viaOverviewCard: true);
    });
  }

  for (final languageCode in const ['ar', 'en']) {
    testWidgets('Focus signed-out gate ($languageCode)', (tester) async {
      final router = FoundationAppRouter(
        rootBuilder: (_) => const Scaffold(body: Text('home')),
        focusSession: const _SignedOutSession(),
        focusBuilder: (_, owner) => Scaffold(body: Text('Focus $owner')),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router.router,
          locale: Locale(languageCode),
          theme: AppTheme.namaa,
          supportedLocales: FoundationLocalizations.supportedLocales,
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
        ),
      );
      router.go(kFocusRoute);
      await tester.pumpAndSettle();

      final gate = find.byKey(kFocusRouteSignedOutKey);
      expect(gate, findsOneWidget);
      final copy = FoundationLocalizations.of(tester.element(gate));
      expect(find.text(copy.tasksSignInRequired), findsOneWidget);
      expect(
        Directionality.of(tester.element(gate)),
        languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(find.byKey(kFocusScreenKey), findsNothing);
    });
  }
}

final class _SignedOutSession implements CloudSessionPort {
  const _SignedOutSession();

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

final class _Variant {
  const _Variant(
    this.languageCode, {
    required this.keyboard,
    required this.wide,
  });

  final String languageCode;
  final bool keyboard;
  final bool wide;

  @override
  String toString() =>
      '$languageCode ${keyboard ? 'keyboard' : 'touch'} '
      '${wide ? 'desktop' : 'phone'}';
}
