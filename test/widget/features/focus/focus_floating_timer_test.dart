import 'dart:async';
import 'dart:ui' show FontFeature, SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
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

  void advance(Duration delta) => now = now.add(delta);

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

final class _FloatingHarness {
  _FloatingHarness() : clock = _FakeClock(DateTime.utc(2026, 12, 1, 9)) {
    store = PreferenceFocusTimerStore(prefs);
    service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: identity,
        commit: _FakeCommitPort(store),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: identity,
      chime: _FakeChime(),
    );
    cubit = FocusFloatingTimerCubit(service: service, clock: clock);
  }

  final _FakeSessionPort session = _FakeSessionPort();
  final _FakeClock clock;
  final _MemoryPreferences prefs = _MemoryPreferences();
  final _FakeIdentity identity = _FakeIdentity();
  late final PreferenceFocusTimerStore store;
  late final FocusTimerService service;
  late final FocusFloatingTimerCubit cubit;

  Future<void> signIn(WidgetTester tester) async {
    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> dispose() async {
    await service.dispose();
    await cubit.close();
    await session.close();
  }

  Future<void> pumpPill(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    AppWorld world = AppWorld.home,
    Size size = const Size(390, 844),
    double textScale = 1.0,
    VoidCallback? onOpenFocus,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: world,
          child: Scaffold(
            body: Center(
              child: FocusFloatingTimer(
                cubit: cubit,
                stringsResolver: resolveFocusStrings,
                onOpenFocus: onOpenFocus ?? () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }
}

void main() {
  setUpAll(useLatinDigits);

  group('FocusFloatingTimer', () {
    testWidgets(
      'renders nothing when hidden (option off or idle) and hugs content at >= 48 px when visible',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        addTearDown(() => unawaited(h.dispose()));

        await h.pumpPill(tester);
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);
        expect(tester.getSize(find.byType(FocusFloatingTimer)), Size.zero);

        await h.service.setFloatingTimer(true);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(kFocusFloatingTimerKey), findsNothing);

        await h.service.start();
        await tester.pump();
        await tester.pump();
        expect(find.byKey(kFocusFloatingTimerKey), findsOneWidget);
        final pillSize = tester.getSize(find.byKey(kFocusFloatingTimerKey));
        expect(pillSize.height, 48.0);
        expect(pillSize.width, lessThan(220.0));
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(h.dispose());
      },
    );

    testWidgets(
      'matches exact canvas tokens, Achieve accent circle over other worlds, LTR digits in RTL, and live ticking',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        await h.service.setFloatingTimer(true);
        await h.service.start();
        addTearDown(() => unawaited(h.dispose()));

        // Render inside Serenity world to prove circle still uses Achieve accent.
        await h.pumpPill(tester, world: AppWorld.serenity);

        final serenityColors = AppColors.forWorld(AppWorld.serenity);
        final achieveColors = AppColors.forWorld(AppWorld.achieve);

        final pillFinder = find.byKey(kFocusFloatingTimerKey);
        final box = tester.widget<DecoratedBox>(pillFinder);
        final dec = box.decoration as BoxDecoration;
        expect(dec.color, serenityColors.surface);
        expect(dec.borderRadius, AppRadii.fullAll);
        expect((dec.border! as Border).top.color, serenityColors.borderStrong);
        expect((dec.border! as Border).top.width, 1.0);
        expect(dec.boxShadow, serenityColors.raisedShadow);

        // Padding start 6, end 14.
        final padding = tester.widget<Padding>(
          find.descendant(of: pillFinder, matching: find.byType(Padding)).first,
        );
        final resolved = padding.padding.resolve(TextDirection.rtl);
        expect(resolved.right, 6.0);
        expect(resolved.left, 14.0);

        // 36 px circle filled with Achieve accentStrong + 20 px focusTimer in onAccentStrong.
        final iconFinder = find.descendant(
          of: pillFinder,
          matching: find.byIcon(AppIcons.focusTimer),
        );
        expect(iconFinder, findsOneWidget);
        final iconWidget = tester.widget<Icon>(iconFinder);
        expect(iconWidget.size, 20.0);
        expect(iconWidget.color, achieveColors.onAccentStrong);
        final badgeFinder = find
            .ancestor(of: iconFinder, matching: find.byType(Container))
            .first;
        expect(tester.getSize(badgeFinder), const Size(36, 36));
        final badgeDec =
            tester.widget<Container>(badgeFinder).decoration as BoxDecoration;
        expect(badgeDec.shape, BoxShape.circle);
        expect(badgeDec.color, achieveColors.accentStrong);

        // AppCountdownText: 16 px bold, tabular figures, LTR in RTL, textPrimary while running.
        final countdown = tester.widget<AppCountdownText>(
          find.descendant(
            of: pillFinder,
            matching: find.byType(AppCountdownText),
          ),
        );
        expect(countdown.style.fontSize, 16.0);
        expect(countdown.style.fontWeight, FontWeight.w700);
        expect(countdown.style.color, serenityColors.textPrimary);
        final digitText = tester.widget<Text>(find.text('25:00'));
        expect(
          digitText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
        final dir = tester.widget<Directionality>(
          find
              .ancestor(
                of: find.text('25:00'),
                matching: find.byType(Directionality),
              )
              .first,
        );
        expect(dir.textDirection, TextDirection.ltr);

        // No pause icon when running.
        expect(find.byIcon(AppIcons.pause), findsNothing);

        // RTL ordering: circle is at start (right of digits).
        final circleCenter = tester.getCenter(badgeFinder);
        final textCenter = tester.getCenter(find.text('25:00'));
        expect(circleCenter.dx, greaterThan(textCenter.dx));
        expect(circleCenter.dx - textCenter.dx, greaterThan(0));

        // Ticks once per second while visible.
        h.clock.advance(const Duration(minutes: 12, seconds: 26));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('12:34'), findsOneWidget);

        // Pause -> textSecondary, pause icon 20 px in warningText at end (left of digits in RTL).
        await h.service.pause();
        await tester.pump();
        await tester.pump();

        final pausedCountdown = tester.widget<AppCountdownText>(
          find.descendant(
            of: pillFinder,
            matching: find.byType(AppCountdownText),
          ),
        );
        expect(pausedCountdown.style.color, serenityColors.textSecondary);
        final pauseIcon = tester.widget<Icon>(find.byIcon(AppIcons.pause));
        expect(pauseIcon.size, 20.0);
        expect(pauseIcon.color, serenityColors.warningText);
        expect(
          tester.getCenter(find.byIcon(AppIcons.pause)).dx,
          lessThan(tester.getCenter(find.text('12:34')).dx),
        );

        // Stops ticking when paused.
        h.clock.advance(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('12:34'), findsOneWidget);
      },
    );

    testWidgets(
      'uses breakTimer icon for both shortBreak and longBreak and swaps order in LTR',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        await h.service.setFloatingTimer(true);
        await h.service.selectMode(FocusMode.shortBreak);
        await h.service.start();
        addTearDown(() => unawaited(h.dispose()));

        await h.pumpPill(tester, locale: const Locale('en'));
        expect(find.byIcon(AppIcons.breakTimer), findsOneWidget);
        expect(find.byIcon(AppIcons.focusTimer), findsNothing);
        expect(find.text('05:00'), findsOneWidget);

        // In LTR: circle is to the left of digits.
        final circle = find
            .ancestor(
              of: find.byIcon(AppIcons.breakTimer),
              matching: find.byType(Container),
            )
            .first;
        expect(
          tester.getCenter(circle).dx,
          lessThan(tester.getCenter(find.text('05:00')).dx),
        );

        await h.service.selectMode(FocusMode.longBreak);
        await h.service.start();
        await tester.pump();
        await tester.pump();
        expect(find.byIcon(AppIcons.breakTimer), findsOneWidget);
        expect(find.text('15:00'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(h.dispose());
      },
    );

    testWidgets(
      'exposes one non-live button semantics node matching approved AR and EN copy',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        await h.service.setFloatingTimer(true);
        await h.service.start();
        h.clock.advance(const Duration(minutes: 12, seconds: 26));
        addTearDown(() => unawaited(h.dispose()));

        final semantics = tester.ensureSemantics();
        try {
          await h.pumpPill(tester);
          var node = tester.getSemantics(find.byKey(kFocusFloatingTimerKey));
          expect(node.label, 'تركيز · 12:34 متبقية. افتح التركيز');
          expect(node.flagsCollection.isButton, isTrue);
          expect(node.flagsCollection.isLiveRegion, isFalse);
          expect(
            node.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          await h.service.pause();
          await tester.pump();
          await tester.pump();
          node = tester.getSemantics(find.byKey(kFocusFloatingTimerKey));
          expect(
            node.label,
            'تركيز · متوقف مؤقتًا، 12:34 متبقية. افتح التركيز',
          );
          expect(node.flagsCollection.isLiveRegion, isFalse);

          await h.pumpPill(tester, locale: const Locale('en'));
          node = tester.getSemantics(find.byKey(kFocusFloatingTimerKey));
          expect(node.label, 'Focus · paused, 12:34 left. Open Focus');
          expect(node.flagsCollection.isLiveRegion, isFalse);

          await h.service.selectMode(FocusMode.shortBreak);
          await h.service.start();
          await tester.pump();
          await tester.pump();
          node = tester.getSemantics(find.byKey(kFocusFloatingTimerKey));
          expect(node.label, 'Short break · 05:00 left. Open Focus');
          expect(node.flagsCollection.isLiveRegion, isFalse);
        } finally {
          semantics.dispose();
          await tester.pumpWidget(const SizedBox.shrink());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets(
      'clamps text scale like navigation chips, taps and activates with Space/Enter without overflow at 320 px 200%',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        await h.service.setFloatingTimer(true);
        await h.service.start();
        addTearDown(() => unawaited(h.dispose()));

        var opened = 0;
        for (final locale in const [Locale('ar'), Locale('en')]) {
          await h.pumpPill(
            tester,
            locale: locale,
            size: const Size(320, 640),
            textScale: 2.0,
            onOpenFocus: () => opened++,
          );
          expect(tester.takeException(), isNull);
          final pillSize = tester.getSize(find.byKey(kFocusFloatingTimerKey));
          expect(pillSize.height, greaterThanOrEqualTo(48.0));

          final scaler = MediaQuery.textScalerOf(
            tester.element(find.byType(AppCountdownText)),
          );
          expect(
            scaler.scale(10),
            closeTo(10 * kAppNavigationLabelScaleMax, 0.01),
          );
        }

        await tester.tap(find.byKey(kFocusFloatingTimerKey));
        await tester.pump();
        expect(opened, 1);

        // Keyboard focus + Enter / Space.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(opened, 2);

        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        expect(opened, 3);
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(h.dispose());
      },
    );

    testWidgets(
      'SC-005: renders at 1440 px in AR and EN with no overflow and LTR digits',
      (tester) async {
        final h = _FloatingHarness();
        await h.signIn(tester);
        await h.service.setFloatingTimer(true);
        await h.service.start();
        addTearDown(() => unawaited(h.dispose()));

        for (final locale in const [Locale('ar'), Locale('en')]) {
          await h.pumpPill(tester, locale: locale, size: const Size(1440, 900));
          expect(tester.takeException(), isNull);
          final pill = tester.getRect(find.byKey(kFocusFloatingTimerKey));
          expect(pill.height, 48.0);
          expect(pill.width, lessThan(220.0));
          expect(pill.left, greaterThanOrEqualTo(0));
          expect(pill.right, lessThanOrEqualTo(1440.0));
          final dir = tester.widget<Directionality>(
            find
                .ancestor(
                  of: find.text('25:00'),
                  matching: find.byType(Directionality),
                )
                .first,
          );
          expect(dir.textDirection, TextDirection.ltr);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(h.dispose());
      },
    );
  });
}
