/// Plays the short completion chime when a timer finishes live (FR-007).
abstract interface class FocusChimePort {
  /// Plays the chime once. Implementations swallow platform errors.
  Future<void> play();
}
