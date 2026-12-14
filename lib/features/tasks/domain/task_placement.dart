/// Where a project task sits (011): the project it belongs to, the branch
/// under which it hangs (none means directly under the project) and its
/// position among its siblings. A task either has a placement for its whole
/// life or never has one.
final class TaskPlacement {
  /// The asserts run in debug builds; `Task.restore` checks the same rules
  /// with errors in every build (a const constructor cannot throw).
  const TaskPlacement({
    required this.projectId,
    this.branchId,
    required this.sortKey,
  }) : assert(projectId != '', 'projectId must not be blank'),
       assert(branchId != '', 'branchId must not be blank'),
       assert(sortKey == sortKey, 'sortKey must not be NaN');

  /// Throws [ArgumentError] when a rule is broken: ids not blank, key finite.
  void validate() {
    if (projectId.trim().isEmpty) {
      throw ArgumentError.value(projectId, 'projectId', 'must not be blank');
    }
    if (branchId != null && branchId!.trim().isEmpty) {
      throw ArgumentError.value(branchId, 'branchId', 'must not be blank');
    }
    if (!sortKey.isFinite) {
      throw ArgumentError.value(sortKey, 'sortKey', 'must be finite');
    }
  }

  final String projectId;
  final String? branchId;
  final double sortKey;

  /// The same project with another branch and/or position.
  TaskPlacement moved({Object? branchId = _unchanged, double? sortKey}) =>
      TaskPlacement(
        projectId: projectId,
        branchId: identical(branchId, _unchanged)
            ? this.branchId
            : branchId as String?,
        sortKey: sortKey ?? this.sortKey,
      );

  static const Object _unchanged = Object();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaskPlacement &&
          projectId == other.projectId &&
          branchId == other.branchId &&
          sortKey == other.sortKey;

  @override
  int get hashCode => Object.hash(projectId, branchId, sortKey);

  @override
  String toString() =>
      'TaskPlacement($projectId, branch: $branchId, key: $sortKey)';
}
