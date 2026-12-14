import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_order.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/domain/task_rules.dart';

/// What the user may set when adding a task inside a project. A project task
/// has no date by default (011).
final class ProjectTaskDetails {
  const ProjectTaskDetails({
    this.description,
    this.scheduledDate,
    this.scheduledTime,
    this.targetDeadline,
    this.targetDeadlineUtcOffsetMinutes,
    this.category = TaskCategory.work,
    this.quadrant = EisenhowerQuadrant.urgentImportant,
    this.estimatedDurationMinutes,
    this.focusPlan,
  });

  final String? description;
  final DateTime? scheduledDate;
  final DateTime? scheduledTime;
  final DateTime? targetDeadline;
  final int? targetDeadlineUtcOffsetMinutes;
  final TaskCategory category;

  /// The task's priority (Eisenhower quadrant).
  final EisenhowerQuadrant quadrant;
  final int? estimatedDurationMinutes;
  final TaskFocusPlan? focusPlan;
}

/// The deleted versions of what one delete removed, kept by presentation so
/// the user can undo a single task or note delete with `restore`.
final class DeletedProjectRecords {
  const DeletedProjectRecords({
    this.tasks = const <Task>[],
    this.items = const <ProjectItem>[],
  });

  final List<Task> tasks;
  final List<ProjectItem> items;
}

/// Account-scoped local-first commands of Projects. Each one checks the active
/// account before and after reading, writes everything it touches (and the
/// outbox rows) in one transaction with one shared `updatedAt`, returns an
/// [AppResult], and never throws.
final class ProjectCommands {
  ProjectCommands({
    required ProjectRepository repository,
    required CloudSessionPort session,
    InstantProvider? nowUtc,
    IdProvider? nextId,
    IdProvider? nextOperationId,
  }) : _repository = repository,
       _session = session,
       _nowUtc = nowUtc ?? systemUtcNow,
       _nextId = nextId ?? newUuidV4,
       _nextOperationId = nextOperationId ?? newUuidV4;

  final ProjectRepository _repository;
  final CloudSessionPort _session;
  final InstantProvider _nowUtc;
  final IdProvider _nextId;
  final IdProvider _nextOperationId;

  // --- projects --------------------------------------------------------------

  Future<AppResult<Project>> create({
    required String name,
    String? description,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    String? expectedAccountId,
  }) => _act<Project>(expectedAccountId, (owner) async {
    final failure = _requireText(name, 'projects.validation.name_required');
    if (failure != null) return AppResult.failure(failure);
    final draft = _Draft(_nowUtc(), _nextOperationId);
    final project = Project.create(
      id: _nextId(),
      accountId: owner,
      name: name,
      description: description,
      startDate: startDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      createdAt: draft.now,
    );
    draft.project(project, ChangeKind.create);
    return AppResult.success(draft.plan(project));
  });

