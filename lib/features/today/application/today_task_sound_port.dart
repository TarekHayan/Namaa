/// The completion sound of a tick made on Home (011 FR-012b). The app wires
/// it to Projects' sound service; Today does not know that feature.
abstract interface class TodayTaskSoundPort {
  /// The person just ticked [taskId] on Home. Called only after the tick was
  /// saved, never for a reopen or a change that came from sync.
  void onUserCompleted(String taskId);
}
