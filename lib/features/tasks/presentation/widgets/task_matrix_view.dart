import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/tasks/presentation/tasks_strings.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_list_view.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_cards.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_flight.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_open.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_page.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_phone.dart';

export 'task_matrix_parts.dart'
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

/// The Matrix tab: the open tasks of every day by priority (Eisenhower
/// quadrant). On a phone a 2x2 overview of tiles opens one priority at a time
/// (or «الكل», every task grouped by priority); from the wide breakpoint four
/// cards show their rows at once. Its tasks are the same rows as the Tasks
/// list, so completing, editing, moving and deleting work the same way, and a
/// row can also be dragged to another priority. A part's «+» opens an inline
/// add field in it. Which priority is open, which cards are expanded and where
/// the add field is open are the page's own state: they are not kept across
/// visits. Device back on the phone leaves an open priority for the overview.
///
/// The view also owns the matrix's motion (Claude Design, 2026-12-14): the
/// entrance when the tab opens, the tile that becomes its page and goes back,
/// the flights of a dropped, cancelled or moved row, and the reward of a part
/// the user has just emptied. See [AppMotion].
class TaskMatrixView extends StatefulWidget {
  const TaskMatrixView({
    super.key,
    required this.state,
    required this.l10n,
    required this.actions,
    required this.rows,
    required this.padding,
    required this.onAdd,
    required this.onQuickAdd,
    required this.onCreate,
    required this.onClearCategory,
  });

  final TasksReady state;
  final TasksStrings l10n;
  final TaskRowActions actions;
  final TaskRowsContext rows;
  final EdgeInsets padding;

  /// Opens the task sheet for a new task of the given priority, with the
  /// title typed so far.
  final void Function(EisenhowerQuadrant quadrant, String title) onAdd;

  /// Saves a task with this title and priority for today; resolves to whether
  /// it was saved.
  final Future<bool> Function(EisenhowerQuadrant quadrant, String title)
  onQuickAdd;

  /// Opens the task sheet with the defaults (the empty state's button).
  final VoidCallback onCreate;
  final VoidCallback onClearCategory;

  @override
  State<TaskMatrixView> createState() => _TaskMatrixViewState();
}

