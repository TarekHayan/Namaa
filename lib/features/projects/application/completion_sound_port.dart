/// Which completion sound plays (011 FR-012b): the largest thing a tick
/// finished.
enum CompletionSound { task, branch, project }

/// Plays one of the three bundled completion sounds. Implementations stop the
/// sound that is still playing, never stop other apps' audio, and swallow
/// every platform error.
abstract interface class CompletionSoundPort {
  Future<void> play(CompletionSound sound);

  /// Loads the task sound ahead of the first tick, so it is heard with the
  /// tick and not after it. Safe to call more than once.
  Future<void> prepare();
}

/// Whether completion sounds are on. A device choice: it is not part of any
/// account and is never synced. On by default.
abstract interface class CompletionSoundPreferencePort {
  Future<bool> isEnabled();

  Future<void> setEnabled({required bool enabled});
}
