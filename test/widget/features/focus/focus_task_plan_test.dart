import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_task_plan.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';

import '../../../support/focus_test_support.dart';

class _Session implements CloudSessionPort {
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

class _Chime implements FocusChimePort {
  @override
  Future<void> play() async {}
}

/// Records each finished session into the per-task focused minutes, as the
/// real repository would.
class _Sessions implements FocusSessionRepository {
  final StreamController<Map<String, int>> _minutes =
      StreamController<Map<String, int>>.broadcast();
  final Map<String, int> _total = {};

  void record(String taskId, int minutes) {
    _total[taskId] = (_total[taskId] ?? 0) + minutes;
    _minutes.add(Map<String, int>.unmodifiable(_total));
  }

  void seed(String taskId, int minutes) => _total[taskId] = minutes;

  @override
  Stream<Map<String, int>> watchTaskFocusedMinutes(String accountId) async* {
    yield Map<String, int>.unmodifiable(_total);
    yield* _minutes.stream;
  }

  @override
  Stream<Map<String, int>> watchTaskSessionCounts(String accountId) =>
      Stream<Map<String, int>>.value(const {});

  @override
  Stream<List<FocusHistoryEntry>> watchHistory(
    String accountId, {
    int limit = 50,
  }) => Stream<List<FocusHistoryEntry>>.value(const []);

  @override
  Future<AppResult<List<FocusHistoryEntry>>> historyPage(
    String accountId, {
    required FocusHistoryCursor before,
    int limit = 50,
  }) async => const AppResult.success([]);

  @override
  Stream<FocusTotals> watchTotals(String accountId) =>
      Stream<FocusTotals>.value(FocusTotals.zero);

  @override
  Stream<FocusDay> watchDay(String accountId, String localDate) =>
      Stream<FocusDay>.value(FocusDay.zero);

  @override
  Future<AppResult<FocusHistoryEntry?>> read(
    String accountId,
    String sessionId,
  ) async => const AppResult.success(null);

  Future<void> close() => _minutes.close();
}

class _Commit implements FocusCompletionCommitPort {
  _Commit(this._store, this._sessions);

  final PreferenceFocusTimerStore _store;
  final _Sessions _sessions;

  @override
  Future<AppResult<FocusCompletionOutcome>> commit(
    FocusCompletionRequest request,
  ) async {
    await _store.save(request.nextTimer);
    final taskId = request.session.taskId;
    if (taskId != null) {
      _sessions.record(taskId, request.session.durationMinutes);
    }
    return const AppResult.success(FocusCompletionOutcome.recorded(15));
  }
}

class _Tasks implements FocusTasksPort {
  final StreamController<List<FocusTaskOption>> _controller =
      StreamController<List<FocusTaskOption>>.broadcast();
  List<FocusTaskOption> latest = const [];

  void emit(List<FocusTaskOption> tasks) {
    latest = tasks;
    _controller.add(tasks);
  }

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) async* {
    yield latest;
    yield* _controller.stream;
  }

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async =>
      AppResult.success(latest.where((task) => task.id == taskId).firstOrNull);

  Future<void> close() => _controller.close();
}

class _Actions implements FocusTaskActionsPort {
  _Actions(this.tasks);

  final _Tasks tasks;
  final List<(String, FocusTaskPlan)> saved = [];
  final List<String> completed = [];
  bool failSave = false;

