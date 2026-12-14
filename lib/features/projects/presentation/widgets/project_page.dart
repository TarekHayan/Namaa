import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_animated_rows.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_list_skeleton.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/project_page_state.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_add_line.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_drag.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_rows.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

export 'project_parts.dart'
    show
        kProjectPageKey,
        kProjectBackKey,
        kProjectMenuKey,
        kProjectProgressKey,
        kProjectGoneKey,
        kProjectEmptyKey,
        kProjectAddFieldKey,
        kProjectAddSubmitKey,
        kProjectMenuEditKey,
        kProjectMenuMapKey,
        taskNoteIconKey,
        taskMenuNoteKey,
        kProjectMenuDeleteKey,
        kProjectDeleteConfirmKey,
        kProjectUndoKey,
        addLineKey,
        addKindKey,
        branchRowKey,
        branchMenuKey,
        branchMenuEditKey,
        branchMenuMoveKey,
        branchMenuDeleteKey,
        taskRowKey,
        taskCheckKey,
        taskMenuKey,
        taskMenuEditKey,
        taskMenuMoveKey,
        taskMenuDeleteKey,
        noteRowKey,
        noteMenuKey,
        noteMenuEditKey,
        noteMenuDeleteKey,
        moveOptionKey;

enum _HeaderAction { edit, map, delete }

/// One project: header (back, name, «⋮», description, count, deadline, one
/// progress ring), then its branches, tasks and notes, with the add-in-place
/// lines. It draws no frame of its own, so a route can embed it.
///
/// Wiring: [cubit] (and [accountId], [projectId], which it loads) drive the
/// page. [onBack] is the back link. [onOpenTask] opens the Tasks sheet for a
/// project task (title, dates, duration, focus rules). The map entry of the
/// header menu shows only when a callback is given: [onOpenMap] when the
/// project is linked to a map, [onConvertToMap] when it is not.
class ProjectPage extends StatefulWidget {
  const ProjectPage({
    super.key,
    required this.cubit,
    required this.accountId,
    required this.projectId,
    required this.stringsResolver,
    required this.onBack,
    required this.onOpenTask,
    this.onOpenMap,
    this.onConvertToMap,
    this.liveMapOf,
    this.onDeleteMap,
    this.initialScroll = 0,
    this.onScroll,
    this.now,
  });

  final ProjectPageCubit cubit;
  final String accountId;
  final String projectId;
  final ProjectsStringsResolver stringsResolver;
  final VoidCallback onBack;
  final ValueChanged<Task> onOpenTask;
  final ValueChanged<Project>? onOpenMap;
  final ValueChanged<Project>? onConvertToMap;

  /// The live map linked to the project, read when it is about to be deleted,
  /// and deleting that map too. [onDeleteMap] tells whether it worked.
  final Future<String?> Function(Project project)? liveMapOf;
  final Future<bool> Function(String mapId)? onDeleteMap;

  /// Where the page starts scrolled (a return from the project's map), and a
  /// listener told where it is scrolled to, so a return can start there.
  final double initialScroll;
  final ValueChanged<double>? onScroll;

  /// The clock for «اليوم» and «متأخرة»; the device clock when null.
  final DateTime Function()? now;