  Future<AppResult<Project>> edit({
    required String projectId,
    String? name,
    String? description,
    bool clearDescription = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    bool clearDeadline = false,
    String? expectedAccountId,
  }) => _act<Project>(expectedAccountId, (owner) async {
    if (name != null) {
      final failure = _requireText(name, 'projects.validation.name_required');
      if (failure != null) return AppResult.failure(failure);
    }
    final project = await _liveProject(owner, projectId);
    if (project.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final current = project.valueOrNull!;
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), current.updatedAt),
      _nextOperationId,
    );
    final changed = current.copyWith(
      name: name,
      description: clearDescription ? null : description ?? current.description,
      startDate: clearStartDate ? null : startDate ?? current.startDate,
      deadline: clearDeadline ? null : deadline ?? current.deadline,
      deadlineUtcOffsetMinutes: clearDeadline
          ? null
          : deadlineUtcOffsetMinutes ?? current.deadlineUtcOffsetMinutes,
      updatedAt: draft.now,
    );
    draft.project(changed, ChangeKind.update);
    return AppResult.success(draft.plan(changed));
  });

  /// Deletes the project and everything in it (branches, notes, tasks).
  Future<AppResult<void>> delete(
    String projectId, {
    String? expectedAccountId,
  }) => _act<void>(expectedAccountId, (owner) async {
    final tree = await _liveTree(owner, projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    final nodes = _everyNode(value);
    final draft = _Draft(
      advancedVersionInstant(
        _nowUtc(),
        _latest(value.project.updatedAt, nodes),
      ),
      _nextOperationId,
    );
    _deleteNodes(draft, nodes);
    draft.project(value.project.markDeleted(draft.now), ChangeKind.delete);
    return AppResult.success(draft.plan(null));
  });

  // --- branches --------------------------------------------------------------

  Future<AppResult<ProjectItem>> addBranch({
    required String projectId,
    String? parentBranchId,
    required String title,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    String? expectedAccountId,
  }) => _act<ProjectItem>(expectedAccountId, (owner) async {
    final failure = _requireText(title, 'projects.validation.title_required');
    if (failure != null) return AppResult.failure(failure);
    final tree = await _liveTree(owner, projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    final parent = _requireParent(value, parentBranchId);
    if (parent != null) return AppResult.failure(parent);
    final draft = _Draft(_nowUtc(), _nextOperationId);
    final branch = ProjectItem.create(
      id: _nextId(),
      accountId: owner,
      projectId: projectId,
      kind: ProjectItemKind.branch,
      parentBranchId: parentBranchId,
      title: title,
      startDate: startDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      sortKey: _endKey(value, parentBranchId),
      createdAt: draft.now,
    );
    draft.item(branch, ChangeKind.create);
    return AppResult.success(draft.plan(branch));
  });

  Future<AppResult<ProjectItem>> editBranch({
    required String branchId,
    String? title,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    bool clearDeadline = false,
    String? expectedAccountId,
  }) => _act<ProjectItem>(expectedAccountId, (owner) async {
    if (title != null) {
      final failure = _requireText(title, 'projects.validation.title_required');
      if (failure != null) return AppResult.failure(failure);
    }
    final read = await _liveItem(owner, branchId, ProjectItemKind.branch);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final current = read.valueOrNull!;
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), current.updatedAt),
      _nextOperationId,
    );
    final changed = current.copyWith(
      title: title,
      startDate: clearStartDate ? null : startDate ?? current.startDate,
      deadline: clearDeadline ? null : deadline ?? current.deadline,
      deadlineUtcOffsetMinutes: clearDeadline
          ? null
          : deadlineUtcOffsetMinutes ?? current.deadlineUtcOffsetMinutes,
      updatedAt: draft.now,
    );
    draft.item(changed, ChangeKind.update);
    return AppResult.success(draft.plan(changed));
  });

  /// Deletes the branch and every branch, note and task under it.
  Future<AppResult<void>> deleteBranch(
    String branchId, {
    String? expectedAccountId,
  }) => _act<void>(expectedAccountId, (owner) async {
    final read = await _liveItem(owner, branchId, ProjectItemKind.branch);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final branch = read.valueOrNull!;
    final tree = await _liveTree(owner, branch.projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    if (value.branchById(branchId) == null) {
      return AppResult.failure(_notFound());
    }
    final nodes = <ProjectNode>[
      ProjectNode.ofItem(branch),
      ...value.descendantsOf(branchId),
    ];
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), _latest(branch.updatedAt, nodes)),
      _nextOperationId,
    );
    _deleteNodes(draft, nodes);
    return AppResult.success(draft.plan(null));
  });

  // --- notes -----------------------------------------------------------------

  Future<AppResult<ProjectItem>> addNote({
    required String projectId,
    String? parentBranchId,
    required String text,
    String? expectedAccountId,
  }) => _act<ProjectItem>(expectedAccountId, (owner) async {
    final failure = _requireText(text, 'projects.validation.text_required');
    if (failure != null) return AppResult.failure(failure);
    final tree = await _liveTree(owner, projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    final parent = _requireParent(value, parentBranchId);
    if (parent != null) return AppResult.failure(parent);
    final draft = _Draft(_nowUtc(), _nextOperationId);
    final note = ProjectItem.create(
      id: _nextId(),
      accountId: owner,
      projectId: projectId,
      kind: ProjectItemKind.note,
      parentBranchId: parentBranchId,
      title: text,
      sortKey: _endKey(value, parentBranchId),
      createdAt: draft.now,
    );
    draft.item(note, ChangeKind.create);
    return AppResult.success(draft.plan(note));
  });

  Future<AppResult<ProjectItem>> editNote({
    required String noteId,
    required String text,
    String? expectedAccountId,
  }) => _act<ProjectItem>(expectedAccountId, (owner) async {
    final failure = _requireText(text, 'projects.validation.text_required');
    if (failure != null) return AppResult.failure(failure);
    final read = await _liveItem(owner, noteId, ProjectItemKind.note);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final current = read.valueOrNull!;
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), current.updatedAt),
      _nextOperationId,
    );
    final changed = current.copyWith(title: text, updatedAt: draft.now);
    draft.item(changed, ChangeKind.update);
    return AppResult.success(draft.plan(changed));
  });

  /// Deletes one note. The result holds the deleted version for `restore`.
  Future<AppResult<DeletedProjectRecords>> deleteNote(
    String noteId, {
    String? expectedAccountId,
  }) => _act<DeletedProjectRecords>(expectedAccountId, (owner) async {
    final read = await _liveItem(owner, noteId, ProjectItemKind.note);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final current = read.valueOrNull!;
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), current.updatedAt),
      _nextOperationId,
    );
    final deleted = current.markDeleted(draft.now);
    draft.item(deleted, ChangeKind.delete);
    return AppResult.success(
      draft.plan(DeletedProjectRecords(items: [deleted])),
    );
  });

  // --- tasks -----------------------------------------------------------------

  /// Adds a task at the end of [branchId] (or of the project). Validation is
  /// the one of `TaskCommands`; the task has no date unless [details] gives
  /// one. Ticking and editing it afterwards go through the Tasks services.
  Future<AppResult<Task>> addTask({
    required String projectId,
    String? branchId,
    required String title,
    ProjectTaskDetails? details,
    String? expectedAccountId,
  }) => _act<Task>(expectedAccountId, (owner) async {
    final failure = _requireText(title, 'projects.validation.title_required');
    if (failure != null) return AppResult.failure(failure);
    final tree = await _liveTree(owner, projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    final parent = _requireParent(value, branchId);
    if (parent != null) return AppResult.failure(parent);
    final given = details ?? const ProjectTaskDetails();
    final date = given.scheduledDate;
    if (date != null &&
        !TaskRules.isDeadlineAfterStart(
          scheduledDate: date,
          scheduledTime: given.scheduledTime,
          deadline: given.targetDeadline,
        )) {
      throw ArgumentError.value(given.targetDeadline, 'targetDeadline');
    }
    if (!TaskRules.isFocusPlanValid(
      plan: given.focusPlan,
      durationMinutes: given.estimatedDurationMinutes,
    )) {
      throw ArgumentError.value(given.focusPlan, 'focusPlan');
    }
    final draft = _Draft(_nowUtc(), _nextOperationId);
    final task = Task.create(
      id: _nextId(),
      accountId: owner,
      title: title,
      description: given.description,
      scheduledDate: date,
      scheduledTime: given.scheduledTime,
      targetDeadline: given.targetDeadline,
      targetDeadlineUtcOffsetMinutes: given.targetDeadlineUtcOffsetMinutes,
      category: given.category,
      quadrant: given.quadrant,
      estimatedDurationMinutes: given.estimatedDurationMinutes,
      focusPlan: given.focusPlan,
      placement: TaskPlacement(
        projectId: projectId,
        branchId: branchId,
        sortKey: _endKey(value, branchId),
      ),
      createdAt: draft.now,
    );
    draft.task(task, ChangeKind.create);
    return AppResult.success(draft.plan(task));
  });

  /// Deletes one project task. The result holds the deleted version for
  /// `restore`.
  Future<AppResult<DeletedProjectRecords>> deleteTask(
    String taskId, {
    String? expectedAccountId,
  }) => _act<DeletedProjectRecords>(expectedAccountId, (owner) async {
    final read = await _repository.readTask(owner, taskId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final current = read.valueOrNull;
    if (current == null ||
        current.accountId != owner ||
        current.isDeleted ||
        current.placement == null) {
      return AppResult.failure(_notFound());
    }
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), current.updatedAt),
      _nextOperationId,
    );
    final deleted = current.markDeleted(draft.now);
    draft.task(deleted, ChangeKind.delete);
    return AppResult.success(
      draft.plan(DeletedProjectRecords(tasks: [deleted])),
    );
  });

  /// Undoes the delete of one task or one note with a newer version that
  /// keeps every detail (focus setup included). It returns to the top level
  /// when its branch is gone. Anything else is refused.
  Future<AppResult<void>> restore(
    DeletedProjectRecords records, {
    String? expectedAccountId,
  }) => _act<void>(expectedAccountId, (owner) async {
    if (records.tasks.length + records.items.length != 1 ||
        records.items.any((item) => !item.isNote)) {
      return AppResult.failure(
        _failure(
          AppFailureCategory.validation,
          'projects.error.not_restorable',
        ),
      );
    }
    final task = records.tasks.isEmpty ? null : records.tasks.single;
    final note = records.items.isEmpty ? null : records.items.single;
    final projectId = task?.placement?.projectId ?? note?.projectId;
    final branchId = task != null
        ? task.placement?.branchId
        : note!.parentBranchId;
    final accountId = task?.accountId ?? note!.accountId;
    if (projectId == null || accountId != owner) {
      return AppResult.failure(_notFound());
    }
    final DateTime stored;
    if (task != null) {
      final read = await _repository.readTask(owner, task.id);
      if (read.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final row = read.valueOrNull;
      if (row == null || !row.isDeleted) return _notDeleted();
      stored = row.updatedAt;
    } else {
      final read = await _repository.readItem(owner, note!.id);
      if (read.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final row = read.valueOrNull;
      if (row == null || !row.isDeleted) return _notDeleted();
      stored = row.updatedAt;
    }
    final tree = await _liveTree(owner, projectId);
    if (tree.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final value = tree.valueOrNull!;
    final branchLive = branchId == null || value.branchById(branchId) != null;
    final given = task?.updatedAt ?? note!.updatedAt;
    final draft = _Draft(
      advancedVersionInstant(_nowUtc(), given.isAfter(stored) ? given : stored),
      _nextOperationId,
    );
    if (task != null) {
      final place = task.placement!;
      draft.task(
        task.copyWith(
          deletedAt: null,
          updatedAt: draft.now,
          placement: branchLive
              ? place
              : place.moved(branchId: null, sortKey: _endKey(value, null)),
        ),
        ChangeKind.update,
      );
    } else {
      draft.item(
        note!.copyWith(
          deletedAt: null,
          updatedAt: draft.now,
          parentBranchId: branchLive ? branchId : null,
          sortKey: branchLive ? note.sortKey : _endKey(value, null),
        ),
        ChangeKind.update,
      );
    }
    return AppResult.success(draft.plan(null));
  });

  // --- move ------------------------------------------------------------------

  /// Moves a branch, note or task under [newParentBranchId] (null: the top
  /// level of its project), before the sibling [beforeId] (null: at the end).
  /// Refused: a branch under itself or its descendants, another project, a
  /// note or task as the parent, a missing or deleted parent, a [beforeId]
  /// that is not a sibling there. Siblings are renumbered in the same
  /// transaction when the gap is too small.
  Future<AppResult<void>> move(
    String itemOrTaskId, {
    String? newParentBranchId,
    String? beforeId,
    String? expectedAccountId,
  }) => _act<void>(expectedAccountId, (owner) async {
    final item = await _repository.readItem(owner, itemOrTaskId);
    if (item.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final storedItem = item.valueOrNull;
    var projectId = storedItem != null && !storedItem.isDeleted
        ? storedItem.projectId
        : null;
    if (projectId == null) {
      final task = await _repository.readTask(owner, itemOrTaskId);
      if (task.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final row = task.valueOrNull;
      if (row != null && !row.isDeleted) projectId = row.placement?.projectId;
    }
    if (projectId == null) return AppResult.failure(_notFound());
    final read = await _liveTree(owner, projectId);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final tree = read.valueOrNull!;
    final movedItem = tree.itemById(itemOrTaskId);
    final movedTask = tree.taskById(itemOrTaskId);
    if (movedItem == null && movedTask == null) {
      return AppResult.failure(_notFound());
    }
    final invalid = _failure(
      AppFailureCategory.validation,
      'projects.error.invalid_move',
    );
    if (newParentBranchId != null) {
      if (tree.branchById(newParentBranchId) == null) {
        return AppResult.failure(invalid);
      }
      if (movedItem != null &&
          movedItem.isBranch &&
          tree.isSameOrDescendant(newParentBranchId, itemOrTaskId)) {
        return AppResult.failure(invalid);
      }
    }
    final siblings = [
      for (final node in tree.nodesIn(newParentBranchId))
        if (node.id != itemOrTaskId) node,
    ];
    var index = siblings.length;
    if (beforeId != null) {
      index = siblings.indexWhere((node) => node.id == beforeId);
      if (index < 0) return AppResult.failure(invalid);
    }
    final storedParent =
        movedItem?.parentBranchId ?? movedTask?.placement?.branchId;
    if (storedParent == newParentBranchId &&
        tree.parentOf(itemOrTaskId) == newParentBranchId) {
      final before = tree
          .nodesIn(newParentBranchId)
          .indexWhere((node) => node.id == itemOrTaskId);
      if (before == index) return AppResult.success(_Plan.nothing());
    }
    final placed = ProjectOrder.place([
      for (final node in siblings) node.sortKey,
    ], index);
    final keys = placed.siblingKeys;
    final movedUpdated = movedItem?.updatedAt ?? movedTask!.updatedAt;
    final draft = _Draft(
      advancedVersionInstant(
        _nowUtc(),
        _latest(movedUpdated, keys == null ? const [] : siblings),
      ),
      _nextOperationId,
    );
    if (movedItem != null) {
      draft.item(
        movedItem.copyWith(
          parentBranchId: newParentBranchId,
          sortKey: placed.key,
          updatedAt: draft.now,
        ),
        ChangeKind.update,
      );
    } else {
      draft.task(
        movedTask!.copyWith(
          placement: movedTask.placement!.moved(
            branchId: newParentBranchId,
            sortKey: placed.key,
          ),
          updatedAt: draft.now,
        ),
        ChangeKind.update,
      );
    }
    if (keys != null) {
      for (var i = 0; i < siblings.length; i += 1) {
        final node = siblings[i];
        if (node.sortKey == keys[i]) continue;
        final stored = node.item;
        if (stored != null) {
          draft.item(
            stored.copyWith(sortKey: keys[i], updatedAt: draft.now),
            ChangeKind.update,
          );
        } else {
          draft.task(
            node.task!.copyWith(
              placement: node.task!.placement!.moved(sortKey: keys[i]),
              updatedAt: draft.now,
            ),
            ChangeKind.update,
          );
        }
      }
    }
    return AppResult.success(draft.plan(null));
  });

  // --- counting --------------------------------------------------------------

  /// How many live tasks a delete of the project or branch [id] would remove,
  /// at any depth (for the confirmation).
  Future<AppResult<int>> countTasksUnder(
    String id, {
    String? expectedAccountId,
  }) async {
    final owner = await _owner(expectedAccountId);
    if (owner.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final ownerId = owner.valueOrNull!;
    try {
      final project = await _repository.readProject(ownerId, id);
      if (project.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      String? projectId;
      if (project.valueOrNull != null) {
        projectId = id;
      } else {
        final item = await _repository.readItem(ownerId, id);
        if (item.failureOrNull case final failure?) {
          return AppResult.failure(failure);
        }
        projectId = item.valueOrNull?.projectId;
      }
      if (projectId == null) return AppResult.failure(_notFound());
      final read = await _repository.readTree(ownerId, projectId);
      if (read.failureOrNull case final failure?) {
        return AppResult.failure(failure);
      }
      final tree = read.valueOrNull;
      if (tree == null) return AppResult.failure(_notFound());
      if (!await _stillOwner(ownerId)) {
        return AppResult.failure(_signIn());
      }
      if (projectId == id) return AppResult.success(tree.allTasks.length);
      if (tree.branchById(id) == null) return AppResult.failure(_notFound());
      return AppResult.success(tree.tasksUnder(id).length);
    } on Object catch (error) {
      return AppResult.failure(
        _failure(
          AppFailureCategory.persistence,
          'projects.error.unreadable',
          cause: error.runtimeType.toString(),
        ),
      );
    }
  }

  // --- plumbing --------------------------------------------------------------

  /// Runs [plan] and commits what it drafted, all in one repository
  /// transaction. The account is checked before the read and again, inside
  /// the commit, after it.
  Future<AppResult<R>> _act<R>(
    String? expectedAccountId,
    Future<AppResult<_Plan>> Function(String owner) plan,
  ) async {
    final owner = await _owner(expectedAccountId);
    if (owner.failureOrNull case final failure?) {
      return AppResult<R>.failure(failure);
    }
    final ownerId = owner.valueOrNull!;
    try {
      return await _repository.runInTransaction<R>(() async {
        final AppResult<_Plan> planned;
        try {
          planned = await plan(ownerId);
        } on ArgumentError catch (error) {
          return AppResult<R>.failure(
            _failure(
              AppFailureCategory.validation,
              'projects.validation.invalid_value',
              cause: error.name,
            ),
          );
        }
        if (planned.failureOrNull case final failure?) {
          return AppResult<R>.failure(failure);
        }
        final draft = planned.valueOrNull!;
        if (!draft.isEmpty) {
          final result = await _repository.commit(
            ProjectWriteBatch(
              ownerId: ownerId,
              verifyOwner: () => _stillOwner(ownerId),
              projects: draft.projects,
              items: draft.items,
              tasks: draft.tasks,
            ),
          );
          if (result.failureOrNull case final failure?) {
            return AppResult<R>.failure(failure);
          }
        } else if (!await _stillOwner(ownerId)) {
          return AppResult<R>.failure(_signIn());
        }
        return AppResult<R>.success(draft.result as R);
      });
    } on Object catch (error) {
      return AppResult<R>.failure(
        _failure(
          AppFailureCategory.persistence,
          'projects.error.unreadable',
          cause: error.runtimeType.toString(),
        ),
      );
    }
  }

  Future<AppResult<String>> _owner(String? expectedAccountId) async {
    final read = await _session.obtainSyncContext();
    final context = read.valueOrNull;
    if (context == null) {
      return AppResult.failure(read.failureOrNull ?? _signIn());
    }
    if (expectedAccountId != null && context.accountId != expectedAccountId) {
      return AppResult.failure(_signIn());
    }
    return AppResult.success(context.accountId);
  }

  Future<bool> _stillOwner(String ownerId) async =>
      (await _session.obtainSyncContext()).valueOrNull?.accountId == ownerId;

  Future<AppResult<Project>> _liveProject(String owner, String id) async {
    final read = await _repository.readProject(owner, id);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final project = read.valueOrNull;
    return project == null || project.isDeleted
        ? AppResult.failure(_notFound())
        : AppResult.success(project);
  }

  Future<AppResult<ProjectTree>> _liveTree(String owner, String id) async {
    final read = await _repository.readTree(owner, id);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final tree = read.valueOrNull;
    return tree == null
        ? AppResult.failure(_notFound())
        : AppResult.success(tree);
  }

  Future<AppResult<ProjectItem>> _liveItem(
    String owner,
    String id,
    ProjectItemKind kind,
  ) async {
    final read = await _repository.readItem(owner, id);
    if (read.failureOrNull case final failure?) {
      return AppResult.failure(failure);
    }
    final item = read.valueOrNull;
    return item == null || item.isDeleted || item.kind != kind
        ? AppResult.failure(_notFound())
        : AppResult.success(item);
  }

  /// A parent must be a live branch of the project (null: the top level).
  AppFailure? _requireParent(ProjectTree tree, String? parentBranchId) =>
      parentBranchId == null || tree.branchById(parentBranchId) != null
      ? null
      : _failure(
          AppFailureCategory.validation,
          'projects.error.invalid_parent',
        );

  /// The key at the end of the rows under [parentBranchId].
  static double _endKey(ProjectTree tree, String? parentBranchId) {
    final nodes = tree.nodesIn(parentBranchId);
    return ProjectOrder.between(
      nodes.isEmpty ? null : nodes.last.sortKey,
      null,
    ).key!;
  }

  /// Every row of the project at any depth.
  static List<ProjectNode> _everyNode(ProjectTree tree) => [
    for (final node in tree.nodesIn(null)) ...[
      node,
      if (node.kind == ProjectNodeKind.branch) ...tree.descendantsOf(node.id),
    ],
  ];

  static DateTime _latest(DateTime first, Iterable<ProjectNode> nodes) {
    var latest = first;
    for (final node in nodes) {
      final at = node.item?.updatedAt ?? node.task!.updatedAt;
      if (at.isAfter(latest)) latest = at;
    }
    return latest;
  }

  void _deleteNodes(_Draft draft, Iterable<ProjectNode> nodes) {
    for (final node in nodes) {
      final item = node.item;
      if (item != null) {
        draft.item(item.markDeleted(draft.now), ChangeKind.delete);
      } else {
        draft.task(node.task!.markDeleted(draft.now), ChangeKind.delete);
      }
    }
  }

  AppResult<_Plan> _notDeleted() => AppResult.failure(
    _failure(AppFailureCategory.validation, 'projects.error.not_deleted'),
  );

  AppFailure _signIn() => _failure(
    AppFailureCategory.authorization,
    'projects.auth.sign_in_required',
  );

  AppFailure _notFound() =>
      _failure(AppFailureCategory.notFound, 'projects.error.not_found');

  AppFailure? _requireText(String value, String messageKey) =>
      value.trim().isEmpty
      ? _failure(AppFailureCategory.validation, messageKey)
      : null;

  AppFailure _failure(
    AppFailureCategory category,
    String messageKey, {
    String? cause,
  }) => taskCommandFailure(
    category: category,
    messageKey: messageKey,
    occurredAt: _nowUtc(),
    technicalCause: cause,
  );
}

/// What a command decided to write, and what it returns.
final class _Plan {
  _Plan(this.projects, this.items, this.tasks, this.result);

  factory _Plan.nothing() => _Plan(const [], const [], const [], null);

  final List<ProjectChange<Project>> projects;
  final List<ProjectChange<ProjectItem>> items;
  final List<TaskWriteRequest> tasks;
  final Object? result;

  bool get isEmpty => projects.isEmpty && items.isEmpty && tasks.isEmpty;
}

/// Collects the records of one action. Everything carries the same [now].
final class _Draft {
  _Draft(this.now, this._operationId);

  final DateTime now;
  final String Function() _operationId;
  final List<ProjectChange<Project>> _projects = [];
  final List<ProjectChange<ProjectItem>> _items = [];
  final List<TaskWriteRequest> _tasks = [];

  void project(Project value, ChangeKind kind) => _projects.add(
    ProjectChange(
      value: value,
      operationId: _operationId(),
      kind: kind,
      queuedAt: now,
    ),
  );

  void item(ProjectItem value, ChangeKind kind) => _items.add(
    ProjectChange(
      value: value,
      operationId: _operationId(),
      kind: kind,
      queuedAt: now,
    ),
  );

  void task(Task value, ChangeKind kind) => _tasks.add(
    TaskWriteRequest(
      task: value,
      operationId: _operationId(),
      kind: kind,
      queuedAt: now,
    ),
  );

  _Plan plan(Object? result) => _Plan(_projects, _items, _tasks, result);
}
