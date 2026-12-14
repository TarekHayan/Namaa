import 'package:namma_project/features/habits/application/habit_sound_port.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';

/// What the Habits UI asks the app's sound service to do: prepare assets when
/// entering the tab and play the single chosen feedback sound on a forward tap.
abstract interface class HabitSoundControl {
  void prepare();

  void play(HabitSoundRequest? request);
}

/// Computes which sound to play immediately on tap from the pre-tap snapshot.
HabitSoundRequest? habitTapSoundRequest({
  required int countBefore,
  required int countAfter,
  required int target,
  required bool isDue,
  required int currentStreakBefore,
  required bool completesAllDue,
}) {
  final streakAfter = countBefore < target && countAfter >= target
      ? currentStreakBefore + 1
      : currentStreakBefore;
  return HabitSoundService.choose(
    countBefore: countBefore,
    countAfter: countAfter,
    target: target,
    isDue: isDue,
    streakAfter: streakAfter,
    completesAllDue: completesAllDue,
  );
}
