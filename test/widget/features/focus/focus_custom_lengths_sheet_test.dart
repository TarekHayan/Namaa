import 'dart:async';
import 'dart:ui' show SemanticsRole, SemanticsValidationResult;

import 'package:flutter/material.dart';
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
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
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
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/focus_state.dart';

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

final class _CustomHarness {
  _CustomHarness({DateTime? t0})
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

const _rangeErrorAr = 'أدخل رقمًا من 1 إلى 180';

void main() {
  setUpAll(useLatinDigits);

  late _CustomHarness h;
  late FocusCubit cubit;

  Future<void> setUpScreen(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    h = _CustomHarness();
    await h.signIn(tester);
    cubit = h.createCubit();
    addTearDown(() {
      unawaited(cubit.close());
      unawaited(h.dispose());
    });
    await h.pumpScreen(
      tester,
      cubit,
      locale: locale,
      size: size,
      textScale: textScale,
    );
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(kFocusPresetCustomKey));
    await tester.tap(find.byKey(kFocusPresetCustomKey));
    await tester.pumpAndSettle();
  }

  TextField fieldOf(WidgetTester tester, Key key) =>
      tester.widget<TextField>(find.byKey(key));

  String valueOf(WidgetTester tester, Key key) =>
      fieldOf(tester, key).controller!.text;

  bool saveEnabled(WidgetTester tester) {
    final save = tester.widget(find.byKey(kFocusCustomSaveKey));
    return save is AppButton && save.onPressed != null;
  }

  Future<void> type(WidgetTester tester, Key key, String text) async {
    await tester.enterText(find.byKey(key), text);
    await tester.pump();
  }

  Finder stepper(IconData icon, int row) => find
      .descendant(
        of: find.byKey(ValueKey('focus_custom_row_$row')),
        matching: find.byIcon(icon),
      )
      .first;

