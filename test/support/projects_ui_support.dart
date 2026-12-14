/// An in-memory Projects repository, a session, the real commands on top of
/// them and a tick that follows the Tasks completion rules, for the Projects
/// cubit and widget tests. No database: every test stays fast and synchronous.
library;

import 'dart:async';

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

const String kProjectsUiAccount = 'account-a';
const String kProjectsUiOtherAccount = 'account-b';

final class ProjectsUiSession implements CloudSessionPort {
  ProjectsUiSession([this.accountId = kProjectsUiAccount]);

  String? accountId;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      AppResult.success(CloudSyncContext(accountId: accountId!));

  @override
  Stream<CloudSessionSnapshot> observeSession() => const Stream.empty();
}

final class FakeProjectRepository implements ProjectRepository {
  final Map<String, Project> projects = {};
  final Map<String, ProjectItem> items = {};
  final Map<String, Task> tasks = {};
  final StreamController<void> _changes = StreamController<void>.broadcast(
    sync: true,
  );

  /// Makes the next read fail (the error state of the list and the page).
  bool failReads = false;

  void changed() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) {
    late StreamController<T> controller;
    StreamSubscription<void>? sub;
    controller = StreamController<T>(
      onListen: () {
        if (failReads) {
          controller.addError(StateError('unreadable'));
          return;
        }
        controller.add(read());
        sub = _changes.stream.listen((_) => controller.add(read()));
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  ProjectTree? _tree(String ownerId, String projectId) {
    final project = projects[projectId];
    if (project == null || project.isDeleted || project.accountId != ownerId) {
      return null;
    }
    return ProjectTree.build(
      project: project,
      items: items.values,
      tasks: tasks.values,
    );
  }

  List<ProjectTree> _trees(String ownerId) => [
    for (final project in projects.values)
      if (!project.isDeleted && project.accountId == ownerId)
        _tree(ownerId, project.id)!,
  ];

  @override
  Stream<List<Project>> watchProjects(String ownerId) =>
      _watch(() => [for (final t in _trees(ownerId)) t.project]);

  @override
  Stream<ProjectTree?> watchTree(String ownerId, String projectId) =>
      _watch(() => _tree(ownerId, projectId));

  @override
  Stream<List<ProjectTree>> watchTrees(String ownerId) =>
      _watch(() => _trees(ownerId));

  @override
  Stream<ProjectNameIndex> watchNameIndex(String ownerId) =>
      Stream.value(ProjectNameIndex.empty);

  @override
  Future<AppResult<ProjectNameIndex>> readNameIndex(String ownerId) async =>
      AppResult.success(ProjectNameIndex.empty);

  @override
  Future<AppResult<ProjectTree?>> readTree(
    String ownerId,
    String projectId,
  ) async => AppResult.success(_tree(ownerId, projectId));

  @override
  Future<AppResult<Project?>> readProject(
    String ownerId,
    String projectId,
  ) async {
    final project = projects[projectId];
    return AppResult.success(
      project == null || project.isDeleted || project.accountId != ownerId
          ? null
          : project,
    );
  }

  @override
  Future<AppResult<ProjectItem?>> readItem(
    String ownerId,
    String itemId,
  ) async => AppResult.success(items[itemId]);

  @override
  Future<AppResult<Task?>> readTask(String ownerId, String taskId) async =>
      AppResult.success(tasks[taskId]);

  @override
  Future<AppResult<ProjectTree?>> treeOfTask(
    String ownerId,
    String taskId,
  ) async {
    final projectId = tasks[taskId]?.placement?.projectId;
    return AppResult.success(
      projectId == null ? null : _tree(ownerId, projectId),
    );
  }

  @override
  Future<AppResult<void>> commit(ProjectWriteBatch batch) async {
    for (final change in batch.tasks) {
      tasks[change.task.id] = change.task;
    }
    for (final change in batch.items) {
      items[change.value.id] = change.value;
    }
    for (final change in batch.projects) {
      projects[change.value.id] = change.value;
    }
    changed();
    return const AppResult.success(null);
  }

  @override
  Future<AppResult<T>> runInTransaction<T>(
    Future<AppResult<T>> Function() action,
  ) => action();
}

/// Everything a Projects test needs, wired the way the composition root will.
final class ProjectsUiEnv {
  ProjectsUiEnv() {
    commands = ProjectCommands(
      repository: repository,
      session: session,
      nowUtc: _now,
      nextId: _nextId,
      nextOperationId: _nextOperation,
    );
  }

  final FakeProjectRepository repository = FakeProjectRepository();
  final ProjectsUiSession session = ProjectsUiSession();
  late final ProjectCommands commands;

  int _counter = 0;
  DateTime _clock = DateTime.utc(2026, 12, 1, 8);

  /// Writes after the last call to [resetWrites].
  int writes = 0;

  DateTime _now() {
    _clock = _clock.add(const Duration(seconds: 1));
    return _clock;
  }

  String _nextId() => 'id-${++_counter}';
  String _nextOperation() => 'op-${++_counter}';

  /// Tasks the user completed through the page (to check the sound hook).
  final List<String> completed = [];
  final List<String> reopened = [];

  Future<AppResult<Task>> completeTask(
    String taskId, {
    String? expectedAccountId,
  }) async {
    final task = repository.tasks[taskId]!;
    final done = task.complete(_nowAfter(task));
    repository.tasks[taskId] = done;
    completed.add(taskId);
    repository.changed();
    return AppResult.success(done);
  }

  Future<AppResult<Task>> reopenTask(
    String taskId, {
    String? expectedAccountId,
  }) async {
    final task = repository.tasks[taskId]!;
    final open = task.reopen(_nowAfter(task));
    repository.tasks[taskId] = open;
    reopened.add(taskId);
    repository.changed();
    return AppResult.success(open);
  }

  Future<AppResult<Task>> editTaskNote(
    String taskId,
    String? note, {
    String? expectedAccountId,
  }) async {
    final task = repository.tasks[taskId]!;
    final edited = task.copyWith(description: note, updatedAt: _nowAfter(task));
    repository.tasks[taskId] = edited;
    repository.changed();
    return AppResult.success(edited);
  }

  DateTime _nowAfter(Task task) {
    final now = _now();
    return now.isAfter(task.updatedAt)
        ? now
        : task.updatedAt.add(const Duration(seconds: 1));
  }

  ProjectsCubit projectsCubit() => ProjectsCubit(
    repository: repository,
    commands: commands,
    afterWrite: () => writes += 1,
  );

  ProjectPageCubit pageCubit({CompletionSoundService? sound}) =>
      ProjectPageCubit(
        sound: sound,
        repository: repository,
        commands: commands,
        completeTask: completeTask,
        reopenTask: reopenTask,
        editTaskNote: editTaskNote,
        afterWrite: () => writes += 1,
      );

  /// Seeds a project the way a user would: through the commands.
  Future<String> project(
    String name, {
    DateTime? deadline,
    int? deadlineOffset,
  }) async {
    final result = await commands.create(
      name: name,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineOffset,
    );
    return result.valueOrNull!.id;
  }

  Future<String> branch(
    String projectId,
    String title, {
    String? parent,
  }) async {
    final result = await commands.addBranch(
      projectId: projectId,
      parentBranchId: parent,
      title: title,
    );
    return result.valueOrNull!.id;
  }

  Future<String> task(
    String projectId,
    String title, {
    String? branch,
    ProjectTaskDetails? details,
  }) async {
    final result = await commands.addTask(
      projectId: projectId,
      branchId: branch,
      title: title,
      details: details,
    );
    return result.valueOrNull!.id;
  }

  Future<String> note(String projectId, String text, {String? branch}) async {
    final result = await commands.addNote(
      projectId: projectId,
      parentBranchId: branch,
      text: text,
    );
    return result.valueOrNull!.id;
  }

  Future<void> finish(String taskId) async {
    await completeTask(taskId);
  }

  void resetWrites() => writes = 0;

  void dispose() {}
}
