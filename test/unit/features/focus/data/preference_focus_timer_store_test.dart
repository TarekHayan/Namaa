import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

import '../../../../support/foundation_test_support.dart';

/// A preferences table in memory, matching `local_intro_store_test.dart`.
class _Preferences implements LocalStorePort {
  _Preferences({this.failReads = false, this.failWrites = false});

  final Map<String, String> saved = {};
  bool failReads;
  final bool failWrites;
  final Map<String, Completer<AppResult<String?>>> pendingReads = {};

  AppFailure get _failure => AppFailure(
    category: AppFailureCategory.persistence,
    recoverable: true,
    messageKey: 'test.failure',
    occurredAt: DateTime.utc(2026, 11, 24),
  );

  @override
  Future<AppResult<String?>> readPreference(String key) {
    final pending = pendingReads[key];
    if (pending != null) return pending.future;
    return Future<AppResult<String?>>.value(
      failReads
          ? AppResult<String?>.failure(_failure)
          : AppResult<String?>.success(saved[key]),
    );
  }

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    if (failWrites) return AppResult<void>.failure(_failure);
    saved[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Throws once on the first timer-key write, then behaves normally.
class _ThrowOncePreferences extends _Preferences {
  bool thrown = false;

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    if (!thrown) {
      thrown = true;
      throw StateError('write exploded');
    }
    return super.savePreference(key, value);
  }
}

/// T021: device timer state and choices over `LocalStorePort`.
void main() {
  final t0 = DateTime.utc(2026, 11, 24, 10);
  final task = FocusTaskLink(taskId: 'task-1', titleSnapshot: 'Review PR');

  Map<String, dynamic> validRunningJson() => {
    'v': 1,
    'owner': 'owner-a',
    'mode': 'focus',
    'preset': 'p25_5',
    'lengths': {'focus': 25, 'short_break': 5, 'long_break': 15},
    'status': 'running',
    'planned_end_utc': '2026-11-24T10:25:00.000000Z',
    'session_id': 'session-1',
    'task': {'id': 'task-1', 'title': 'Review PR'},
  };

  Map<String, dynamic> validIdleJson() => {
    'v': 1,
    'owner': 'owner-a',
    'mode': 'focus',
    'preset': 'p25_5',
    'lengths': {'focus': 25, 'short_break': 5, 'long_break': 15},
    'status': 'idle',
    'remaining_ms': 1500000,
    'session_id': null,
    'task': null,
  };

  group('PreferenceFocusTimerStore timer snapshot', () {
    test('read returns null when absent or empty', () async {
      final prefs = _Preferences();
      final store = PreferenceFocusTimerStore(prefs);
      expect((await store.read()).valueOrNull, isNull);
      expect((await store.read()).failureOrNull, isNull);

      prefs.saved[PreferenceFocusTimerStore.timerKey] = '';
      expect((await store.read()).valueOrNull, isNull);
      expect((await store.read()).failureOrNull, isNull);
    });

    test(
      'round-trips idle, running, and paused snapshots with exact JSON',
      () async {
        final prefs = _Preferences();
        final store = PreferenceFocusTimerStore(prefs);

        // Idle focus with no task.
        final idleSnapshot = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial(),
        );
        expect((await store.save(idleSnapshot)).failureOrNull, isNull);
        final idleRaw =
            jsonDecode(prefs.saved[PreferenceFocusTimerStore.timerKey]!)
                as Map<String, dynamic>;
        expect(idleRaw, validIdleJson());
        expect(idleRaw.containsKey('planned_end_utc'), isFalse);
        expect((await store.read()).valueOrNull, idleSnapshot);

        // Running focus with microsecond timestamp and task link.
        final runningTimer = FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: FocusPreset.p25x5.lengths!,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 25),
          sessionId: null,
          taskLink: task,
        ).start(t0.add(const Duration(microseconds: 1234)), 'session-1');
        final runningSnapshot = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: runningTimer,
        );
        await store.save(runningSnapshot);
        final runningRaw =
            jsonDecode(prefs.saved[PreferenceFocusTimerStore.timerKey]!)
                as Map<String, dynamic>;
        expect(runningRaw['v'], 1);
        expect(runningRaw['owner'], 'owner-a');
        expect(runningRaw['planned_end_utc'], '2026-11-24T10:25:00.001234Z');
        expect(runningRaw.containsKey('remaining_ms'), isFalse);
        expect(runningRaw['session_id'], 'session-1');
        expect(runningRaw['task'], {'id': 'task-1', 'title': 'Review PR'});
        expect((await store.read()).valueOrNull, runningSnapshot);

        // Whole-second UTC still formats with six fractional digits.
        final wholeSecondSnapshot = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial().start(t0, 'session-2'),
        );
        expect(
          (jsonDecode(
                PreferenceFocusTimerStore.encodeSnapshot(wholeSecondSnapshot),
              )
              as Map<String, dynamic>)['planned_end_utc'],
          '2026-11-24T10:25:00.000000Z',
        );

