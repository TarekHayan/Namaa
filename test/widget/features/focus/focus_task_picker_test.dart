import 'dart:async';
import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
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
import 'package:namma_project/app/widgets/app_sheets.dart';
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
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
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
  Completer<AppResult<FocusCompletionOutcome>>? blockedCommit;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    final blocked = blockedCommit;
    if (blocked != null) {
      blockedCommit = null;
      return blocked.future;
    }
    await _store.save(request.nextTimer);
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class _FakeChime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

class _FakeTasksPort implements FocusTasksPort {
  final StreamController<List<FocusTaskOption>> _controller =
      StreamController<List<FocusTaskOption>>.broadcast();
  List<FocusTaskOption> _latest = const [];
  final Map<String, FocusTaskOption> byId = {};

  void emit(List<FocusTaskOption> tasks) {
    _latest = tasks;
    for (final task in tasks) {
      byId[task.id] = task;
    }
    _controller.add(tasks);
  }

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) async* {
    yield _latest;
    yield* _controller.stream;
  }

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async => AppResult.success(byId[taskId]);

  Future<void> close() => _controller.close();
}

final class _FocusPickerHarness {
  _FocusPickerHarness({DateTime? t0})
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
        tasks: tasks,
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
  final _FakeTasksPort tasks = _FakeTasksPort();
  late final PreferenceFocusTimerStore store;
  late final _FakeCommitPort commit;
  late final FocusTimerService service;

  FocusCubit createCubit({
    String ownerId = 'owner-a',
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
    await tasks.close();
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

void main() {
  setUpAll(useLatinDigits);

  final taskTodayTimeUrgent = FocusTaskOption(
    id: 't1',
    title: 'إنهاء مراجعة المواصفات',
    scheduledDate: DateTime(2026, 12),
    scheduledTime: DateTime(2026, 12, 1, 10),
    doFirst: true,
  );
  final taskTodayPlain = FocusTaskOption(
    id: 't2',
    title: 'Write Focus unit tests',
    scheduledDate: DateTime(2026, 12),
    doFirst: false,
  );
  final taskTomorrow = FocusTaskOption(
    id: 't3',
    title: 'مكالمة الفريق',
    scheduledDate: DateTime(2026, 12, 2),
    doFirst: false,
  );
  final taskLaterUrgent = FocusTaskOption(
    id: 't4',
    title: 'Prepare sprint demo',
    scheduledDate: DateTime(2026, 12, 5),
    doFirst: true,
  );

  group('T056: Focus task field & picker', () {
    testWidgets(
      'field shows placeholder or linked title snapshot, opens bottom sheet at 390 px and 480 px dialog at 1024 px',
      (tester) async {
        final h = _FocusPickerHarness();
        h.tasks.emit([taskTodayTimeUrgent, taskTodayPlain]);
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        // Phone width 390 px -> bottom sheet with drag handle and 24 px top corners.
        await h.pumpScreen(tester, cubit);
        await tester.pump();

        expect(find.text('المهمة المرتبطة'), findsOneWidget);
        expect(find.byKey(kFocusTaskFieldKey), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(kFocusTaskFieldKey),
            matching: find.text('بدون مهمة'),
          ),
          findsOneWidget,
        );

        await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusTaskPickerKey), findsOneWidget);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(AppSheetHandle), findsOneWidget);

        final sheetPanel = tester.widget<AppSheetPanel>(
          find.ancestor(
            of: find.byKey(kFocusTaskPickerKey),
            matching: find.byType(AppSheetPanel),
          ),
        );
        expect(sheetPanel.fullyRounded, isFalse);

        // Height follows content up to at most 90% of screen height.
        expect(
          tester.getSize(find.byKey(kFocusTaskPickerKey)).height,
          lessThanOrEqualTo(844 * 0.9 + 0.01),
        );
        expect(
          tester.getSize(find.byKey(kFocusTaskPickerKey)).height,
          lessThan(600),
        );

        // Choose taskTodayTimeUrgent -> field updates & sheet closes.
        await tester.tap(find.text(taskTodayTimeUrgent.title));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusTaskPickerKey), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(kFocusTaskFieldKey),
            matching: find.text(taskTodayTimeUrgent.title),
          ),
          findsOneWidget,
        );