  @override
  State<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends State<ProjectPage> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: widget.initialScroll,
  );
  final GlobalKey _viewport = GlobalKey();
  final ValueNotifier<ProjectDropHint?> _hint = ValueNotifier(null);

  /// The branches that were open at the last build, to tell a fold from a
  /// deletion.
  Set<String>? _lastOpen;

  /// The tasks whose note is shown under them.
  final Set<String> _openNotes = {};
  int _announced = 0;

  ProjectPageCubit get _cubit => widget.cubit;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients) widget.onScroll?.call(_scroll.offset);
    });
    _cubit.load(widget.accountId, widget.projectId);
  }

  @override
  void didUpdateWidget(ProjectPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.projectId != widget.projectId ||
        oldWidget.cubit != widget.cubit) {
      _cubit.load(widget.accountId, widget.projectId);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _hint.dispose();
    super.dispose();
  }

  ProjectsStrings get _l10n => widget.stringsResolver(context);
  DateTime get _today => projectToday((widget.now ?? DateTime.now)());

  void _failure(AppResult<Object?> result) {
    final failure = result.failureOrNull;
    if (failure == null) return;
    AppToast.of(
      context,
    ).show(_l10n.failureMessage(failure.messageKey), icon: AppIcons.alert);
  }

  // --- announcements ---------------------------------------------------------

  void _announce(ProjectFinish finish) {
    if (finish.serial <= _announced) return;
    _announced = finish.serial;
    final l10n = _l10n;
    final text = finish.isProject
        ? l10n.pageFinishedAnnounce(finish.name)
        : l10n.branchFinishedAnnounce(finish.name);
    SemanticsService.sendAnnouncement(
      View.of(context),
      text,
      Directionality.of(context),
    );
  }

  // --- actions ---------------------------------------------------------------

  Future<void> _tick(String taskId) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await _cubit.tick(taskId);
    final failure = result.failureOrNull;
    if (failure != null) {
      toast.show(l10n.failureMessage(failure.messageKey), icon: AppIcons.alert);
    }
  }

  Future<void> _submitAdd(String text) async {
    final result = await _cubit.submitAdd(text);
    if (result != null && mounted) _failure(result);
  }

  AppResult<Object?> _asObject<T>(AppResult<T> result) => result.when(
    success: (_) => const AppResult<Object?>.success(null),
    failure: AppResult<Object?>.failure,
  );

  Future<void> _editProject(Project project) {
    final oldDeadline = deadlineDayOf(
      project.deadline,
      project.deadlineUtcOffsetMinutes,
    );
    return showProjectFormSheet(
      context,
      kind: ProjectFormKind.project,
      strings: _l10n,
      editing: true,
      initialName: project.name,
      initialDescription: project.description ?? '',
      initialStart: project.startDate,
      initialDeadline: oldDeadline,
      onSubmit: (values) async {
        final keepDeadline =
            values.deadlineDay == null || values.deadlineDay == oldDeadline;
        final result = await _cubit.editProject(
          name: values.name,
          description: values.description.isEmpty ? null : values.description,
          clearDescription:
              values.description.isEmpty && project.description != null,
          startDate: values.startDay,
          clearStartDate: values.startDay == null && project.startDate != null,
          deadline: keepDeadline ? null : values.deadlineInstant,
          deadlineUtcOffsetMinutes: keepDeadline
              ? null
              : values.deadlineOffsetMinutes,
          clearDeadline: values.deadlineDay == null && project.deadline != null,
        );
        return _asObject(result);
      },
    );
  }

  Future<void> _editBranch(ProjectItem branch) {
    final oldDeadline = deadlineDayOf(
      branch.deadline,
      branch.deadlineUtcOffsetMinutes,
    );
    return showProjectFormSheet(
      context,
      kind: ProjectFormKind.branch,
      strings: _l10n,
      editing: true,
      initialName: branch.title,
      initialStart: branch.startDate,
      initialDeadline: oldDeadline,
      onSubmit: (values) async {
        final keepDeadline =
            values.deadlineDay == null || values.deadlineDay == oldDeadline;
        final result = await _cubit.editBranch(
          branchId: branch.id,
          title: values.name,
          startDate: values.startDay,
          clearStartDate: values.startDay == null && branch.startDate != null,
          deadline: keepDeadline ? null : values.deadlineInstant,
          deadlineUtcOffsetMinutes: keepDeadline
              ? null
              : values.deadlineOffsetMinutes,
          clearDeadline: values.deadlineDay == null && branch.deadline != null,
        );
        return _asObject(result);
      },
    );
  }

  Future<void> _editNote(ProjectItem note) => showProjectFormSheet(
    context,
    kind: ProjectFormKind.note,
    strings: _l10n,
    editing: true,
    initialName: note.title,
    onSubmit: (values) async =>
        _asObject(await _cubit.editNote(note.id, values.name)),
  );

  Future<void> _editTaskNote(Task task) {
    final note = task.description?.trim() ?? '';
    return showProjectFormSheet(
      context,
      kind: ProjectFormKind.note,
      strings: _l10n,
      editing: note.isNotEmpty,
      initialName: note,
      onSubmit: (values) async =>
          _asObject(await _cubit.editTaskNote(task.id, values.name)),
    );
  }

  Future<void> _deleteTaskNote(Task task) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await _cubit.editTaskNote(task.id, null);
    if (!mounted) return;
    if (result.failureOrNull != null) {
      _failure(result);
      return;
    }
    toast.show(
      l10n.noteDeletedToast,
      icon: AppIcons.delete,
      actionLabel: l10n.undo,
      actionKey: kProjectUndoKey,
      duration: AppMotion.undoToast,
      onAction: () async {
        final undone = await _cubit.editTaskNote(task.id, task.description);
        if (mounted) _failure(undone);
      },
    );
  }

  Future<void> _openMove(ProjectTree tree, String id) {
    final isBranch = tree.branchById(id) != null;
    final excluded = <String>{
      if (isBranch) id,
      if (isBranch)
        for (final node in tree.descendantsOf(id))
          if (node.kind == ProjectNodeKind.branch) node.id,
    };
    return showMoveSheet(
      context,
      strings: _l10n,
      tree: tree,
      current: tree.parentOf(id),
      excluded: excluded,
      onPick: (parent) async {
        final result = await _cubit.move(id, newParentBranchId: parent);
        if (mounted) _failure(result);
      },
    );
  }

  Future<void> _deleteProject(Project project) async {
    final l10n = _l10n;
    final counted = await _cubit.countTasksUnder(project.id);
    if (!mounted) return;
    final tasks = counted.valueOrNull ?? 0;
    final mapId = widget.onDeleteMap == null
        ? null
        : await widget.liveMapOf?.call(project);
    if (!mounted) return;
    var withMap = false;
    if (mapId == null) {
      final confirmed = await showAppConfirmDialog(
        context: context,
        title: l10n.deleteProjectTitle,
        body: l10n.deleteProjectBody(tasks),
        cancelLabel: l10n.cancel,
        confirmLabel: l10n.deleteConfirm,
        confirmKey: kProjectDeleteConfirmKey,
      );
      if (confirmed != true || !mounted) return;
    } else {
      final choice = await showAppDialog<bool>(
        context: context,
        builder: (dialog) => AppCard(
          padding: EdgeInsets.zero,
          elevated: true,
          child: SingleChildScrollView(
            child: AppInlineConfirmation(
              title: l10n.deleteProjectTitle,
              body:
                  '${l10n.deleteProjectBody(tasks)} '
                  '${l10n.deleteProjectLinkedNote}',
              confirmLabel: l10n.deleteProjectBoth,
              alternateLabel: l10n.deleteProjectOnly,
              cancelLabel: l10n.cancel,
              confirmKey: kProjectDeleteBothKey,
              alternateKey: kProjectDeleteConfirmKey,
              onConfirm: () => Navigator.of(dialog).pop(true),
              onAlternate: () => Navigator.of(dialog).pop(false),
              onCancel: () => Navigator.of(dialog).pop(),
            ),
          ),
        ),
      );
      if (choice == null || !mounted) return;
      withMap = choice;
    }
    // The page may close as soon as its project is gone, so what the map needs
    // is taken first.
    final toast = AppToast.of(context);
    final deleteMap = widget.onDeleteMap;
    final result = await _cubit.deleteProject();
    if (result.failureOrNull != null) {
      if (mounted) _failure(result);
      return;
    }
    if (withMap && !await deleteMap!(mapId!)) {
      toast.show(
        l10n.failureMessage('projects.error.unknown'),
        icon: AppIcons.alert,
      );
    }
    if (mounted) widget.onBack();
  }

  Future<void> _deleteBranch(ProjectTree tree, ProjectItem branch) async {
    final l10n = _l10n;
    if (tree.descendantsOf(branch.id).isNotEmpty) {
      final counted = await _cubit.countTasksUnder(branch.id);
      if (!mounted) return;
      final confirmed = await showAppConfirmDialog(
        context: context,
        title: l10n.deleteBranchTitle,
        body: l10n.deleteBranchBody(
          counted.valueOrNull ?? tree.tasksUnder(branch.id).length,
        ),
        cancelLabel: l10n.cancel,
        confirmLabel: l10n.deleteConfirm,
        confirmKey: kProjectDeleteConfirmKey,
      );
      if (confirmed != true || !mounted) return;
    }
    final result = await _cubit.deleteBranch(branch.id);
    if (mounted) _failure(result);
  }

  Future<void> _deleteWithUndo({
    required Future<AppResult<DeletedProjectRecords>> Function() delete,
    required String message,
  }) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await delete();
    if (!mounted) return;
    final records = result.valueOrNull;
    if (records == null) {
      _failure(result);
      return;
    }
    toast.show(
      message,
      icon: AppIcons.delete,
      actionLabel: l10n.undo,
      actionKey: kProjectUndoKey,
      duration: AppMotion.undoToast,
      onAction: () async {
        final undone = await _cubit.undoDelete(records);
        if (!mounted) return;
        _failure(undone);
      },
    );
  }

  void _branchAction(
    ProjectTree tree,
    ProjectItem branch,
    ProjectRowAction action,
  ) {
    switch (action) {
      case ProjectRowAction.edit:
        _editBranch(branch);
      case ProjectRowAction.add:
        _cubit.openAdd(branchId: branch.id);
      case ProjectRowAction.note:
        break;
      case ProjectRowAction.move:
        _openMove(tree, branch.id);
      case ProjectRowAction.delete:
        _deleteBranch(tree, branch);
    }
  }

  void _taskAction(ProjectTree tree, Task task, ProjectRowAction action) {
    switch (action) {
      case ProjectRowAction.edit:
        widget.onOpenTask(task);
      case ProjectRowAction.note:
        _editTaskNote(task);
      case ProjectRowAction.add:
        break;
      case ProjectRowAction.move:
        _openMove(tree, task.id);
      case ProjectRowAction.delete:
        _deleteWithUndo(
          delete: () => _cubit.deleteTask(task.id),
          message: _l10n.taskDeletedToast,
        );
    }
  }

  void _noteAction(
    ProjectTree tree,
    ProjectItem note,
    ProjectRowAction action,
  ) {
    switch (action) {
      case ProjectRowAction.edit:
        _editNote(note);
      case ProjectRowAction.add:
      case ProjectRowAction.note:
        break;
      case ProjectRowAction.move:
        _openMove(tree, note.id);
      case ProjectRowAction.delete:
        _deleteWithUndo(
          delete: () => _cubit.deleteNote(note.id),
          message: _l10n.noteDeletedToast,
        );
    }
  }

  void _headerAction(Project project, _HeaderAction action) {
    switch (action) {
      case _HeaderAction.edit:
        _editProject(project);
      case _HeaderAction.map:
        if (project.linkedMapId != null) {
          widget.onOpenMap?.call(project);
        } else {
          widget.onConvertToMap?.call(project);
        }
      case _HeaderAction.delete:
        _deleteProject(project);
    }
  }

  // --- dragging --------------------------------------------------------------

  void _autoScroll(DragUpdateDetails details) {
    final box = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !_scroll.hasClients) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final y = details.globalPosition.dy;
    const edge = 72.0;
    final position = _scroll.position;
    if (y < top + edge) {
      _scroll.jumpTo((position.pixels - 14).clamp(0, position.maxScrollExtent));
    } else if (y > top + box.size.height - edge) {
      _scroll.jumpTo((position.pixels + 14).clamp(0, position.maxScrollExtent));
    }
  }

  bool _canGoUnder(ProjectTree tree, String dragged, String? parent) =>
      parent == null ||
      tree.branchById(dragged) == null ||
      !tree.isSameOrDescendant(parent, dragged);

  ProjectDropZone? _resolveRow(
    ProjectTree tree,
    String targetId,
    String dragged,
    Offset local,
    Size size,
  ) {
    if (dragged == targetId || !tree.contains(dragged)) return null;
    final isBranch = tree.branchById(targetId) != null;
    final ProjectDropZone zone;
    if (isBranch) {
      zone = local.dy < size.height * 0.3
          ? ProjectDropZone.before
          : ProjectDropZone.into;
    } else {
      zone = local.dy < size.height / 2
          ? ProjectDropZone.before
          : ProjectDropZone.after;
    }
    final parent = zone == ProjectDropZone.into
        ? targetId
        : tree.parentOf(targetId);
    return _canGoUnder(tree, dragged, parent) ? zone : null;
  }

  void _dropOnRow(
    ProjectTree tree,
    String targetId,
    String dragged,
    ProjectDropZone zone,
  ) {
    String? parent;
    String? before;
    switch (zone) {
      case ProjectDropZone.into:
        parent = targetId;
      case ProjectDropZone.before:
        parent = tree.parentOf(targetId);
        before = targetId;
      case ProjectDropZone.after:
        parent = tree.parentOf(targetId);
        final siblings = tree.nodesIn(parent);
        final at = siblings.indexWhere((node) => node.id == targetId);
        for (var i = at + 1; i < siblings.length; i++) {
          if (siblings[i].id != dragged) {
            before = siblings[i].id;
            break;
          }
        }
    }
    _move(dragged, parent, before);
  }

  Future<void> _move(String id, String? parent, String? before) async {
    final result = await _cubit.move(
      id,
      newParentBranchId: parent,
      beforeId: before,
    );
    if (mounted) _failure(result);
  }

  // --- build -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    return BlocConsumer<ProjectPageCubit, ProjectPageState>(
      bloc: _cubit,
      listenWhen: (a, b) =>
          b is ProjectPageReady &&
          b.finish != null &&
          (a is! ProjectPageReady || a.finish?.serial != b.finish?.serial),
      listener: (context, state) {
        final finish = (state as ProjectPageReady).finish;
        if (finish != null) _announce(finish);
      },
      builder: (context, state) => KeyedSubtree(
        key: kProjectPageKey,
        child: switch (state) {
          ProjectPageInitial() || ProjectPageLoading() => _Column(
            children: [AppListSkeleton(label: l10n.pageLoading)],
          ),
          ProjectPageFailure() => _Column(
            children: [
              AppStatusView.error(
                title: l10n.pageFailure,
                actionLabel: l10n.retry,
                onAction: _cubit.retry,
              ),
            ],
          ),
          ProjectPageGone() => _Column(
            children: [
              KeyedSubtree(
                key: kProjectGoneKey,
                child: AppEmptyState(
                  icon: AppIcons.project,
                  title: l10n.pageGoneTitle,
                  body: l10n.pageGoneBody,
                  action: AppButton(
                    key: kProjectBackKey,
                    label: l10n.pageGoneBack,
                    onPressed: widget.onBack,
                  ),
                ),
              ),
            ],
          ),
          final ProjectPageReady ready => _ready(context, l10n, ready),
        },
      ),
    );
  }

  Widget _ready(
    BuildContext context,
    ProjectsStrings l10n,
    ProjectPageReady s,
  ) {
    final tree = s.tree;
    final today = _today;
    final items = <AppRowItem>[];

    Widget dragRow({
      required String id,
      required String title,
      required Widget child,
    }) => ProjectDragRow(
      id: id,
      title: title,
      liftHint: l10n.moveLiftHint,
      hint: _hint,
      resolve: (dragged, local, size) =>
          _resolveRow(tree, id, dragged, local, size),
      onDrop: (dragged, zone) => _dropOnRow(tree, id, dragged, zone),
      onDragUpdate: _autoScroll,
      child: child,
    );

    Widget addLine(String? branchId, int depth, String label) {
      final adding = s.adding;
      return ProjectGuides(
        depth: depth.clamp(0, 3),
        child: ProjectDragRow(
          id: 'add:${branchId ?? 'root'}',
          lift: false,
          hint: _hint,
          resolve: (dragged, local, size) =>
              _canGoUnder(tree, dragged, branchId)
              ? ProjectDropZone.into
              : null,
          onDrop: (dragged, zone) => _move(dragged, branchId, null),
          child: ProjectAddLine(
            branchId: branchId,
            adding: adding != null && adding.branchId == branchId
                ? adding
                : null,
            label: label,
            l10n: l10n,
            onOpen: () => _cubit.openAdd(branchId: branchId),
            onKind: _cubit.setAddKind,
            onSubmit: _submitAdd,
            onClose: _cubit.closeAdd,
          ),
        ),
      );
    }

    void emit(String? parent, int depth) {
      for (final node in tree.nodesIn(parent)) {
        final guides = depth.clamp(0, 3);
        switch (node.kind) {
          case ProjectNodeKind.branch:
            final branch = node.item!;
            final open = s.isOpen(branch.id);
            items.add(
              AppRowItem(
                id: 'b:${branch.id}',
                child: ProjectGuides(
                  depth: guides,
                  child: dragRow(
                    id: branch.id,
                    title: branch.title,
                    child: ProjectBranchRow(
                      branch: branch,
                      count: s.progress.branchProgress(branch.id),
                      finished: s.progress.isBranchFinished(branch.id),
                      open: open,
                      dateHint: s.progress.hasDateHintFor(branch.id),
                      l10n: l10n,
                      onToggle: () => _cubit.toggleBranch(branch.id),
                      onAction: (a) => _branchAction(tree, branch, a),
                    ),
                  ),
                ),
              ),
            );
            if (open) {
              emit(branch.id, depth + 1);
              items.add(
                AppRowItem(
                  id: 'a:${branch.id}',
                  child: addLine(branch.id, depth + 1, l10n.addTask),
                ),
              );
            }
          case ProjectNodeKind.task:
            final task = node.task!;
            items.add(
              AppRowItem(
                id: 't:${task.id}',
                child: ProjectGuides(
                  depth: guides,
                  child: dragRow(
                    id: task.id,
                    title: task.title,
                    child: ProjectTaskRow(
                      task: task,
                      today: today,
                      dateHint: s.progress.hasDateHintFor(task.id),
                      l10n: l10n,
                      onOpen: () => widget.onOpenTask(task),
                      onTick: () => _tick(task.id),
                      onAction: (a) => _taskAction(tree, task, a),
                      noteOpen: _openNotes.contains(task.id),
                      onToggleNote: () => setState(() {
                        if (!_openNotes.remove(task.id)) {
                          _openNotes.add(task.id);
                        }
                      }),
                    ),
                  ),
                ),
              ),
            );
            final taskNote = task.description?.trim() ?? '';
            if (taskNote.isNotEmpty && _openNotes.contains(task.id)) {
              items.add(
                AppRowItem(
                  id: 'tn:${task.id}',
                  child: ProjectGuides(
                    depth: guides,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.s4,
                      ),
                      child: ProjectNoteRow(
                        id: task.id,
                        text: taskNote,
                        l10n: l10n,
                        canMove: false,
                        onOpen: () => _editTaskNote(task),
                        onAction: (a) => a == ProjectRowAction.delete
                            ? _deleteTaskNote(task)
                            : _editTaskNote(task),
                      ),
                    ),
                  ),
                ),
              );
            }
          case ProjectNodeKind.note:
            final note = node.item!;
            items.add(
              AppRowItem(
                id: 'n:${note.id}',
                child: ProjectGuides(
                  depth: guides,
                  child: dragRow(
                    id: note.id,
                    title: note.title,
                    child: ProjectNoteRow(
                      id: note.id,
                      text: note.title,
                      l10n: l10n,
                      onOpen: () => _editNote(note),
                      onAction: (a) => _noteAction(tree, note, a),
                    ),
                  ),
                ),
              ),
            );
        }
      }
    }

    emit(null, 0);
    // A branch that was open and is not now is folding: its rows close in
    // the fold time, not the time of a deleted row.
    final folding =
        _lastOpen != null &&
        _lastOpen!.any((id) => !s.openBranchIds.contains(id));
    _lastOpen = {...s.openBranchIds};
    final project = tree.project;
    return _Column(
      viewportKey: _viewport,
      controller: _scroll,
      children: [
        _Header(
          project: project,
          s: s,
          l10n: l10n,
          today: today,
          onBack: widget.onBack,
          onAction: (a) => _headerAction(project, a),
          canOpenMap: project.linkedMapId != null
              ? widget.onOpenMap != null
              : widget.onConvertToMap != null,
          onOpenMap: widget.onOpenMap == null
              ? null
              : () => widget.onOpenMap!(project),
        ),
        const SizedBox(height: AppSpacing.s4),
        if (items.isEmpty)
          KeyedSubtree(
            key: kProjectEmptyKey,
            child: AppEmptyState(
              icon: AppIcons.project,
              title: l10n.pageEmptyTitle,
              body: l10n.pageEmptyBody,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.s6,
                horizontal: AppSpacing.s4,
              ),
            ),
          ),
        AppAnimatedRows(
          items: items,
          closeDuration: folding ? AppMotion.projectFoldClose : null,
          builder: (context, entries) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries) entry.build(gap: AppSpacing.s2),
            ],
          ),
        ),
        addLine(null, 0, l10n.addToProject),
      ],
    );
  }
}

