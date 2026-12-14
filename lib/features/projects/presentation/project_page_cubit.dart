import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/project_page_state.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

/// Completes or reopens one task (the Tasks completion service, with its
/// XP rules). [expectedAccountId] is the account the page was opened for.
typedef ProjectTaskCompletion =
    Future<AppResult<Task>> Function(
      String taskId, {
      String? expectedAccountId,
    });

/// Saves a task's note (its description); null removes it.
typedef ProjectTaskNoteEdit =
    Future<AppResult<Task>> Function(
      String taskId,
      String? note, {
      String? expectedAccountId,
    });

/// One project page: its tree with the progress, which branches are open, the
/// one open add field, and every write the page offers.
final class ProjectPageCubit extends Cubit<ProjectPageState> {
  ProjectPageCubit({
    required ProjectRepository repository,
    required ProjectCommands commands,
    required ProjectTaskCompletion completeTask,
    required ProjectTaskCompletion reopenTask,
    required ProjectTaskNoteEdit editTaskNote,
    CompletionSoundService? sound,
    ProjectsAfterWrite? afterWrite,
  }) : _repository = repository,
       _commands = commands,
       _completeTask = completeTask,
       _reopenTask = reopenTask,
       _editTaskNote = editTaskNote,
       _sound = sound,
       _afterWrite = afterWrite,
       super(const ProjectPageInitial());

  final ProjectRepository _repository;
  final ProjectCommands _commands;
  final ProjectTaskCompletion _completeTask;
  final ProjectTaskCompletion _reopenTask;
  final ProjectTaskNoteEdit _editTaskNote;
  final CompletionSoundService? _sound;
  final ProjectsAfterWrite? _afterWrite;

  StreamSubscription<ProjectTree?>? _subscription;
  String? _accountId;
  String? _projectId;
  bool _firstTree = true;
  int _finishSerial = 0;

  String? get accountId => _accountId;
  String? get projectId => _projectId;

  /// Watches one project. Calling it again with another account or project
  /// starts over; the same pair is a no-op unless the page failed.
  Future<void> load(String accountId, String projectId) async {
    if (_accountId == accountId &&
        _projectId == projectId &&
        _subscription != null &&
        state is! ProjectPageFailure) {
      return;
    }
    _accountId = accountId;
    _projectId = projectId;
    _firstTree = true;
    _drop();
    emit(const ProjectPageLoading());
    _subscription = _repository
        .watchTree(accountId, projectId)
        .listen(_onTree, onError: _onError);
  }

  Future<void> retry() async {
    final account = _accountId;
    final project = _projectId;
    if (account == null || project == null) return;
    _drop();
    await load(account, project);
  }

  void _onTree(ProjectTree? tree) {
    if (isClosed) return;
    if (tree == null) {
      emit(const ProjectPageGone());
      return;
    }
    final progress = ProjectProgress.of(tree);
    final current = state;
    if (current is! ProjectPageReady || _firstTree) {
      _firstTree = false;
      String? first;
      for (final branch in tree.topBranches) {
        if (!progress.isBranchFinished(branch.id)) {
          first = branch.id;
          break;
        }
      }
      emit(
        ProjectPageReady(
          tree: tree,
          progress: progress,
          openBranchIds: {?first},
        ),
      );
      return;
    }
    ProjectFinish? finish;
    if (!current.progress.isProjectFinished && progress.isProjectFinished) {
      finish = ProjectFinish(
        isProject: true,
        name: tree.project.name,
        serial: ++_finishSerial,
      );
    } else {
      for (final branch in tree.allBranches) {
        if (progress.isBranchFinished(branch.id) &&
            !current.progress.isBranchFinished(branch.id) &&
            current.tree.branchById(branch.id) != null) {
          finish = ProjectFinish(
            isProject: false,
            name: branch.title,
            serial: ++_finishSerial,
          );
          break;
        }
      }
    }
    final open = {
      for (final id in current.openBranchIds)
        if (tree.branchById(id) != null) id,
    };
    final adding = current.adding;
    emit(
      current.copyWith(
        tree: tree,
        progress: progress,
        openBranchIds: open,
        adding:
            adding != null &&
                (adding.branchId == null ||
                    tree.branchById(adding.branchId!) != null)
            ? adding
            : null,
        finish: finish ?? current.finish,
      ),
    );
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (isClosed) return;
    emit(
      ProjectPageFailure(
        error is AppFailure
            ? error
            : AppFailure.recoverable(
                category: AppFailureCategory.persistence,
                messageKey: 'projects.error.unreadable',
                occurredAt: DateTime.now().toUtc(),
              ),
      ),
    );
  }