  group('T096: custom lengths sheet', () {
    testWidgets(
      'custom chip is enabled with the presets and opens the sheet filled with the current lengths, first field focused',
      (tester) async {
        await setUpScreen(tester);
        expect(cubit.state.timer.preset, FocusPreset.p25x5);
        expect(
          cubit.state.canChoosePreset(FocusPreset.custom, h.clock.nowUtc()),
          isTrue,
        );

        await openSheet(tester);

        expect(find.byKey(kFocusCustomSheetKey), findsOneWidget);
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(AppSheetHandle), findsOneWidget);
        expect(find.text('مدد مخصصة'), findsOneWidget);
        expect(find.text('اختر مدة كل وضع بالدقائق.'), findsOneWidget);
        expect(valueOf(tester, kFocusCustomFocusFieldKey), '25');
        expect(valueOf(tester, kFocusCustomShortFieldKey), '5');
        expect(valueOf(tester, kFocusCustomLongFieldKey), '15');
        expect(
          fieldOf(tester, kFocusCustomFocusFieldKey).focusNode!.hasFocus,
          isTrue,
        );
        expect(saveEnabled(tester), isTrue);
        expect(
          tester.getSize(find.byKey(kFocusCustomSheetKey)).height,
          lessThanOrEqualTo(844 * 0.9 + 0.01),
        );
        // Nothing changed just by opening it.
        expect(cubit.state.timer.preset, FocusPreset.p25x5);
      },
    );

    testWidgets('opens as a 480 px centered dialog at 1440 px', (tester) async {
      await setUpScreen(tester, size: const Size(1440, 900));
      await openSheet(tester);

      expect(find.byKey(kFocusCustomSheetKey), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(AppSheetHandle), findsNothing);
      final rect = tester.getRect(find.byKey(kFocusCustomSheetKey));
      expect(rect.width, closeTo(480, 3));
      expect(rect.center.dx, closeTo(720, 1));
      expect(rect.height, lessThanOrEqualTo(900 * 0.8 + 0.01));
    });

    testWidgets('chip opens the sheet when custom is already selected', (
      tester,
    ) async {
      await setUpScreen(tester);
      await cubit.nudge(1);
      await tester.pump();
      await tester.pump();
      expect(cubit.state.timer.preset, FocusPreset.custom);

      await openSheet(tester);
      expect(find.byKey(kFocusCustomSheetKey), findsOneWidget);
      expect(valueOf(tester, kFocusCustomFocusFieldKey), '26');
    });

    testWidgets('digits only, and − / + step within 1-180', (tester) async {
      await setUpScreen(tester);
      await openSheet(tester);

      await type(tester, kFocusCustomFocusFieldKey, '4a2');
      expect(valueOf(tester, kFocusCustomFocusFieldKey), '42');

      await tester.tap(stepper(AppIcons.add, 0));
      await tester.pump();
      expect(valueOf(tester, kFocusCustomFocusFieldKey), '43');
      await tester.tap(stepper(AppIcons.minus, 0));
      await tester.pump();
      await tester.tap(stepper(AppIcons.minus, 0));
      await tester.pump();
      expect(valueOf(tester, kFocusCustomFocusFieldKey), '41');

      // − does nothing at 1.
      await type(tester, kFocusCustomShortFieldKey, '1');
      await tester.tap(stepper(AppIcons.minus, 1), warnIfMissed: false);
      await tester.pump();
      expect(valueOf(tester, kFocusCustomShortFieldKey), '1');
      await tester.tap(stepper(AppIcons.add, 1));
      await tester.pump();
      expect(valueOf(tester, kFocusCustomShortFieldKey), '2');

      // + does nothing at 180.
      await type(tester, kFocusCustomLongFieldKey, '180');
      await tester.tap(stepper(AppIcons.add, 2), warnIfMissed: false);
      await tester.pump();
      expect(valueOf(tester, kFocusCustomLongFieldKey), '180');
      await tester.tap(stepper(AppIcons.minus, 2));
      await tester.pump();
      expect(valueOf(tester, kFocusCustomLongFieldKey), '179');
    });

    testWidgets(
      '0 and 181 show the error at once, empty only after blur; Save is disabled while any row is invalid',
      (tester) async {
        await setUpScreen(tester);
        await openSheet(tester);
        expect(find.text(_rangeErrorAr), findsNothing);

        await type(tester, kFocusCustomFocusFieldKey, '0');
        expect(find.text(_rangeErrorAr), findsOneWidget);
        expect(saveEnabled(tester), isFalse);

        await type(tester, kFocusCustomFocusFieldKey, '181');
        expect(find.text(_rangeErrorAr), findsOneWidget);
        expect(saveEnabled(tester), isFalse);

        await type(tester, kFocusCustomFocusFieldKey, '180');
        expect(find.text(_rangeErrorAr), findsNothing);
        expect(saveEnabled(tester), isTrue);

        // Empty: no error while the field still has focus, but Save is off.
        await type(tester, kFocusCustomFocusFieldKey, '');
        expect(find.text(_rangeErrorAr), findsNothing);
        expect(saveEnabled(tester), isFalse);

        // Focus leaves the field: now the error shows.
        await tester.tap(find.byKey(kFocusCustomShortFieldKey));
        await tester.pump();
        expect(find.text(_rangeErrorAr), findsOneWidget);
        expect(saveEnabled(tester), isFalse);

        await type(tester, kFocusCustomFocusFieldKey, '30');
        expect(find.text(_rangeErrorAr), findsNothing);
        expect(saveEnabled(tester), isTrue);
      },
    );

    testWidgets('disabled Save uses the tertiary surface and secondary text', (
      tester,
    ) async {
      await setUpScreen(tester);
      await openSheet(tester);
      await type(tester, kFocusCustomFocusFieldKey, '0');
      expect(saveEnabled(tester), isFalse);
      final colors = AppColors.of(
        tester.element(find.byKey(kFocusCustomSaveKey)),
      );
      final box = tester.widget<Container>(
        find.descendant(
          of: find.byKey(kFocusCustomSaveKey),
          matching: find.byType(Container),
        ),
      );
      expect((box.decoration! as BoxDecoration).color, colors.surfaceTertiary);
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byKey(kFocusCustomSaveKey),
          matching: find.text('حفظ'),
        ),
      );
      expect(text.style!.color, colors.textSecondary);
      // Back to a valid value: the normal button returns.
      await type(tester, kFocusCustomFocusFieldKey, '30');
      expect(saveEnabled(tester), isTrue);
    });

    testWidgets('the stop note shows only while the timer runs or is paused', (
      tester,
    ) async {
      await setUpScreen(tester);
      await openSheet(tester);
      expect(find.text('سيتوقف المؤقت الحالي عند الحفظ.'), findsNothing);
      await tester.tap(find.byKey(kFocusCustomCancelKey));
      await tester.pumpAndSettle();

      await cubit.start();
      await tester.pump();
      await tester.pump();
      await openSheet(tester);
      expect(find.text('سيتوقف المؤقت الحالي عند الحفظ.'), findsOneWidget);
      await tester.tap(find.byKey(kFocusCustomCancelKey));
      await tester.pumpAndSettle();

      await cubit.pause();
      await tester.pump();
      await tester.pump();
      await openSheet(tester);
      expect(find.text('سيتوقف المؤقت الحالي عند الحفظ.'), findsOneWidget);
    });

    testWidgets(
      'Save writes the three lengths once, closes, selects custom and shows the new length stopped',
      (tester) async {
        await setUpScreen(tester);
        await cubit.start();
        await tester.pump();
        await tester.pump();
        expect(cubit.state.timer.status, FocusTimerStatus.running);
        final emissions = <FocusState>[];
        final sub = cubit.stream.listen(emissions.add);
        addTearDown(sub.cancel);

        await openSheet(tester);
        await type(tester, kFocusCustomFocusFieldKey, '40');
        await type(tester, kFocusCustomShortFieldKey, '7');
        await type(tester, kFocusCustomLongFieldKey, '20');
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusCustomSheetKey), findsNothing);
        final timer = cubit.state.timer;
        expect(timer.preset, FocusPreset.custom);
        expect(timer.status, FocusTimerStatus.idle);
        expect(timer.lengths.focusMinutes, 40);
        expect(timer.lengths.shortBreakMinutes, 7);
        expect(timer.lengths.longBreakMinutes, 20);
        expect(
          emissions.where((s) => s.timer.preset == FocusPreset.custom).length,
          1,
        );
        expect(findCountdown('40:00'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(kFocusPresetCustomKey),
            matching: find.byIcon(AppIcons.check),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'custom stays selected after Save even when the values equal a preset',
      (tester) async {
        await setUpScreen(tester);
        await openSheet(tester);
        await tester.tap(find.byKey(kFocusCustomSaveKey));
        await tester.pumpAndSettle();
        expect(cubit.state.timer.preset, FocusPreset.custom);
        expect(
          find.descendant(
            of: find.byKey(kFocusPresetCustomKey),
            matching: find.byIcon(AppIcons.check),
          ),
          findsOneWidget,
        );
      },
    );

    for (final path in ['cancel', 'close', 'scrim', 'escape']) {
      testWidgets('$path closes the sheet and changes nothing', (tester) async {
        await setUpScreen(tester);
        await openSheet(tester);
        await type(tester, kFocusCustomFocusFieldKey, '99');
        final before = cubit.state.timer;

        switch (path) {
          case 'cancel':
            await tester.tap(find.byKey(kFocusCustomCancelKey));
          case 'close':
            await tester.tap(
              find.descendant(
                of: find.byKey(kFocusCustomSheetKey),
                matching: find.byIcon(AppIcons.close),
              ),
            );
          case 'scrim':
            await tester.tapAt(const Offset(195, 20));
          case 'escape':
            await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await tester.pumpAndSettle();

        expect(find.byKey(kFocusCustomSheetKey), findsNothing);
        expect(cubit.state.timer, before);
        expect(cubit.state.timer.preset, FocusPreset.p25x5);
        expect(findCountdown('25:00'), findsOneWidget);
      });
    }

    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final (size, scale) in const [
        (Size(390, 844), 1.0),
        (Size(1440, 900), 1.0),
        (Size(320, 640), 2.0),
        (Size(320, 568), 2.0),
      ]) {
        testWidgets(
          '${locale.languageCode} ${size.width.toInt()} px x$scale: nothing overflows, digits are left to right, invalid state fits',
          (tester) async {
            await setUpScreen(
              tester,
              locale: locale,
              size: size,
              textScale: scale,
            );
            await cubit.start();
            await tester.pump();
            await tester.pump();
            await openSheet(tester);
            expect(tester.takeException(), isNull);

            for (final key in [
              kFocusCustomFocusFieldKey,
              kFocusCustomShortFieldKey,
              kFocusCustomLongFieldKey,
            ]) {
              final field = fieldOf(tester, key);
              expect(field.textDirection, TextDirection.ltr);
              expect(field.keyboardType, TextInputType.number);
            }

            await type(tester, kFocusCustomFocusFieldKey, '181');
            await type(tester, kFocusCustomLongFieldKey, '');
            await tester.tap(find.byKey(kFocusCustomShortFieldKey));
            await tester.pump();
            expect(tester.takeException(), isNull);
            final sheet = tester.getRect(find.byKey(kFocusCustomSheetKey));
            expect(sheet.width, lessThanOrEqualTo(size.width + 0.01));
            expect(sheet.height, lessThanOrEqualTo(size.height * 0.9 + 0.01));
            // Save and Cancel stay on screen (the body scrolls instead).
            for (final key in [kFocusCustomSaveKey, kFocusCustomCancelKey]) {
              final rect = tester.getRect(find.byKey(key));
              expect(rect.bottom, lessThanOrEqualTo(size.height + 0.01));
              expect(rect.height, greaterThanOrEqualTo(48));
            }
            if (scale == 2.0) {
              // Wrapped rows: − and + are 56 px tall, below the value.
              final minus = tester.getRect(stepper(AppIcons.minus, 0));
              final value = tester.getRect(
                find.byKey(kFocusCustomFocusFieldKey),
              );
              expect(minus.top, greaterThan(value.bottom - 1));
              final button = find.ancestor(
                of: stepper(AppIcons.minus, 0),
                matching: find.byType(InkWell),
              );
              expect(tester.getSize(button.first).height, 56);
            }
            await cubit.reset();
            await tester.pump();
          },
        );
      }
    }

    testWidgets(
      'semantics: field names with Arabic agreement, ± with the mode name, error as an alert',
      (tester) async {
        await setUpScreen(tester);
        final semantics = tester.ensureSemantics();
        try {
          await openSheet(tester);
          expect(find.bySemanticsLabel('تركيز، 25 دقيقة'), findsOneWidget);
          expect(
            find.bySemanticsLabel('استراحة قصيرة، 5 دقائق'),
            findsOneWidget,
          );
          expect(find.bySemanticsLabel('إنقاص دقيقة · تركيز'), findsOneWidget);
          expect(
            find.bySemanticsLabel('إضافة دقيقة · استراحة طويلة'),
            findsOneWidget,
          );

          await type(tester, kFocusCustomFocusFieldKey, '1');
          expect(find.bySemanticsLabel('تركيز، دقيقة واحدة'), findsOneWidget);
          await type(tester, kFocusCustomFocusFieldKey, '2');
          expect(find.bySemanticsLabel('تركيز، دقيقتان'), findsOneWidget);
          await type(tester, kFocusCustomFocusFieldKey, '11');
          expect(find.bySemanticsLabel('تركيز، 11 دقيقة'), findsOneWidget);

          await type(tester, kFocusCustomFocusFieldKey, '0');
          final alert = tester.getSemantics(find.text(_rangeErrorAr));
          expect(alert.role, SemanticsRole.alert);
          final field = tester.getSemantics(
            find.byKey(kFocusCustomFocusFieldKey),
          );
          expect(field.validationResult, SemanticsValidationResult.invalid);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets('English semantics use singular for 1 minute', (tester) async {
      await setUpScreen(tester, locale: const Locale('en'));
      final semantics = tester.ensureSemantics();
      try {
        await openSheet(tester);
        expect(find.bySemanticsLabel('Focus, 25 minutes'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Subtract one minute · Focus'),
          findsOneWidget,
        );
        await type(tester, kFocusCustomFocusFieldKey, '1');
        expect(find.bySemanticsLabel('Focus, 1 minute'), findsOneWidget);
        expect(find.text('Custom lengths'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    });
  });
}
