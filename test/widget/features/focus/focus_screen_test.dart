import 'dart:async';
import 'dart:ui' show SemanticsAction, SemanticsRole, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_countdown_text.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_end_moment.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_history_row.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_timer_card.dart';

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

class _FakeSessionRepository implements FocusSessionRepository {
  final StreamController<List<FocusHistoryEntry>> _historyController =
      StreamController<List<FocusHistoryEntry>>.broadcast();
  final StreamController<FocusTotals> _totalsController =
      StreamController<FocusTotals>.broadcast();

  final List<FocusHistoryCursor> pageRequests = [];
  Future<AppResult<List<FocusHistoryEntry>>> Function(
    String accountId,
    FocusHistoryCursor before,
    int limit,
  )?
  onHistoryPage;

  final StreamController<Map<String, int>> _countsController =
      StreamController<Map<String, int>>.broadcast();

  void emitTaskCounts(Map<String, int> counts) => _countsController.add(counts);

  @override
  Stream<Map<String, FocusTaskStats>> watchTaskFocusStats(String accountId) =>
      Stream<Map<String, FocusTaskStats>>.value(const {});

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      _countsController.stream;

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  void emitHistory(List<FocusHistoryEntry> entries) =>
      _historyController.add(entries);

  void emitHistoryError(Object error) => _historyController.addError(error);

  void emitTotals(FocusTotals totals) => _totalsController.add(totals);

