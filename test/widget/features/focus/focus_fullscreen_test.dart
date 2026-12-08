import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_display_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';

import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';
import '../../../support/focus_test_support.dart';

class _FakeSession implements CloudSessionPort {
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

class _Clock implements FocusClockPort {
  _Clock(this.now);

  DateTime now;

  @override
  DateTime nowUtc() => now;

  void advance(Duration delta) => now = now.add(delta);

  @override
  int localOffsetMinutesAt(DateTime utc) => 120;

  @override
  String localDateAt(DateTime utc) => FocusSession.localDateFor(utc, 120);
}

class _Identity implements FocusIdentityPort {
  int _sessions = 0;
  int _ops = 0;

  @override
  String newSessionId() => 'session-${++_sessions}';

  @override
  String newOperationId() => 'op-${++_ops}';
}

class _Prefs implements LocalStorePort {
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

class _Commit implements FocusCompletionCommitPort {
  _Commit(this._store);

  final PreferenceFocusTimerStore _store;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    await _store.save(request.nextTimer);
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class _Chime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

class _Tasks implements FocusTasksPort {
  _Tasks(this.task);

  final FocusTaskOption task;

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      Stream<List<FocusTaskOption>>.value([task]);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async => AppResult.success(task);
}

class _Display implements FocusDisplayPort {
  final List<String> calls = [];

  @override
  Future<void> enterFullscreen() async => calls.add('enter');

  @override
  Future<void> exitFullscreen() async => calls.add('exit');
}

final _task = FocusTaskOption(
  id: 'task-1',
  title:
      'كتابة تقرير المشروع الشهري الطويل جدًا الذي يحتاج إلى اقتطاع عند الطول',
  scheduledDate: DateTime(2026, 12),
  doFirst: false,
);

final class _Harness {
  _Harness() : clock = _Clock(DateTime.utc(2026, 12, 1, 9)) {
    store = PreferenceFocusTimerStore(prefs);
    service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: identity,
        commit: _Commit(store),
        tasks: const EmptyFocusTasksPort(),
      ),
      clock: clock,
      identity: identity,
      chime: _Chime(),
    );
  }

  final _FakeSession session = _FakeSession();
  final _Clock clock;
  final _Prefs prefs = _Prefs();
  final _Identity identity = _Identity();
  final _Display display = _Display();
  late final PreferenceFocusTimerStore store;
  late final FocusTimerService service;
  late final FocusCubit cubit;

  Future<void> open(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await tester.pump();
    await tester.pump();
    cubit = FocusCubit(
      ownerId: 'owner-a',
      service: service,
      clock: clock,
      tasks: _Tasks(_task),
      sessions: const EmptyFocusSessionRepository(),
      display: display,
    );
    await tester.pumpWidget(_app(tester, locale, size, textScale));
    await tester.pump();
  }

  /// Takes the page down and stops the timers, as a test must before it ends.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    unawaited(cubit.close());
    unawaited(service.dispose());
    unawaited(session.close());
    await tester.pump();
  }

  Widget _app(WidgetTester tester, Locale locale, Size size, double textScale) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    return MaterialApp(
      locale: locale,
      theme: AppTheme.namaa,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: AppWorldTheme(
        world: AppWorld.achieve,
        child: FocusScreen(cubit: cubit, stringsResolver: resolveFocusStrings),
      ),
    );
  }

  Future<void> enter(WidgetTester tester) async {
    await tester.tap(find.byKey(kFocusFullscreenEntryKey));
    await tester.pump();
    await tester.pump();
  }
}

String _countdown(WidgetTester tester) => tester
    .widget<FocusCountdownText>(
      find.descendant(
        of: find.byKey(kFocusFullscreenCountdownKey),
        matching: find.byType(FocusCountdownText),
      ),
    )
    .text;

double _controlsOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(find.byKey(kFocusFullscreenControlsKey))
    .opacity;

