/// Plays the task completion sound when the user completes a task on a mind
/// map, honouring the app's completion-sounds preference.
abstract interface class MapSoundPort {
  /// Preloads the sound and reads the current preference ahead of taps.
  void prepare();

  /// Plays the task completion sound immediately when sounds are enabled.
  void playTaskCompleted();
}
