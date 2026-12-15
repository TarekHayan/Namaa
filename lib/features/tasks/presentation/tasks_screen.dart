import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card_to_page.dart';
import 'package:namma_project/app/widgets/app_conflicts.dart';
import 'package:namma_project/app/widgets/app_list_skeleton.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_side_panel_slot.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/domain/task_focus_plan.dart';
import 'package:namma_project/features/tasks/presentation/task_actions.dart';
import 'package:namma_project/features/tasks/presentation/task_defaults.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
import 'package:namma_project/features/tasks/presentation/task_project_names.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_filter_bar.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_quick_add.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_states.dart';
import 'package:namma_project/features/tasks/presentation/widgets/tasks_side_stack.dart';
import 'package:namma_project/features/tasks/presentation/widgets/tasks_side_switch.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

export 'task_project_names.dart' show TaskProjectNames;
export 'tasks_side.dart'
    show
        TasksSide,
        TasksSideStore,
        LocalTasksSideStore,
        TasksProjectsSide,
        TasksSoundControl;
export 'widgets/task_filter_bar.dart'
    show
        kTasksTodayFilterKey,
        kTasksAllFilterKey,
        kTasksCompletedFilterKey,
        kTasksCategoryFilterKey;
export 'widgets/task_list_view.dart'
    show
        kTasksEmptyCreateKey,
        kTasksClearCategoryKey,
        kTasksEarlierKey,
        kTasksAllDoneKey,
        kTasksCompletedGroupKey,
        kTasksProgressKey;
export 'widgets/task_matrix_view.dart'
    show
        kMatrixAllAddKey,
        kMatrixAllChipKey,
        kMatrixBackKey,
        kMatrixEmptyAddKey,
        matrixAddKey,
        matrixCardKey,
        matrixChipKey,
        matrixMoreKey,
        matrixPreviewKey,
        matrixTileKey;
export 'widgets/task_quick_add.dart'
    show kTaskQuickAddFieldKey, kTaskQuickAddButtonKey, kTaskAddButtonKey;
export 'widgets/task_sheet.dart'
    show
        kTaskSheetKey,
        kTaskSheetCloseKey,
        kTaskTitleFieldKey,
        kTaskTitleValidationKey,
        kTaskDescriptionFieldKey,
        kTaskDurationFieldKey,
        kTaskDurationValidationKey,
        kTaskScheduledDateButtonKey,
        kTaskScheduledTimeButtonKey,
        kTaskTimeClearKey,
        kTaskDeadlineButtonKey,
        kTaskDeadlineClearKey,
        kTaskDeadlineTimeClearKey,
        kTaskDeadlineTimeButtonKey,
        kTaskDeadlineHintKey,
        kTaskMoreDetailsButtonKey,
        kTaskDateClearKey,
        kTaskProjectLineKey,
        kTaskSaveButtonKey,
        kTaskCancelButtonKey,
        kTaskDiscardConfirmKey,
        kTaskKeepEditingKey,
        kTaskSheetFailureKey,
        kTaskChangedElsewhereKey,
        kTaskSheetCompleteKey,
        kTaskSheetReopenKey,
        kTaskSheetDeleteKey,
        kTaskSheetDeleteConfirmKey,
        kTaskSheetDeleteCancelKey,
        TaskSheet;
export 'widgets/task_states.dart' show kTasksSyncingKey;
export 'widgets/tasks_side_stack.dart'
    show kTasksSideTasksPaneKey, kTasksSideProjectsPaneKey;
export 'widgets/tasks_side_switch.dart'
    show
        kTasksSideSwitchKey,
        kTasksSideTasksKey,
        kTasksSideProjectsKey,
        kTasksSideAddKey;

