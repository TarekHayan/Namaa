import 'package:namma_project/features/habits/application/habit_sound_port.dart';

/// Reads the device's shared completion-sound preference without coupling
/// Habits to another feature.
typedef HabitSoundEnabled = Future<bool> Function();

/// Chooses and plays at most one habit sound per user tap.
///
/// Undos, decrements, resets, non-due habits, failed-save rollbacks, and
/// updates from sync stay silent.
final class HabitSoundService {
  HabitSoundService({
    required HabitSoundPort sound,
    required HabitSoundEnabled isEnabled,
  }) : _sound = sound,
       _isEnabled = isEnabled;

  /// Targets above this play counter ticks only when crossing each 10% step,
  /// at the quieter volume.
  static const int largeTargetThreshold = 12;

  /// Streak counts that earn the milestone sound instead of the regular done
  /// sound (unless completing all due habits of the day wins).
  static const Set<int> milestones = {7, 30, 100};

  static const int _tickSteps = 6;

  final HabitSoundPort _sound;
  final HabitSoundEnabled _isEnabled;

  /// Pure selection logic: decides the single winning sound for a forward
  /// user action from the state before and after the tap, or `null` for
  /// silence.
  static HabitSoundRequest? choose({
    required int countBefore,
    required int countAfter,
    required int target,
    required bool isDue,
    required int streakAfter,
    required bool completesAllDue,
  }) {
    if (!isDue || target <= 0) return null;
    final before = countBefore.clamp(0, target);
    final after = countAfter.clamp(0, target);
    if (after <= before) return null;

    if (before < target && after >= target) {
      if (completesAllDue) return const HabitSoundRequest.allDone();
      if (milestones.contains(streakAfter)) {
        return const HabitSoundRequest.milestone();
      }
      return const HabitSoundRequest.done();
    }

    final isLargeTarget = target > largeTargetThreshold;
    if (isLargeTarget) {
      final decileBefore = (before * 10) ~/ target;
      final decileAfter = (after * 10) ~/ target;
      if (decileAfter <= decileBefore) return null;
    }

    final step = ((after / target) * (_tickSteps - 0.001)).floor().clamp(
      0,
      _tickSteps - 1,
    );
    return HabitSoundRequest.tick(pitchStep: step, quiet: isLargeTarget);
  }

  /// Warms the audio player ahead of the first tap when sounds are on.
  Future<void> prepare() async {
    try {
      if (await _isEnabled()) await _sound.prepare();
    } catch (_) {
      // Cold-start fallback loads on the first play.
    }
  }

  /// Plays [request] if non-null and sounds are enabled. Never throws.
  Future<void> play(HabitSoundRequest? request) async {
    if (request == null) return;
    try {
      if (!await _isEnabled()) return;
      await _sound.play(request);
    } catch (_) {
      // Sound errors must never disrupt checking in a habit.
    }
  }
}