/// Phase 7c (FR-025): the entry button and the full-screen timer.
void main() {
  setUpAll(useLatinDigits);

  group('entry button', () {
    testWidgets('sits at the end corner: left in Arabic, right in English, '
        '48 square, with the «ملء الشاشة» tooltip and label', (tester) async {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        final h = _Harness();
        await h.open(tester, locale: locale);
        final entry = tester.getRect(find.byKey(kFocusFullscreenEntryKey));
        final card = tester.getRect(find.byKey(kFocusCountdownKey).first);
        expect(entry.size, const Size.square(48));
        final screen = tester.getRect(find.byType(FocusScreen));
        if (locale.languageCode == 'ar') {
          expect(entry.center.dx, lessThan(screen.center.dx));
        } else {
          expect(entry.center.dx, greaterThan(screen.center.dx));
        }
        // Clear of the ring's text.
        expect(entry.overlaps(card), isFalse);
        final label = locale.languageCode == 'ar'
            ? 'ملء الشاشة'
            : 'Full screen';
        expect(
          tester
              .widget<Tooltip>(
                find.descendant(
                  of: find.byKey(kFocusFullscreenEntryKey),
                  matching: find.byType(Tooltip),
                ),
              )
              .message,
          label,
        );
        expect(find.bySemanticsLabel(label), findsOneWidget);
        await h.close(tester);
      }
    });

    testWidgets('its tooltip is gone once full screen opens', (tester) async {
      final h = _Harness();
      await h.open(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(
        tester.getCenter(find.byKey(kFocusFullscreenEntryKey)),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(Tooltip), findsOneWidget);
      final tip = tester.widget<Tooltip>(find.byType(Tooltip)).message!;
      expect(find.text(tip), findsOneWidget);
      await mouse.down(tester.getCenter(find.byKey(kFocusFullscreenEntryKey)));
      await mouse.up();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);
      expect(find.text(tip), findsNothing);
      await h.close(tester);
    });

    testWidgets('no «ملء الشاشة» tooltip anywhere after a keyboard or mouse '
        'activation, even after 2 s', (tester) async {
      for (final viaMouse in [false, true]) {
        final h = _Harness();
        await h.open(tester);
        const label = 'ملء الشاشة';
        final entry = find.byKey(kFocusFullscreenEntryKey);
        if (viaMouse) {
          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer(location: Offset.zero);
          addTearDown(mouse.removePointer);
          await mouse.moveTo(tester.getCenter(entry));
          await tester.pump();
          // Activate by keyboard while the pointer still hovers the button.
          FocusManager.instance.primaryFocus?.unfocus();
        }
        // Tab until the entry button holds the focus, as a keyboard user does.
        for (var i = 0; i < 40; i++) {
          if (FocusManager.instance.primaryFocus?.debugLabel ==
              'focus_fullscreen_entry') {
            break;
          }
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.text(label, skipOffstage: false), findsNothing);
        expect(find.byType(Tooltip), findsNothing);
        await h.close(tester);
      }
    });

    testWidgets('a hovered tooltip that is still fading when the click lands '
        'does not stay over the full-screen layer', (tester) async {
      final h = _Harness();
      await h.open(tester);
      final entry = find.byKey(kFocusFullscreenEntryKey);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      final spot = tester.getCenter(entry);
      await mouse.moveTo(spot);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('ملء الشاشة'), findsOneWidget);
      // A real click takes tens of milliseconds, with frames in between.
      await mouse.down(spot);
      await tester.pump(const Duration(milliseconds: 30));
      await mouse.up();
      await tester.pump();
      await tester.pump();
      expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);
      // The window then changes size and the pointer keeps hovering.
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pump();
      await mouse.moveTo(spot + const Offset(1, 1));
      await tester.pump(const Duration(milliseconds: 100));
      await mouse.moveTo(spot);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('ملء الشاشة', skipOffstage: false), findsNothing);
      await h.close(tester);
    });

    testWidgets('is enabled in every state and never changes the timer', (
      tester,
    ) async {
      final h = _Harness();
      await h.open(tester);
      for (final prepare in <Future<void> Function()>[
        () async {}, // ready
        () async {
          await h.cubit.start();
        }, // running
        () async {
          await h.cubit.pause();
        }, // paused
      ]) {
        await prepare();
        await tester.pump();
        final before = h.cubit.state.timer;
        await h.enter(tester);
        expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);
        expect(h.cubit.state.timer, before);
        await tester.tap(find.byKey(kFocusFullscreenExitKey));
        await tester.pump();
        await tester.pump();
        expect(find.byKey(kFocusFullscreenPageKey), findsNothing);
      }
      expect(h.display.calls, [
        'enter',
        'exit',
        'enter',
        'exit',
        'enter',
        'exit',
      ]);
      await h.close(tester);
    });
  });

  group('page layout', () {
    const sizes = <(String, Size, double)>[
      ('390x844', Size(390, 844), 1),
      ('844x390', Size(844, 390), 1),
      ('1440x900', Size(1440, 900), 1),
      ('320x720 at 200%', Size(320, 720), 2),
    ];

    for (final (name, size, scale) in sizes) {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        testWidgets(
          '$name ${locale.languageCode}: running with a task, paused without '
          'one, short break, and 1:15:00 fit with an LTR countdown',
          (tester) async {
            // Running with a task.
            var h = _Harness();
            await h.open(tester, locale: locale, size: size, textScale: scale);
            await h.cubit.linkTask(_task);
            await h.cubit.start();
            await tester.pump();
            await h.enter(tester);
            expect(tester.takeException(), isNull);
            expect(_countdown(tester), '25:00');
            expect(find.byKey(kFocusFullscreenTaskKey), findsOneWidget);
            final text = tester.widget<Text>(
              find.descendant(
                of: find.byKey(kFocusFullscreenTaskKey),
                matching: find.byType(Text),
              ),
            );
            expect(text.maxLines, 1);
            expect(text.overflow, TextOverflow.ellipsis);
            final digits = find.descendant(
              of: find.byKey(kFocusFullscreenCountdownKey),
              matching: findCountdown('25:00'),
            );
            expect(
              Directionality.of(
                tester.element(
                  find
                      .descendant(of: digits, matching: find.byType(Text))
                      .first,
                ),
              ),
              TextDirection.ltr,
            );
            final page = tester.getRect(find.byKey(kFocusFullscreenPageKey));
            for (final key in [
              kFocusFullscreenCountdownKey,
              kFocusFullscreenControlsKey,
              kFocusFullscreenTaskKey,
            ]) {
              final rect = tester.getRect(find.byKey(key));
              expect(
                page.inflate(0.5).contains(rect.topLeft) &&
                    page.inflate(0.5).contains(rect.bottomRight),
                isTrue,
                reason: '$key inside the window',
              );
            }
            await h.close(tester);

            // Paused without a task.
            h = _Harness();
            await h.open(tester, locale: locale, size: size, textScale: scale);
            await h.cubit.start();
            await h.cubit.pause();
            await tester.pump();
            await h.enter(tester);
            expect(tester.takeException(), isNull);
            expect(find.byKey(kFocusFullscreenTaskKey), findsNothing);
            expect(
              find.text(locale.languageCode == 'ar' ? 'استئناف' : 'Resume'),
              findsWidgets,
            );
            await h.close(tester);

            // The short break.
            h = _Harness();
            await h.open(tester, locale: locale, size: size, textScale: scale);
            await h.cubit.selectMode(FocusMode.shortBreak);
            await tester.pump();
            await h.enter(tester);
            expect(tester.takeException(), isNull);
            expect(_countdown(tester), '05:00');
            expect(
              find.text(
                locale.languageCode == 'ar' ? 'استراحة قصيرة' : 'Short break',
              ),
              findsWidgets,
            );
            await h.close(tester);

            // From an hour: h:mm:ss.
            h = _Harness();
            await h.open(tester, locale: locale, size: size, textScale: scale);
            await h.cubit.setCustomLengths(
              FocusLengths(
                focusMinutes: 75,
                shortBreakMinutes: 5,
                longBreakMinutes: 15,
              ),
            );
            await tester.pump();
            await h.enter(tester);
            expect(tester.takeException(), isNull);
            expect(_countdown(tester), '1:15:00');
            await h.close(tester);
          },
        );
      }
    }

    testWidgets('speaks the mode and the minutes as a status', (tester) async {
      final handle = tester.ensureSemantics();
      final h = _Harness();
      await h.open(tester);
      await h.cubit.start();
      await tester.pump();
      await h.enter(tester);
      final node = tester.getSemantics(
        find.byKey(kFocusFullscreenCountdownKey),
      );
      expect(node.label, 'تركيز، 25 دقيقة متبقية');
      expect(node.role, SemanticsRole.status);
      handle.dispose();
      await h.close(tester);
    });
  });

  group('behaviour', () {
    testWidgets('the controls fade after 5 s and return on pointer move or '
        'a key; the ring and countdown stay', (tester) async {
      final h = _Harness();
      await h.open(tester);
      await h.cubit.start();
      await tester.pump();
      await h.enter(tester);
      expect(_controlsOpacity(tester), 1);

      await tester.pump(const Duration(seconds: 4));
      expect(_controlsOpacity(tester), 1);
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_controlsOpacity(tester), 0);
      expect(find.byKey(kFocusFullscreenCountdownKey), findsOneWidget);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(10, 10));
      await mouse.moveTo(const Offset(40, 40));
      await tester.pump();
      expect(_controlsOpacity(tester), 1);

      await tester.pump(const Duration(seconds: 6));
      expect(_controlsOpacity(tester), 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_controlsOpacity(tester), 1);

      await tester.pump(const Duration(seconds: 6));
      expect(_controlsOpacity(tester), 0);
      await tester.tapAt(const Offset(200, 400));
      await tester.pump();
      expect(_controlsOpacity(tester), 1);
      await mouse.removePointer();
      await h.close(tester);
    });

    testWidgets('with reduced motion the controls switch with no transition', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final h = _Harness();
      await h.open(tester);
      await h.enter(tester);
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(kFocusFullscreenControlsKey))
            .duration,
        Duration.zero,
      );
      await h.close(tester);
    });

    testWidgets('Esc exits, gives the window back and returns focus to the '
        'entry button', (tester) async {
      final h = _Harness();
      await h.open(tester);
      await h.enter(tester);
      expect(h.display.calls, ['enter']);
      // Focus lands on the primary control.
      final primary = find.descendant(
        of: find.byKey(kFocusFullscreenPrimaryKey),
        matching: find.byType(Text),
      );
      expect(Focus.of(tester.element(primary)).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(kFocusFullscreenPageKey), findsNothing);
      expect(h.display.calls, ['enter', 'exit']);
      final entry = find.descendant(
        of: find.byKey(kFocusFullscreenEntryKey),
        matching: find.byType(Icon),
      );
      expect(Focus.of(tester.element(entry)).hasPrimaryFocus, isTrue);
      await h.close(tester);
    });

    testWidgets('device back exits the full-screen timer and stays on Focus', (
      tester,
    ) async {
      final h = _Harness();
      h.session.emit(
        const CloudSessionSnapshot(
          status: CloudSessionStatus.signedIn,
          accountId: 'owner-a',
        ),
      );
      await tester.pump();
      h.cubit = FocusCubit(
        ownerId: 'owner-a',
        service: h.service,
        clock: h.clock,
        tasks: const EmptyFocusTasksPort(),
        sessions: const EmptyFocusSessionRepository(),
        display: h.display,
      );
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => AppWorldTheme(
              world: AppWorld.achieve,
              child: FocusScreen(
                cubit: h.cubit,
                stringsResolver: resolveFocusStrings,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          theme: AppTheme.namaa,
          supportedLocales: FoundationLocalizations.supportedLocales,
          localizationsDelegates:
              FoundationLocalizations.localizationsDelegates,
        ),
      );
      await tester.pump();
      await h.enter(tester);
      expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump();
      expect(find.byKey(kFocusFullscreenPageKey), findsNothing);
      expect(find.byKey(kFocusScreenKey), findsOneWidget);
      expect(h.display.calls, ['enter', 'exit']);
      await h.close(tester);
    });

    testWidgets('the primary control starts, pauses and resumes', (
      tester,
    ) async {
      final h = _Harness();
      await h.open(tester);
      await h.enter(tester);
      await tester.tap(find.byKey(kFocusFullscreenPrimaryKey));
      await tester.pump();
      await tester.pump();
      expect(h.cubit.state.timer.status, FocusTimerStatus.running);
      expect(find.text('إيقاف مؤقت'), findsWidgets);
      await tester.tap(find.byKey(kFocusFullscreenPrimaryKey));
      await tester.pump();
      await tester.pump();
      expect(h.cubit.state.timer.status, FocusTimerStatus.paused);
      expect(find.text('استئناف'), findsWidgets);
      await tester.tap(find.byKey(kFocusFullscreenPrimaryKey));
      await tester.pump();
      await tester.pump();
      expect(h.cubit.state.timer.status, FocusTimerStatus.running);
      await h.close(tester);
    });

    testWidgets('at 00:00 it stays in full screen on the ready break with '
        '«ابدأ» and the completion toast', (tester) async {
      final h = _Harness();
      await h.open(tester);
      await h.cubit.start();
      await tester.pump();
      await h.enter(tester);
      h.clock.advance(const Duration(minutes: 25));
      await tester.pump(const Duration(minutes: 25));
      await tester.pump();
      expect(find.byKey(kFocusFullscreenPageKey), findsOneWidget);
      expect(h.cubit.state.timer.mode, FocusMode.shortBreak);
      expect(h.cubit.state.timer.status, FocusTimerStatus.idle);
      expect(_countdown(tester), '05:00');
      expect(
        find.descendant(
          of: find.byKey(kFocusFullscreenPrimaryKey),
          matching: find.text('ابدأ'),
        ),
        findsOneWidget,
      );
      expect(find.text('اكتملت جلسة التركيز · +15 نقطة'), findsOneWidget);
      expect(h.display.calls, ['enter']);
      await h.close(tester);
    });

    testWidgets('the Esc hint shows on desktop only and then fades', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final h = _Harness();
      await h.open(tester);
      await h.enter(tester);
      expect(find.text('اضغط Esc للخروج'), findsOneWidget);
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(kFocusFullscreenEscHintKey))
            .opacity,
        1,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester
            .widget<AnimatedOpacity>(find.byKey(kFocusFullscreenEscHintKey))
            .opacity,
        0,
      );
      await h.close(tester);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('the Esc hint never shows on a phone', (tester) async {
      final h = _Harness();
      await h.open(tester);
      await h.enter(tester);
      expect(find.byKey(kFocusFullscreenEscHintKey), findsNothing);
      await h.close(tester);
    });

    testWidgets('hides the app frame navigation while open (AppFullScreen)', (
      tester,
    ) async {
      final h = _Harness();
      await h.open(tester);
      final requests = AppFullScreenRequests();
      addTearDown(requests.dispose);
      await tester.pumpWidget(
        AppFullScreenScope(requests: requests, child: _frameless(h, tester)),
      );
      await tester.pump();
      expect(requests.value, 0);
      await h.enter(tester);
      await tester.pump();
      expect(requests.value, 1);
      await tester.tap(find.byKey(kFocusFullscreenExitKey));
      await tester.pump();
      await tester.pump();
      expect(requests.value, 0);
      await h.close(tester);
    });
  });
}

Widget _frameless(_Harness h, WidgetTester tester) => MaterialApp(
  locale: const Locale('ar'),
  theme: AppTheme.namaa,
  supportedLocales: FoundationLocalizations.supportedLocales,
  localizationsDelegates: FoundationLocalizations.localizationsDelegates,
  home: AppWorldTheme(
    world: AppWorld.achieve,
    child: FocusScreen(cubit: h.cubit, stringsResolver: resolveFocusStrings),
  ),
);