const Key kTasksConflictBannerKey = Key('tasks_conflict_banner');
const Key kTasksConflictViewKey = Key('tasks_conflict_view');
const Key kTasksConflictsPageKey = Key('tasks_conflicts_page');
const Key kTasksConflictsBackKey = Key('tasks_conflicts_back');
const Key kTasksSyncFailedBannerKey = Key('tasks_sync_failed_banner');
const Key kTasksSignedOutGuardKey = Key('tasks_signed_out_guard');
const Key kTasksMobileLayoutKey = Key('tasks_mobile_layout');
const Key kTasksDesktopLayoutKey = Key('tasks_desktop_layout');
const Key kTasksSidePanelKey = Key('tasks_side_panel');
const Key kTasksLoadingKey = Key('tasks_loading');
const Key kTaskUndoKey = Key('task_undo');

/// Which tab of the «إنجاز» world the screen shows. The route decides: the
/// Tasks tab shows the list, the Matrix tab the matrix.
enum TasksView { list, matrix }

/// The Tasks tab of «إنجاز» (and, for the Matrix tab, the matrix): the quick
/// add field and filters pinned on top, the list below, and the task sheet as
/// a bottom sheet, a dialog or, from 1100 px, a panel beside the list. It
/// draws no app bar, title or view switch: the world's header and tabs do.
class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.cubit,
    required this.accountId,
    required this.stringsResolver,
    this.session,
    this.entryIntent,
    this.openProject,
    this.onOpenProjectRoute,
    this.view = TasksView.list,
    this.projectsSide,
    this.sideStore,
    this.sound,
    this.focusSessionsFor,
    this.focusDefaults,
    this.focusStats,
  });

  final TasksCubit cubit;
  final String? accountId;
  final TasksStringsResolver stringsResolver;
  final CloudSessionPort? session;
  final OwnerEntryIntent? entryIntent;

  /// A request to show one project's page, on the «مشاريع» side, as soon as
  /// the tab is up (a project opened from its linked map, or the one a map
  /// returns to). A new request opens it again.
  final OpenProjectRequest? openProject;

  /// Opens a project from a task's row in the Matrix tab, which has no
  /// projects side of its own: the app sends it to the Tasks tab with a
  /// request for that project. Null leaves the name as plain text.
  final ValueChanged<String>? onOpenProjectRoute;
  final TasksView view;

  /// The «مشاريع» half of the list tab. The app builds it, so this feature
  /// does not know Projects. Null shows no switch: only the tasks.
  final TasksProjectsSide? projectsSide;

  /// Where the chosen side is remembered on the device (`tasks.side.v1`).
  /// Null keeps it for this visit only.
  final TasksSideStore? sideStore;

  /// The completion sound of a
  /// tick. Null hides the «⋮».
  final TasksSoundControl? sound;

  /// «≈ N جلسات تركيز» under the estimated duration: the focus sessions an
  /// estimate comes to. The app wires it to the user's Focus length. Null
  /// hides the line.
  final int Function(int estimatedMinutes)? focusSessionsFor;

  /// The focus setup a task gets when its «إعداد التركيز» switch is turned
  /// on. The app wires it to the user's Focus lengths. Null hides the section.
  final TaskFocusPlan Function()? focusDefaults;

  /// What each task has had in focus (its sessions, minutes and last session),
  /// shown on its row and in its sheet. The app wires it to Focus. Null shows
  /// nothing.
  final TaskFocusStatsWatcher? focusStats;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

/// What the side panel was opened for.
final class _PanelRequest {
  const _PanelRequest({
    this.task,
    this.title = '',
    this.date,
    this.quadrant = TaskDefaults.quadrant,
    this.projectNames,
  });

  final Task? task;
  final String title;
  final DateTime? date;
  final EisenhowerQuadrant quadrant;
  final TaskProjectNames? projectNames;
}