  // --- what is open ----------------------------------------------------------

  void toggleBranch(String branchId) {
    final current = state;
    if (current is! ProjectPageReady) return;
    final open = {...current.openBranchIds};
    if (!open.remove(branchId)) open.add(branchId);
    emit(current.copyWith(openBranchIds: open));
  }

  void _openBranch(String? branchId) {
    final current = state;
    if (current is! ProjectPageReady || branchId == null) return;
    if (current.openBranchIds.contains(branchId)) return;
    emit(current.copyWith(openBranchIds: {...current.openBranchIds, branchId}));
  }

  /// Opens the add field under [branchId] (the project's own level when
  /// null). Any field that was open closes: there is one at a time.
  void openAdd({String? branchId, ProjectAddKind kind = ProjectAddKind.task}) {
    final current = state;
    if (current is! ProjectPageReady) return;
    _openBranch(branchId);
    final next = state;
    if (next is! ProjectPageReady) return;
    emit(
      next.copyWith(
        adding: ProjectAddTarget(branchId: branchId, kind: kind),
      ),
    );
  }

  void setAddKind(ProjectAddKind kind) {
    final current = state;
    if (current is! ProjectPageReady || current.adding == null) return;
    emit(current.copyWith(adding: current.adding!.withKind(kind)));
  }

  void closeAdd() {
    final current = state;
    if (current is! ProjectPageReady || current.adding == null) return;
    emit(current.copyWith(adding: null));
  }

  /// Adds what the open field is for. Empty text closes the field and writes
  /// nothing (null); otherwise the field stays open and ready for the next.
  Future<AppResult<void>?> submitAdd(String text) async {
    final current = state;
    if (current is! ProjectPageReady) return null;
    final target = current.adding;
    if (target == null) return null;
    final value = text.trim();
    if (value.isEmpty) {
      closeAdd();
      return null;
    }
    final projectId = current.tree.project.id;
    final AppResult<void> result = switch (target.kind) {
      ProjectAddKind.task => _voided(
        await _write(
          _commands.addTask(
            projectId: projectId,
            branchId: target.branchId,
            title: value,
            expectedAccountId: _accountId,
          ),
        ),
      ),
      ProjectAddKind.branch => await _addBranch(
        projectId,
        target.branchId,
        value,
      ),
    };
    return result;
  }

  Future<AppResult<void>> _addBranch(
    String projectId,
    String? parent,
    String title,
  ) async {
    final result = await _write(
      _commands.addBranch(
        projectId: projectId,
        parentBranchId: parent,
        title: title,
        expectedAccountId: _accountId,
      ),
    );
    final branch = result.valueOrNull;
    if (branch != null) _openBranch(branch.id);
    return _voided(result);
  }

  AppResult<void> _voided<T>(AppResult<T> result) {
    final failure = result.failureOrNull;
    return failure == null
        ? const AppResult<void>.success(null)
        : AppResult<void>.failure(failure);
  }

  // --- ticking ---------------------------------------------------------------

  /// Completes an open task or reopens a finished one. The sound plays only
  /// for a successful completion the user made here, never for a reopen.
  Future<AppResult<Task>> tick(String taskId) async {
    final current = state;
    final task = current is ProjectPageReady
        ? current.tree.taskById(taskId)
        : null;
    final reopening = task?.isCompleted ?? false;
    final result = await (reopening ? _reopenTask : _completeTask)(
      taskId,
      expectedAccountId: _accountId,
    );
    if (result.failureOrNull == null) {
      _afterWrite?.call();
      if (!reopening) unawaited(_sound?.onUserFinished(taskId));
    }
    return result;
  }