        // Wide width 1024 px -> 480 px dialog with 24 px corners, max 80% height.
        await h.pumpScreen(tester, cubit, size: const Size(1024, 768));
        await tester.pump();
        await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusTaskPickerKey), findsOneWidget);
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(AppSheetHandle), findsNothing);

        final dialogPanel = tester.widget<AppSheetPanel>(
          find.ancestor(
            of: find.byKey(kFocusTaskPickerKey),
            matching: find.byType(AppSheetPanel),
          ),
        );
        expect(dialogPanel.fullyRounded, isTrue);
        final panelSize = tester.getSize(
          find.ancestor(
            of: find.byKey(kFocusTaskPickerKey),
            matching: find.byType(AppSheetPanel),
          ),
        );
        expect(panelSize.width, 480);
        expect(panelSize.height, lessThanOrEqualTo(768 * 0.8 + 0.01));
      },
    );

    testWidgets(
      'lists no-task and open tasks with meta, updates live while open, and clears selection',
      (tester) async {
        final h = _FocusPickerHarness();
        h.tasks.emit([
          taskTodayTimeUrgent,
          taskTodayPlain,
          taskTomorrow,
          taskLaterUrgent,
        ]);
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        final semantics = tester.ensureSemantics();
        try {
          await h.pumpScreen(tester, cubit);
          await tester.pump();
          await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
          await tester.tap(find.byKey(kFocusTaskFieldKey));
          await tester.pumpAndSettle();

          expect(find.byKey(kFocusNoTaskOptionKey), findsOneWidget);
          expect(find.text('10:00 · افعل أولاً'), findsOneWidget);
          expect(find.text('اليوم'), findsOneWidget);
          expect(find.text('غدًا'), findsOneWidget);
          expect(find.textContaining('افعل أولاً'), findsNWidgets(2));

          // «بدون مهمة» is checked first while unlinked.
          final noTaskSem = tester.getSemantics(
            find.byKey(kFocusNoTaskOptionKey),
          );
          expect(noTaskSem.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          expect(noTaskSem.flagsCollection.isChecked, CheckedState.isTrue);

          // Live update while picker is open: a task completed elsewhere disappears.
          h.tasks.emit([taskTodayTimeUrgent, taskTomorrow]);
          await tester.pump();
          await tester.pump();
          expect(find.text(taskTodayPlain.title), findsNothing);
          expect(find.text(taskTomorrow.title), findsOneWidget);

          // Choosing a task links it; reopening shows it checked; choosing no-task clears.
          await tester.tap(find.text(taskTomorrow.title));
          await tester.pumpAndSettle();
          expect(cubit.state.timer.taskLink?.taskId, taskTomorrow.id);

          await tester.tap(find.byKey(kFocusTaskFieldKey));
          await tester.pumpAndSettle();
          expect(
            tester
                .getSemantics(find.byKey(kFocusNoTaskOptionKey))
                .flagsCollection
                .isChecked,
            CheckedState.isFalse,
          );
          await tester.tap(find.byKey(kFocusNoTaskOptionKey));
          await tester.pumpAndSettle();
          expect(cubit.state.timer.taskLink, isNull);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'empty state shows no-task row, icon tile, title, and hint in AR & EN',
      (tester) async {
        for (final (locale, emptyTitle, hint) in [
          (
            const Locale('ar'),
            'لا مهام مفتوحة',
            'أضف مهمة من «المهام» وستظهر هنا لتربطها بجلسة التركيز.',
          ),
          (
            const Locale('en'),
            'No open tasks',
            'Add a task in Tasks and it will show up here to link to a focus session.',
          ),
        ]) {
          final h = _FocusPickerHarness();
          h.tasks.emit(const []);
          await h.signIn(tester);
          final cubit = h.createCubit();

          await h.pumpScreen(tester, cubit, locale: locale);
          await tester.pump();
          await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
          await tester.tap(find.byKey(kFocusTaskFieldKey));
          await tester.pumpAndSettle();

          expect(find.byKey(kFocusNoTaskOptionKey), findsOneWidget);
          expect(find.text(emptyTitle), findsOneWidget);
          expect(find.text(hint), findsOneWidget);

          final colors = AppColors.forWorld(AppWorld.achieve);
          final emptyTile = tester.widget<Container>(
            find
                .ancestor(
                  of: find.descendant(
                    of: find.byKey(kFocusTaskPickerKey),
                    matching: find.byIcon(AppIcons.tasks),
                  ),
                  matching: find.byType(Container),
                )
                .first,
          );
          final tileBox = emptyTile.decoration! as BoxDecoration;
          expect(tileBox.color, colors.accentSoft);
          expect(tileBox.borderRadius, AppRadii.mdLgAll);

          await tester.tap(
            find.byTooltip(locale.languageCode == 'ar' ? 'إغلاق' : 'Close'),
          );
          await tester.pumpAndSettle();
          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets(
      'Escape, close button, and device back close picker without changing link and return focus to task field',
      (tester) async {
        final h = _FocusPickerHarness();
        h.tasks.emit([taskTodayTimeUrgent, taskTodayPlain]);
        await h.signIn(tester);
        final cubit = h.createCubit();
        await cubit.linkTask(taskTodayTimeUrgent);
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);
        await tester.pump();
        await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));

        bool focusInsideTaskField() {
          final primary = FocusManager.instance.primaryFocus;
          final ctx = primary?.context;
          if (ctx == null) return false;
          final fieldElement = find.byKey(kFocusTaskFieldKey).evaluate().first;
          if (identical(ctx, fieldElement)) return true;
          var inside = false;
          ctx.visitAncestorElements((ancestor) {
            if (identical(ancestor, fieldElement)) {
              inside = true;
              return false;
            }
            return true;
          });
          return inside;
        }

        // 1) Escape closes without change and returns focus.
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusTaskPickerKey), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusTaskPickerKey), findsNothing);
        expect(cubit.state.timer.taskLink?.taskId, taskTodayTimeUrgent.id);
        expect(focusInsideTaskField(), isTrue);

        // 2) Close button closes without change and returns focus.
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('إغلاق'));
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusTaskPickerKey), findsNothing);
        expect(cubit.state.timer.taskLink?.taskId, taskTodayTimeUrgent.id);
        expect(focusInsideTaskField(), isTrue);

        // 3) Device back (Navigator.maybePop) closes picker first without change.
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byKey(kFocusTaskPickerKey), findsNothing);
        expect(cubit.state.timer.taskLink?.taskId, taskTodayTimeUrgent.id);
        expect(focusInsideTaskField(), isTrue);
      },
    );

    testWidgets(
      'linked title under timer appears only in focus running/paused/due, stays on one line, and uses title Bidi direction',
      (tester) async {
        final h = _FocusPickerHarness();
        h.tasks.emit([taskTodayTimeUrgent, taskTodayPlain]);
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);
        await cubit.linkTask(taskTodayPlain);
        await tester.pump();
        await tester.pump();

        Finder titleInCard(String title) => find.descendant(
          of: find.byType(FocusTimerCard),
          matching: find.text(title),
        );

        // Focus idle -> NOT shown under timer (only in field).
        expect(titleInCard(taskTodayPlain.title), findsNothing);

        // Focus running -> shown under timer on 1 line with LTR direction inside AR app.
        await cubit.start();
        await tester.pump();
        await tester.pump();
        expect(titleInCard(taskTodayPlain.title), findsOneWidget);
        final latinText = tester.widget<Text>(
          titleInCard(taskTodayPlain.title),
        );
        expect(latinText.maxLines, 1);
        expect(latinText.overflow, TextOverflow.ellipsis);
        expect(latinText.textDirection, TextDirection.ltr);

        // Focus paused -> still shown under timer.
        await cubit.pause();
        await tester.pump();
        await tester.pump();
        expect(titleInCard(taskTodayPlain.title), findsOneWidget);

        // Switch to shortBreak and run -> NOT shown under timer even though task stays linked.
        await cubit.selectMode(FocusMode.shortBreak);
        await cubit.start();
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.taskLink?.taskId, taskTodayPlain.id);
        expect(titleInCard(taskTodayPlain.title), findsNothing);

        // Long break running -> NOT shown.
        await cubit.selectMode(FocusMode.longBreak);
        await cubit.start();
        await tester.pump();
        await tester.pump();
        expect(titleInCard(taskTodayPlain.title), findsNothing);

        // Back to focus, link Arabic task, pump EN app -> RTL direction on title under timer,
        // and stays visible when due (00:00).
        await cubit.selectMode(FocusMode.focus);
        await cubit.linkTask(taskTodayTimeUrgent);
        await h.pumpScreen(tester, cubit, locale: const Locale('en'));
        final blocked = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = blocked;
        await cubit.start();
        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));
        expect(findCountdown('00:00'), findsOneWidget);
        expect(titleInCard(taskTodayTimeUrgent.title), findsOneWidget);
        expect(
          tester
              .widget<Text>(titleInCard(taskTodayTimeUrgent.title))
              .textDirection,
          TextDirection.rtl,
        );

        blocked.complete(
          AppResult.failure(
            AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: 'test.fail',
              occurredAt: DateTime.utc(2026, 12),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(titleInCard(taskTodayTimeUrgent.title), findsOneWidget);
      },
    );

    testWidgets('field is disabled at 00:00 due run and after failed save', (
      tester,
    ) async {
      final h = _FocusPickerHarness();
      h.tasks.emit([taskTodayTimeUrgent]);
      await h.signIn(tester);
      final cubit = h.createCubit();
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(h.dispose());
      });

      final semantics = tester.ensureSemantics();
      try {
        await h.pumpScreen(tester, cubit);
        await tester.pump();
        expect(
          tester
              .getSemantics(find.byKey(kFocusTaskFieldKey))
              .flagsCollection
              .isEnabled,
          Tristate.isTrue,
        );

        await tester.tap(find.byKey(kFocusStartPauseKey));
        await tester.pump();
        await tester.pump();

        final blocked = Completer<AppResult<FocusCompletionOutcome>>();
        h.commit.blockedCommit = blocked;
        h.clock.advance(const Duration(minutes: 25));
        await tester.pump(const Duration(minutes: 25));
        expect(findCountdown('00:00'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byKey(kFocusTaskFieldKey))
              .flagsCollection
              .isEnabled,
          Tristate.isFalse,
        );

        blocked.complete(
          AppResult.failure(
            AppFailure.recoverable(
              category: AppFailureCategory.persistence,
              messageKey: 'test.fail',
              occurredAt: DateTime.utc(2026, 12),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(
          tester
              .getSemantics(find.byKey(kFocusTaskFieldKey))
              .flagsCollection
              .isEnabled,
          Tristate.isFalse,
        );
      } finally {
        semantics.dispose();
      }
    });

    testWidgets(
      'changing or clearing the task link leaves countdown, mode, and preset unchanged',
      (tester) async {
        final h = _FocusPickerHarness();
        h.tasks.emit([taskTodayTimeUrgent, taskTodayPlain]);
        await h.signIn(tester);
        final cubit = h.createCubit();
        addTearDown(() {
          unawaited(cubit.close());
          unawaited(h.dispose());
        });

        await h.pumpScreen(tester, cubit);
        await cubit.selectPreset(FocusPreset.p50x10);
        await cubit.start();
        h.clock.advance(const Duration(minutes: 10));
        await cubit.pause();
        await tester.pump();
        await tester.pump();

        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.preset, FocusPreset.p50x10);
        expect(cubit.state.timer.status, FocusTimerStatus.paused);
        expect(findCountdown('40:00'), findsOneWidget);

        await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();
        await tester.tap(find.text(taskTodayTimeUrgent.title));
        await tester.pumpAndSettle();

        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.preset, FocusPreset.p50x10);
        expect(cubit.state.timer.status, FocusTimerStatus.paused);
        expect(cubit.state.timer.remaining, const Duration(minutes: 40));
        expect(findCountdown('40:00'), findsOneWidget);

        await tester.tap(find.byKey(kFocusTaskFieldKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(kFocusNoTaskOptionKey));
        await tester.pumpAndSettle();

        expect(cubit.state.timer.mode, FocusMode.focus);
        expect(cubit.state.timer.preset, FocusPreset.p50x10);
        expect(cubit.state.timer.status, FocusTimerStatus.paused);
        expect(findCountdown('40:00'), findsOneWidget);
      },
    );

    testWidgets(
      'SC-005: 1440 px in AR & EN opens a 480 px dialog with no overflow',
      (tester) async {
        final longTask = FocusTaskOption(
          id: 'long',
          title:
              'A very long task title that wraps across multiple lines without overflowing on wide screens too',
          scheduledDate: DateTime(2026, 12),
          scheduledTime: DateTime(2026, 12, 1, 10),
          doFirst: true,
        );
        for (final locale in const [Locale('ar'), Locale('en')]) {
          final h = _FocusPickerHarness();
          h.tasks.emit([longTask, taskTodayPlain, taskTomorrow]);
          await h.signIn(tester);
          final cubit = h.createCubit();
          await h.pumpScreen(
            tester,
            cubit,
            locale: locale,
            size: const Size(1440, 900),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
          await tester.tap(find.byKey(kFocusTaskFieldKey));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byKey(kFocusTaskPickerKey), findsOneWidget);
          expect(find.byType(Dialog), findsOneWidget);
          final panel = tester.getRect(
            find.ancestor(
              of: find.byKey(kFocusTaskPickerKey),
              matching: find.byType(AppSheetPanel),
            ),
          );
          expect(panel.width, 480);
          expect(panel.height, lessThanOrEqualTo(900 * 0.8 + 0.01));
          expect(panel.center.dx, closeTo(720, 1));

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox.shrink());
          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets(
      '320 px wide at 200% text in AR & EN has no overflow and wraps picker titles',
      (tester) async {
        final longTask = FocusTaskOption(
          id: 'long',
          title:
              'A very long task title that wraps across multiple lines without overflowing on narrow phones',
          scheduledDate: DateTime(2026, 12),
          scheduledTime: DateTime(2026, 12, 1, 10),
          doFirst: true,
        );

        for (final locale in const [Locale('ar'), Locale('en')]) {
          final h = _FocusPickerHarness();
          h.tasks.emit([longTask]);
          await h.signIn(tester);
          final cubit = h.createCubit();
          await cubit.linkTask(longTask);
          await cubit.start();

          await h.pumpScreen(
            tester,
            cubit,
            locale: locale,
            size: const Size(320, 720),
            textScale: 2.0,
          );
          await tester.pump();
          expect(tester.takeException(), isNull);

          await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
          await tester.tap(find.byKey(kFocusTaskFieldKey));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final rowTitle = tester.widget<Text>(
            find.descendant(
              of: find.byKey(kFocusTaskPickerKey),
              matching: find.text(longTask.title),
            ),
          );
          expect(rowTitle.maxLines, isNull);
          final para = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byKey(kFocusTaskPickerKey),
              matching: find.text(longTask.title),
            ),
          );
          final singleLine =
              rowTitle.style!.fontSize! * 2.0 * (rowTitle.style!.height ?? 1.4);
          expect(para.size.height, greaterThan(singleLine));

          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          unawaited(cubit.close());
          unawaited(h.dispose());
        }
      },
    );

    testWidgets('keyboard order visits presets then the task field', (
      tester,
    ) async {
      final h = _FocusPickerHarness();
      h.tasks.emit([taskTodayTimeUrgent]);
      await h.signIn(tester);
      final cubit = h.createCubit();
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(h.dispose());
      });

      await h.pumpScreen(tester, cubit);
      await tester.pump();

      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      final preset50Child = find
          .descendant(
            of: find.byKey(kFocusPreset50Key),
            matching: find.byType(Text),
          )
          .evaluate()
          .first;
      Focus.of(preset50Child).requestFocus();
      await tester.pump();
      expect(Focus.of(preset50Child).hasFocus, isTrue);

      // The custom chip is enabled now, so it comes between 50/10 and the task.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final taskField = find.byKey(kFocusTaskFieldKey).evaluate().first;
      var node = FocusManager.instance.primaryFocus;
      var inField = false;
      while (node != null && node.context != null) {
        if (node.context == taskField ||
            find
                .ancestor(
                  of: find.byElementPredicate((e) => e == node!.context),
                  matching: find.byKey(kFocusTaskFieldKey),
                )
                .evaluate()
                .isNotEmpty) {
          inField = true;
          break;
        }
        node = node.parent;
      }
      expect(inField, isTrue);
    });
  });

  group('T142: «جلسة X من N» from the task estimate', () {
    final estimated = FocusTaskOption(
      id: 'est',
      title: 'Write the report',
      scheduledDate: DateTime(2026, 12),
      doFirst: false,
      estimatedMinutes: 50,
    );
    final plain = FocusTaskOption(
      id: 'plain',
      title: 'Call the bank',
      scheduledDate: DateTime(2026, 12),
      doFirst: false,
    );

    Future<void> pickTask(WidgetTester tester, String title) async {
      await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
      await tester.tap(find.byKey(kFocusTaskFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    testWidgets('the picker and the timer card follow the linked sessions', (
      tester,
    ) async {
      final counts = StreamController<Map<String, int>>.broadcast();
      final h = _FocusPickerHarness();
      h.tasks.emit([estimated, plain]);
      await h.signIn(tester);
      final cubit = h.createCubit(
        sessions: EmptyFocusSessionRepository(taskCounts: counts.stream),
      );
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(counts.close());
        unawaited(h.dispose());
      });
      await h.pumpScreen(tester, cubit, locale: const Locale('en'));
      await tester.pump();

      // 50 minutes at the default 25-minute focus length: two sessions.
      await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
      await tester.tap(find.byKey(kFocusTaskFieldKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('Today · Session 1 of 2'), findsOneWidget);
      // The task without an estimate has no counter.
      expect(find.textContaining('Session'), findsOneWidget);
      await tester.tap(find.text('Write the report'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(kFocusStartPauseKey));
      await tester.tap(find.byKey(kFocusStartPauseKey));
      await tester.pump();
      await tester.pump();
      final progress = find.byKey(kFocusTaskProgressKey);
      expect(tester.widget<Text>(progress).data, 'Session 1 of 2');

      counts.add({'est': 1});
      await tester.pump();
      expect(tester.widget<Text>(progress).data, 'Session 2 of 2');

      counts.add({'est': 2});
      await tester.pump();
      expect(tester.widget<Text>(progress).data, 'All 2 sessions done');

      // The timer still works when every session is done.
      expect(cubit.state.timer.status, FocusTimerStatus.running);
      await cubit.pause();
      await tester.pump();
    });

    testWidgets('Arabic wording, and no counter without an estimate', (
      tester,
    ) async {
      final counts = StreamController<Map<String, int>>.broadcast();
      final h = _FocusPickerHarness();
      h.tasks.emit([estimated, plain]);
      await h.signIn(tester);
      final cubit = h.createCubit(
        sessions: EmptyFocusSessionRepository(taskCounts: counts.stream),
      );
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(counts.close());
        unawaited(h.dispose());
      });
      await h.pumpScreen(tester, cubit);
      await tester.pump();

      await pickTask(tester, 'Write the report');
      await tester.ensureVisible(find.byKey(kFocusStartPauseKey));
      await tester.tap(find.byKey(kFocusStartPauseKey));
      await tester.pump();
      await tester.pump();
      expect(find.text('جلسة 1 من 2'), findsOneWidget);
      counts.add({'est': 2});
      await tester.pump();
      expect(find.text('اكتملت الجلسات 2 من 2'), findsOneWidget);

      // Another task, no estimate: the counter goes away.
      await tester.ensureVisible(find.byKey(kFocusResetKey));
      await tester.tap(find.byKey(kFocusResetKey));
      await tester.pump();
      await pickTask(tester, 'Call the bank');
      await tester.ensureVisible(find.byKey(kFocusStartPauseKey));
      await tester.tap(find.byKey(kFocusStartPauseKey));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(kFocusTaskProgressKey), findsNothing);
      await cubit.pause();
      await tester.pump();
    });
  });

  group('011 T040: project tasks in the picker', () {
    testWidgets('standalone tasks first, then each project\'s open tasks under '
        'its name, and the name cannot be picked', (tester) async {
      final h = _FocusPickerHarness();
      h.tasks.emit([
        const FocusTaskOption(
          id: 'z1',
          title: 'Zebra task',
          scheduledDate: null,
          doFirst: false,
          projectName: 'Zeta',
        ),
        taskTodayPlain,
        const FocusTaskOption(
          id: 'a1',
          title: 'Draw logo',
          scheduledDate: null,
          doFirst: false,
          projectName: 'Alpha',
          branchName: 'Design',
        ),
      ]);
      await h.signIn(tester);
      final cubit = h.createCubit();
      addTearDown(() {
        unawaited(cubit.close());
        unawaited(h.dispose());
      });
      await h.pumpScreen(tester, cubit, locale: const Locale('en'));
      await tester.pump();
      await tester.ensureVisible(find.byKey(kFocusTaskFieldKey));
      await tester.tap(find.byKey(kFocusTaskFieldKey));
      await tester.pumpAndSettle();

      double top(Finder finder) => tester.getTopLeft(finder).dy;
      final solo = find.text('Write Focus unit tests');
      final alpha = find.byKey(const ValueKey('focus-picker-project-Alpha'));
      final logo = find.text('Draw logo');
      final zeta = find.byKey(const ValueKey('focus-picker-project-Zeta'));
      final zebra = find.text('Zebra task');
      expect(top(solo), lessThan(top(alpha)));
      expect(top(alpha), lessThan(top(logo)));
      expect(top(logo), lessThan(top(zeta)));
      expect(top(zeta), lessThan(top(zebra)));
      // The branch shows on the row, an undated task shows no day.
      expect(find.text('Design'), findsOneWidget);

      // A heading is not a choice: tapping it keeps the picker open.
      await tester.tap(alpha);
      await tester.pumpAndSettle();
      expect(find.byKey(kFocusTaskPickerKey), findsOneWidget);

      await tester.tap(logo);
      await tester.pumpAndSettle();
      expect(find.byKey(kFocusTaskPickerKey), findsNothing);
      expect(cubit.state.timer.taskLink?.taskId, 'a1');
    });
  });
}