class _TasksScreenState extends State<TasksScreen>
    with WidgetsBindingObserver
    implements TaskActions {
  bool _intentConsumed = false;
  bool _showConflicts = false;
  bool _syncingVisible = false;
  Timer? _syncingTimer;
  String? _confirmingDeleteId;
  final Set<String> _justCompleted = {};

  /// A task was completed on this screen and not reopened since: the card
  /// that says today is done celebrates when it appears.
  bool _celebrate = false;
  final Map<String, Timer> _holdTimers = {};
  final Map<String, FocusNode> _rowNodes = {};
  String? _returnFocusTo;

  /// What each task has had in focus, by task ID; a notifier so an open
  /// sheet follows it.
  final ValueNotifier<Map<String, TaskFocusStats>> _focusStats = ValueNotifier(
    const {},
  );
  StreamSubscription<Map<String, TaskFocusStats>>? _focusStatsSub;

  /// The side of the tab on screen, and the project page opened from it.
  TasksSide _side = TasksSide.tasks;
  String? _projectId;
  OpenProjectRequest? _handledProjectRequest;

  /// The project whose page is on screen, or still closing.
  String? _shownProjectId;
  Rect? _projectOrigin;
  final ScrollController _projectsScroll = ScrollController();

  _PanelRequest? _panel;
  int _panelRevision = 0;
  AppSheetController _panelHandle = AppSheetController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.accountId != null) {
      widget.cubit.load(widget.accountId!);
    }
    _watchFocusStats();
    _restoreSide();
    _consumeProjectRequest();
  }

  void _consumeProjectRequest() {
    final request = widget.openProject;
    if (request == null ||
        identical(request, _handledProjectRequest) ||
        widget.projectsSide == null) {
      return;
    }
    _handledProjectRequest = request;
    // The saved side answers later and must not undo this choice.
    _side = TasksSide.projects;
    _projectId = request.projectId;
    _shownProjectId = request.projectId;
    _projectOrigin = null;
  }

  Future<void> _restoreSide() async {
    final saved = await widget.sideStore?.read();
    if (saved == null || !mounted || _side == saved) return;
    if (_handledProjectRequest != null ||
        widget.entryIntent == OwnerEntryIntent.tasksProjects) {
      return;
    }
    setState(() => _side = saved);
  }

  void _chooseSide(TasksSide side) {
    if (side == _side) return;
    setState(() => _side = side);
    unawaited(widget.sideStore?.save(side));
  }

  void _openProject(String projectId, Rect? card) {
    setState(() {
      _projectId = projectId;
      _shownProjectId = projectId;
      _projectOrigin = card;
    });
  }

  void _closeProject() {
    if (_projectId == null) return;
    setState(() => _projectId = null);
  }

  void _watchFocusStats() {
    unawaited(_focusStatsSub?.cancel());
    _focusStatsSub = null;
    _focusStats.value = const {};
    final accountId = widget.accountId;
    final watch = widget.focusStats;
    if (accountId == null || watch == null) return;
    _focusStatsSub = watch(accountId).listen((stats) {
      _focusStats.value = stats;
      if (mounted) setState(() {});
    }, onError: (Object _, StackTrace _) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.accountId != null) {
      widget.cubit.resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.cubit.pause();
    _syncingTimer?.cancel();
    unawaited(_focusStatsSub?.cancel());
    _focusStats.dispose();
    _projectsScroll.dispose();
    for (final timer in _holdTimers.values) {
      timer.cancel();
    }
    for (final node in _rowNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(TasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entryIntent != oldWidget.entryIntent ||
        widget.accountId != oldWidget.accountId) {
      _intentConsumed = false;
    }
    if (!identical(widget.openProject, oldWidget.openProject)) {
      setState(_consumeProjectRequest);
    }
    if (widget.accountId != oldWidget.accountId) {
      _panel = null;
      _showConflicts = false;
      _projectId = null;
    }
    if (widget.accountId != null && widget.accountId != oldWidget.accountId) {
      widget.cubit.load(widget.accountId!);
    }
    if (widget.accountId != oldWidget.accountId) {
      _watchFocusStats();
    }
  }

  TasksStrings get _l10n => widget.stringsResolver(context);

  FocusNode _focusNodeFor(String taskId) =>
      _rowNodes.putIfAbsent(taskId, FocusNode.new);

  // Reacting to the cubit -----------------------------------------------

  void _onState(TasksState state) {
    if (state is! TasksReady) return;
    // «جارٍ المزامنة…» only shows after a sync has lasted a while.
    if (state.syncStatus == TasksSyncStatus.synchronizing) {
      _syncingTimer ??= Timer(AppMotion.syncNoteDelay, () {
        if (mounted) setState(() => _syncingVisible = true);
      });
    } else {
      _syncingTimer?.cancel();
      _syncingTimer = null;
      if (_syncingVisible) setState(() => _syncingVisible = false);
    }
    final known = {for (final task in state.shownTasks) task.id};
    final gone = [
      for (final id in _rowNodes.keys)
        if (!known.contains(id)) id,
    ];
    if (gone.isNotEmpty) {
      final nodes = [for (final id in gone) _rowNodes.remove(id)!];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final node in nodes) {
          node.dispose();
        }
      });
    }
  }

  void _consumeIntent(TasksReady state) {
    final intent = widget.entryIntent;
    if (_intentConsumed || intent == null) return;
    _intentConsumed = true;
    final accountId = widget.accountId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.accountId != accountId ||
          widget.entryIntent != intent) {
        return;
      }
      switch (intent) {
        case OwnerEntryIntent.newTask:
          _openSheet(date: state.today);
        case OwnerEntryIntent.taskOverdue:
          // Today's overdue link: late work is not a Tasks filter, it lives
          // among all tasks.
          widget.cubit.selectFilter(TaskListFilter.all);
        case OwnerEntryIntent.tasksProjects:
          if (widget.projectsSide != null) {
            _chooseSide(TasksSide.projects);
            _closeProject();
          }
        case OwnerEntryIntent.taskMatrix:
        case OwnerEntryIntent.newHabit:
          break;
      }
    });
  }

  // The sheet ------------------------------------------------------------

  Widget _sheet(
    AppSheetPlacement placement,
    VoidCallback close, {
    Key? key,
    Task? task,
    String title = '',
    DateTime? date,
    EisenhowerQuadrant quadrant = TaskDefaults.quadrant,
    TaskProjectNames? projectNames,
    AppSheetController? handle,
  }) => TaskSheet(
    key: key,
    cubit: widget.cubit,
    stringsResolver: widget.stringsResolver,
    accountId: widget.accountId!,
    session: widget.session,
    actions: this,
    projectNames: projectNames,
    focusSessionsFor: widget.focusSessionsFor,
    focusDefaults: widget.focusDefaults,
    focusStats: _focusStats,
    placement: placement,
    onClose: close,
    handle: handle,
    task: task,
    initialTitle: title,
    initialScheduledDate: date,
    initialQuadrant: quadrant,
  );

  Future<void> _openSheet({
    Task? task,
    String title = '',
    DateTime? date,
    EisenhowerQuadrant quadrant = TaskDefaults.quadrant,
  }) async {
    final state = widget.cubit.state;
    final today = state is TasksReady ? state.today : null;
    _returnFocusTo = task?.id;
    // A project task's sheet names its project and branch.
    TaskProjectNames? names;
    if (task != null && task.isProjectTask) {
      names = await widget.projectsSide?.namesOf(widget.accountId!, task);
      if (!mounted) return;
    }
    if (MediaQuery.sizeOf(context).width >= AppLayout.sideBarBreakpoint) {
      if (_panel != null && _panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      setState(() {
        _panel = _PanelRequest(
          task: task,
          title: title,
          date: date ?? today,
          quadrant: quadrant,
          projectNames: names,
        );
        _panelRevision++;
        _panelHandle = AppSheetController();
      });
      return;
    }
    await showAppSheetHost(
      context,
      (placement, close) => _sheet(
        placement,
        close,
        task: task,
        title: title,
        date: date ?? today,
        quadrant: quadrant,
        projectNames: names,
      ),
    );
    _restoreFocus();
  }

  void _closePanel() {
    if (!mounted) return;
    setState(() => _panel = null);
    _restoreFocus();
  }

  void _restoreFocus() {
    final id = _returnFocusTo;
    _returnFocusTo = null;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _rowNodes[id]?.requestFocus();
    });
  }

  // Actions: rows, sheet and quick add -------------------------------------

  @override
  Future<Task?> complete(Task task) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final current = widget.cubit.state;
    final firstAward =
        current is TasksReady && current.awardForTask(task.id) == null;
    // Marked before the save: its new state can arrive before the result does,
    // and the row must not leave in between.
    setState(() => _justCompleted.add(task.id));
    // Only a tick the person made plays the sound: a reopen, an undo and a
    // change from sync never come through here. A standalone task is heard
    // with the tick; a project task waits for the save, which decides whether
    // a branch or the whole project was finished.
    if (!task.isProjectTask) widget.sound?.onUserTicked(task.id);
    final result = await widget.cubit.completeTask(task.id);
    final failure = result.failureOrNull;
    if (failure != null) {
      _release(task.id);
      final staleDay = failure.messageKey == 'tasks.validation.stale_day';
      if (staleDay) widget.cubit.refresh();
      toast.show(
        staleDay ? l10n.taskStaleDay : l10n.taskSaveFailed,
        icon: staleDay ? AppIcons.info : AppIcons.alert,
      );
      return null;
    }
    if (mounted) {
      _hold(task.id);
      setState(() => _celebrate = true);
    }
    if (task.isProjectTask) widget.sound?.onUserTicked(task.id);
    toast.show(
      firstAward
          ? l10n.taskToastCompletedXp(kTaskCompletionXp)
          : l10n.taskToastCompleted,
      icon: firstAward ? AppIcons.sparkle : AppIcons.check,
      actionLabel: l10n.taskUndo,
      actionKey: kTaskUndoKey,
      duration: AppMotion.undoToast,
      onAction: () => _undoCompletion(task.id, toast, l10n),
    );
    return result.valueOrNull;
  }

  @override
  Future<Task?> reopen(Task task) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await widget.cubit.reopenTask(task.id);
    if (result.failureOrNull != null) {
      toast.show(l10n.taskSaveFailed, icon: AppIcons.alert);
      return null;
    }
    return result.valueOrNull;
  }

  @override
  Future<bool> delete(Task task) async {
    final projects = widget.projectsSide;
    if (task.isProjectTask && projects != null) {
      // A project task goes through Projects, with its undo toast.
      return projects.deleteTask(context, task);
    }
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await widget.cubit.deleteTask(task.id);
    if (result.failureOrNull != null) {
      toast.show(l10n.taskSaveFailed, icon: AppIcons.alert);
      return false;
    }
    return true;
  }

  /// The toast action can fire after this screen is gone, so it uses the toast
  /// and strings captured when the completion happened, never the context.
  Future<void> _undoCompletion(
    String taskId,
    AppToast toast,
    TasksStrings l10n,
  ) async {
    final result = await widget.cubit.reopenTask(taskId);
    if (!mounted) return;
    _release(taskId);
    if (result.failureOrNull != null) {
      toast.show(l10n.taskSaveFailed, icon: AppIcons.alert);
    }
  }

  /// Keeps a just-completed row where it was, filled, before it moves down.
  void _hold(String taskId) {
    _holdTimers[taskId]?.cancel();
    setState(() => _justCompleted.add(taskId));
    _holdTimers[taskId] = Timer(AppMotion.completedRowHold, () {
      _holdTimers.remove(taskId);
      if (mounted) setState(() => _justCompleted.remove(taskId));
    });
  }

  void _release(String taskId) {
    _celebrate = false;
    _holdTimers.remove(taskId)?.cancel();
    if (mounted && _justCompleted.contains(taskId)) {
      setState(() => _justCompleted.remove(taskId));
    }
  }

  Future<void> _toggleComplete(Task task) async {
    if (task.isCompleted) {
      _release(task.id);
      await reopen(task);
    } else {
      await complete(task);
    }
  }

  Future<void> _movePriority(Task task, EisenhowerQuadrant quadrant) async {
    if (quadrant == task.quadrant) return;
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await widget.cubit.moveTask(
      taskId: task.id,
      quadrant: quadrant,
    );
    if (result.failureOrNull != null) {
      toast.show(l10n.taskSaveFailed, icon: AppIcons.alert);
    }
  }

  Future<void> _confirmDelete(Task task) async {
    setState(() => _confirmingDeleteId = null);
    await delete(task);
  }

  Future<bool> _quickAdd(
    String title, {
    EisenhowerQuadrant quadrant = TaskDefaults.quadrant,
  }) async {
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final result = await widget.cubit.quickAddTask(title, quadrant: quadrant);
    if (result.failureOrNull != null) {
      toast.show(l10n.taskSaveFailed, icon: AppIcons.alert);
      return false;
    }
    return true;
  }

  Future<bool> _onBack() async {
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (_showConflicts) {
      setState(() => _showConflicts = false);
      return true;
    }
    if (_panel != null) {
      _panelHandle.requestClose();
      return true;
    }
    if (_projectId != null) {
      _closeProject();
      return true;
    }
    return false;
  }

  // Building ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final accountId = widget.accountId;
    if (accountId == null) {
      return Scaffold(
        body: Center(
          child: Text(
            l10n.tasksSignInRequired,
            key: kTasksSignedOutGuardKey,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final page = BlocConsumer<TasksCubit, TasksState>(
      bloc: widget.cubit,
      listener: (context, state) => _onState(state),
      builder: (context, state) {
        final colors = AppColors.of(context);
        return switch (state) {
          TasksInitial() || TasksLoading() => Scaffold(
            backgroundColor: colors.clear,
            body: SafeArea(
              child: ListView(
                padding: _pagePadding(context),
                children: [
                  if (widget.view == TasksView.matrix)
                    TaskMatrixSkeleton(
                      key: kTasksLoadingKey,
                      label: l10n.tasksLoading,
                    )
                  else
                    AppListSkeleton(
                      key: kTasksLoadingKey,
                      label: l10n.tasksLoading,
                    ),
                ],
              ),
            ),
          ),
          TasksFailure() => Scaffold(
            backgroundColor: colors.clear,
            body: AppStatusView.error(
              title: l10n.tasksFailure,
              message: l10n.tasksFailureBody,
              actionLabel: l10n.retry,
              onAction: () => widget.cubit.load(accountId),
            ),
          ),
          TasksReady() => _ready(context, state, l10n),
        };
      },
    );
    // Outside a Router (a bare MaterialApp) there is no dispatcher to
    // listen to.
    if (Router.maybeOf(context) == null) return page;
    return BackButtonListener(onBackButtonPressed: _onBack, child: page);
  }

  EdgeInsets _pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
    AppLayout.pagePaddingFor(MediaQuery.sizeOf(context).width),
    AppSpacing.s4,
    AppLayout.pagePaddingFor(MediaQuery.sizeOf(context).width),
    AppSpacing.s6,
  );

  Widget _ready(BuildContext context, TasksReady state, TasksStrings l10n) {
    _consumeIntent(state);
    final colors = AppColors.of(context);
    if (_showConflicts) {
      return AppConflictsPage(
        pageKey: kTasksConflictsPageKey,
        backKey: kTasksConflictsBackKey,
        title: l10n.tasksConflictsTitle,
        backLabel: l10n.tasksConflictsBack,
        footer: l10n.tasksConflictsFooter,
        onBack: () => setState(() => _showConflicts = false),
        entries: [
          for (final conflict in state.conflicts)
            AppConflictEntryCard(
              titleKey: ValueKey<String>(
                'task-conflict-${conflict.conflictId}',
              ),
              title: l10n.tasksConflictEntry,
              active: AppConflictVersionCard(
                label: l10n.tasksConflictActive,
                activeVersion: true,
                child: _conflictTitle(conflict.activeTitle),
              ),
              saved: AppConflictVersionCard(
                label: l10n.tasksConflictSaved,
                activeVersion: false,
                child: _conflictTitle(conflict.retainedTitle),
              ),
            ),
        ],
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    final panelMode = width >= AppLayout.sideBarBreakpoint;
    final padding = _pagePadding(context);
    final sidePadding = padding.left;
    final matrix = widget.view == TasksView.matrix;
    final rows = TaskRowsContext(
      confirmingDeleteId: _confirmingDeleteId,
      justCompleted: _justCompleted,
      swipeEnabled:
          AppLayout.navigationFor(width) == AppNavigationLayout.bottomBar,
      focusNodeFor: _focusNodeFor,
      focusStats: _focusStats.value,
    );
    final actions = TaskRowActions(
      onOpen: (task) => _openSheet(task: task),
      onToggleComplete: _toggleComplete,
      onMovePriority: _movePriority,
      onRequestDelete: (task) => setState(() => _confirmingDeleteId = task.id),
      onConfirmDelete: _confirmDelete,
      onCancelDelete: () => setState(() => _confirmingDeleteId = null),
      onOpenProject: widget.projectsSide == null
          ? null
          : matrix
          ? widget.onOpenProjectRoute
          : (projectId) {
              // A project task's name opens its project: same tab, projects
              // side.
              _chooseSide(TasksSide.projects);
              _openProject(projectId, null);
            },
    );
    final bodyPadding = EdgeInsets.fromLTRB(
      sidePadding,
      AppSpacing.s2,
      sidePadding,
      AppSpacing.s6,
    );
    final pinned = Padding(
      padding: EdgeInsets.fromLTRB(sidePadding, AppSpacing.s4, sidePadding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!matrix) ...[
            TaskQuickAdd(
              l10n: l10n,
              onAdd: _quickAdd,
              onOpenDetails: (title) => _openSheet(title: title),
            ),
            const SizedBox(height: AppSpacing.s1),
          ],
          if (matrix)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TaskCategoryChip(
                  l10n: l10n,
                  category: state.selectedCategory,
                  onChanged: widget.cubit.selectCategory,
                ),
                if (_syncingVisible)
                  Flexible(
                    child: AppSyncingNote(
                      key: kTasksSyncingKey,
                      text: l10n.tasksSyncing,
                    ),
                  ),
              ],
            )
          else
            TaskFilterBar(
              l10n: l10n,
              filter: state.filter,
              category: state.selectedCategory,
              onFilter: widget.cubit.selectFilter,
              onCategory: widget.cubit.selectCategory,
            ),
          if (state.conflicts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s2),
            KeyedSubtree(
              key: kTasksConflictBannerKey,
              child: AppBanner(
                message: l10n.tasksConflictNotice,
                icon: AppIcons.alert,
                actionLabel: l10n.tasksConflictView,
                actionKey: kTasksConflictViewKey,
                onAction: () => setState(() => _showConflicts = true),
              ),
            ),
          ],
          if (state.syncStatus == TasksSyncStatus.recoverableFailure) ...[
            const SizedBox(height: AppSpacing.s2),
            KeyedSubtree(
              key: kTasksSyncFailedBannerKey,
              child: AppBanner(
                message: l10n.tasksSyncFailed,
                icon: AppIcons.offline,
              ),
            ),
          ],
        ],
      ),
    );
    final body = matrix
        ? TaskMatrixView(
            state: state,
            l10n: l10n,
            actions: actions,
            rows: rows,
            padding: bodyPadding,
            onAdd: (quadrant, title) =>
                _openSheet(date: state.today, quadrant: quadrant, title: title),
            onQuickAdd: (quadrant, title) =>
                _quickAdd(title, quadrant: quadrant),
            onCreate: () => _openSheet(date: state.today),
            onClearCategory: () => widget.cubit.selectCategory(null),
          )
        : TaskListView(
            state: state,
            l10n: l10n,
            actions: actions,
            rows: rows,
            syncingVisible: _syncingVisible,
            padding: bodyPadding,
            celebrate: _celebrate,
            onCreate: () => _openSheet(date: state.today),
            onClearCategory: () => widget.cubit.selectCategory(null),
            onShowEarlier: () => widget.cubit.selectFilter(TaskListFilter.all),
          );
    final projectsSide = matrix ? null : widget.projectsSide;
    final tasksSide = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pinned,
        Expanded(child: body),
      ],
    );
    final Widget content;
    if (projectsSide == null) {
      content = tasksSide;
    } else {
      final accountId = widget.accountId!;
      final sideBar = Padding(
        padding: EdgeInsets.fromLTRB(
          sidePadding,
          AppSpacing.s4,
          sidePadding,
          0,
        ),
        child: TasksSideBar(
          l10n: l10n,
          side: _side,
          onSide: _chooseSide,
          onAdd: () {
            if (_side == TasksSide.tasks) {
              _openSheet(date: state.today);
            } else {
              projectsSide.newProject(context, accountId: accountId);
            }
          },
        ),
      );
      content = AppCardToPage(
        open: _projectId != null,
        origin: _projectOrigin,
        base: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            sideBar,
            Expanded(
              child: TasksSideStack(
                side: _side,
                tasks: tasksSide,
                projects: (context) => projectsSide.buildList(
                  context,
                  accountId: accountId,
                  onOpenProject: _openProject,
                  controller: _projectsScroll,
                ),
              ),
            ),
          ],
        ),
        pageBuilder: (context) => _ProjectPageHost(
          onEscape: _closeProject,
          child: projectsSide.buildPage(
            context,
            accountId: accountId,
            projectId: _shownProjectId!,
            onBack: _closeProject,
            onOpenTask: (task) => _openSheet(task: task),
          ),
        ),
      );
    }
    final main = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: matrix
              ? double.infinity
              : AppLayout.columnMaxWidth + sidePadding * 2,
        ),
        child: content,
      ),
    );
    final panel = _panel;
    final layoutKey = width >= AppLayout.wideBreakpoint
        ? kTasksDesktopLayoutKey
        : kTasksMobileLayoutKey;
    return Scaffold(
      backgroundColor: colors.clear,
      body: SafeArea(
        child: KeyedSubtree(
          key: layoutKey,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: main),
              AppSidePanelSlot(
                open: panelMode && panel != null,
                builder: (context) => Container(
                  key: kTasksSidePanelKey,
                  width: AppLayout.sidePanelWidth,
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: BorderDirectional(
                      start: BorderSide(color: colors.border),
                    ),
                  ),
                  child: _sheet(
                    AppSheetPlacement.panel,
                    _closePanel,
                    key: ValueKey<int>(_panelRevision),
                    task: panel!.task,
                    title: panel.title,
                    date: panel.date,
                    quadrant: panel.quadrant,
                    projectNames: panel.projectNames,
                    handle: _panelHandle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conflictTitle(String title) => Builder(
    builder: (context) => Text(
      title,
      textDirection: AppTypography.directionFor(
        title,
        Directionality.of(context),
      ),
      style: AppTypography.role(
        AppTextRole.bodyStrong,
        AppColors.of(context).textPrimary,
      ),
    ),
  );
}

/// Esc on a project's page goes back to the list.
class _ProjectPageHost extends StatelessWidget {
  const _ProjectPageHost({required this.onEscape, required this.child});

  final VoidCallback onEscape;
  final Widget child;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): onEscape},
    child: Focus(autofocus: true, skipTraversal: true, child: child),
  );
}