  // --- project, branches and notes -------------------------------------------

  Future<AppResult<Project>> editProject({
    String? name,
    String? description,
    bool clearDescription = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    bool clearDeadline = false,
  }) => _write(
    _commands.edit(
      projectId: _projectId!,
      name: name,
      description: description,
      clearDescription: clearDescription,
      startDate: startDate,
      clearStartDate: clearStartDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      clearDeadline: clearDeadline,
      expectedAccountId: _accountId,
    ),
  );

  Future<AppResult<ProjectItem>> addBranch({
    String? parentBranchId,
    required String title,
    DateTime? startDate,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
  }) async {
    final result = await _write(
      _commands.addBranch(
        projectId: _projectId!,
        parentBranchId: parentBranchId,
        title: title,
        startDate: startDate,
        deadline: deadline,
        deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
        expectedAccountId: _accountId,
      ),
    );
    final branch = result.valueOrNull;
    if (branch != null) _openBranch(branch.id);
    return result;
  }

  Future<AppResult<ProjectItem>> editBranch({
    required String branchId,
    String? title,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? deadline,
    int? deadlineUtcOffsetMinutes,
    bool clearDeadline = false,
  }) => _write(
    _commands.editBranch(
      branchId: branchId,
      title: title,
      startDate: startDate,
      clearStartDate: clearStartDate,
      deadline: deadline,
      deadlineUtcOffsetMinutes: deadlineUtcOffsetMinutes,
      clearDeadline: clearDeadline,
      expectedAccountId: _accountId,
    ),
  );

  /// A task's note; null removes it.
  Future<AppResult<Task>> editTaskNote(String taskId, String? note) =>
      _write(_editTaskNote(taskId, note, expectedAccountId: _accountId));

  Future<AppResult<ProjectItem>> editNote(String noteId, String text) => _write(
    _commands.editNote(
      noteId: noteId,
      text: text,
      expectedAccountId: _accountId,
    ),
  );

  /// Moves a task, note or branch under [newParentBranchId] (the project's own
  /// level when null), before [beforeId] or at the end.
  Future<AppResult<void>> move(
    String id, {
    String? newParentBranchId,
    String? beforeId,
  }) async {
    final result = await _write(
      _commands.move(
        id,
        newParentBranchId: newParentBranchId,
        beforeId: beforeId,
        expectedAccountId: _accountId,
      ),
    );
    if (result.failureOrNull == null) _openBranch(newParentBranchId);
    return result;
  }

  // --- deleting --------------------------------------------------------------

  /// How many tasks go with a project or a branch.
  Future<AppResult<int>> countTasksUnder(String id) =>
      _commands.countTasksUnder(id, expectedAccountId: _accountId);

  Future<AppResult<void>> deleteProject() =>
      _write(_commands.delete(_projectId!, expectedAccountId: _accountId));

  Future<AppResult<void>> deleteBranch(String branchId) =>
      _write(_commands.deleteBranch(branchId, expectedAccountId: _accountId));

  Future<AppResult<DeletedProjectRecords>> deleteTask(String taskId) =>
      _write(_commands.deleteTask(taskId, expectedAccountId: _accountId));

  Future<AppResult<DeletedProjectRecords>> deleteNote(String noteId) =>
      _write(_commands.deleteNote(noteId, expectedAccountId: _accountId));

  /// Brings back the one task or note [records] holds.
  Future<AppResult<void>> undoDelete(DeletedProjectRecords records) =>
      _write(_commands.restore(records, expectedAccountId: _accountId));

  Future<AppResult<T>> _write<T>(Future<AppResult<T>> write) async {
    final result = await write;
    if (result.failureOrNull == null) _afterWrite?.call();
    return result;
  }

  /// Lets go of the running subscription without waiting for it.
  void _drop() {
    final old = _subscription;
    _subscription = null;
    if (old != null) unawaited(old.cancel());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
