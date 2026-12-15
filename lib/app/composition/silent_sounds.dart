import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/habits/application/habit_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

/// Sounds that play nothing, for device tests: a desktop or simulator runner
/// really plays the app's sounds, and a player still running when a test ends
/// fails it. The sounds have their own tests.
final class SilentFocusChime implements FocusChimePort {
  const SilentFocusChime();

  @override
  Future<void> play() async {}
}

final class SilentHabitSound implements HabitSoundPort {
  const SilentHabitSound();

  @override
  Future<void> prepare() async {}

  @override
  Future<void> play(HabitSoundRequest request) async {}
}

final class SilentCompletionSound implements CompletionSoundPort {
  const SilentCompletionSound();

  @override
  Future<void> prepare() async {}

  @override
  Future<void> play(CompletionSound sound) async {}
}