/// The page's column: centered, capped at the page width, scrolling.
class _Column extends StatelessWidget {
  const _Column({required this.children, this.controller, this.viewportKey});

  final List<Widget> children;
  final ScrollController? controller;
  final Key? viewportKey;

  @override
  Widget build(BuildContext context) {
    final side = AppLayout.pagePaddingFor(MediaQuery.sizeOf(context).width);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppLayout.columnMaxWidth + side * 2,
        ),
        child: SingleChildScrollView(
          key: viewportKey,
          controller: controller,
          padding: EdgeInsets.fromLTRB(side, 0, side, AppSpacing.s10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.project,
    required this.s,
    required this.l10n,
    required this.today,
    required this.onBack,
    required this.onAction,
    required this.canOpenMap,
    required this.onOpenMap,
  });

  final Project project;
  final ProjectPageReady s;
  final ProjectsStrings l10n;
  final DateTime today;
  final VoidCallback onBack;
  final ValueChanged<_HeaderAction> onAction;
  final bool canOpenMap;
  final VoidCallback? onOpenMap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final count = s.progress.progress;
    final finished = s.progress.isProjectFinished;
    final deadline = projectDeadlineLabel(
      project,
      l10n,
      today: today,
      finished: finished,
    );
    final description = project.description;
    final ambient = Directionality.of(context);
    final linked = project.linkedMapId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppBackLink(
                  key: kProjectBackKey,
                  label: l10n.pageBack,
                  onTap: onBack,
                ),
              ),
            ),
            AppMenuButton<_HeaderAction>(
              key: kProjectMenuKey,
              tooltip: l10n.pageMenu,
              onSelected: onAction,
              entries: [
                AppMenuEntry(
                  key: kProjectMenuEditKey,
                  value: _HeaderAction.edit,
                  label: l10n.menuEditProject,
                  icon: AppIcons.edit,
                ),
                if (canOpenMap)
                  AppMenuEntry(
                    key: kProjectMenuMapKey,
                    value: _HeaderAction.map,
                    label: linked ? l10n.menuOpenMap : l10n.menuConvertToMap,
                    icon: AppIcons.mindMaps,
                  ),
                AppMenuEntry(
                  key: kProjectMenuDeleteKey,
                  value: _HeaderAction.delete,
                  label: l10n.menuDeleteProject,
                  icon: AppIcons.delete,
                  destructive: true,
                ),
              ],
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
          child: Semantics(
            header: true,
            child: Text(
              project.name,
              textDirection: AppTypography.directionFor(project.name, ambient),
              style: AppTypography.role(
                AppTextRole.heading,
                colors.textPrimary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        ChainFlag(
          value: finished,
          delay: AppMotion.projectChainStep * 2,
          builder: (context, settled) => AnimatedContainer(
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : AppMotion.of(colors.world).duration,
            padding: const EdgeInsets.all(AppSpacing.s4),
            decoration: BoxDecoration(
              color: settled ? colors.accentSoft : colors.surface,
              borderRadius: AppRadii.lgXlAll,
              border: Border.all(
                color: settled ? colors.primary : colors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (description != null && description.isNotEmpty) ...[
                  Text(
                    description,
                    textDirection: AppTypography.directionFor(
                      description,
                      ambient,
                    ),
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s3),
                ],
                Row(
                  children: [
                    KeyedSubtree(
                      key: kProjectProgressKey,
                      child: ProjectRing(
                        count: count,
                        semantics: l10n.pageProgressSemantics(
                          count.done,
                          count.total,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            count.total == 0
                                ? l10n.cardNoTasks
                                : l10n.pageTasksProgress(
                                    count.done,
                                    count.total,
                                  ),
                            style: AppTypography.role(
                              AppTextRole.heading,
                              colors.textPrimary,
                            ),
                          ),
                          if (deadline != null || settled || linked) ...[
                            const SizedBox(height: AppSpacing.s1),
                            Wrap(
                              spacing: AppSpacing.s2,
                              runSpacing: AppSpacing.s1,
                              children: [
                                if (deadline != null)
                                  ProjectChip(
                                    label: deadline.text,
                                    tone: deadline.overdue
                                        ? AppPillTone.warning
                                        : AppPillTone.neutral,
                                    icon: AppIcons.deadline,
                                  ),
                                if (settled)
                                  ProjectChip(
                                    label: l10n.pageFinished,
                                    tone: AppPillTone.accent,
                                    icon: AppIcons.check,
                                  ),
                                if (linked)
                                  ProjectChip(
                                    label: l10n.linkedMapNote,
                                    icon: AppIcons.mindMaps,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (linked && onOpenMap != null) ...[
                  const SizedBox(height: AppSpacing.s2),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: l10n.menuOpenMap,
                      onPressed: onOpenMap,
                      variant: AppButtonVariant.text,
                      icon: AppIcons.mindMaps,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