class _TaskMatrixViewState extends State<TaskMatrixView>
    with TickerProviderStateMixin {
  final MatrixDragging _dragging = ValueNotifier<Task?>(null);
  final MatrixHovered _hovered = ValueNotifier<EisenhowerQuadrant?>(null);
  final Set<EisenhowerQuadrant> _expanded = <EisenhowerQuadrant>{};
  final MatrixFlights _flights = MatrixFlights();
  final MatrixEffects _effects = MatrixEffects();
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: AppMotion.matrixEnterTotal,
  )..forward();

  /// The opening of a phone page (the glow, tabs and rows follow it); at rest
  /// it is complete.
  late final AnimationController _pageIn = AnimationController(
    vsync: this,
    duration: AppMotion.matrixPageRevealTotal,
    value: 1,
  );
  late final MatrixPageReveal _reveal = MatrixPageReveal(_pageIn);
  final List<Timer> _timers = <Timer>[];
  EisenhowerQuadrant? _open;

  /// The «الكل» page is open (on a phone).
  bool _all = false;

  /// The part whose inline add field is open: a priority or [kMatrixAllTarget].
  Object? _adding;

  /// The overview's scroll: kept while a page is open, so going back finds it
  /// where it was.
  ScrollController _overviewScroll = ScrollController();
  double _savedOffset = 0;
  EisenhowerQuadrant? _lastHover;

  /// What the last build showed, to tell a part the user has just emptied
  /// from a filter change or the first load.
  Map<EisenhowerQuadrant, int>? _counts;
  Object? _lastCategory;
  MatrixEnv? _env;

  @override
  void initState() {
    super.initState();
    _hovered.addListener(_onHover);
  }

  @override
  void dispose() {
    _hovered.removeListener(_onHover);
    for (final timer in _timers) {
      timer.cancel();
    }
    _enter.dispose();
    _pageIn.dispose();
    _overviewScroll.dispose();
    _flights.dispose();
    _effects.dispose();
    _dragging.dispose();
    _hovered.dispose();
    super.dispose();
  }

  /// A light tick on entering a new part during a drag.
  void _onHover() {
    final over = _hovered.value;
    if (over != null && over != _lastHover) HapticFeedback.selectionClick();
    _lastHover = over;
  }

  /// A phone page is open and device back should leave it first.
  bool get _pageOpen => _open != null || _all;

  /// Starts the reveal of a page that opens ([staged]: after the tile's
  /// flight; otherwise a plain fade).
  void _playReveal({required bool staged}) {
    _reveal.staged = staged;
    _pageIn
      ..duration = staged
          ? AppMotion.matrixPageRevealTotal
          : AppMotion.reduced(context)
          ? AppMotion.matrixReducedFade
          : AppMotion.matrixPageFade
      ..forward(from: 0);
  }

  /// Opens [quadrant] from its tile: the tile becomes the page. Where a rect
  /// cannot be measured the page just fades in.
  void _openFromTile(EisenhowerQuadrant quadrant) {
    _flights.cancelSlot('page');
    final from = AppMotion.reduced(context)
        ? null
        : MatrixPartRects.tile(_flights, quadrant);
    if (_overviewScroll.hasClients) _savedOffset = _overviewScroll.offset;
    _pageIn.value = 0;
    if (from != null) _flyPart(quadrant, from, opening: true);
    setState(() {
      _open = quadrant;
      _all = false;
      _adding = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _open != quadrant) return;
      _playReveal(
        staged: from != null && MatrixPartRects.head(_flights) != null,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Sends the surface, icon, name and count of [quadrant] from [from] to the
  /// page's head ([opening]) or back to its tile. It starts in the frame the
  /// pages change in, standing at [from], and measures where to go once the
  /// new page is laid out, so neither end shows through for a frame.
  void _flyPart(
    EisenhowerQuadrant quadrant,
    MatrixPartRects from, {
    required bool opening,
  }) {
    final env = _env;
    if (env == null) return;
    final colors = AppColors.of(context);
    MatrixPartRects? to;
    _flights.spawn(
      MatrixFlight(
        slot: 'page',
        duration: matrixPartFlightDuration(opening: opening),
        hide: opening
            ? const {kMatrixHeadIcon, kMatrixHeadName, kMatrixHeadCount}
            : {('part', quadrant)},
        resolve: () {
          to = opening
              ? MatrixPartRects.head(_flights)
              : MatrixPartRects.tile(_flights, quadrant);
          final found = to;
          return found == null
              ? null
              : MatrixFlightTarget(found.surface, row: false);
        },
        builder: (context, t, target, origin) => matrixPartFlightBuilder(
          env: env,
          quadrant: quadrant,
          colors: colors,
          from: from,
          to: to ?? from,
          opening: opening,
        )(context, t, target, origin),
      ),
    );
  }

  /// Back to the overview: the page goes into its tile, with the overview
  /// where it was scrolled.
  void _toOverview() {
    _flights.cancelSlot('page');
    final quadrant = _open;
    final from = quadrant == null || AppMotion.reduced(context)
        ? null
        : MatrixPartRects.head(_flights);
    if (quadrant != null && from != null) {
      _flyPart(quadrant, from, opening: false);
    }
    final old = _overviewScroll;
    _overviewScroll = ScrollController(initialScrollOffset: _savedOffset);
    setState(() {
      _open = null;
      _all = false;
      _adding = null;
    });
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => old.dispose())
      ..ensureVisualUpdate();
  }

  void _select(EisenhowerQuadrant? quadrant) => setState(() {
    _open = quadrant;
    _all = quadrant == null;
    _adding = null;
  });

  void _toggleAdd(Object target) =>
      setState(() => _adding = _adding == target ? null : target);

  /// Device back leaves an open part for the overview, and does nothing else:
  /// the app frame's own back (to Home) runs when this says it is not handled.
  Future<bool> _onBack() async {
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (!_pageOpen || AppLayout.isWide(context)) return false;
    _toOverview();
    return true;
  }

  /// «نقل الأولوية» from a row's menu: the row flies to its new place.
  void _moveFromMenu(Task task, EisenhowerQuadrant to) {
    if (to != task.quadrant && !AppMotion.reduced(context)) {
      final from = _flights.rectOf(('row', task.id, task.quadrant));
      if (from != null) {
        final colors = AppColors.of(context);
        MatrixFlightTarget? stand(Object id) {
          final rect = _flights.rectOf(id);
          return rect == null ? null : MatrixFlightTarget(rect, row: false);
        }

        _flights.spawn(
          MatrixFlight(
            slot: ('task', task.id),
            delay: AppMotion.matrixFlightDelay,
            hide: {('row', task.id, task.quadrant), ('row', task.id, to)},
            resolve: () {
              final rect = _flights.rectOf(('row', task.id, to));
              return rect == null ? null : MatrixFlightTarget(rect, row: true);
            },
            fallback: () => stand(('icon', to)) ?? stand(('tab', to)),
            builder: matrixRowFlightBuilder(
              title: task.title,
              from: from,
              colors: colors,
              tone: null,
            ),
            onDone: () => _effects.pulseDrop(to),
          ),
        );
      }
    }
    widget.actions.onMovePriority(task, to);
  }

  TaskRowActions _actions() {
    final actions = widget.actions;
    return TaskRowActions(
      onOpen: actions.onOpen,
      onToggleComplete: actions.onToggleComplete,
      onMovePriority: _moveFromMenu,
      onRequestDelete: actions.onRequestDelete,
      onConfirmDelete: actions.onConfirmDelete,
      onCancelDelete: actions.onCancelDelete,
      onOpenProject: actions.onOpenProject,
    );
  }

  /// Notes the parts the user has just emptied (not a filter change, not the
  /// first build): after the fold each rings and says its quiet line first.
  void _trackEmptied(Map<EisenhowerQuadrant, List<Task>> lists) {
    final counts = {
      for (final quadrant in EisenhowerQuadrant.values)
        quadrant: lists[quadrant]?.length ?? 0,
    };
    final before = _counts;
    final category = widget.state.selectedCategory;
    if (before != null && _lastCategory == category) {
      for (final quadrant in EisenhowerQuadrant.values) {
        if (counts[quadrant]! > 0) _effects.rewarding.remove(quadrant);
        if ((before[quadrant] ?? 0) > 0 && counts[quadrant] == 0) {
          _emptied(quadrant);
        }
      }
    }
    _counts = counts;
    _lastCategory = category;
  }

  void _emptied(EisenhowerQuadrant quadrant) {
    _effects.rewarding.add(quadrant);
    _timers
      ..add(
        Timer(AppMotion.matrixFold, () {
          if (mounted) _effects.pulseReward(quadrant);
        }),
      )
      ..add(
        Timer(
          AppMotion.matrixFold +
              AppMotion.matrixQuietLine +
              AppMotion.matrixQuietFade,
          () => _effects.rewarding.remove(quadrant),
        ),
      );
  }

  /// The tasks of each priority: the open ones, plus the ones completed a
  /// moment ago that stay in place until their hold ends.
  Map<EisenhowerQuadrant, List<Task>> _lists() {
    final state = widget.state;
    final held = widget.rows.justCompleted;
    if (held.isEmpty) return state.matrix;
    final category = state.selectedCategory;
    final order = <String, int>{
      for (var i = 0; i < state.shownTasks.length; i++)
        state.shownTasks[i].id: i,
    };
    final heldTasks = [
      for (final task in state.shownTasks)
        if (held.contains(task.id) &&
            task.isCompleted &&
            !task.isDeleted &&
            (category == null || task.category == category))
          task,
    ];
    return {
      for (final quadrant in EisenhowerQuadrant.values)
        quadrant: [
          ...?state.matrix[quadrant],
          ...heldTasks.where((task) => task.quadrant == quadrant),
        ]..sort((a, b) => order[a.id]!.compareTo(order[b.id]!)),
    };
  }

  @override
  Widget build(BuildContext context) {
    Widget body = _body(context);
    // Outside a Router (a bare MaterialApp) there is no dispatcher to
    // listen to.
    if (Router.maybeOf(context) != null) {
      body = BackButtonListener(onBackButtonPressed: _onBack, child: body);
    }
    return MatrixMotionScope(
      flights: _flights,
      effects: _effects,
      enter: _enter,
      child: Stack(
        children: [
          Positioned.fill(child: body),
          Positioned.fill(child: MatrixFlightLayer(flights: _flights)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    final state = widget.state;
    final l10n = widget.l10n;
    final lists = _lists();
    _trackEmptied(lists);
    final total = lists.values.fold<int>(0, (sum, tasks) => sum + tasks.length);
    // Only an account with no task at all gets the invitation card. Once
    // there is one, the four parts stay, so finishing the last open task
    // leaves them in place with their quiet line.
    if (state.selectedCategory == null &&
        state.shownTasks.every((task) => task.isDeleted)) {
      return ListView(
        padding: widget.padding,
        children: [
          AppEmptyCard(
            motif: true,
            icon: AppIcons.matrix,
            title: l10n.tasksMatrixEmpty,
            body: l10n.tasksMatrixEmptyBody,
            actionLabel: l10n.taskCreate,
            actionKey: kTasksEmptyCreateKey,
            onAction: widget.onCreate,
          ),
        ],
      );
    }
    final env = MatrixEnv(
      state: state,
      l10n: l10n,
      actions: _actions(),
      rows: widget.rows,
      lists: lists,
      dragging: _dragging,
      hovered: _hovered,
      adding: _adding,
      onToggleAdd: _toggleAdd,
      onCloseAdd: () {
        if (_adding != null) setState(() => _adding = null);
      },
      onQuickAdd: widget.onQuickAdd,
      onAdd: widget.onAdd,
      onMove: widget.actions.onMovePriority,
    );
    _env = env;
    // A category with nothing in it leaves every priority empty: show them
    // all, with the way to clear the category.
    final clear = total == 0 && state.selectedCategory != null
        ? Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s4),
            child: Center(
              child: AppButton(
                key: kTasksClearCategoryKey,
                label: l10n.tasksClearCategory,
                onPressed: widget.onClearCategory,
                look: AppButtonLook.refined,
                variant: AppButtonVariant.secondary,
              ),
            ),
          )
        : null;
    if (AppLayout.isWide(context)) {
      return ListView(
        padding: widget.padding,
        children: [
          MatrixCards(
            env: env,
            expanded: _expanded,
            onToggle: (quadrant) => setState(() {
              if (!_expanded.remove(quadrant)) _expanded.add(quadrant);
            }),
          ),
          ?clear,
        ],
      );
    }
    if (!_pageOpen) {
      return ListView(
        controller: _overviewScroll,
        padding: widget.padding,
        children: [
          MatrixOverview(env: env, onOpen: _openFromTile),
          ?clear,
        ],
      );
    }
    return MatrixOpenPage(
      env: env,
      quadrant: _open,
      padding: widget.padding,
      onSelect: _select,
      onBack: _toOverview,
      reveal: _reveal,
    );
  }
}
