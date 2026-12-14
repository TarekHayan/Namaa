import 'dart:async';
import 'package:flutter/widgets.dart';

import 'package:namma_project/app/l10n/projects_strings_adapter.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_page.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';
import 'package:namma_project/features/projects/presentation/widgets/projects_list_view.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';

/// The «مشاريع» half of the Tasks tab, built by the composition root so that
/// Tasks never imports Projects. One instance serves one visit of the tab: it
/// owns the list's cubit and closes it with [close].
final class AppTasksProjectsSide implements TasksProjectsSide {
  AppTasksProjectsSide({
    required ProjectRepository repository,
    required ProjectCommands commands,
    required ProjectsCubit Function() newListCubit,
    required ProjectPageCubit Function() newPageCubit,
    ProjectsAfterWrite? afterWrite,
  }) : _repository = repository,
       _commands = commands,
       _newPageCubit = newPageCubit,
       _afterWrite = afterWrite,
       _list = newListCubit() {
    // Opening the tab is where Tasks and Maps start their sync too.
    _afterWrite?.call();
  }

  final ProjectRepository _repository;
  final ProjectCommands _commands;
  final ProjectPageCubit Function() _newPageCubit;
  final ProjectsCubit _list;
  final ProjectsAfterWrite? _afterWrite;

  Future<void> close() => _list.close();

  @override
  Widget buildList(
    BuildContext context, {
    required String accountId,
    required void Function(String projectId, Rect? card) onOpenProject,
    ScrollController? controller,
  }) => ProjectsListView(
    cubit: _list,
    accountId: accountId,
    stringsResolver: resolveProjectsStrings,
    scrollController: controller,
    onOpenProject: (project) => onOpenProject(project.id, null),
    onOpenProjectFrom: (project, card) =>
        onOpenProject(project.id, card.isEmpty ? null : card),
  );

  @override
  Widget buildPage(
    BuildContext context, {
    required String accountId,
    required String projectId,
    required VoidCallback onBack,
    required ValueChanged<Task> onOpenTask,
  }) => _ProjectPageScope(
    key: ValueKey<String>('project-page-$projectId'),
    create: _newPageCubit,
    accountId: accountId,
    projectId: projectId,
    onBack: onBack,
    onOpenTask: onOpenTask,
  );

  @override
  void newProject(BuildContext context, {required String accountId}) {
    // The list loads the account when it is on screen; load it here too so the
    // sheet can save from the first tap.
    unawaited(_list.load(accountId));
    unawaited(
      showNewProjectSheet(
        context,
        cubit: _list,
        stringsResolver: resolveProjectsStrings,
      ),
    );
  }

  @override
  Future<bool> deleteTask(BuildContext context, Task task) async {
    final toast = AppToast.of(context);
    final l10n = resolveProjectsStrings(context);
    final result = await _commands.deleteTask(
      task.id,
      expectedAccountId: task.accountId,
    );
    final records = result.valueOrNull;
    if (records == null) {
      toast.show(
        l10n.failureMessage(
          result.failureOrNull?.messageKey ?? 'projects.error.unknown',
        ),
        icon: AppIcons.alert,
      );
      return false;
    }
    _afterWrite?.call();
    toast.show(
      l10n.taskDeletedToast,
      icon: AppIcons.delete,
      actionLabel: l10n.undo,
      actionKey: kProjectUndoKey,
      duration: AppMotion.undoToast,
      onAction: () async {
        final undone = await _commands.restore(
          records,
          expectedAccountId: task.accountId,
        );
        if (undone.failureOrNull == null) _afterWrite?.call();
      },
    );
    return true;
  }

  @override
  Future<TaskProjectNames?> namesOf(String accountId, Task task) async {
    final placement = task.placement;
    if (placement == null) return null;
    final read = await _repository.readNameIndex(accountId);
    final names = read.valueOrNull?.forPlacement(placement);
    if (names == null) return null;
    return TaskProjectNames(
      project: names.projectName,
      branch: names.branchName,
    );
  }
}

/// Creates the page's cubit for one project and closes it with the page.
class _ProjectPageScope extends StatefulWidget {
  const _ProjectPageScope({
    super.key,
    required this.create,
    required this.accountId,
    required this.projectId,
    required this.onBack,
    required this.onOpenTask,
  });

  final ProjectPageCubit Function() create;
  final String accountId;
  final String projectId;
  final VoidCallback onBack;
  final ValueChanged<Task> onOpenTask;

  @override
  State<_ProjectPageScope> createState() => _ProjectPageScopeState();
}

class _ProjectPageScopeState extends State<_ProjectPageScope> {
  late final ProjectPageCubit _cubit = widget.create();

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ProjectPage(
    cubit: _cubit,
    accountId: widget.accountId,
    projectId: widget.projectId,
    stringsResolver: resolveProjectsStrings,
    onBack: widget.onBack,
    onOpenTask: widget.onOpenTask,
  );
}

/// The device switch of the completion sounds and the sound of a standalone
/// task's tick, over the Projects sound service.
final class AppTasksSoundControl implements TasksSoundControl {
  const AppTasksSoundControl(this._service);

  final CompletionSoundService _service;

  @override
  Future<bool> isEnabled() => _service.isEnabled();

  @override
  Future<void> setEnabled(bool enabled) =>
      _service.setEnabled(enabled: enabled);

  @override
  void onUserTicked(String taskId) =>
      unawaited(_service.onUserFinished(taskId));
}