  @override
  Future<AppResult<void>> saveFocusPlan(
    String owner,
    String taskId,
    FocusTaskPlan plan,
  ) async {
    if (failSave) {
      return AppResult.failure(
        AppFailure.recoverable(
          category: AppFailureCategory.validation,
          messageKey: 'test.plan',
          occurredAt: DateTime.utc(2026, 12),
        ),
      );
    }
    saved.add((taskId, plan));
    tasks.emit([
      for (final task in tasks.latest)
        if (task.id == taskId)
          _task(task.id, task.estimatedMinutes, plan)
        else
          task,
    ]);
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<void>> completeTask(String owner, String taskId) async {
    completed.add(taskId);
    tasks.emit([
      for (final task in tasks.latest)
        if (task.id != taskId) task,
    ]);
    return const AppResult.success(null);
  }
}

FocusTaskOption _task(String id, int? minutes, [FocusTaskPlan? plan]) =>
    FocusTaskOption(
      id: id,
      title: 'Task $id',
      scheduledDate: DateTime(2026, 12),
      doFirst: false,
      estimatedMinutes: minutes,
      focusPlan: plan,
    );

/// 60 minutes as 25 + 25 + 10, a long break after every second session.
const _plan = FocusTaskPlan(
  focusMinutes: 25,
  shortBreakMinutes: 5,
  longBreakMinutes: 20,
  longBreakEvery: 2,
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
        commit: _Commit(store, sessions),
        tasks: tasks,
      ),
      clock: clock,
      identity: identity,
      chime: _Chime(),
    );
    actions = _Actions(tasks);
  }

  final _Session session = _Session();
  final _Clock clock;
  final _Prefs prefs = _Prefs();
  final _Identity identity = _Identity();
  final _Tasks tasks = _Tasks();
  final _Sessions sessions = _Sessions();
  late final PreferenceFocusTimerStore store;
  late final FocusTimerService service;
  late final _Actions actions;

  FocusCubit createCubit({bool withActions = true}) => FocusCubit(
    ownerId: 'owner-a',
    service: service,
    clock: clock,
    tasks: tasks,
    sessions: sessions,
    taskActions: withActions ? actions : null,
  );

  Future<void> dispose() async {
    await service.dispose();
    await tasks.close();
    await sessions.close();
    await session.close();
  }
}

