import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import 'package:namma_project/app/l10n/projects_strings_adapter.dart';
import 'package:namma_project/app/routing/app_routes.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_sync_service.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_page.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';
import 'package:namma_project/features/projects/presentation/widgets/projects_list_view.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';

/// Opens a project's map in the Mind Maps editor: the live linked map, or a
/// new one made from the project (all or nothing). [scroll] is where the
/// project page was scrolled to, so the editor's back returns there.
typedef ProjectMapOpener =
    Future<void> Function(BuildContext context, Project project, double scroll);

/// The app's [ProjectMapOpener]: converts through [ProjectMapConverter] (which
/// returns the existing map when there is one) and goes to the editor.
Future<void> openProjectMap(
  BuildContext context,
  Project project,
  double scroll,
) async {
  final toast = AppToast.of(context);
  final l10n = resolveProjectsStrings(context);
  final router = GoRouter.of(context);
  final rtl = Directionality.of(context) == TextDirection.rtl;
  final result = await GetIt.instance<ProjectMapConverter>().mapFromProject(
    project.id,
    rtl: rtl,
    expectedOwnerId: project.accountId,
  );
  final mapId = result.valueOrNull;
  if (mapId == null) {
    toast.show(
      l10n.failureMessage(
        result.failureOrNull?.messageKey ?? 'projects.error.unknown',
      ),
      icon: AppIcons.alert,
    );
    return;
  }
  router.go(
    kMindMapsRoute,
    extra: OpenLatestMapRequest(
      mapId: mapId,
      fromProjectId: project.id,
      fromScroll: scroll,
    ),
  );
}

/// The live map of [project], or null: a link to a deleted map does not count.
Future<String?> liveMapOfProject(Project project) async =>
    (await GetIt.instance<ProjectMapLinks>().readLinks(
      project.accountId,
    ))[project.id];

/// Deletes a project's map with it («حذف المشروع والخريطة»).
Future<bool> deleteProjectMap(String accountId, String mapId) async {
  final getIt = GetIt.instance;
  final result = await getIt<MapCommands>().deleteMap(
    mapId: mapId,
    confirmed: true,
    expectedOwnerId: accountId,
  );
  final deleted = result.failureOrNull == null;
  if (deleted && getIt.isRegistered<MapSyncService>()) {
    unawaited(getIt<MapSyncService>().synchronize());
  }
  return deleted;
}

/// The «مشاريع» half of the Tasks tab, built by the composition root so that
/// Tasks never imports Projects. One instance serves one visit of the tab: it
/// owns the list's cubit and closes it with [close].
final class AppTasksProjectsSide implements TasksProjectsSide {
  AppTasksProjectsSide({
    required ProjectRepository repository,
    required ProjectCommands commands,
    required ProjectsCubit Function() newListCubit,
    required ProjectPageCubit Function() newPageCubit,
    ProjectMapOpener? openMap,
    Future<String?> Function(Project project)? liveMapOf,
    Future<bool> Function(String accountId, String mapId)? deleteMap,
    ProjectsAfterWrite? afterWrite,
  }) : _repository = repository,
       _openMap = openMap,
       _liveMapOf = liveMapOf,
       _deleteMap = deleteMap,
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
  final ProjectMapOpener? _openMap;
  final Future<String?> Function(Project project)? _liveMapOf;
  final Future<bool> Function(String accountId, String mapId)? _deleteMap;

  /// Where a project page starts scrolled, by project (a return from its map).
  final Map<String, double> _scrolls = {};

  /// Makes the page of [projectId] start at [offset] when it opens next.
  void restoreScroll(String projectId, double offset) {
    if (offset > 0) _scrolls[projectId] = offset;
  }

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
    openMap: _openMap,
    liveMapOf: _liveMapOf,
    deleteMap: _deleteMap,
    initialScroll: _scrolls.remove(projectId) ?? 0,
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
    required this.openMap,
    required this.liveMapOf,
    required this.deleteMap,
    required this.initialScroll,
  });

  final ProjectMapOpener? openMap;
  final Future<String?> Function(Project project)? liveMapOf;
  final Future<bool> Function(String accountId, String mapId)? deleteMap;
  final double initialScroll;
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
  late double _scroll = widget.initialScroll;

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
    initialScroll: widget.initialScroll,
    onScroll: (offset) => _scroll = offset,
    liveMapOf: widget.liveMapOf,
    onDeleteMap: widget.deleteMap == null
        ? null
        : (mapId) => widget.deleteMap!(widget.accountId, mapId),
    onOpenMap: widget.openMap == null
        ? null
        : (project) => unawaited(widget.openMap!(context, project, _scroll)),
    onConvertToMap: widget.openMap == null
        ? null
        : (project) => unawaited(widget.openMap!(context, project, _scroll)),
  );
}

/// The sound of a standalone task's tick, over the Projects sound service.
final class AppTasksSoundControl implements TasksSoundControl {
  const AppTasksSoundControl(this._service);

  final CompletionSoundService _service;

  @override
  void onUserTicked(String taskId) =>
      unawaited(_service.onUserFinished(taskId));
}
