import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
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
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';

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
  bool failReads = false;

  AppFailure get _failure => AppFailure.recoverable(
    category: AppFailureCategory.persistence,
    messageKey: 'test.failure',
    occurredAt: DateTime.utc(2026, 12),
  );

  @override
  Future<AppResult<String?>> readPreference(String key) async => failReads
      ? AppResult<String?>.failure(_failure)
      : AppResult<String?>.success(saved[key]);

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
  final List<FocusCompletionRequest> requests = [];
  Completer<AppResult<FocusCompletionOutcome>>? blockedCommit;
  bool failCommit = false;
  int awardXp = 15;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    requests.add(request);
    final blocked = blockedCommit;
    if (blocked != null) {
      blockedCommit = null;
      return blocked.future;
    }
    if (failCommit) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.persistence,
          messageKey: 'test.commit.failed',
          occurredAt: DateTime.utc(2026, 12),
        ),
      );
    }
    await _store.save(request.nextTimer);
    return AppResult.success(FocusCompletionOutcome.recorded(awardXp));
  }
}

class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

final class _FocusHarness {
  _FocusHarness({DateTime? t0})
    : clock = _FakeClock(t0 ?? DateTime.utc(2026, 12, 1, 9)) {
    store = PreferenceFocusTimerStore(prefs);
    commit = _FakeCommitPort(store);
    service = FocusTimerService(
      session: session,
      stateStore: store,
      completeSession: CompleteFocusSession(
        clock: clock,
        identity: identity,
        commit: commit,
      ),
      clock: clock,
      identity: identity,
      chime: _FakeChime(),
    );
  }

  final _FakeSessionPort session = _FakeSessionPort();
  final _FakeClock clock;
  final _MemoryPreferences prefs = _MemoryPreferences();
  final _FakeIdentity identity = _FakeIdentity();
  late final PreferenceFocusTimerStore store;
  late final _FakeCommitPort commit;
  late final FocusTimerService service;

  FocusCubit createCubit({String ownerId = 'owner-a'}) =>
      FocusCubit(ownerId: ownerId, service: service, clock: clock);

