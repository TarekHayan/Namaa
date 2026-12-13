import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/domain/focus_xp.dart';

class _InMemoryLocalStore implements LocalStorePort {
  final Map<String, String> _values = {};

  @override
  Future<AppResult<String?>> readPreference(String key) async =>
      AppResult.success(_values[key]);

  @override
  Future<AppResult<void>> savePreference(String key, String value) async {
    _values[key] = value;
    return const AppResult.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// T019 & T043: the pure FocusTimer value, its invariants, and its transitions.
void main() {
  final t0 = DateTime.utc(2026, 11, 24, 10);
  final task = FocusTaskLink(taskId: 'task-1', titleSnapshot: 'Write spec');

  group('FocusTimer.initial', () {
    test('starts as focus, p25_5, idle at 25:00 with no session or task', () {
      final timer = FocusTimer.initial();
      expect(timer.mode, FocusMode.focus);
      expect(timer.preset, FocusPreset.p25x5);
      expect(timer.lengths, FocusPreset.p25x5.lengths);
      expect(timer.status, FocusTimerStatus.idle);
      expect(timer.plannedEndUtc, isNull);
      expect(timer.remaining, const Duration(minutes: 25));
      expect(timer.sessionId, isNull);
      expect(timer.taskLink, isNull);
      expect(timer.remainingAt(t0), const Duration(minutes: 25));
      expect(timer.progressAt(t0), 0.0);
      expect(timer.isDue(t0), isFalse);
    });
  });

  group('FocusTimer invariants', () {
    final p25 = FocusPreset.p25x5.lengths!;

    test('running requires a UTC plannedEndUtc and null remaining', () {
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.running,
          plannedEndUtc: DateTime(2026, 11, 24, 10, 25),
          remaining: null,
          sessionId: 's1',
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.running,
          plannedEndUtc: null,
          remaining: null,
          sessionId: 's1',
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.running,
          plannedEndUtc: t0.add(const Duration(minutes: 25)),
          remaining: const Duration(minutes: 25),
          sessionId: 's1',
        ),
        throwsArgumentError,
      );
    });

    test('idle requires remaining equal to full mode length and no end', () {
      expect(
        () => FocusTimer(
          mode: FocusMode.shortBreak,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 5),
          sessionId: null,
        ),
        returnsNormally,
      );
      for (final badRemaining in [
        null,
        const Duration(minutes: 4, seconds: 59),
        const Duration(minutes: 6),
      ]) {
        expect(
          () => FocusTimer(
            mode: FocusMode.shortBreak,
            preset: FocusPreset.p25x5,
            lengths: p25,
            status: FocusTimerStatus.idle,
            plannedEndUtc: null,
            remaining: badRemaining,
            sessionId: null,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.idle,
          plannedEndUtc: t0,
          remaining: const Duration(minutes: 25),
          sessionId: null,
        ),
        throwsArgumentError,
      );
    });

    test(
      'paused requires 0 < remaining <= mode length and no plannedEndUtc',
      () {
        for (final bad in [
          null,
          Duration.zero,
          const Duration(seconds: -1),
          const Duration(minutes: 25, milliseconds: 1),
        ]) {
          expect(
            () => FocusTimer(
              mode: FocusMode.focus,
              preset: FocusPreset.p25x5,
              lengths: p25,
              status: FocusTimerStatus.paused,
              plannedEndUtc: null,
              remaining: bad,
              sessionId: 's1',
            ),
            throwsArgumentError,
          );
        }
        expect(
          () => FocusTimer(
            mode: FocusMode.focus,
            preset: FocusPreset.p25x5,
            lengths: p25,
            status: FocusTimerStatus.paused,
            plannedEndUtc: t0,
            remaining: const Duration(minutes: 10),
            sessionId: 's1',
          ),
          throwsArgumentError,
        );
      },
    );

    test('sessionId is present iff focus is running or paused', () {
      for (final status in [
        FocusTimerStatus.running,
        FocusTimerStatus.paused,
      ]) {
        for (final badId in [null, '', '   ']) {
          expect(
            () => FocusTimer(
              mode: FocusMode.focus,
              preset: FocusPreset.p25x5,
              lengths: p25,
              status: status,
              plannedEndUtc: status == FocusTimerStatus.running
                  ? t0.add(const Duration(minutes: 25))
                  : null,
              remaining: status == FocusTimerStatus.paused
                  ? const Duration(minutes: 10)
                  : null,
              sessionId: badId,
            ),
            throwsArgumentError,
          );
        }
      }
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: p25,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 25),
          sessionId: 's1',
        ),
        throwsArgumentError,
      );
      for (final breakMode in [FocusMode.shortBreak, FocusMode.longBreak]) {
        expect(
          () => FocusTimer(
            mode: breakMode,
            preset: FocusPreset.p25x5,
            lengths: p25,
            status: FocusTimerStatus.running,
            plannedEndUtc: t0.add(const Duration(minutes: 5)),
            remaining: null,
            sessionId: 's1',
          ),
          throwsArgumentError,
        );
      }
    });

    test('non-custom preset requires matching lengths', () {
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.p25x5,
          lengths: FocusPreset.p50x10.lengths!,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 50),
          sessionId: null,
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusTimer(
          mode: FocusMode.focus,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 30,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: const Duration(minutes: 30),
          sessionId: null,
        ),
        returnsNormally,
      );
    });

    test('FocusCompletion rejects blank session, bad length or non-UTC', () {
      expect(
        () => FocusCompletion(
          sessionId: ' ',
          durationMinutes: 25,
          taskLink: null,
          completedAtUtc: t0,
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusCompletion(
          sessionId: 's1',
          durationMinutes: 0,
          taskLink: null,
          completedAtUtc: t0,
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusCompletion(
          sessionId: 's1',
          durationMinutes: 181,
          taskLink: null,
          completedAtUtc: t0,
        ),
        throwsArgumentError,
      );
      expect(
        () => FocusCompletion(
          sessionId: 's1',
          durationMinutes: 25,
          taskLink: null,
          completedAtUtc: DateTime(2026, 11, 24, 10),
        ),
        throwsArgumentError,
      );
    });
  });

  group('start, pause and resume', () {
    test('start sets plannedEndUtc and sessionId for focus', () {
      final running = FocusTimer.initial().start(t0, 'session-1');
      expect(running.status, FocusTimerStatus.running);
      expect(running.plannedEndUtc, t0.add(const Duration(minutes: 25)));
      expect(running.plannedEndUtc!.isUtc, isTrue);
      expect(running.remaining, isNull);
      expect(running.sessionId, 'session-1');
    });

    test('start on focus rejects a missing or blank sessionId', () {
      expect(() => FocusTimer.initial().start(t0), throwsArgumentError);
      expect(() => FocusTimer.initial().start(t0, '  '), throwsArgumentError);
    });

    test('start on break omits sessionId', () {
      final breakIdle = FocusTimer(
        mode: FocusMode.shortBreak,
        preset: FocusPreset.p25x5,
        lengths: FocusPreset.p25x5.lengths!,
        status: FocusTimerStatus.idle,
        plannedEndUtc: null,
        remaining: const Duration(minutes: 5),
        sessionId: null,
      );
      final running = breakIdle.start(t0, 'ignored-id');
      expect(running.status, FocusTimerStatus.running);
      expect(running.plannedEndUtc, t0.add(const Duration(minutes: 5)));
      expect(running.sessionId, isNull);
    });

    test('pause stores remaining and resume shifts plannedEndUtc', () {
      final started = FocusTimer.initial().start(t0, 'session-1');
      final pausedAt = t0.add(const Duration(minutes: 5));
      final paused = started.pause(pausedAt);
      expect(paused.status, FocusTimerStatus.paused);
      expect(paused.plannedEndUtc, isNull);
      expect(paused.remaining, const Duration(minutes: 20));
      expect(paused.sessionId, 'session-1');
      expect(
        paused.remainingAt(pausedAt.add(const Duration(minutes: 3))),
        const Duration(minutes: 20),
      );
      expect(paused.isDue(pausedAt.add(const Duration(minutes: 30))), isFalse);

      final resumedAt = pausedAt.add(const Duration(minutes: 3));
      final resumed = paused.resume(resumedAt);
      expect(resumed.status, FocusTimerStatus.running);
      expect(resumed.plannedEndUtc, t0.add(const Duration(minutes: 28)));
      expect(resumed.remaining, isNull);
      expect(resumed.sessionId, 'session-1');
    });

    test('pause on an already due run returns the same running value', () {
      final started = FocusTimer.initial().start(t0, 'session-1');
      final end = started.plannedEndUtc!;
      expect(started.pause(end), started);
      expect(started.pause(end.add(const Duration(seconds: 5))), started);
    });

    test('pause with less than 1 ms left returns the same running value', () {
      final started = FocusTimer.initial().start(t0, 'session-1');
      final end = started.plannedEndUtc!;
      final subMsLeft = end.subtract(const Duration(microseconds: 500));
      expect(started.pause(subMsLeft), started);
    });

    test('pause truncates sub-millisecond remainder to whole milliseconds', () {
      final started = FocusTimer.initial().start(t0, 'session-1');
      final paused = started.pause(
        t0.add(const Duration(minutes: 10, microseconds: 500)),
      );
      expect(paused.status, FocusTimerStatus.paused);
      expect(
        paused.remaining,
        const Duration(minutes: 14, seconds: 59, milliseconds: 999),
      );
    });

    test('invalid transitions return the same value', () {
      final idle = FocusTimer.initial();
      expect(idle.pause(t0), idle);
      expect(idle.resume(t0), idle);
      expect(idle.completeAt(t0), (idle, null));

      final running = idle.start(t0, 'session-1');
      expect(running.start(t0, 'session-2'), running);
      expect(running.resume(t0), running);

      final paused = running.pause(t0.add(const Duration(minutes: 5)));
      expect(paused.start(t0, 'session-2'), paused);
      expect(paused.pause(t0), paused);
      expect(paused.completeAt(t0.add(const Duration(minutes: 30))), (
        paused,
        null,
      ));
    });
  });

  group('countdown arithmetic and clock changes', () {
    test('remainingAt, progressAt and isDue across a 25-minute sleep', () {
      final running = FocusTimer.initial().start(t0, 'session-1');
      expect(running.remainingAt(t0), const Duration(minutes: 25));
      expect(running.progressAt(t0), 0.0);
      expect(running.isDue(t0), isFalse);

      final half = t0.add(const Duration(minutes: 12, seconds: 30));
      expect(
        running.remainingAt(half),
        const Duration(minutes: 12, seconds: 30),
      );
      expect(running.progressAt(half), closeTo(0.5, 1e-9));
      expect(running.isDue(half), isFalse);

      final oneMsLeft = t0.add(
        const Duration(minutes: 24, seconds: 59, milliseconds: 999),
      );
      expect(running.remainingAt(oneMsLeft), const Duration(milliseconds: 1));
      expect(running.isDue(oneMsLeft), isFalse);

      final end = t0.add(const Duration(minutes: 25));
      expect(running.remainingAt(end), Duration.zero);
      expect(running.progressAt(end), 1.0);
      expect(running.isDue(end), isTrue);

      final late = end.add(const Duration(minutes: 5));
      expect(running.remainingAt(late), Duration.zero);
      expect(running.progressAt(late), 1.0);
      expect(running.isDue(late), isTrue);
    });

    test('a time-zone change does not change remaining time', () {
      final running = FocusTimer.initial().start(t0, 'session-1');
      final tenMinutesLaterLocal = t0
          .add(const Duration(minutes: 10))
          .toLocal();
      expect(
        running.remainingAt(tenMinutesLaterLocal),
        const Duration(minutes: 15),
      );
      expect(running.progressAt(tenMinutesLaterLocal), closeTo(0.4, 1e-9));
    });

    test(
      'manual backward clock jump keeps real remaining and clamps pause',
      () {
        final running = FocusTimer.initial().start(t0, 'session-1');
        final jumpedBack = t0.subtract(const Duration(minutes: 10));
        expect(running.remainingAt(jumpedBack), const Duration(minutes: 35));
        expect(running.progressAt(jumpedBack), 0.0);
        expect(running.isDue(jumpedBack), isFalse);

        final paused = running.pause(jumpedBack);
        expect(paused.status, FocusTimerStatus.paused);
        expect(paused.remaining, const Duration(minutes: 25));
      },
    );
  });

  group('completeAt', () {
    test('focus moves to short break idle and returns a FocusCompletion', () {
      final customLengths = FocusLengths(
        focusMinutes: 40,
        shortBreakMinutes: 8,
        longBreakMinutes: 18,
      );
      final running = FocusTimer(
        mode: FocusMode.focus,
        preset: FocusPreset.custom,
        lengths: customLengths,
        status: FocusTimerStatus.idle,
        plannedEndUtc: null,
        remaining: const Duration(minutes: 40),
        sessionId: null,
        taskLink: task,
      ).start(t0, 'session-1');
      final end = running.plannedEndUtc!;

      // Before the planned end, completeAt does nothing.
      expect(
        running.completeAt(end.subtract(const Duration(milliseconds: 1))),
        (running, null),
      );

      final (next, completion) = running.completeAt(
        end.add(const Duration(seconds: 12)),
      );
      expect(next.mode, FocusMode.shortBreak);
      expect(next.preset, FocusPreset.custom);
      expect(next.lengths, customLengths);
      expect(next.status, FocusTimerStatus.idle);
      expect(next.plannedEndUtc, isNull);
      expect(next.remaining, const Duration(minutes: 8));
      expect(next.sessionId, isNull);
      expect(next.taskLink, task);
      expect(
        completion,
        FocusCompletion(
          sessionId: 'session-1',
          durationMinutes: 40,
          taskLink: task,
          completedAtUtc: end,
        ),
      );
    });

    test('short or long break moves to focus idle with no completion', () {
      for (final mode in [FocusMode.shortBreak, FocusMode.longBreak]) {
        final lengths = FocusPreset.p50x10.lengths!;
        final running = FocusTimer(
          mode: mode,
          preset: FocusPreset.p50x10,
          lengths: lengths,
          status: FocusTimerStatus.idle,
          plannedEndUtc: null,
          remaining: Duration(minutes: lengths.minutesFor(mode)),
          sessionId: null,
          taskLink: task,
        ).start(t0);

        final (next, completion) = running.completeAt(running.plannedEndUtc!);
        expect(next.mode, FocusMode.focus);
        expect(next.preset, FocusPreset.p50x10);
        expect(next.lengths, lengths);
        expect(next.status, FocusTimerStatus.idle);
        expect(next.remaining, const Duration(minutes: 50));
        expect(next.sessionId, isNull);
        expect(next.taskLink, task);
        expect(completion, isNull);
      }
    });
  });

  group('T043: selectMode, selectPreset, reset, skip, and nudge', () {
    FocusTimer makeIdle({
      FocusMode mode = FocusMode.focus,
      FocusPreset preset = FocusPreset.p25x5,
      FocusLengths? lengths,
      FocusTaskLink? taskLink,
    }) {
      final resolvedLengths = lengths ?? preset.lengths!;
      return FocusTimer(
        mode: mode,
        preset: preset,
        lengths: resolvedLengths,
        status: FocusTimerStatus.idle,
        plannedEndUtc: null,
        remaining: Duration(minutes: resolvedLengths.minutesFor(mode)),
        sessionId: null,
        taskLink: taskLink,
      );
    }

    test(
      'selectMode switches mode to idle, drops sessionId, keeps lengths and task',
      () {
        final idleFocus = makeIdle(taskLink: task);
        expect(
          identical(idleFocus.selectMode(FocusMode.focus), idleFocus),
          isTrue,
        );

        final shortBreak = idleFocus.selectMode(FocusMode.shortBreak);
        expect(shortBreak.mode, FocusMode.shortBreak);
        expect(shortBreak.status, FocusTimerStatus.idle);
        expect(shortBreak.plannedEndUtc, isNull);
        expect(shortBreak.remaining, const Duration(minutes: 5));
        expect(shortBreak.sessionId, isNull);
        expect(shortBreak.preset, FocusPreset.p25x5);
        expect(shortBreak.lengths, FocusPreset.p25x5.lengths);
        expect(shortBreak.taskLink, task);

        // Custom lengths survive selectMode across all modes.
        final customLengths = FocusLengths(
          focusMinutes: 30,
          shortBreakMinutes: 7,
          longBreakMinutes: 20,
        );
        final customIdle = makeIdle(
          preset: FocusPreset.custom,
          lengths: customLengths,
          taskLink: task,
        );
        final customLong = customIdle.selectMode(FocusMode.longBreak);
        expect(customLong.preset, FocusPreset.custom);
        expect(customLong.lengths, customLengths);
        expect(customLong.remaining, const Duration(minutes: 20));
        expect(
          customLong.selectMode(FocusMode.focus).remaining,
          const Duration(minutes: 30),
        );

        // Choosing a mode while running or paused stops like reset.
        final running = idleFocus.start(t0, 'session-1');
        final fromRunningSame = running.selectMode(FocusMode.focus);
        expect(fromRunningSame.status, FocusTimerStatus.idle);
        expect(fromRunningSame.plannedEndUtc, isNull);
        expect(fromRunningSame.remaining, const Duration(minutes: 25));
        expect(fromRunningSame.sessionId, isNull);
        expect(fromRunningSame.taskLink, task);

        final paused = running.pause(t0.add(const Duration(minutes: 5)));
        final fromPausedOther = paused.selectMode(FocusMode.longBreak);
        expect(fromPausedOther.mode, FocusMode.longBreak);
        expect(fromPausedOther.status, FocusTimerStatus.idle);
        expect(fromPausedOther.remaining, const Duration(minutes: 15));
        expect(fromPausedOther.sessionId, isNull);
        expect(fromPausedOther.taskLink, task);
      },
    );

    test(
      'selectPreset switches lengths, stops running/paused, and rejects custom',
      () {
        final idle25 = makeIdle(taskLink: task);
        expect(
          identical(idle25.selectPreset(FocusPreset.p25x5), idle25),
          isTrue,
        );

        final idle50 = idle25.selectPreset(FocusPreset.p50x10);
        expect(idle50.preset, FocusPreset.p50x10);
        expect(
          idle50.lengths,
          FocusLengths(
            focusMinutes: 50,
            shortBreakMinutes: 10,
            longBreakMinutes: 20,
          ),
        );
        expect(idle50.mode, FocusMode.focus);
        expect(idle50.status, FocusTimerStatus.idle);
        expect(idle50.remaining, const Duration(minutes: 50));
        expect(idle50.taskLink, task);

        final backTo25 = idle50.selectPreset(FocusPreset.p25x5);
        expect(backTo25.preset, FocusPreset.p25x5);
        expect(
          backTo25.lengths,
          FocusLengths(
            focusMinutes: 25,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
        );
        expect(backTo25.remaining, const Duration(minutes: 25));

        // Keeps current mode (shortBreak / longBreak) at the new preset's length.
        final break50 = idle25
            .selectMode(FocusMode.longBreak)
            .selectPreset(FocusPreset.p50x10);
        expect(break50.mode, FocusMode.longBreak);
        expect(break50.remaining, const Duration(minutes: 20));

        // Custom cannot be selected directly.
        expect(
          () => idle25.selectPreset(FocusPreset.custom),
          throwsArgumentError,
        );

        // Choosing a preset while running or paused stops like reset.
        final running = idle25.start(t0, 'session-1');
        final sameWhileRunning = running.selectPreset(FocusPreset.p25x5);
        expect(sameWhileRunning.status, FocusTimerStatus.idle);
        expect(sameWhileRunning.plannedEndUtc, isNull);
        expect(sameWhileRunning.remaining, const Duration(minutes: 25));
        expect(sameWhileRunning.sessionId, isNull);
        expect(sameWhileRunning.taskLink, task);

        final paused = running.pause(t0.add(const Duration(minutes: 5)));
        final otherWhilePaused = paused.selectPreset(FocusPreset.p50x10);
        expect(otherWhilePaused.preset, FocusPreset.p50x10);
        expect(otherWhilePaused.status, FocusTimerStatus.idle);
        expect(otherWhilePaused.remaining, const Duration(minutes: 50));
        expect(otherWhilePaused.sessionId, isNull);
        expect(otherWhilePaused.taskLink, task);
      },
    );

    test(
      'setCustomLengths makes the preset custom, stops running/paused and keeps task',
      () {
        final lengths = FocusLengths(
          focusMinutes: 40,
          shortBreakMinutes: 7,
          longBreakMinutes: 18,
        );
        final idle = makeIdle(taskLink: task);
        final custom = idle.setCustomLengths(lengths);
        expect(custom.preset, FocusPreset.custom);
        expect(custom.lengths, lengths);
        expect(custom.status, FocusTimerStatus.idle);
        expect(custom.remaining, const Duration(minutes: 40));
        expect(custom.taskLink, task);
        expect(identical(custom.setCustomLengths(lengths), custom), isTrue);

        final running = idle
            .selectMode(FocusMode.shortBreak)
            .start(t0, 'session-1')
            .setCustomLengths(lengths);
        expect(running.mode, FocusMode.shortBreak);
        expect(running.status, FocusTimerStatus.idle);
        expect(running.plannedEndUtc, isNull);
        expect(running.remaining, const Duration(minutes: 7));
        expect(running.sessionId, isNull);
        expect(running.taskLink, task);

        final paused = idle
            .start(t0, 'session-2')
            .pause(t0.add(const Duration(minutes: 5)))
            .setCustomLengths(lengths);
        expect(paused.status, FocusTimerStatus.idle);
        expect(paused.remaining, const Duration(minutes: 40));
        expect(paused.sessionId, isNull);

        // Running timer already custom with equal lengths still stops.
        final runningCustom = custom.start(t0, 'session-3');
        final stopped = runningCustom.setCustomLengths(lengths);
        expect(stopped.status, FocusTimerStatus.idle);

        // Every mode uses the new length after skip.
        expect(custom.skip().mode, FocusMode.shortBreak);
        expect(custom.skip().remaining, const Duration(minutes: 7));
        expect(
          custom.selectMode(FocusMode.longBreak).remaining,
          const Duration(minutes: 18),
        );
      },
    );

    test('custom lengths drive the break and focus after completions', () {
      final custom = makeIdle().setCustomLengths(
        FocusLengths(
          focusMinutes: 3,
          shortBreakMinutes: 2,
          longBreakMinutes: 4,
        ),
      );
      final running = custom.start(t0, 'session-1');
      final (afterFocus, completion) = running.completeAt(
        running.plannedEndUtc!,
      );
      expect(completion, isNotNull);
      expect(afterFocus.mode, FocusMode.shortBreak);
      expect(afterFocus.status, FocusTimerStatus.idle);
      expect(afterFocus.remaining, const Duration(minutes: 2));
      expect(afterFocus.preset, FocusPreset.custom);

      final breakRunning = afterFocus.start(t0, 'session-2');
      final (afterBreak, none) = breakRunning.completeAt(
        breakRunning.plannedEndUtc!,
      );
      expect(none, isNull);
      expect(afterBreak.mode, FocusMode.focus);
      expect(afterBreak.remaining, const Duration(minutes: 3));
    });

    test(
      'reset returns running or paused timer to idle full length and keeps idle identical',
      () {
        final idle = makeIdle(taskLink: task);
        expect(identical(idle.reset(), idle), isTrue);

        final running = idle.start(t0, 'session-1');
        final resetFromRunning = running.reset();
        expect(resetFromRunning.mode, FocusMode.focus);
        expect(resetFromRunning.preset, FocusPreset.p25x5);
        expect(resetFromRunning.status, FocusTimerStatus.idle);
        expect(resetFromRunning.plannedEndUtc, isNull);
        expect(resetFromRunning.remaining, const Duration(minutes: 25));
        expect(resetFromRunning.sessionId, isNull);
        expect(resetFromRunning.taskLink, task);

        final paused = running.pause(t0.add(const Duration(minutes: 10)));
        final resetFromPaused = paused.reset();
        expect(resetFromPaused, resetFromRunning);

        final customBreakRunning = makeIdle(
          mode: FocusMode.shortBreak,
          preset: FocusPreset.custom,
          lengths: FocusLengths(
            focusMinutes: 30,
            shortBreakMinutes: 7,
            longBreakMinutes: 20,
          ),
          taskLink: task,
        ).start(t0);
        final resetBreak = customBreakRunning.reset();
        expect(resetBreak.mode, FocusMode.shortBreak);
        expect(resetBreak.preset, FocusPreset.custom);
        expect(resetBreak.status, FocusTimerStatus.idle);
        expect(resetBreak.remaining, const Duration(minutes: 7));
        expect(resetBreak.sessionId, isNull);
        expect(resetBreak.taskLink, task);
      },
    );

    test(
      'skip moves focus to shortBreak idle and either break to focus idle',
      () {
        final customLengths = FocusLengths(
          focusMinutes: 30,
          shortBreakMinutes: 7,
          longBreakMinutes: 20,
        );
        final idleFocus = makeIdle(
          preset: FocusPreset.custom,
          lengths: customLengths,
          taskLink: task,
        );
        for (final timer in [
          idleFocus,
          idleFocus.start(t0, 'session-1'),
          idleFocus
              .start(t0, 'session-2')
              .pause(t0.add(const Duration(minutes: 5))),
        ]) {
          final skipped = timer.skip();
          expect(skipped.mode, FocusMode.shortBreak);
          expect(skipped.preset, FocusPreset.custom);
          expect(skipped.lengths, customLengths);
          expect(skipped.status, FocusTimerStatus.idle);
          expect(skipped.plannedEndUtc, isNull);
          expect(skipped.remaining, const Duration(minutes: 7));
          expect(skipped.sessionId, isNull);
          expect(skipped.taskLink, task);
        }

        for (final breakMode in [FocusMode.shortBreak, FocusMode.longBreak]) {
          final idleBreak = makeIdle(
            mode: breakMode,
            preset: FocusPreset.custom,
            lengths: customLengths,
            taskLink: task,
          );
          for (final timer in [
            idleBreak,
            idleBreak.start(t0),
            idleBreak.start(t0).pause(t0.add(const Duration(minutes: 2))),
          ]) {
            final skipped = timer.skip();
            expect(skipped.mode, FocusMode.focus);
            expect(skipped.preset, FocusPreset.custom);
            expect(skipped.lengths, customLengths);
            expect(skipped.status, FocusTimerStatus.idle);
            expect(skipped.plannedEndUtc, isNull);
            expect(skipped.remaining, const Duration(minutes: 30));
            expect(skipped.sessionId, isNull);
            expect(skipped.taskLink, task);
          }
        }
      },
    );

    test(
      'nudge validates delta and updates idle, paused, and running timers per D4',
      () {
        final idle = makeIdle(taskLink: task);
        for (final badDelta in [0, 2, -2]) {
          expect(() => idle.canNudge(badDelta, t0), throwsArgumentError);
          expect(() => idle.nudge(badDelta, t0), throwsArgumentError);
        }

        // Idle: moves length and remaining together, keeps other two lengths.
        final idleUp = idle.nudge(1, t0)!;
        expect(idleUp.preset, FocusPreset.custom);
        expect(
          idleUp.lengths,
          FocusLengths(
            focusMinutes: 26,
            shortBreakMinutes: 5,
            longBreakMinutes: 15,
          ),
        );
        expect(idleUp.status, FocusTimerStatus.idle);
        expect(idleUp.remaining, const Duration(minutes: 26));
        expect(idleUp.taskLink, task);

        final idleDown = idleUp.selectMode(FocusMode.shortBreak).nudge(-1, t0)!;
        expect(idleDown.lengths.shortBreakMinutes, 4);
        expect(idleDown.lengths.focusMinutes, 26);
        expect(idleDown.remaining, const Duration(minutes: 4));

        // Paused: moves length and remaining together, keeps sessionId and status.
        final paused = idle
            .start(t0, 'session-1')
            .pause(t0.add(const Duration(minutes: 10)));
        final pausedDown = paused.nudge(-1, t0)!;
        expect(pausedDown.status, FocusTimerStatus.paused);
        expect(pausedDown.preset, FocusPreset.custom);
        expect(pausedDown.lengths.focusMinutes, 24);
        expect(pausedDown.remaining, const Duration(minutes: 14));
        expect(pausedDown.sessionId, 'session-1');
        expect(pausedDown.taskLink, task);

        // Running 50/10 at 40:00 left: +1 gives 41:00 left and length 51,
        // preset custom; completing it gives durationMinutes 51 and 31 XP.
        final running50 = makeIdle(
          preset: FocusPreset.p50x10,
          taskLink: task,
        ).start(t0, 'session-50');
        final at40Left = t0.add(const Duration(minutes: 10));
        expect(running50.canNudge(1, at40Left), isTrue);
        final nudged51 = running50.nudge(1, at40Left)!;
        expect(nudged51.status, FocusTimerStatus.running);
        expect(nudged51.preset, FocusPreset.custom);
        expect(nudged51.lengths.focusMinutes, 51);
        expect(nudged51.lengths.shortBreakMinutes, 10);
        expect(nudged51.lengths.longBreakMinutes, 20);
        expect(nudged51.sessionId, 'session-50');
        expect(nudged51.taskLink, task);
        expect(nudged51.remainingAt(at40Left), const Duration(minutes: 41));

        final (_, completion) = nudged51.completeAt(nudged51.plannedEndUtc!);
        expect(completion, isNotNull);
        expect(completion!.durationMinutes, 51);
        expect(focusSessionXp(completion.durationMinutes), 31);
      },
    );

    test('nudge refuses boundaries and due running timers without clamping', () {
      // -1 refused at 1:30 left of a running focus, allowed at 2:00 left.
      final running25 = makeIdle().start(t0, 'session-1');
      final at1m30sLeft = t0.add(const Duration(minutes: 23, seconds: 30));
      expect(running25.canNudge(-1, at1m30sLeft), isFalse);
      expect(running25.nudge(-1, at1m30sLeft), isNull);

      final at2m00sLeft = t0.add(const Duration(minutes: 23));
      expect(running25.canNudge(-1, at2m00sLeft), isTrue);
      final nudgedTo1m = running25.nudge(-1, at2m00sLeft)!;
      expect(nudgedTo1m.remainingAt(at2m00sLeft), const Duration(minutes: 1));
      expect(nudgedTo1m.lengths.focusMinutes, 24);

      // -1 refused at 1:30 left of a paused focus.
      final pausedAt1m30s = running25.pause(at1m30sLeft);
      expect(pausedAt1m30s.canNudge(-1, at1m30sLeft), isFalse);
      expect(pausedAt1m30s.nudge(-1, at1m30sLeft), isNull);

      // +1 refused at length 180 (idle and running).
      final maxIdle = makeIdle(
        preset: FocusPreset.custom,
        lengths: FocusLengths(
          focusMinutes: 180,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        ),
      );
      expect(maxIdle.canNudge(1, t0), isFalse);
      expect(maxIdle.nudge(1, t0), isNull);

      final maxRunning = maxIdle.start(t0, 'session-max');
      final midway = t0.add(const Duration(minutes: 80));
      expect(maxRunning.canNudge(1, midway), isFalse);
      expect(maxRunning.nudge(1, midway), isNull);

      // +1 refused when a backward clock jump makes remaining + 1 min > 180 min.
      final len179Running = makeIdle(
        preset: FocusPreset.custom,
        lengths: FocusLengths(
          focusMinutes: 179,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        ),
      ).start(t0, 'session-179');
      final jumpedBack = t0.subtract(const Duration(seconds: 30));
      expect(len179Running.canNudge(1, jumpedBack), isFalse);
      expect(len179Running.nudge(1, jumpedBack), isNull);

      // -1 refused at length 1 (idle and running).
      final minIdle = makeIdle(
        preset: FocusPreset.custom,
        lengths: FocusLengths(
          focusMinutes: 1,
          shortBreakMinutes: 5,
          longBreakMinutes: 15,
        ),
      );
      expect(minIdle.canNudge(-1, t0), isFalse);
      expect(minIdle.nudge(-1, t0), isNull);

      final minRunning = minIdle.start(t0, 'session-min');
      final at30sLeft = t0.add(const Duration(seconds: 30));
      expect(minRunning.canNudge(-1, at30sLeft), isFalse);
      expect(minRunning.nudge(-1, at30sLeft), isNull);
      expect(minRunning.canNudge(1, at30sLeft), isTrue);
      final upFromMin = minRunning.nudge(1, at30sLeft)!;
      expect(upFromMin.lengths.focusMinutes, 2);
      expect(
        upFromMin.remainingAt(at30sLeft),
        const Duration(minutes: 1, seconds: 30),
      );

      // Due running timer cannot be nudged in either direction.
      final end = running25.plannedEndUtc!;
      for (final dueNow in [end, end.add(const Duration(seconds: 10))]) {
        expect(running25.canNudge(1, dueNow), isFalse);
        expect(running25.canNudge(-1, dueNow), isFalse);
        expect(running25.nudge(1, dueNow), isNull);
        expect(running25.nudge(-1, dueNow), isNull);
      }
    });

    test(
      'custom preset round-trips through PreferenceFocusTimerStore while running and paused',
      () async {
        final store = PreferenceFocusTimerStore(_InMemoryLocalStore());
        final runningCustom =
            makeIdle(preset: FocusPreset.p50x10, taskLink: task)
                .start(t0, 'session-custom')
                .nudge(1, t0.add(const Duration(minutes: 10)))!;

        final runningSnap = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: runningCustom,
        );
        expect((await store.save(runningSnap)).failureOrNull, isNull);
        final restoredRunning = (await store.read()).valueOrNull;
        expect(restoredRunning, runningSnap);
        expect(restoredRunning!.timer.preset, FocusPreset.custom);
        expect(restoredRunning.timer.lengths.focusMinutes, 51);

        final pausedCustom = runningCustom.pause(
          t0.add(const Duration(minutes: 15)),
        );
        final pausedSnap = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: pausedCustom,
        );
        expect((await store.save(pausedSnap)).failureOrNull, isNull);
        final restoredPaused = (await store.read()).valueOrNull;
        expect(restoredPaused, pausedSnap);
        expect(restoredPaused!.timer.preset, FocusPreset.custom);
        expect(restoredPaused.timer.lengths.focusMinutes, 51);
        expect(restoredPaused.timer.status, FocusTimerStatus.paused);
      },
    );
  });

  group('T054: linkTask and task-link persistence', () {
    test(
      'linkTask replaces or clears taskLink without touching timer fields and returns identical on same link',
      () {
        final otherTask = FocusTaskLink(
          taskId: 'task-2',
          titleSnapshot: 'Review design',
        );
        final idle = FocusTimer.initial();
        expect(identical(idle.linkTask(null), idle), isTrue);

        final idleLinked = idle.linkTask(task);
        expect(idleLinked.taskLink, task);
        expect(idleLinked.mode, FocusMode.focus);
        expect(idleLinked.preset, FocusPreset.p25x5);
        expect(idleLinked.lengths, FocusPreset.p25x5.lengths);
        expect(idleLinked.status, FocusTimerStatus.idle);
        expect(idleLinked.plannedEndUtc, isNull);
        expect(idleLinked.remaining, const Duration(minutes: 25));
        expect(idleLinked.sessionId, isNull);

        expect(
          identical(
            idleLinked.linkTask(
              FocusTaskLink(taskId: 'task-1', titleSnapshot: 'Write spec'),
            ),
            idleLinked,
          ),
          isTrue,
        );

        final running = idleLinked.start(t0, 'session-link');
        final runningChanged = running.linkTask(otherTask);
        expect(runningChanged.taskLink, otherTask);
        expect(runningChanged.status, FocusTimerStatus.running);
        expect(runningChanged.plannedEndUtc, running.plannedEndUtc);
        expect(runningChanged.remaining, isNull);
        expect(runningChanged.sessionId, 'session-link');
        expect(runningChanged.mode, running.mode);
        expect(runningChanged.preset, running.preset);
        expect(runningChanged.lengths, running.lengths);

        final paused = runningChanged.pause(t0.add(const Duration(minutes: 7)));
        final pausedCleared = paused.linkTask(null);
        expect(pausedCleared.taskLink, isNull);
        expect(pausedCleared.status, FocusTimerStatus.paused);
        expect(pausedCleared.remaining, paused.remaining);
        expect(pausedCleared.plannedEndUtc, isNull);
        expect(pausedCleared.sessionId, 'session-link');
        expect(pausedCleared.mode, paused.mode);
      },
    );

    test(
      'taskLink survives selectMode, selectPreset, reset, skip, start, pause, resume, nudge and completeAt',
      () {
        final timer = FocusTimer.initial()
            .linkTask(task)
            .selectMode(FocusMode.longBreak)
            .selectPreset(FocusPreset.p50x10)
            .nudge(1, t0)!
            .skip() // longBreak -> focus idle
            .start(t0, 'session-chain')
            .pause(t0.add(const Duration(minutes: 10)))
            .resume(t0.add(const Duration(minutes: 13)))
            .nudge(-1, t0.add(const Duration(minutes: 13)))!;
        expect(timer.taskLink, task);

        final reset = timer.reset();
        expect(reset.taskLink, task);

        final restarted = reset.start(t0, 'session-2');
        final (afterComplete, completion) = restarted.completeAt(
          restarted.plannedEndUtc!,
        );
        expect(completion?.taskLink, task);
        expect(afterComplete.taskLink, task);
      },
    );

    test(
      'running and paused timers with a 2000-code-point snapshot round-trip through PreferenceFocusTimerStore',
      () async {
        const wide = '\u{1D400}';
        final longTitle = '  ${wide * 2050}  ';
        final cappedLink = FocusTaskLink.snapshot(
          taskId: 'task-wide',
          title: longTitle,
        );
        expect(cappedLink.titleSnapshot.runes.length, 2000);

        final store = PreferenceFocusTimerStore(_InMemoryLocalStore());
        final running = FocusTimer.initial()
            .linkTask(cappedLink)
            .start(t0, 'session-wide');
        final runningSnap = FocusTimerSnapshot(
          owner: 'owner-a',
          timer: running,
        );
        expect((await store.save(runningSnap)).failureOrNull, isNull);
        expect((await store.read()).valueOrNull, runningSnap);

        final paused = running.pause(t0.add(const Duration(minutes: 5)));
        final pausedSnap = FocusTimerSnapshot(owner: 'owner-a', timer: paused);
        expect((await store.save(pausedSnap)).failureOrNull, isNull);
        expect((await store.read()).valueOrNull, pausedSnap);
      },
    );
  });
}