  void emitTotalsError(Object error) => _totalsController.addError(error);

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) => _historyController.stream;

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async {
    pageRequests.add(before);
    final handler = onHistoryPage;
    if (handler != null) {
      return handler(accountId, before, limit);
    }
    return const AppResult.success([]);
  }

  @override
  Stream<FocusTotals> watchTotals(String accountId) => _totalsController.stream;

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() async {
    await _historyController.close();
    await _totalsController.close();
  }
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
        tasks: const EmptyFocusTasksPort(),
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

  FocusCubit createCubit({
    String ownerId = 'owner-a',
    FocusTasksPort tasks = const EmptyFocusTasksPort(),
    FocusSessionRepository sessions = const EmptyFocusSessionRepository(),
  }) => FocusCubit(
    ownerId: ownerId,
    service: service,
    clock: clock,
    tasks: tasks,
    sessions: sessions,
  );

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
  setUpAll(useLatinDigits);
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
          expect(findCountdown('25:00'), findsOneWidget);
          final ringStack = find
              .ancestor(
                of: find.byKey(kFocusCountdownKey),
                matching: find.byType(Stack),
              )
              .first;
          expect(
            find.descendant(of: ringStack, matching: find.text('تركيز')),
            findsOneWidget,
          );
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
          expect(
            find.descendant(
              of: ringStack,
              matching: find.bySemanticsLabel('تركيز'),
            ),
            findsNothing,
          );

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
          expect(findCountdown('20:00'), findsOneWidget);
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
          final pausedCountdown = tester.widget<FocusCountdownText>(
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

        expect(findCountdown('00:00'), findsOneWidget);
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
        expect(findCountdown('00:00'), findsOneWidget);

        // Retry succeeds -> moves to shortBreak idle.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();

        expect(cubit2.state.saveFailed, isFalse);
        expect(cubit2.state.timer.mode, FocusMode.shortBreak);
        expect(cubit2.state.timer.status, FocusTimerStatus.idle);
        expect(findCountdown('05:00'), findsOneWidget);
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

    testWidgets('a session that ends now plays the end moment on the ring', (
      tester,
    ) async {
      final h = _FocusHarness();
      await h.signIn(tester);
      final cubit = h.createCubit();
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(h.dispose());
      });
      await h.pumpScreen(tester, cubit);
      expect(find.byType(FocusEndMoment), findsNothing);

      await tester.tap(find.byKey(kFocusStartPauseKey));
      await tester.pump();
      await tester.pump();
      expect(find.byType(FocusEndMoment), findsNothing);

      h.clock.advance(const Duration(minutes: 25));
      await tester.pump(const Duration(minutes: 25));
      expect(find.byType(FocusEndMoment), findsOneWidget);
      // The points text starts at 300 ms and the countdown never animates.
      final points = find.descendant(
        of: find.byType(FocusEndMoment),
        matching: find.textContaining('15'),
      );
      expect(points, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester
            .widget<Opacity>(
              find.ancestor(of: points, matching: find.byType(Opacity)).first,
            )
            .opacity,
        greaterThan(0),
      );
      expect(find.byKey(kFocusCountdownKey), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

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
          final countdown = tester.widget<FocusCountdownText>(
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
              expect(findCountdown('1:05:00'), findsOneWidget);
              final ringStack = find
                  .ancestor(
                    of: find.byKey(kFocusCountdownKey),
                    matching: find.byType(Stack),
                  )
                  .first;
              expect(
                find.descendant(
                  of: ringStack,
                  matching: find.text(
                    locale.languageCode == 'ar'
                        ? 'استراحة طويلة'
                        : 'Long break',
                  ),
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
      'keyboard Tab reaches controls in reading order, Space/Enter activate, and primary button keeps focus across action change',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);

        Future<void> expectFocusedKey(Key key) async {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(
            Focus.of(
              tester.element(
                find.descendant(
                  of: find.byKey(key),
                  matching: find.byType(Text),
                ),
              ),
            ).hasPrimaryFocus,
            isTrue,
            reason: 'Expected focus on $key',
          );
        }

        // Reading order when idle (Reset & Custom preset disabled, skipped by Tab):
        // Modes -> Full screen -> -1 -> Primary -> +1 -> Skip -> Chime ->
        // 25/5 -> 50/10.
        await expectFocusedKey(kFocusModeFocusKey);
        await expectFocusedKey(kFocusModeShortBreakKey);
        await expectFocusedKey(kFocusModeLongBreakKey);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          Focus.of(
            tester.element(
              find.descendant(
                of: find.byKey(kFocusFullscreenEntryKey),
                matching: find.byType(Icon),
              ),
            ),
          ).hasPrimaryFocus,
          isTrue,
          reason: 'Expected focus on the full-screen entry button',
        );
        await expectFocusedKey(kFocusMinusMinuteKey);
        await expectFocusedKey(kFocusStartPauseKey);
        final primaryButtonNode = FocusManager.instance.primaryFocus;
        expect(primaryButtonNode, isNotNull);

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

        // Now running, Reset is enabled in Tab order before Skip and Chime.
        await expectFocusedKey(kFocusPlusMinuteKey);
        await expectFocusedKey(kFocusResetKey);
        await expectFocusedKey(kFocusSkipKey);
        await expectFocusedKey(kFocusChimeToggleKey);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.chimeMuted, isTrue);

        // Presets follow after Chime; Space activates 50/10 (stops timer).
        await expectFocusedKey(kFocusPreset25Key);
        await expectFocusedKey(kFocusPreset50Key);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.preset, FocusPreset.p50x10);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);

        // Verify Enter/Space also activate mode, -1/+1, reset, skip, and 25/5.
        await tester.sendKeyEvent(
          LogicalKeyboardKey.tab,
        ); // wraps or moves if custom disabled
        // Focus mode short break and activate with Space:
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusModeShortBreakKey),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.mode, FocusMode.shortBreak);

        // Activate +1 with Enter:
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusPlusMinuteKey),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.lengths.shortBreakMinutes, 11);

        // Activate -1 with Space:
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusMinusMinuteKey),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.lengths.shortBreakMinutes, 10);

        // Start, then activate Reset with Enter:
        await cubit.start();
        await tester.pump();
        await tester.pump();
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusResetKey),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.idle);

        // Activate Skip with Space (shortBreak -> focus):
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusSkipKey),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.mode, FocusMode.focus);

        // Activate 25/5 with Enter:
        Focus.of(
          tester.element(
            find.descendant(
              of: find.byKey(kFocusPreset25Key),
              matching: find.byType(Text),
            ),
          ),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.preset, FocusPreset.p25x5);
      },
    );
  });

  group('T049: FocusScreen mode selector, controls, and presets', () {
    testWidgets(
      'mode selector switches modes, announces change, and stops running timer without recording',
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

        await h.pumpScreen(tester, cubit);
        expect(find.byKey(kFocusModeSelectorKey), findsOneWidget);
        expect(find.byKey(kFocusModeFocusKey), findsOneWidget);
        expect(find.byKey(kFocusModeShortBreakKey), findsOneWidget);
        expect(find.byKey(kFocusModeLongBreakKey), findsOneWidget);
        expect(find.text('−1'), findsOneWidget);
        expect(find.text('+1'), findsOneWidget);
        expect(find.text('دقيقة'), findsNWidgets(2));
        expect(find.bySemanticsLabel('دقيقة'), findsNothing);

        // Switch to short break from idle -> 05:00 + 1 modeChanged announcement.
        await tester.tap(find.byKey(kFocusModeShortBreakKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(findCountdown('05:00'), findsOneWidget);
        expect(announcements, ['تم اختيار الاستراحة القصيرة، 5 دقائق']);
        announcements.clear();

        // Switch to long break -> 15:00 + 1 announcement.
        await tester.tap(find.byKey(kFocusModeLongBreakKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.mode, FocusMode.longBreak);
        expect(findCountdown('15:00'), findsOneWidget);
        expect(announcements, ['تم اختيار الاستراحة الطويلة، 15 دقيقة']);
        announcements.clear();

        // Switch back to focus, start, then switch mode while running -> stops idle, nothing recorded.
        await tester.tap(find.byKey(kFocusModeFocusKey));
        await tester.pump();
        await tester.pump();
        announcements.clear();

        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        announcements.clear();

        await tester.tap(find.byKey(kFocusModeShortBreakKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.mode, FocusMode.shortBreak);
        expect(cubit.state.timer.status, FocusTimerStatus.idle);
        expect(h.commit.requests, isEmpty);
        expect(announcements, ['تم اختيار الاستراحة القصيرة، 5 دقائق']);
      },
    );

    testWidgets(
      'presets show 25/5, 50/10, and custom (enabled and opens the sheet when unselected, selected with check after nudge)',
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

          expect(find.byKey(kFocusPreset25Key), findsOneWidget);
          expect(find.byKey(kFocusPreset50Key), findsOneWidget);
          expect(find.byKey(kFocusPresetCustomKey), findsOneWidget);

          // Initially 25/5 selected with check icon; Custom unselected & disabled.
          expect(
            find.descendant(
              of: find.byKey(kFocusPreset25Key),
              matching: find.byIcon(AppIcons.check),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(kFocusPreset50Key),
              matching: find.byIcon(AppIcons.check),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: find.byKey(kFocusPresetCustomKey),
              matching: find.byIcon(AppIcons.check),
            ),
            findsNothing,
          );

          final customIdleSem = tester.getSemantics(
            find.byKey(kFocusPresetCustomKey),
          );
          expect(customIdleSem.flagsCollection.isEnabled, Tristate.isTrue);
          expect(customIdleSem.flagsCollection.isSelected, Tristate.isFalse);

          // Tapping unselected Custom opens the lengths sheet and changes nothing.
          await tester.tap(find.byKey(kFocusPresetCustomKey));
          await tester.pumpAndSettle();
          expect(find.byKey(kFocusCustomSheetKey), findsOneWidget);
          expect(cubit.state.timer.preset, FocusPreset.p25x5);
          await tester.tap(find.byKey(kFocusCustomCancelKey));
          await tester.pumpAndSettle();
          expect(find.byKey(kFocusCustomSheetKey), findsNothing);
          expect(cubit.state.timer.preset, FocusPreset.p25x5);

          // Choose 50/10 -> 50:00, check moves to 50/10.
          await tester.tap(find.byKey(kFocusPreset50Key));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.preset, FocusPreset.p50x10);
          expect(findCountdown('50:00'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(kFocusPreset50Key),
              matching: find.byIcon(AppIcons.check),
            ),
            findsOneWidget,
          );

          // Nudge +1 -> 51:00 and Custom becomes selected with check icon.
          await tester.tap(find.byKey(kFocusPlusMinuteKey));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.preset, FocusPreset.custom);
          expect(findCountdown('51:00'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byKey(kFocusPresetCustomKey),
              matching: find.byIcon(AppIcons.check),
            ),
            findsOneWidget,
          );
          final customSelectedSem = tester.getSemantics(
            find.byKey(kFocusPresetCustomKey),
          );
          expect(customSelectedSem.flagsCollection.isSelected, Tristate.isTrue);

          // Choosing 25/5 drops custom lengths and returns to 25:00; Custom is
          // unselected but still enabled.
          await tester.tap(find.byKey(kFocusPreset25Key));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.preset, FocusPreset.p25x5);
          expect(findCountdown('25:00'), findsOneWidget);
          final customAfter = tester
              .getSemantics(find.byKey(kFocusPresetCustomKey))
              .flagsCollection;
          expect(customAfter.isEnabled, Tristate.isTrue);
          expect(customAfter.isSelected, Tristate.isFalse);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      '±1 disabled at 1 min, 180 min, and dynamically at < 2 min remaining while running; reset/skip work and skip icon mirrors in RTL',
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

          // Idle: reset is disabled, skip is enabled.
          expect(
            tester
                .getSemantics(find.byKey(kFocusResetKey))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );
          expect(
            tester
                .getSemantics(find.byKey(kFocusSkipKey))
                .flagsCollection
                .isEnabled,
            Tristate.isTrue,
          );
          expect(AppIcons.skip.matchTextDirection, isTrue);

          // At 1 min idle -> -1 disabled, +1 enabled.
          for (var i = 0; i < 24; i++) {
            await h.service.nudge(-1);
          }
          await tester.pump();
          await tester.pump();
          expect(findCountdown('01:00'), findsOneWidget);
          expect(
            tester
                .getSemantics(find.byKey(kFocusMinusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );
          expect(
            tester
                .getSemantics(find.byKey(kFocusPlusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isTrue,
          );

          // Running 3-minute focus: -1 enabled at 2:05 left, becomes disabled at 1:55 left purely from tick.
          await cubit.nudge(1); // 2 min
          await cubit.nudge(1); // 3 min
          await cubit.start();
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .getSemantics(find.byKey(kFocusResetKey))
                .flagsCollection
                .isEnabled,
            Tristate.isTrue,
          );

          h.clock.advance(const Duration(seconds: 55)); // 2:05 left
          await tester.pump(const Duration(seconds: 55));
          expect(findCountdown('02:05'), findsOneWidget);
          expect(
            tester
                .getSemantics(find.byKey(kFocusMinusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isTrue,
          );

          h.clock.advance(
            const Duration(seconds: 10),
          ); // 1:55 left (no new state!)
          await tester.pump(const Duration(seconds: 10));
          expect(findCountdown('01:55'), findsOneWidget);
          expect(
            tester
                .getSemantics(find.byKey(kFocusMinusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );

          // Reset returns to full length idle (03:00), reset disabled again.
          await tester.tap(find.byKey(kFocusResetKey));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.status, FocusTimerStatus.idle);
          expect(findCountdown('03:00'), findsOneWidget);
          expect(
            tester
                .getSemantics(find.byKey(kFocusResetKey))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );

          // Skip focus -> short break idle -> skip break -> focus idle.
          await tester.tap(find.byKey(kFocusSkipKey));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.mode, FocusMode.shortBreak);
          expect(cubit.state.timer.status, FocusTimerStatus.idle);
          expect(findCountdown('05:00'), findsOneWidget);

          await tester.tap(find.byKey(kFocusSkipKey));
          await tester.pump();
          await tester.pump();
          expect(cubit.state.timer.mode, FocusMode.focus);
          expect(cubit.state.timer.status, FocusTimerStatus.idle);
          expect(findCountdown('03:00'), findsOneWidget);

          // At 180 min -> +1 disabled, -1 enabled.
          await h.service.selectPreset(FocusPreset.p50x10);
          for (var i = 0; i < 130; i++) {
            await h.service.nudge(1);
          }
          await tester.pump();
          await tester.pump();
          expect(findCountdown('3:00:00'), findsOneWidget);
          expect(
            tester
                .getSemantics(find.byKey(kFocusPlusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isFalse,
          );
          expect(
            tester
                .getSemantics(find.byKey(kFocusMinusMinuteKey))
                .flagsCollection
                .isEnabled,
            Tristate.isTrue,
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'at 00:00 due run and after failed save, -1, +1, reset, skip, modes, and presets are all disabled',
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
          await tester.tap(find.byKey(kFocusStartPauseKey));
          await tester.pump();
          await tester.pump();

          final blocked = Completer<AppResult<FocusCompletionOutcome>>();
          h.commit.blockedCommit = blocked;
          h.clock.advance(const Duration(minutes: 25));
          await tester.pump(const Duration(minutes: 25));
          expect(findCountdown('00:00'), findsOneWidget);

          final allControlKeys = [
            kFocusModeFocusKey,
            kFocusModeShortBreakKey,
            kFocusModeLongBreakKey,
            kFocusMinusMinuteKey,
            kFocusPlusMinuteKey,
            kFocusResetKey,
            kFocusSkipKey,
            kFocusPreset25Key,
            kFocusPreset50Key,
            kFocusPresetCustomKey,
          ];
          for (final key in allControlKeys) {
            expect(
              tester.getSemantics(find.byKey(key)).flagsCollection.isEnabled,
              Tristate.isFalse,
              reason: '$key should be disabled at 00:00',
            );
          }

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

          for (final key in allControlKeys) {
            expect(
              tester.getSemantics(find.byKey(key)).flagsCollection.isEnabled,
              Tristate.isFalse,
              reason: '$key should be disabled after saveFailed',
            );
          }
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets('screen reader labels and labelled radio groups in AR & EN', (
      tester,
    ) async {
      for (final (locale, expected) in [
        (
          const Locale('ar'),
          (
            modeGroup: 'نوع الجلسة',
            presetGroup: 'الإعداد المسبق',
            minus: 'إنقاص دقيقة',
            plus: 'إضافة دقيقة',
            reset: 'إعادة',
            skip: 'تخطّي',
          ),
        ),
        (
          const Locale('en'),
          (
            modeGroup: 'Timer mode',
            presetGroup: 'Preset',
            minus: 'Subtract one minute',
            plus: 'Add one minute',
            reset: 'Reset',
            skip: 'Skip',
          ),
        ),
      ]) {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        final semantics = tester.ensureSemantics();
        try {
          await h.pumpScreen(tester, cubit, locale: locale);

          final modeGroupNode = tester.getSemantics(
            find.byKey(kFocusModeSelectorKey),
          );
          expect(modeGroupNode.label, expected.modeGroup);
          expect(modeGroupNode.role, SemanticsRole.radioGroup);

          for (final key in [
            kFocusModeFocusKey,
            kFocusModeShortBreakKey,
            kFocusModeLongBreakKey,
          ]) {
            final node = tester.getSemantics(find.byKey(key));
            expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          }

          final presetGroupNode = tester.getSemantics(
            find.bySemanticsLabel(expected.presetGroup),
          );
          expect(presetGroupNode.role, SemanticsRole.radioGroup);
          for (final key in [
            kFocusPreset25Key,
            kFocusPreset50Key,
            kFocusPresetCustomKey,
          ]) {
            final node = tester.getSemantics(find.byKey(key));
            expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          }

          expect(
            tester.getSemantics(find.byKey(kFocusMinusMinuteKey)).label,
            expected.minus,
          );
          expect(
            tester.getSemantics(find.byKey(kFocusPlusMinuteKey)).label,
            expected.plus,
          );
          expect(
            tester.getSemantics(find.byKey(kFocusResetKey)).label,
            expected.reset,
          );
          expect(
            tester.getSemantics(find.byKey(kFocusSkipKey)).label,
            expected.skip,
          );
        } finally {
          semantics.dispose();
          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      }
    });

    testWidgets(
      '180-minute focus shows 3:00:00 and all controls fit at 320 px with 200% text in AR & EN with vertical modes, full-width primary, and no overflow',
      (tester) async {
        final maxTimer = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 180,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 180),
          sessionId: null,
        );

        for (final locale in const [Locale('ar'), Locale('en')]) {
          final h = _FocusHarness();
          await h.store.save(
            FocusTimerSnapshot(owner: 'owner-a', timer: maxTimer),
          );
          await h.signIn(tester);
          final cubit = h.createCubit();
          await h.pumpScreen(
            tester,
            cubit,
            locale: locale,
            size: const Size(320, 900),
            textScale: 2.0,
          );

          expect(findCountdown('3:00:00'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Mode selector stacks vertically at 320 px 200% text.
          final focusTop = tester.getTopLeft(find.byKey(kFocusModeFocusKey)).dy;
          final shortTop = tester
              .getTopLeft(find.byKey(kFocusModeShortBreakKey))
              .dy;
          final longTop = tester
              .getTopLeft(find.byKey(kFocusModeLongBreakKey))
              .dy;
          expect(shortTop, greaterThan(focusTop));
          expect(longTop, greaterThan(shortTop));

          // Primary button takes full card inner width (246 px) above -1/+1.
          final primaryRect = tester.getRect(find.byKey(kFocusStartPauseKey));
          expect(primaryRect.width, 246.0);
          expect(
            tester.getTopLeft(find.byKey(kFocusMinusMinuteKey)).dy,
            greaterThanOrEqualTo(primaryRect.bottom),
          );
          expect(
            tester.getTopLeft(find.byKey(kFocusPlusMinuteKey)).dy,
            greaterThanOrEqualTo(primaryRect.bottom),
          );

          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      },
    );

    Future<void> loadProjectFont(WidgetTester tester) async {
      await tester.runAsync(() async {
        final loader = FontLoader(kProjectFontFamily)
          ..addFont(
            rootBundle.load(
              'assets/fonts/thmanyah_sans/thmanyahsans-Regular.otf',
            ),
          )
          ..addFont(
            rootBundle.load(
              'assets/fonts/thmanyah_sans/thmanyahsans-Medium.otf',
            ),
          )
          ..addFont(
            rootBundle.load('assets/fonts/thmanyah_sans/thmanyahsans-Bold.otf'),
          );
        await loader.load();
      });
    }

    testWidgets(
      'reset, skip, and sound share one line at 390 px with 100% text in AR & EN',
      (tester) async {
        await loadProjectFont(tester);

        for (final locale in const [Locale('ar'), Locale('en')]) {
          final h = _FocusHarness();
          await h.signIn(tester);
          final cubit = h.createCubit();
          await h.pumpScreen(tester, cubit, locale: locale);

          final resetRect = tester.getRect(find.byKey(kFocusResetKey));
          final skipRect = tester.getRect(find.byKey(kFocusSkipKey));
          final chimeRect = tester.getRect(find.byKey(kFocusChimeToggleKey));

          expect(resetRect.height, 48.0);
          expect(skipRect.height, 48.0);
          expect(chimeRect.height, 48.0);
          expect(skipRect.top, resetRect.top);
          expect(chimeRect.top, resetRect.top);
          expect(tester.takeException(), isNull);

          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets('Arabic mode labels fit on one line at 390 px with 100% text', (
      tester,
    ) async {
      await loadProjectFont(tester);

      final h = _FocusHarness();
      await h.signIn(tester);
      final cubit = h.createCubit();
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(h.dispose());
      });

      await h.pumpScreen(tester, cubit);

      for (final key in [
        kFocusModeFocusKey,
        kFocusModeShortBreakKey,
        kFocusModeLongBreakKey,
      ]) {
        final textFinder = find.descendant(
          of: find.byKey(key),
          matching: find.byType(Text),
        );
        final textWidget = tester.widget<Text>(textFinder);
        final style = textWidget.style!;
        final paragraph = tester.renderObject<RenderParagraph>(textFinder);
        final singleLineEstimate = style.fontSize! * (style.height ?? 1.3);
        expect(
          paragraph.size.height,
          lessThan(singleLineEstimate * 1.5),
          reason: 'Expected ${textWidget.data} ($key) to fit on one line',
        );
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('T063: FocusScreen statistics, history, empty state, and layout', () {
    FocusHistoryEntry makeEntry({
      required String id,
      required DateTime completedAtUtc,
      required int offsetMinutes,
      int minutes = 25,
      int xp = 15,
      String? taskId,
      String? taskTitle,
    }) {
      return FocusHistoryEntry(
        session: FocusSession(
          accountId: 'owner-a',
          sessionId: id,
          durationMinutes: minutes,
          taskId: taskId,
          taskTitle: taskTitle,
          completedAtUtc: completedAtUtc,
          localDate: FocusSession.localDateFor(completedAtUtc, offsetMinutes),
          localOffsetMinutes: offsetMinutes,
        ),
        xp: xp,
      );
    }

    testWidgets(
      'shows three totals in Latin digits and stacks into value/label rows below 520 px at 200% text',
      (tester) async {
        final h = _FocusHarness();
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit, size: const Size(600, 900));
        repo.emitTotals(const FocusTotals(sessions: 24, minutes: 960, xp: 540));
        repo.emitHistory([
          makeEntry(
            id: 's1',
            completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
            offsetMinutes: 120,
          ),
        ]);
        await tester.pump();
        await tester.pump();

        final semantics = tester.ensureSemantics();
        try {
          final statsFinder = find.byKey(kFocusStatsKey);
          expect(statsFinder, findsOneWidget);
          expect(tester.getSemantics(statsFinder).label, 'الإجمالي');

          expect(
            find.descendant(of: statsFinder, matching: find.text('24')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: statsFinder, matching: find.text('جلسة')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: statsFinder, matching: find.text('960')),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: statsFinder,
              matching: find.text('دقيقة تركيز'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(of: statsFinder, matching: find.text('540')),
            findsOneWidget,
          );
          expect(
            find.descendant(of: statsFinder, matching: find.text('نقطة تركيز')),
            findsOneWidget,
          );

          final colors = AppColors.forWorld(AppWorld.achieve);
          final valueText = tester.widget<Text>(
            find.descendant(of: statsFinder, matching: find.text('24')),
          );
          expect(valueText.style!.fontSize, 24.0);
          expect(valueText.style!.fontWeight, FontWeight.w700);
          expect(valueText.style!.color, colors.accentText);

          // At 600 px 100%, the 3 tiles sit side by side.
          final sRect = tester.getRect(find.text('جلسة'));
          final mRect = tester.getRect(find.text('دقيقة تركيز'));
          final xRect = tester.getRect(find.text('نقطة تركيز'));
          expect(mRect.top, sRect.top);
          expect(xRect.top, sRect.top);
        } finally {
          semantics.dispose();
        }

        // At 390 px 200% text (< 520 px), the 3 tiles stack vertically with
        // value and label on one row.
        await h.pumpScreen(
          tester,
          cubit,
          size: const Size(390, 900),
          textScale: 2.0,
        );
        await tester.pump();

        final val24 = tester.getRect(find.text('24'));
        final lblSessions = tester.getRect(find.text('جلسة'));
        final val960 = tester.getRect(find.text('960'));
        final val540 = tester.getRect(find.text('540'));
        expect(val960.top, greaterThan(val24.bottom));
        expect(val540.top, greaterThan(val960.bottom));
        expect((val24.top - lblSessions.top).abs(), lessThan(20.0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'history renders rows newest first with duration, task or placeholder, stored local date/offset time, XP colors, single semantics node, and no edit/delete',
      (tester) async {
        // Clock is 2026-12-01 09:00 UTC (+120 -> today is 2026-12-01).
        final h = _FocusHarness(t0: DateTime.utc(2026, 12, 1, 9));
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        final entries = [
          // Today with task and +15 XP (15:50 UTC +120 -> 17:50).
          makeEntry(
            id: 's-today',
            completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
            offsetMinutes: 120,
            taskId: 't-1',
            taskTitle: 'مراجعة عرض المشروع قبل الاجتماع',
          ),
          // Yesterday with negative offset (-300: 2026-12-01 02:40 UTC -> 2026-11-30 21:40) and 0 XP.
          makeEntry(
            id: 's-yday',
            completedAtUtc: DateTime.utc(2026, 12, 1, 2, 40),
            offsetMinutes: -300,
            minutes: 50,
            xp: 0,
          ),
          // Same year date (2026-11-17 18:10 at +120).
          makeEntry(
            id: 's-nov',
            completedAtUtc: DateTime.utc(2026, 11, 17, 16, 10),
            offsetMinutes: 120,
          ),
          // Different year date (2025-11-17 18:10 at +120).
          makeEntry(
            id: 's-2025',
            completedAtUtc: DateTime.utc(2025, 11, 17, 16, 10),
            offsetMinutes: 120,
          ),
        ];

        await h.pumpScreen(tester, cubit, size: const Size(450, 900));
        repo.emitTotals(const FocusTotals(sessions: 4, minutes: 125, xp: 45));
        repo.emitHistory(entries);
        await tester.pump();
        await tester.pump();

        final semantics = tester.ensureSemantics();
        try {
          final historyFinder = find.byKey(kFocusHistoryListKey);
          expect(historyFinder, findsOneWidget);
          expect(
            find.descendant(
              of: historyFinder,
              matching: find.text('الجلسات المكتملة'),
            ),
            findsOneWidget,
          );

          final rowFinders = find.descendant(
            of: historyFinder,
            matching: find.byType(FocusHistoryRow),
          );
          expect(rowFinders, findsNWidgets(4));

          // Ordered newest first top to bottom.
          final tops = [
            for (var i = 0; i < 4; i++) tester.getTopLeft(rowFinders.at(i)).dy,
          ];
          expect(tops[0], lessThan(tops[1]));
          expect(tops[1], lessThan(tops[2]));
          expect(tops[2], lessThan(tops[3]));

          // Row contents.
          expect(find.text('25 دقيقة'), findsNWidgets(3));
          expect(find.text('50 دقيقة'), findsOneWidget);
          expect(find.text('مراجعة عرض المشروع قبل الاجتماع'), findsOneWidget);
          expect(
            find.descendant(
              of: historyFinder,
              matching: find.text('بدون مهمة'),
            ),
            findsNWidgets(3),
          );
          expect(find.text('اليوم · 17:50'), findsOneWidget);
          expect(find.text('أمس · 21:40'), findsOneWidget);
          expect(find.text('17 نوفمبر · 18:10'), findsOneWidget);
          expect(find.text('17 نوفمبر 2025 · 18:10'), findsOneWidget);
          expect(find.text('\u2066+15\u2069 نقطة'), findsNWidgets(3));
          expect(find.text('\u2066+0\u2069 نقطة'), findsOneWidget);

          // Colors: task secondary vs muted, XP accentText vs textSecondary.
          final colors = AppColors.forWorld(AppWorld.achieve);
          expect(
            tester
                .widget<Text>(find.text('مراجعة عرض المشروع قبل الاجتماع'))
                .maxLines,
            1,
          );
          expect(
            tester
                .widget<Text>(find.text('مراجعة عرض المشروع قبل الاجتماع'))
                .overflow,
            TextOverflow.ellipsis,
          );
          expect(
            tester
                .widget<Text>(find.text('مراجعة عرض المشروع قبل الاجتماع'))
                .style!
                .color,
            colors.textSecondary,
          );
          expect(
            tester
                .widget<Text>(
                  find
                      .descendant(
                        of: historyFinder,
                        matching: find.text('بدون مهمة'),
                      )
                      .first,
                )
                .style!
                .color,
            colors.textMuted,
          );
          expect(
            tester
                .widget<Text>(find.text('\u2066+15\u2069 نقطة').first)
                .style!
                .color,
            colors.accentText,
          );
          expect(
            tester.widget<Text>(find.text('\u2066+0\u2069 نقطة')).style!.color,
            colors.textSecondary,
          );

          // Single screen-reader node per row with no tap action.
          final firstRowSem = tester.getSemantics(rowFinders.first);
          expect(firstRowSem.label, contains('25 دقيقة'));
          expect(
            firstRowSem.label,
            contains('مراجعة عرض المشروع قبل الاجتماع'),
          );
          expect(firstRowSem.label, contains('اليوم · 17:50'));
          expect(firstRowSem.label, contains('15'));
          expect(
            firstRowSem.getSemanticsData().hasAction(SemanticsAction.tap),
            isFalse,
          );

          // No edit or delete actions anywhere in history (FR-012).
          expect(
            find.descendant(
              of: historyFinder,
              matching: find.byIcon(AppIcons.edit),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: historyFinder,
              matching: find.byIcon(AppIcons.delete),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: historyFinder,
              matching: find.byIcon(AppIcons.menu),
            ),
            findsNothing,
          );
        } finally {
          semantics.dispose();
        }

        // At 390 px 200% text (< 400 px), row hides icon tile and moves points under "when".
        await h.pumpScreen(
          tester,
          cubit,
          size: const Size(390, 900),
          textScale: 2.0,
        );
        await tester.pump();

        final firstRow = find
            .descendant(
              of: find.byKey(kFocusHistoryListKey),
              matching: find.byType(FocusHistoryRow),
            )
            .first;
        expect(
          find.descendant(
            of: firstRow,
            matching: find.byIcon(AppIcons.focusTimer),
          ),
          findsNothing,
        );
        final whenRect = tester.getRect(find.text('اليوم · 17:50'));
        final ptsRect = tester.getRect(
          find.descendant(
            of: firstRow,
            matching: find.text('\u2066+15\u2069 نقطة'),
          ),
        );
        expect(ptsRect.top, greaterThanOrEqualTo(whenRect.bottom));
        final wrappedTask = tester.widget<Text>(
          find.text('مراجعة عرض المشروع قبل الاجتماع'),
        );
        expect(wrappedTask.maxLines, isNull);
        expect(wrappedTask.overflow, TextOverflow.visible);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'English locale renders stats, history rows, loading-more, error, and empty strings cleanly',
      (tester) async {
        final h = _FocusHarness(t0: DateTime.utc(2026, 12, 1, 9));
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        final entries = [
          makeEntry(
            id: 's-1',
            completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
            offsetMinutes: 120,
            taskId: 't-1',
            taskTitle: 'Review deck',
          ),
          makeEntry(
            id: 's-2',
            completedAtUtc: DateTime.utc(2026, 11, 30, 19, 40),
            offsetMinutes: 120,
            minutes: 50,
            xp: 0,
          ),
          makeEntry(
            id: 's-3',
            completedAtUtc: DateTime.utc(2026, 11, 17, 16, 10),
            offsetMinutes: 120,
          ),
          makeEntry(
            id: 's-4',
            completedAtUtc: DateTime.utc(2025, 11, 17, 16, 10),
            offsetMinutes: 120,
          ),
        ];

        await h.pumpScreen(
          tester,
          cubit,
          locale: const Locale('en'),
          size: const Size(450, 900),
        );
        repo.emitTotals(const FocusTotals(sessions: 4, minutes: 125, xp: 45));
        repo.emitHistory(entries);
        await tester.pump();
        await tester.pump();

        final semantics = tester.ensureSemantics();
        try {
          expect(
            tester.getSemantics(find.byKey(kFocusStatsKey)).label,
            'All time',
          );
        } finally {
          semantics.dispose();
        }
        expect(find.text('sessions'), findsOneWidget);
        expect(find.text('focus minutes'), findsOneWidget);
        expect(find.text('Focus points'), findsOneWidget);
        expect(find.text('Completed sessions'), findsOneWidget);
        expect(find.text('25 min'), findsNWidgets(3));
        expect(find.text('50 min'), findsOneWidget);
        expect(find.text('Review deck'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(kFocusHistoryListKey),
            matching: find.text('No task'),
          ),
          findsNWidgets(3),
        );
        expect(find.text('Today · 17:50'), findsOneWidget);
        expect(find.text('Yesterday · 21:40'), findsOneWidget);
        expect(find.text('17 November · 18:10'), findsOneWidget);
        expect(find.text('17 November 2025 · 18:10'), findsOneWidget);
        expect(find.text('+15 points'), findsNWidgets(3));
        expect(find.text('+0 points'), findsOneWidget);

        // Error strings in EN.
        repo.emitHistoryError(StateError('fail'));
        await tester.pump();
        await tester.pump();
        expect(find.text('Could not load your sessions'), findsOneWidget);
        expect(
          find.text(
            'The timer still works. Check your connection and try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('Try again'), findsOneWidget);

        // Retry -> empty state strings in EN.
        await tester.ensureVisible(find.text('Try again'));
        await tester.tap(find.text('Try again'));
        await tester.pump();
        repo.emitTotals(FocusTotals.zero);
        repo.emitHistory(const []);
        await tester.pump();
        await tester.pump();

        expect(
          find.text('The focus sessions you finish will show up here.'),
          findsOneWidget,
        );
        expect(find.text('Start a focus session'), findsOneWidget);
      },
    );

    testWidgets(
      'scrolling near end loads next history page and shows loading-more row while pending',
      (tester) async {
        final h = _FocusHarness();
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        final firstPage = [
          for (var i = 50; i >= 1; i--)
            makeEntry(
              id: 's-${i.toString().padLeft(3, '0')}',
              completedAtUtc: DateTime.utc(2026, 12, 1, 1, i),
              offsetMinutes: 120,
              taskId: 't-$i',
              taskTitle: 'Task $i',
            ),
        ];

        final pageCompleter = Completer<AppResult<List<FocusHistoryEntry>>>();
        repo.onHistoryPage = (_, _, _) => pageCompleter.future;

        await h.pumpScreen(tester, cubit);
        repo.emitTotals(
          const FocusTotals(sessions: 55, minutes: 1375, xp: 825),
        );
        repo.emitHistory(firstPage);
        await tester.pump();
        await tester.pump();

        expect(cubit.state.hasMoreHistory, isTrue);
        expect(repo.pageRequests, isEmpty);

        // Scroll to the bottom of the page.
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
        await tester.pump();

        expect(repo.pageRequests, hasLength(1));
        expect(find.text('جارٍ تحميل المزيد'), findsOneWidget);

        // Complete the page -> new entries appear, loading row disappears.
        pageCompleter.complete(
          AppResult.success([
            makeEntry(
              id: 's-000',
              completedAtUtc: DateTime.utc(2026, 11, 30, 20),
              offsetMinutes: 120,
              taskId: 't-older',
              taskTitle: 'Older session task',
            ),
          ]),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('جارٍ تحميل المزيد'), findsNothing);
        expect(find.text('Older session task'), findsOneWidget);
      },
    );

    testWidgets(
      'empty state replaces stats and history and its CTA starts focus',
      (tester) async {
        final h = _FocusHarness();
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);
        repo.emitTotals(FocusTotals.zero);
        repo.emitHistory(const []);
        await tester.pump();
        await tester.pump();

        expect(find.byKey(kFocusEmptyStateKey), findsOneWidget);
        expect(find.byKey(kFocusStatsKey), findsNothing);
        expect(find.byKey(kFocusHistoryListKey), findsNothing);
        expect(find.byType(AppEmptyState), findsOneWidget);
        expect(find.byType(AppWorldScene), findsOneWidget);
        expect(
          tester.getSize(find.byType(AppWorldScene)),
          const Size(240, 160),
        );
        expect(
          find.text('ستظهر هنا جلسات التركيز التي تكملها.'),
          findsOneWidget,
        );
        expect(find.byKey(kFocusEmptyStartKey), findsOneWidget);
        expect(find.text('ابدأ جلسة تركيز'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(kFocusEmptyStartKey)).height,
          greaterThanOrEqualTo(52.0),
        );

        // Switch to short break first, then tap empty CTA -> switches to focus & starts.
        await cubit.selectMode(FocusMode.shortBreak);
        await tester.pump();
        await tester.pump();

        await tester.ensureVisible(find.byKey(kFocusEmptyStartKey));
        await tester.tap(find.byKey(kFocusEmptyStartKey));
        await tester.pump();
        await tester.pump();

        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        await cubit.pause();
        await tester.pump();
      },
    );

    testWidgets(
      'history loading shows skeleton without empty flash, error card retries, and timer stays usable in both',
      (tester) async {
        final h = _FocusHarness();
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);

        // Loading state: no empty state, no stats, no history card, timer works.
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        expect(find.byKey(kFocusEmptyStateKey), findsNothing);
        expect(find.byKey(kFocusStatsKey), findsNothing);
        expect(find.byKey(kFocusHistoryListKey), findsNothing);
        expect(find.byKey(kFocusStartPauseKey), findsOneWidget);

        // Timer card stays usable while history is loading.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.paused);

        // History stream fails -> shows error card with cloud-off & retry, timer still usable.
        repo.emitHistoryError(StateError('db read failed'));
        await tester.pump();
        await tester.pump();

        expect(find.text('تعذّر تحميل جلساتك'), findsOneWidget);
        expect(
          find.text('المؤقت يعمل كالمعتاد. تحقق من الاتصال ثم حاول مرة أخرى.'),
          findsOneWidget,
        );
        expect(find.byIcon(AppIcons.offline), findsOneWidget);
        expect(find.text('حاول مرة أخرى'), findsOneWidget);
        expect(find.byKey(kFocusEmptyStateKey), findsNothing);

        // Timer still usable during history error.
        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.running);

        // Retry history -> returns to loading skeleton, then resolves to empty state.
        await tester.ensureVisible(find.text('حاول مرة أخرى'));
        await tester.tap(find.text('حاول مرة أخرى'));
        await tester.pump();
        expect(cubit.state.historyStatus, FocusLoadStatus.loading);
        expect(find.text('تعذّر تحميل جلساتك'), findsNothing);

        repo.emitTotals(FocusTotals.zero);
        repo.emitHistory(const []);
        await tester.pump();
        await tester.pump();
        expect(find.byKey(kFocusEmptyStateKey), findsOneWidget);

        await cubit.pause();
        await tester.pump();
      },
    );

    testWidgets(
      'uses one column at 390 px and two columns (460 px start column) at 1024 px in AR & EN',
      (tester) async {
        final h = _FocusHarness();
        final repo = _FakeSessionRepository();
        await h.signIn(tester);
        final cubit = h.createCubit(sessions: repo);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        });

        final entry = makeEntry(
          id: 's-1',
          completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
          offsetMinutes: 120,
          taskId: 't-1',
          taskTitle: 'Task',
        );

        // 1) Phone 390 px: single column, 16 px apart.
        await h.pumpScreen(tester, cubit, size: const Size(390, 900));
        repo.emitTotals(const FocusTotals(sessions: 1, minutes: 25, xp: 15));
        repo.emitHistory([entry]);
        await tester.pump();
        await tester.pump();

        final timerPhone = tester.getRect(find.byType(FocusTimerCard));
        final statsPhone = tester.getRect(find.byKey(kFocusStatsKey));
        final historyPhone = tester.getRect(find.byKey(kFocusHistoryListKey));
        expect(statsPhone.top, greaterThan(timerPhone.bottom));
        expect(historyPhone.top - statsPhone.bottom, closeTo(16.0, 0.5));

        // 2) Desktop 1024 px AR (RTL): timer column (460 px) on the RIGHT, stats/history on the LEFT, 24 px gap.
        await h.pumpScreen(tester, cubit, size: const Size(1024, 900));
        await tester.pump();

        final timerRtl = tester.getRect(find.byType(FocusTimerCard));
        final statsRtl = tester.getRect(find.byKey(kFocusStatsKey));
        final historyRtl = tester.getRect(find.byKey(kFocusHistoryListKey));
        expect(timerRtl.width, closeTo(460.0, 0.5));
        expect(timerRtl.top, closeTo(statsRtl.top, 0.5));
        expect(timerRtl.left - statsRtl.right, closeTo(24.0, 0.5));
        expect(historyRtl.top - statsRtl.bottom, closeTo(24.0, 0.5));

        // 3) Desktop 1024 px EN (LTR): timer column (460 px) on the LEFT, stats/history on the RIGHT, 24 px gap.
        await h.pumpScreen(
          tester,
          cubit,
          locale: const Locale('en'),
          size: const Size(1024, 900),
        );
        await tester.pump();

        final timerLtr = tester.getRect(find.byType(FocusTimerCard));
        final statsLtr = tester.getRect(find.byKey(kFocusStatsKey));
        expect(timerLtr.width, closeTo(460.0, 0.5));
        expect(timerLtr.top, closeTo(statsLtr.top, 0.5));
        expect(statsLtr.left - timerLtr.right, closeTo(24.0, 0.5));
      },
    );

    testWidgets(
      'SC-005: AR & EN at 1440 px show stats and history beside the timer with no overflow',
      (tester) async {
        for (final locale in const [Locale('ar'), Locale('en')]) {
          final h = _FocusHarness();
          final repo = _FakeSessionRepository();
          await h.signIn(tester);
          final cubit = h.createCubit(sessions: repo);
          await h.pumpScreen(
            tester,
            cubit,
            locale: locale,
            size: const Size(1440, 900),
          );
          repo.emitTotals(const FocusTotals(sessions: 2, minutes: 75, xp: 30));
          repo.emitHistory([
            makeEntry(
              id: 's-1',
              completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
              offsetMinutes: 120,
              minutes: 50,
              xp: 30,
              taskId: 't-1',
              taskTitle: 'A linked task title',
            ),
            makeEntry(
              id: 's-2',
              completedAtUtc: DateTime.utc(2026, 11, 17, 16, 10),
              offsetMinutes: 120,
              xp: 0,
            ),
          ]);
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);

          final timer = tester.getRect(find.byType(FocusTimerCard));
          final stats = tester.getRect(find.byKey(kFocusStatsKey));
          final history = tester.getRect(find.byKey(kFocusHistoryListKey));
          expect(timer.width, closeTo(460.0, 0.5));
          expect(timer.top, closeTo(stats.top, 0.5));
          expect(history.top - stats.bottom, closeTo(24.0, 0.5));
          expect(history.right, lessThanOrEqualTo(1440.01));
          expect(history.left, greaterThanOrEqualTo(-0.01));

          await tester.pumpWidget(const SizedBox.shrink());
          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets(
      'AR & EN at 320 px wide with 200% text have no overflow in ready history, loading-more, error, and empty states',
      (tester) async {
        final entries = [
          makeEntry(
            id: 's-1',
            completedAtUtc: DateTime.utc(2026, 12, 1, 15, 50),
            offsetMinutes: 120,
            minutes: 50,
            xp: 30,
            taskId: 't-1',
            taskTitle:
                'A very long linked task title that wraps cleanly at 320 px and 200% text scaling',
          ),
          makeEntry(
            id: 's-2',
            completedAtUtc: DateTime.utc(2026, 11, 17, 16, 10),
            offsetMinutes: 120,
            xp: 0,
          ),
        ];

        for (final locale in const [Locale('ar'), Locale('en')]) {
          // 1) Populated history + totals + loadingMoreHistory.
          final h = _FocusHarness();
          final repo = _FakeSessionRepository();
          final moreCompleter = Completer<AppResult<List<FocusHistoryEntry>>>();
          repo.onHistoryPage = (_, _, _) => moreCompleter.future;
          await h.signIn(tester);
          final cubit = h.createCubit(sessions: repo);
          await h.pumpScreen(
            tester,
            cubit,
            locale: locale,
            size: const Size(320, 900),
            textScale: 2.0,
          );
          repo.emitTotals(
            const FocusTotals(sessions: 50, minutes: 1250, xp: 750),
          );
          repo.emitHistory([
            ...entries,
            for (var i = 3; i <= 50; i++)
              makeEntry(
                id: 's-$i',
                completedAtUtc: DateTime.utc(2026, 11, 1, 10, i),
                offsetMinutes: 120,
              ),
          ]);
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);

          unawaited(cubit.loadMoreHistory());
          await tester.pump();
          expect(tester.takeException(), isNull);
          moreCompleter.complete(const AppResult.success([]));
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);

          // 2) Error state.
          repo.emitHistoryError(StateError('fail'));
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);

          // 3) Empty state.
          unawaited(cubit.retryHistory());
          await tester.pump();
          await tester.pump();
          repo.emitTotals(FocusTotals.zero);
          repo.emitHistory(const []);
          await tester.pump();
          await tester.pump();
          expect(tester.takeException(), isNull);

          unawaited(cubit.close());
          unawaited(repo.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets(
      'T073 floating timer switch sits after task field, defaults off, saves, survives restart, and fits at 320 px 200%',
      (tester) async {
        final h = _FocusHarness();
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);

        final switchFinder = find.byKey(kFocusFloatingSwitchKey);
        expect(switchFinder, findsOneWidget);
        expect(tester.widget<Switch>(switchFinder).value, isFalse);

        // Sits after the task field in the settings section.
        final taskFieldBottom = tester
            .getBottomLeft(find.byKey(kFocusTaskFieldKey))
            .dy;
        final switchTop = tester.getTopLeft(switchFinder).dy;
        expect(switchTop, greaterThanOrEqualTo(taskFieldBottom));

        // Approved Arabic copy + min height 56.
        expect(find.text('عرض المؤقت فوق الصفحات'), findsOneWidget);
        expect(
          find.text('يبقى مؤقت صغير ظاهرًا في زاوية الصفحة أثناء الجلسة.'),
          findsOneWidget,
        );
        expect(
          tester.getSize(find.byKey(kFocusFloatingSwitchTileKey)).height,
          greaterThanOrEqualTo(56),
        );

        // Toggling updates cubit, service, and persists across restart.
        await tester.ensureVisible(switchFinder);
        await tester.tap(switchFinder);
        await tester.pump();
        await tester.pump();
        expect(cubit.state.floatingTimer, isTrue);
        expect(h.service.current.floatingTimer, isTrue);
        expect(
          h.prefs.saved[PreferenceFocusTimerStore.floatingTimerKey],
          'true',
        );

        // Simulate restart with a fresh harness sharing the saved preference.
        final hRestart = _FocusHarness();
        hRestart.prefs.saved.addAll(h.prefs.saved);
        await hRestart.signIn(tester);
        final cubitRestart = hRestart.createCubit();
        addTearDown(() {
          unawaited(cubitRestart.close());
          unawaited(hRestart.dispose());
        });

        await hRestart.pumpScreen(
          tester,
          cubitRestart,
          locale: const Locale('en'),
          size: const Size(320, 900),
          textScale: 2.0,
        );
        expect(tester.takeException(), isNull);
        expect(tester.widget<Switch>(switchFinder).value, isTrue);
        expect(find.text('Show the timer over pages'), findsOneWidget);
        expect(
          find.text('A small timer stays in the page corner during a session.'),
          findsOneWidget,
        );
      },
    );
  });
}