  Future<void> signIn(WidgetTester tester, {String ownerId = 'owner-a'}) async {
    session.emit(
      CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: ownerId,
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> dispose() async {
    await service.dispose();
    await session.close();
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    FocusCubit cubit, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1,
    bool tickerEnabled = true,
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
          world: AppWorld.achieve,
          child: TickerMode(
            enabled: tickerEnabled,
            child: FocusScreen(
              cubit: cubit,
              stringsResolver: resolveFocusStrings,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }
}

/// T037: FocusScreen & FocusTimerCard widget, accessibility, layout & keyboard tests.
void main() {
  group('FocusScreen loading, error, and timer card', () {
    testWidgets(
      'loading shows skeleton with accessible label, error retries to ready',
      (tester) async {
        final h = _FocusHarness();
        h.prefs.failReads = true;
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        final semantics = tester.ensureSemantics();
        try {
          await h.pumpScreen(tester, cubit);
          expect(find.byKey(kFocusScreenKey), findsOneWidget);
          expect(find.bySemanticsLabel('جارٍ التحميل'), findsOneWidget);
          expect(find.byKey(kFocusCountdownKey), findsNothing);
          expect(find.byKey(kFocusStartPauseKey), findsNothing);
          expect(find.byKey(kFocusChimeToggleKey), findsNothing);

          // Emit failed store read.
          await h.signIn(tester);
          expect(find.byType(AppStatusView), findsOneWidget);
          expect(
            find.text('تعذّر تحميل جلساتك. حاول مرة أخرى.'),
            findsOneWidget,
          );

          // Retry recovers to idle card.
          h.prefs.failReads = false;
          await tester.tap(find.text('حاول مرة أخرى'));
          await tester.pump();
          await tester.pump();

          expect(find.byType(AppStatusView), findsNothing);
          expect(find.byKey(kFocusCountdownKey), findsOneWidget);
          expect(find.byKey(kFocusStartPauseKey), findsOneWidget);
          expect(find.byKey(kFocusChimeToggleKey), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'idle, running, paused transitions: ring, countdown, paused pill, chime toggle, single semantics node',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        final semantics = tester.ensureSemantics();
        try {
          await h.pumpScreen(tester, cubit);

          final colors = AppColors.forWorld(AppWorld.achieve);

          // Idle state.
          expect(find.text('25:00'), findsOneWidget);
          expect(find.text('تركيز'), findsOneWidget);
          expect(find.byIcon(AppIcons.focusTimer), findsOneWidget);
          expect(find.byType(AppPill), findsNothing);
          final idleRing = tester.widget<AppProgressRing>(
            find.byType(AppProgressRing),
          );
          expect(idleRing.progress, 0.0);
          expect(idleRing.strokeCap, StrokeCap.round);

          // Single semantics node inside ring; mode name excluded.
          final countdownSem = tester.getSemantics(
            find.byKey(kFocusCountdownKey),
          );
          expect(countdownSem.label, 'تركيز · متبقٍ 25 دقيقة');
          expect(
            countdownSem.getSemanticsData().flagsCollection.isLiveRegion,
            isFalse,
          );
          expect(find.bySemanticsLabel('تركيز'), findsNothing);

          // Chime toggle on -> muted -> on: primary text color, icon accentText/textSecondary.
          final toggle = find.byKey(kFocusChimeToggleKey);
          expect(find.text('الصوت'), findsOneWidget);
          expect(
            tester
                .widget<FilledButton>(
                  find.descendant(
                    of: toggle,
                    matching: find.byType(FilledButton),
                  ),
                )
                .style!
                .foregroundColor!
                .resolve({}),
            colors.textPrimary,
          );
          expect(
            tester
                .widget<Icon>(
                  find.descendant(of: toggle, matching: find.byType(Icon)),
                )
                .color,
            colors.accentText,
          );
          var toggleSem = tester.getSemantics(toggle);
          expect(toggleSem.label, 'صوت التنبيه عند الانتهاء: مفعّل');
          expect(
            toggleSem.getSemanticsData().flagsCollection.isSelected,
            Tristate.isTrue,
          );

          await tester.tap(toggle);
          await tester.pump();
          await tester.pump();
          expect(find.text('صامت'), findsOneWidget);
          expect(
            tester
                .widget<FilledButton>(
                  find.descendant(
                    of: toggle,
                    matching: find.byType(FilledButton),
                  ),
                )
                .style!
                .foregroundColor!
                .resolve({}),
            colors.textPrimary,
          );
          expect(
            tester
                .widget<Icon>(
                  find.descendant(of: toggle, matching: find.byType(Icon)),
                )
                .color,
            colors.textSecondary,
          );
          toggleSem = tester.getSemantics(toggle);
          expect(toggleSem.label, 'صوت التنبيه عند الانتهاء: صامت');
          expect(
            toggleSem.getSemanticsData().flagsCollection.isSelected,
            Tristate.isFalse,
          );

          // Start running and advance 5 minutes -> ring progress 0.2, countdown 20:00.
          await tester.tap(find.byKey(kFocusStartPauseKey));
          await tester.pump();
          await tester.pump();
          expect(find.text('إيقاف مؤقت'), findsOneWidget);
          expect(find.byIcon(AppIcons.pause), findsOneWidget);

          h.clock.advance(const Duration(minutes: 5));
          await tester.pump(const Duration(minutes: 5));
          expect(find.text('20:00'), findsOneWidget);
          final runningRing = tester.widget<AppProgressRing>(
            find.byType(AppProgressRing),
          );
          expect(runningRing.progress, closeTo(0.2, 0.001));

          // Pause -> secondary text color on ring & time, warning AppPill shown (>=32 px, 12 px below ring).
          await tester.tap(find.byKey(kFocusStartPauseKey));
          await tester.pump();
          await tester.pump();
          expect(find.text('استئناف'), findsOneWidget);
          expect(find.byType(AppPill), findsOneWidget);
          expect(find.text('متوقف مؤقتًا'), findsOneWidget);
          final pausedPill = tester.widget<AppPill>(find.byType(AppPill));
          expect(pausedPill.minHeight, greaterThanOrEqualTo(32.0));
          expect(
            tester.getSize(find.byType(AppPill)).height,
            greaterThanOrEqualTo(32.0),
          );
          final ringBottom = tester
              .getBottomLeft(find.byType(AppProgressRing))
              .dy;
          final pillTop = tester.getTopLeft(find.byType(AppPill)).dy;
          expect(pillTop - ringBottom, 12.0);

          final pausedRing = tester.widget<AppProgressRing>(
            find.byType(AppProgressRing),
          );
          expect(pausedRing.fill, colors.textSecondary);
          final pausedCountdown = tester.widget<AppCountdownText>(
            find.byKey(kFocusCountdownKey),
          );
          expect(pausedCountdown.style.color, colors.textSecondary);
        } finally {
          semantics.dispose();
        }
      },
    );
  });

  group('FocusScreen notices, 00:00 saving/failure, and hidden tabs', () {
    testWidgets(
      'at 00:00 disables primary button while saving, shows saveFailed retry on failure, and recovers on reopen',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit1 = h.createCubit();
        addTearDown(() {
          unawaited(cubit1.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit1);
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();

        // Hold commit open as timer hits 00:00.
        final blocked = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = blocked;
        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));

        expect(find.text('00:00'), findsOneWidget);
        final busyBtn = find.byKey(kFocusStartPauseKey);
        expect(busyBtn, findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.descendant(
                  of: busyBtn,
                  matching: find.byType(FilledButton),
                ),
              )
              .onPressed,
          isNull,
        );

        // Complete with persistence failure -> shows toast with alert icon & retry button.
        final announcements = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, (
              msg,
            ) async {
              announcements.add(msg);
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler(SystemChannels.accessibility, null);
        });

        blocked.complete(
          AppResult.failure(
            AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: 'test.save.failed',
              occurredAt: DateTime.utc(2026, 12),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('تعذّر الحفظ. حاول مرة أخرى.'), findsOneWidget);
        expect(find.byIcon(AppIcons.alert), findsOneWidget);
        expect(
          announcements,
          isEmpty,
        ); // SnackBar is live region; no extra announcement.
        expect(find.text('حاول مرة أخرى'), findsOneWidget);

        // Reopen screen with a brand-new cubit after failure: must still show retry button!
        unawaited(cubit1.close());
        final cubit2 = h.createCubit();
        addTearDown(() => unawaited(cubit2.close()));
        await h.pumpScreen(tester, cubit2);

        expect(cubit2.state.saveFailed, isTrue);
        expect(find.text('حاول مرة أخرى'), findsOneWidget);
        expect(find.text('00:00'), findsOneWidget);

        // Retry succeeds -> moves to shortBreak idle.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();

        expect(cubit2.state.saveFailed, isFalse);
        expect(cubit2.state.timer.mode, FocusMode.shortBreak);
        expect(cubit2.state.timer.status, FocusTimerStatus.idle);
        expect(find.text('05:00'), findsOneWidget);
      },
    );

    testWidgets(
      'emits one announcement per start/pause/resume (none on open or tick) and toasts for completed/capped/break',
      (tester) async {
        final announcements = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, (
              message,
            ) async {
              if (message is Map && message['type'] == 'announce') {
                final data = message['data'] as Map?;
                final text = data?['message'] as String?;
                if (text != null) announcements.add(text);
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler(SystemChannels.accessibility, null);
        });

        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        // Opening screen announces nothing.
        await h.pumpScreen(tester, cubit);
        expect(announcements, isEmpty);

        // Start -> 1 announcement.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(announcements, ['بدأت جلسة التركيز · 25 دقيقة']);
        announcements.clear();

        // Ticking for 3 seconds -> 0 announcements.
        for (var i = 0; i < 3; i++) {
          h.clock.advance(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
        }
        expect(announcements, isEmpty);

        // Pause -> 1 announcement (24:57 left -> 24 minutes).
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(announcements, ['أُوقف المؤقت مؤقتًا، متبقٍ 24 دقيقة']);
        announcements.clear();

        // Resume -> 1 announcement.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(announcements, ['استؤنف المؤقت، متبقٍ 24 دقيقة']);
        announcements.clear();

        // Complete focus (+15 XP) -> toast, no announcement.
        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));
        expect(find.text('اكتملت جلسة التركيز · +15 نقطة'), findsOneWidget);
        expect(announcements, isEmpty);

        // Start & complete break -> breakFinished toast, announcement only for start.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(announcements, ['بدأت الاستراحة القصيرة · 5 دقائق']);
        announcements.clear();

        h.clock.advance(const Duration(minutes: 5));
        await tester.pump(const Duration(minutes: 5));
        expect(find.text('انتهت الاستراحة'), findsOneWidget);
        expect(announcements, isEmpty);

        // Complete focus at daily XP cap -> completedCapped toast.
        h.commit.awardXp = 0;
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));
        expect(
          find.text('اكتملت جلسة التركيز · بلغت حد نقاط التركيز اليوم'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hidden tab (TickerMode off) shows no toast and sends no announcement',
      (tester) async {
        final announcements = <Object?>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, (
              message,
            ) async {
              announcements.add(message);
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockDecodedMessageHandler(SystemChannels.accessibility, null);
        });

        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit, tickerEnabled: false);

        await cubit.start();
        await tester.pump();
        await tester.pump();
        expect(announcements, isEmpty);

        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));
        expect(find.byType(SnackBar), findsNothing);
        expect(announcements, isEmpty);
      },
    );
  });