        // Paused custom break (no session_id).
        final customLengths = FocusLengths(
          focusMinutes: 30,
          shortBreakMinutes: 7,
          longBreakMinutes: 20,
        );
        final pausedBreak = FocusTimerSnapshot(
          owner: 'owner-b',
          timer: FocusTimer(
            mode: FocusMode.longBreak,
            preset: FocusPreset.custom,
            lengths: customLengths,
            status: FocusTimerStatus.paused,
            plannedEndUtc: null,
            remaining: const Duration(minutes: 12, seconds: 34),
            sessionId: null,
            taskLink: task,
          ),
        );
        await store.save(pausedBreak);
        final pausedRaw =
            jsonDecode(prefs.saved[PreferenceFocusTimerStore.timerKey]!)
                as Map<String, dynamic>;
        expect(pausedRaw.containsKey('planned_end_utc'), isFalse);
        expect(pausedRaw['remaining_ms'], 754000);
        expect(pausedRaw['session_id'], isNull);
        final restored = (await store.read()).valueOrNull;
        expect(restored, pausedBreak);
        expect(restored!.owner, 'owner-b');

        // A timer paused at a sub-millisecond instant comes back equal.
        final subMsPaused = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: FocusTimer.initial()
              .start(t0, 'session-subms')
              .pause(t0.add(const Duration(minutes: 5, microseconds: 500))),
        );
        await store.save(subMsPaused);
        expect((await store.read()).valueOrNull, subMsPaused);
      },
    );

    test('clear writes an empty string and makes read return null', () async {
      final prefs = _Preferences();
      final store = PreferenceFocusTimerStore(prefs);
      await store.save(
        FocusTimerSnapshot(owner: 'owner-a', timer: FocusTimer.initial()),
      );
      expect((await store.clear()).failureOrNull, isNull);
      expect(prefs.saved[PreferenceFocusTimerStore.timerKey], '');
      expect((await store.read()).valueOrNull, isNull);
    });

    test('invalid or malformed JSON never throws and returns null', () async {
      final prefs = _Preferences();
      final store = PreferenceFocusTimerStore(prefs);

      final badPayloads = <String>[
        '{not json',
        '[]',
        '"hello"',
        '123',
        'true',
        'null',
        jsonEncode({...validIdleJson(), 'v': 2}),
        jsonEncode({...validIdleJson(), 'v': '1'}),
        jsonEncode({...validIdleJson(), 'v': 1.5}),
        jsonEncode(validIdleJson()..remove('v')),
        jsonEncode({...validIdleJson(), 'owner': 123}),
        jsonEncode({...validIdleJson(), 'owner': '   '}),
        jsonEncode(validIdleJson()..remove('owner')),
        jsonEncode({...validIdleJson(), 'mode': 'nap'}),
        jsonEncode({...validIdleJson(), 'mode': 1}),
        jsonEncode(validIdleJson()..remove('mode')),
        jsonEncode({...validIdleJson(), 'preset': 'p15_5'}),
        jsonEncode({...validIdleJson(), 'preset': 25}),
        jsonEncode(validIdleJson()..remove('preset')),
        jsonEncode({...validIdleJson(), 'status': 'completed'}),
        jsonEncode({...validIdleJson(), 'status': 0}),
        jsonEncode(validIdleJson()..remove('status')),
        jsonEncode({...validIdleJson(), 'lengths': '25/5/15'}),
        jsonEncode({
          ...validIdleJson(),
          'lengths': {'focus': '25', 'short_break': 5, 'long_break': 15},
        }),
        jsonEncode({
          ...validIdleJson(),
          'lengths': {'focus': 25.5, 'short_break': 5, 'long_break': 15},
        }),
        jsonEncode({
          ...validIdleJson(),
          'lengths': {'focus': 25, 'short_break': 5},
        }),
        // Preset mismatch.
        jsonEncode({
          ...validIdleJson(),
          'lengths': {'focus': 50, 'short_break': 10, 'long_break': 20},
          'remaining_ms': 3000000,
        }),
        // Custom lengths out of 1..180.
        jsonEncode({
          ...validIdleJson(),
          'preset': 'custom',
          'lengths': {'focus': 0, 'short_break': 5, 'long_break': 15},
          'remaining_ms': 0,
        }),
        jsonEncode({
          ...validIdleJson(),
          'preset': 'custom',
          'lengths': {'focus': 181, 'short_break': 5, 'long_break': 15},
          'remaining_ms': 181 * 60000,
        }),
        // Remaining rules.
        jsonEncode(validIdleJson()..remove('remaining_ms')),
        jsonEncode({...validIdleJson(), 'remaining_ms': '1500000'}),
        jsonEncode({...validIdleJson(), 'remaining_ms': 1499999}),
        jsonEncode({
          ...validIdleJson(),
          'status': 'paused',
          'remaining_ms': 0,
          'session_id': 's1',
        }),
        jsonEncode({
          ...validIdleJson(),
          'status': 'paused',
          'remaining_ms': 1500001,
          'session_id': 's1',
        }),
        // Running rules.
        jsonEncode(validRunningJson()..remove('planned_end_utc')),
        jsonEncode({...validRunningJson(), 'planned_end_utc': 123}),
        jsonEncode({...validRunningJson(), 'planned_end_utc': 'bad-date'}),
        jsonEncode({
          ...validRunningJson(),
          'planned_end_utc': '2026-11-24T10:25:00.000000',
        }),
        jsonEncode(validRunningJson()..remove('session_id')),
        jsonEncode({...validRunningJson(), 'session_id': 42}),
        jsonEncode({...validRunningJson(), 'session_id': '   '}),
        // Fields present when they must be absent.
        jsonEncode({
          ...validIdleJson(),
          'planned_end_utc': '2026-11-24T10:25:00.000000Z',
        }),
        jsonEncode({...validIdleJson(), 'session_id': 's1'}),
        jsonEncode({...validRunningJson(), 'remaining_ms': 900000}),
        jsonEncode({
          ...validRunningJson(),
          'mode': 'short_break',
          'session_id': 's1',
        }),
        // Bad task link shapes.
        jsonEncode({...validIdleJson(), 'task': 'task-1'}),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': 1, 'title': 'Review'},
        }),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': '1', 'title': 2},
        }),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': '1'},
        }),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': ' ', 'title': 'Review'},
        }),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': '1', 'title': ' Review '},
        }),
        jsonEncode({
          ...validIdleJson(),
          'task': {'id': '1', 'title': 'a' * 2001},
        }),
      ];

      for (final payload in badPayloads) {
        prefs.saved[PreferenceFocusTimerStore.timerKey] = payload;
        final read = await store.read();
        expect(read.failureOrNull, isNull, reason: payload);
        expect(read.valueOrNull, isNull, reason: payload);
      }
    });

    test(
      'read, save, and clear return persistence failure without throwing',
      () async {
        final failingRead = PreferenceFocusTimerStore(
          _Preferences(failReads: true),
        );
        final readResult = await failingRead.read();
        expect(
          readResult.failureOrNull?.category,
          AppFailureCategory.persistence,
        );

        final failingWrite = PreferenceFocusTimerStore(
          _Preferences(failWrites: true),
        );
        final saveResult = await failingWrite.save(
          FocusTimerSnapshot(owner: 'owner-a', timer: FocusTimer.initial()),
        );
        expect(
          saveResult.failureOrNull?.category,
          AppFailureCategory.persistence,
        );
        final clearResult = await failingWrite.clear();
        expect(
          clearResult.failureOrNull?.category,
          AppFailureCategory.persistence,
        );
      },
    );
  });

  group('PreferenceFocusTimerStore device choices', () {
    test(
      'defaults and persistence for chime, floating timer, and prompt',
      () async {
        final prefs = _Preferences();
        final store = PreferenceFocusTimerStore(prefs);

        expect(await store.readChimeMuted(), isFalse);
        expect(await store.readFloatingTimer(), isFalse);
        expect(await store.readNotificationsAsked(), isFalse);
        expect(
          prefs.saved.containsKey(
            PreferenceFocusTimerStore.notificationsAskedKey,
          ),
          isFalse,
        );

        await store.saveChimeMuted(true);
        await store.saveFloatingTimer(true);
        await store.markNotificationsAsked();
        expect(prefs.saved[PreferenceFocusTimerStore.chimeMutedKey], 'true');
        expect(prefs.saved[PreferenceFocusTimerStore.floatingTimerKey], 'true');
        expect(
          prefs.saved[PreferenceFocusTimerStore.notificationsAskedKey],
          'true',
        );

        final nextRun = PreferenceFocusTimerStore(prefs);
        expect(await nextRun.readChimeMuted(), isTrue);
        expect(await nextRun.readFloatingTimer(), isTrue);
        expect(await nextRun.readNotificationsAsked(), isTrue);

        await nextRun.saveChimeMuted(false);
        await nextRun.saveFloatingTimer(false);
        expect(
          await PreferenceFocusTimerStore(prefs).readChimeMuted(),
          isFalse,
        );
        expect(
          await PreferenceFocusTimerStore(prefs).readFloatingTimer(),
          isFalse,
        );
      },
    );

    test(
      'failed flag reads default to false without caching, and saved choices win',
      () async {
        final recoverablePrefs = _Preferences(failReads: true)
          ..saved[PreferenceFocusTimerStore.chimeMutedKey] = 'true'
          ..saved[PreferenceFocusTimerStore.floatingTimerKey] = 'true'
          ..saved[PreferenceFocusTimerStore.notificationsAskedKey] = 'true';
        final recoverableStore = PreferenceFocusTimerStore(recoverablePrefs);
        expect(await recoverableStore.readChimeMuted(), isFalse);
        expect(await recoverableStore.readFloatingTimer(), isFalse);
        expect(await recoverableStore.readNotificationsAsked(), isFalse);

        // Next read retries instead of serving a cached false.
        recoverablePrefs.failReads = false;
        expect(await recoverableStore.readChimeMuted(), isTrue);
        expect(await recoverableStore.readFloatingTimer(), isTrue);
        expect(await recoverableStore.readNotificationsAsked(), isTrue);

        // A choice saved after a failed read still wins even if reads fail.
        final savedOverFailPrefs = _Preferences(failReads: true);
        final savedOverFailStore = PreferenceFocusTimerStore(
          savedOverFailPrefs,
        );
        expect(await savedOverFailStore.readChimeMuted(), isFalse);
        await savedOverFailStore.saveChimeMuted(true);
        expect(await savedOverFailStore.readChimeMuted(), isTrue);

        final prefs = _Preferences(failWrites: true);
        final store = PreferenceFocusTimerStore(prefs);
        await store.saveChimeMuted(true);
        await store.saveFloatingTimer(true);
        await store.markNotificationsAsked();
        expect(await store.readChimeMuted(), isTrue);
        expect(await store.readFloatingTimer(), isTrue);
        expect(await store.readNotificationsAsked(), isTrue);

        final restarted = PreferenceFocusTimerStore(prefs);
        expect(await restarted.readChimeMuted(), isFalse);
        expect(await restarted.readFloatingTimer(), isFalse);
        expect(await restarted.readNotificationsAsked(), isFalse);
      },
    );

    test('concurrent choice writes land in order', () async {
      final prefs = _Preferences();
      final store = PreferenceFocusTimerStore(prefs);
      await Future.wait([
        store.saveChimeMuted(true),
        store.saveChimeMuted(false),
        store.saveChimeMuted(true),
      ]);
      expect(prefs.saved[PreferenceFocusTimerStore.chimeMutedKey], 'true');
      expect(await PreferenceFocusTimerStore(prefs).readChimeMuted(), isTrue);
    });

    test(
      'a save while a read is waiting is not overwritten by the read',
      () async {
        final prefs = _Preferences();
        final chimeRead = Completer<AppResult<String?>>();
        final floatingRead = Completer<AppResult<String?>>();
        final askedRead = Completer<AppResult<String?>>();
        prefs.pendingReads[PreferenceFocusTimerStore.chimeMutedKey] = chimeRead;
        prefs.pendingReads[PreferenceFocusTimerStore.floatingTimerKey] =
            floatingRead;
        prefs.pendingReads[PreferenceFocusTimerStore.notificationsAskedKey] =
            askedRead;

        final store = PreferenceFocusTimerStore(prefs);
        final pendingChime = store.readChimeMuted();
        final pendingFloating = store.readFloatingTimer();
        final pendingAsked = store.readNotificationsAsked();

        await store.saveChimeMuted(true);
        await store.saveFloatingTimer(true);
        await store.markNotificationsAsked();

        chimeRead.complete(const AppResult.success('false'));
        floatingRead.complete(const AppResult.success('false'));
        askedRead.complete(const AppResult.success(null));

        expect(await pendingChime, isTrue);
        expect(await pendingFloating, isTrue);
        expect(await pendingAsked, isTrue);
        expect(await store.readChimeMuted(), isTrue);
        expect(await store.readFloatingTimer(), isTrue);
        expect(await store.readNotificationsAsked(), isTrue);
      },
    );
  });

  group('PreferenceFocusTimerStore over the encrypted database', () {
    final key = List<int>.generate(32, (i) => 0x40 + i);
    late TemporaryDatabasePath path;

    setUp(() => path = TemporaryDatabasePath());
    tearDown(() => path.dispose());

    test('timer state and device choices survive a database restart', () async {
      final file = path.allocate();
      var database = await FoundationDatabase.openEncrypted(
        path: file,
        key: key,
      );
      var store = PreferenceFocusTimerStore(DriftLocalStore(database));
      final snapshot = FocusTimerSnapshot(
        owner: 'owner-a',
        timer: FocusTimer.initial().start(t0, 'session-1'),
      );
      expect((await store.save(snapshot)).failureOrNull, isNull);
      await store.saveChimeMuted(true);
      await store.saveFloatingTimer(true);
      await store.markNotificationsAsked();
      await database.close();

      database = await FoundationDatabase.openEncrypted(path: file, key: key);
      store = PreferenceFocusTimerStore(DriftLocalStore(database));
      expect((await store.read()).valueOrNull, snapshot);
      expect(await store.readChimeMuted(), isTrue);
      expect(await store.readFloatingTimer(), isTrue);
      expect(await store.readNotificationsAsked(), isTrue);
      expect((await store.clear()).failureOrNull, isNull);
      await database.close();

      database = await FoundationDatabase.openEncrypted(path: file, key: key);
      store = PreferenceFocusTimerStore(DriftLocalStore(database));
      expect((await store.read()).valueOrNull, isNull);
      await database.close();
    });
  });

  test('a rejected write does not block later writes', () async {
    final prefs = _ThrowOncePreferences();
    final store = PreferenceFocusTimerStore(prefs);
    final snapshot = FocusTimerSnapshot(
      owner: 'owner-a',
      timer: FocusTimer.initial().start(t0, 'session-1'),
    );

    await expectLater(store.save(snapshot), throwsStateError);
    final second = await store.save(snapshot);

    expect(second.failureOrNull, isNull);
    expect((await store.read()).valueOrNull, snapshot);
  });
}
