import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_task_link.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

/// T019: the pure FocusTimer value, its invariants, and its core transitions.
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
}
