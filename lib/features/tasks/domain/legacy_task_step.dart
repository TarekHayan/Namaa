/// A step an older build stored inside a task (011 FR-029a).
///
/// Tasks have no steps now and nothing creates one. This is the least that is
/// kept to read what is already stored: which step it was and whether it was
/// ticked, so `DetachTaskLinks` can give an idea the state of the step it
/// stood for before the steps are written away.
final class LegacyTaskStep {
  const LegacyTaskStep({required this.id, required this.completed});

  final String id;
  final bool completed;

  @override
  bool operator ==(Object other) =>
      other is LegacyTaskStep && id == other.id && completed == other.completed;

  @override
  int get hashCode => Object.hash(id, completed);
}