void main() {
  setUpAll(useLatinDigits);

  late _Harness h;
  late FocusCubit cubit;

  Future<void> setUp(
    WidgetTester tester,
    List<FocusTaskOption> tasks, {
    Size size = const Size(390, 1200),
    bool withActions = true,
    Map<String, int> focused = const {},
  }) async {
    h = _Harness();
    h.tasks.latest = tasks;
    focused.forEach(h.sessions.seed);
    h.session.emit(
      const CloudSessionSnapshot(
        status: CloudSessionStatus.signedIn,
        accountId: 'owner-a',
      ),
    );
    await tester.pump();
    await tester.pump();
    cubit = h.createCubit(withActions: withActions);
    addTearDown(() {
      unawaited(cubit.close());
      unawaited(h.dispose());
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        theme: AppTheme.namaa,
        supportedLocales: FoundationLocalizations.supportedLocales,
        localizationsDelegates: FoundationLocalizations.localizationsDelegates,
        home: AppWorldTheme(
          world: AppWorld.achieve,
          child: FocusScreen(
            cubit: cubit,
            stringsResolver: resolveFocusStrings,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> link(WidgetTester tester, String id) async {
    await cubit.linkTask(h.tasks.latest.firstWhere((task) => task.id == id));
    await tester.pump();
    await tester.pump();
  }

  Future<void> runSession(WidgetTester tester, int minutes) async {
    await tester.ensureVisible(find.byKey(kFocusStartPauseKey));
    await tester.tap(find.byKey(kFocusStartPauseKey));
    await tester.pump();
    await tester.pump();
    h.clock.advance(Duration(minutes: minutes));
    await tester.pump(Duration(minutes: minutes));
    await tester.pump();
    await tester.pump();
  }

  FocusTimer timer() => cubit.state.timer;

  group('a task with a focus setup', () {
    testWidgets('linking it gives the timer its lengths and shows the setup', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 60, _plan)]);
      expect(timer().lengths.focusMinutes, 25);

      await tester.tap(find.byKey(kFocusTaskFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Task t1'));
      await tester.pumpAndSettle();

      expect(timer().taskLink?.taskId, 't1');
      expect(timer().lengths.focusMinutes, 25);
      expect(timer().lengths.shortBreakMinutes, 5);
      expect(timer().lengths.longBreakMinutes, 20);
      expect(find.byKey(kFocusPlanLineKey), findsOneWidget);
      expect(find.text('جلسة 1 من 3'), findsOneWidget);
      expect(
        find.text('تركيز 25 د · استراحة 5 د · طويلة 20 د كل 2 جلسات'),
        findsOneWidget,
      );
      expect(find.byKey(kFocusPlanEditKey), findsOneWidget);
      expect(find.byKey(kFocusPlanSetupKey), findsNothing);
    });

    testWidgets('the last session is only the remainder of the duration', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 60, _plan)], focused: {'t1': 50});
      await link(tester, 't1');

      expect(timer().lengths.focusMinutes, 10);
      expect(find.text('جلسة 3 من 3'), findsOneWidget);
      expect(findCountdown('10:00'), findsOneWidget);
    });

    testWidgets(
      'after each session the next break is prepared: short, then long after every second',
      (tester) async {
        await setUp(tester, [_task('t1', 60, _plan)]);
        await link(tester, 't1');

        await runSession(tester, 25);
        expect(timer().mode, FocusMode.shortBreak);
        expect(timer().status, FocusTimerStatus.idle);
        expect(findCountdown('05:00'), findsOneWidget);

        // The break runs, then the second focus session is a full one.
        await runSession(tester, 5);
        expect(timer().mode, FocusMode.focus);
        expect(timer().lengths.focusMinutes, 25);
        expect(findCountdown('25:00'), findsOneWidget);

        await runSession(tester, 25);
        // The second session ends the pair: a long break, then 10 minutes
        // are left for the last session.
        expect(timer().mode, FocusMode.longBreak);
        expect(timer().status, FocusTimerStatus.idle);
        expect(findCountdown('20:00'), findsOneWidget);
        expect(timer().lengths.focusMinutes, 10);

        await runSession(tester, 20);
        expect(timer().mode, FocusMode.focus);
        expect(findCountdown('10:00'), findsOneWidget);
        expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
      },
    );

    testWidgets(
      'after the last session no break is prepared and «المهمة خلصت؟» asks; «أيوه» completes the task',
      (tester) async {
        await setUp(tester, [_task('t1', 60, _plan)], focused: {'t1': 50});
        await link(tester, 't1');

        await runSession(tester, 10);

        expect(find.byKey(kFocusTaskDonePanelKey), findsOneWidget);
        expect(find.text('المهمة خلصت؟'), findsOneWidget);
        expect(timer().mode, FocusMode.focus);
        // The user's own lengths are back.
        expect(timer().lengths.focusMinutes, 25);
        expect(timer().lengths.shortBreakMinutes, 5);
        expect(timer().lengths.longBreakMinutes, 15);

        await tester.tap(find.byKey(kFocusTaskDoneYesKey));
        await tester.pumpAndSettle();

        expect(h.actions.completed, ['t1']);
        expect(timer().taskLink, isNull);
        expect(find.text('تم إنجاز المهمة'), findsOneWidget);
      },
    );

    testWidgets(
      '«لسه» keeps the task open and Focus keeps the global lengths',
      (tester) async {
        await setUp(tester, [_task('t1', 60, _plan)], focused: {'t1': 50});
        await link(tester, 't1');

        await runSession(tester, 10);
        await tester.tap(find.byKey(kFocusTaskDoneNoKey));
        await tester.pumpAndSettle();

        expect(h.actions.completed, isEmpty);
        expect(timer().taskLink?.taskId, 't1');
        expect(timer().mode, FocusMode.focus);
        expect(timer().lengths.focusMinutes, 25);
        expect(findCountdown('25:00'), findsOneWidget);
        // Extra time still runs as a normal session.
        await runSession(tester, 25);
        expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
        expect(timer().mode, FocusMode.shortBreak);
      },
    );

    testWidgets(
      '«تعديل الإعداد» opens the four steppers and saves to the task',
      (tester) async {
        await setUp(tester, [_task('t1', 60, _plan)]);
        await link(tester, 't1');

        await tester.ensureVisible(find.byKey(kFocusPlanEditKey));
        await tester.tap(find.byKey(kFocusPlanEditKey));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusPlanSheetKey), findsOneWidget);
        expect(find.text('إعداد التركيز للمهمة'), findsOneWidget);
        expect(find.text('استراحة طويلة بعد كل … جلسات'), findsOneWidget);
        String valueOf(Key key) =>
            tester.widget<TextField>(find.byKey(key)).controller!.text;
        expect(valueOf(kFocusPlanFocusFieldKey), '25');
        expect(valueOf(kFocusPlanShortFieldKey), '5');
        expect(valueOf(kFocusPlanLongFieldKey), '20');
        expect(valueOf(kFocusPlanEveryFieldKey), '2');

        await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '30');
        await tester.enterText(find.byKey(kFocusPlanEveryFieldKey), '3');
        await tester.pump();
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();

        expect(h.actions.saved.single.$1, 't1');
        expect(h.actions.saved.single.$2.focusMinutes, 30);
        expect(h.actions.saved.single.$2.longBreakEvery, 3);
        expect(find.byKey(kFocusPlanSheetKey), findsNothing);
        // The saved setup reaches the timer through the task stream.
        expect(timer().lengths.focusMinutes, 30);
        expect(findCountdown('30:00'), findsOneWidget);
      },
    );
  });

  group('a task with a duration and no focus setup', () {
    testWidgets(
      '«ظبّط إعداد التركيز للمهمة» opens the sheet with the current lengths and saves the setup',
      (tester) async {
        await setUp(tester, [_task('t1', 60)]);
        await link(tester, 't1');

        expect(find.byKey(kFocusPlanSummaryKey), findsNothing);
        expect(find.byKey(kFocusPlanEditKey), findsNothing);
        await tester.ensureVisible(find.byKey(kFocusPlanSetupKey));
        await tester.tap(find.byKey(kFocusPlanSetupKey));
        await tester.pumpAndSettle();

        String valueOf(Key key) =>
            tester.widget<TextField>(find.byKey(key)).controller!.text;
        expect(valueOf(kFocusPlanFocusFieldKey), '25');
        expect(valueOf(kFocusPlanShortFieldKey), '5');
        expect(valueOf(kFocusPlanLongFieldKey), '15');
        expect(valueOf(kFocusPlanEveryFieldKey), '4');

        await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '20');
        await tester.pump();
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();

        expect(h.actions.saved.single.$2.focusMinutes, 20);
        expect(timer().lengths.focusMinutes, 20);
        expect(find.byKey(kFocusPlanSummaryKey), findsOneWidget);
        expect(find.byKey(kFocusPlanEditKey), findsOneWidget);
      },
    );

    testWidgets('the focus stepper cannot pass the task duration', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 20)]);
      await link(tester, 't1');

      await tester.ensureVisible(find.byKey(kFocusPlanSetupKey));
      await tester.tap(find.byKey(kFocusPlanSetupKey));
      await tester.pumpAndSettle();

      String valueOf(Key key) =>
          tester.widget<TextField>(find.byKey(key)).controller!.text;
      // The 25 minute default is lowered to the 20 minute duration.
      expect(valueOf(kFocusPlanFocusFieldKey), '20');
      await tester.enterText(find.byKey(kFocusPlanFocusFieldKey), '21');
      await tester.pump();
      expect(find.text('أدخل رقمًا من 1 إلى 20'), findsOneWidget);
      final save = tester.widget(find.byKey(kFocusCustomSaveKey));
      expect(save is AppButton && save.onPressed != null, isFalse);
    });

    testWidgets('a refused save keeps the sheet open and says so', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 60)]);
      h.actions.failSave = true;
      await link(tester, 't1');

      await tester.ensureVisible(find.byKey(kFocusPlanSetupKey));
      await tester.tap(find.byKey(kFocusPlanSetupKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kFocusCustomSaveKey));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(kFocusPlanSheetKey), findsOneWidget);
      expect(find.text('تعذّر حفظ إعداد التركيز'), findsOneWidget);
    });

    testWidgets('the custom lengths of a linked task stop at its duration', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 20)]);
      await link(tester, 't1');

      await tester.ensureVisible(find.byKey(kFocusPresetCustomKey));
      await tester.tap(find.byKey(kFocusPresetCustomKey));
      await tester.pumpAndSettle();

      String valueOf(Key key) =>
          tester.widget<TextField>(find.byKey(key)).controller!.text;
      expect(valueOf(kFocusCustomFocusFieldKey), '20');
      await tester.enterText(find.byKey(kFocusCustomFocusFieldKey), '25');
      await tester.pump();
      expect(find.text('أدخل رقمًا من 1 إلى 20'), findsOneWidget);
    });
  });

  group('a task without a duration', () {
    testWidgets('works as before: global lengths, no counter, no setup', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', null)]);
      await link(tester, 't1');

      expect(find.byKey(kFocusPlanLineKey), findsNothing);
      expect(find.byKey(kFocusPlanSetupKey), findsNothing);
      expect(timer().lengths.focusMinutes, 25);

      await runSession(tester, 25);
      expect(timer().mode, FocusMode.shortBreak);
      expect(timer().lengths.focusMinutes, 25);
      expect(find.byKey(kFocusTaskDonePanelKey), findsNothing);
    });

    testWidgets('without a way to write tasks the setup buttons are hidden', (
      tester,
    ) async {
      await setUp(tester, [_task('t1', 60)], withActions: false);
      await link(tester, 't1');

      expect(find.byKey(kFocusPlanSetupKey), findsNothing);
      expect(find.byKey(kFocusPlanEditKey), findsNothing);
    });
  });
}
