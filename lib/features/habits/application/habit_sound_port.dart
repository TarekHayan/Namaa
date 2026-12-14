/// Which habit feedback sound to play.
enum HabitSoundKind { tick, done, milestone, allDone }

/// A chosen habit sound plus tick pitch/volume parameters.
final class HabitSoundRequest {
  const HabitSoundRequest.tick({required this.pitchStep, required this.quiet})
    : kind = HabitSoundKind.tick;

  const HabitSoundRequest.done()
    : kind = HabitSoundKind.done,
      pitchStep = 0,
      quiet = false;

  const HabitSoundRequest.milestone()
    : kind = HabitSoundKind.milestone,
      pitchStep = 0,
      quiet = false;

  const HabitSoundRequest.allDone()
    : kind = HabitSoundKind.allDone,
      pitchStep = 0,
      quiet = false;

  final HabitSoundKind kind;

  /// Index 0..5 across C5, D5, E5, G5, A5, C6 for counter ticks.
  final int pitchStep;

  /// Uses the quieter tick level when the daily target is above 12.
  final bool quiet;

  @override
  bool operator ==(Object other) =>
      other is HabitSoundRequest &&
      other.kind == kind &&
      other.pitchStep == pitchStep &&
      other.quiet == quiet;

  @override
  int get hashCode => Object.hash(kind, pitchStep, quiet);
}

/// Plays one of the bundled habit sounds. Implementations stop any previous
/// habit sound, never interrupt other apps' audio, and swallow platform errors.
abstract interface class HabitSoundPort {
  Future<void> prepare();

  Future<void> play(HabitSoundRequest request);
}