  group('FocusScreen responsive sizes, overflow matrix, and keyboard focus', () {
    testWidgets(
      'ring and button match exact dimensions at 320, 390, 800, 1440 px',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        final cases = [
          (width: 320.0, ring: 220.0, stroke: 12.0, fullButton: true),
          (width: 390.0, ring: 220.0, stroke: 12.0, fullButton: false),
          (width: 800.0, ring: 240.0, stroke: 12.0, fullButton: false),
          (width: 1440.0, ring: 232.0, stroke: 12.0, fullButton: false),
        ];

        for (final c in cases) {
          await h.pumpScreen(tester, cubit, size: Size(c.width, 900));
          final ringWidget = tester.widget<AppProgressRing>(
            find.byType(AppProgressRing),
          );
          expect(ringWidget.size, c.ring, reason: 'ring size at ${c.width}');
          expect(
            ringWidget.strokeWidth,
            c.stroke,
            reason: 'stroke at ${c.width}',
          );
          final countdown = tester.widget<AppCountdownText>(
            find.byKey(kFocusCountdownKey),
          );
          expect(countdown.style.fontSize, (c.ring * 0.25).roundToDouble());
          expect(
            MediaQuery.textScalerOf(
              tester.element(find.byKey(kFocusCountdownKey)),
            ),
            TextScaler.noScaling,
          );

          final btnSize = tester.getSize(find.byKey(kFocusStartPauseKey));
          expect(btnSize.height, 56.0, reason: 'button height at ${c.width}');
          if (c.fullButton) {
            // 320 - 40 (page padding) - 32 (card padding) - 2 (card border) = 246
            expect(
              btnSize.width,
              246.0,
              reason: 'narrow full button at ${c.width}',
            );
          } else {
            expect(
              btnSize.width,
              greaterThanOrEqualTo(148.0),
              reason: 'button minWidth at ${c.width}',
            );
          }

          final toggleSize = tester.getSize(find.byKey(kFocusChimeToggleKey));
          expect(toggleSize.height, greaterThanOrEqualTo(48.0));
        }
      },
    );

    testWidgets(
      'no overflow in AR & EN at 320, 390, 1024, 1440 (100% & 200%) across all states including long break',
      (tester) async {
        final t0 = DateTime.utc(2026, 12, 1, 9);
        final longBreakStored = FocusTimer(
          mode: FocusMode.longBreak,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 25,
            shortBreakMinutes: 5,
            longBreakMinutes: 65,
          ),
          status: FocusTimerStatus.paused,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 65),
          sessionId: null,
        );

        for (final locale in const [Locale('ar'), Locale('en')]) {
          for (final width in const [320.0, 390.0, 1024.0, 1440.0]) {
            for (final scale in const [1.0, 2.0]) {
              // 1) Loading, failed, idle, running, paused:
              final h = _FocusHarness(t0: t0);
              h.prefs.failReads = true;
              final cubit = h.createCubit();
              await h.pumpScreen(
                tester,
                cubit,
                locale: locale,
                size: Size(width, 900),
                textScale: scale,
              );
              expect(tester.takeException(), isNull);

              await h.signIn(tester);
              expect(tester.takeException(), isNull);

              h.prefs.failReads = false;
              await cubit.retry();
              await tester.pump();
              await tester.pump();
              expect(tester.takeException(), isNull);

              await cubit.start();
              await tester.pump();
              await tester.pump();
              expect(tester.takeException(), isNull);

              h.clock.advance(const Duration(minutes: 2));
              await cubit.pause();
              await tester.pump();
              await tester.pump();
              expect(tester.takeException(), isNull);

              unawaited(cubit.close());
              unawaited(h.dispose());

              // 2) Long break (longest mode name & >5-char digit time 1:05:00):
              final hb = _FocusHarness(t0: t0);
              await hb.store.save(
                FocusTimerSnapshot(owner: 'owner-a', timer: longBreakStored),
              );
              await hb.signIn(tester);
              final bc = hb.createCubit();
              await hb.pumpScreen(
                tester,
                bc,
                locale: locale,
                size: Size(width, 900),
                textScale: scale,
              );
              expect(find.text('1:05:00'), findsOneWidget);
              expect(
                find.text(
                  locale.languageCode == 'ar' ? 'استراحة طويلة' : 'Long break',
                ),
                findsOneWidget,
              );
              expect(tester.takeException(), isNull);

              unawaited(bc.close());
              unawaited(hb.dispose());
            }
          }
        }
      },
    );

    testWidgets(
      'keyboard Tab reaches primary button then sound toggle, Space/Enter activate, and primary button keeps focus across action change',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final primaryButtonNode = FocusManager.instance.primaryFocus;
        expect(primaryButtonNode, isNotNull);
        expect(
          Focus.of(
            tester.element(
              find.descendant(
                of: find.byKey(kFocusStartPauseKey),
                matching: find.byType(Text),
              ),
            ),
          ).hasPrimaryFocus,
          isTrue,
        );

        // Space activates Start, and button keeps focus while turning into Pause.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        expect(FocusManager.instance.primaryFocus, same(primaryButtonNode));
        expect(
          Focus.of(
            tester.element(
              find.descendant(
                of: find.byKey(kFocusStartPauseKey),
                matching: find.byType(Text),
              ),
            ),
          ).hasPrimaryFocus,
          isTrue,
        );

        // Tab moves to sound toggle; Enter toggles sound.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          Focus.of(
            tester.element(
              find.descendant(
                of: find.byKey(kFocusChimeToggleKey),
                matching: find.byType(Text),
              ),
            ),
          ).hasPrimaryFocus,
          isTrue,
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.chimeMuted, isTrue);

        // Pause via cubit before ending test so no running end timer stays active.
        await cubit.pause();
        await tester.pump();
        await tester.pump();
      },
    );
  });
}
