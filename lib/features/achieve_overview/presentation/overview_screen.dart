import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

import '../domain/overview_models.dart';
import 'overview_cubit.dart';
import 'overview_state.dart';
import 'overview_strings.dart';
import 'widgets/overview_cards.dart';
import 'widgets/overview_cover.dart';

/// The hour (local time) from which the cover greets with the evening.
const int kOverviewEveningHour = 17;

const Key kOverviewScreenKey = Key('overview_screen');
const Key kOverviewLoadingKey = Key('overview_loading');
const Key kOverviewFailureKey = Key('overview_failure');
const Key kOverviewUndoKey = Key('overview_undo');

/// The «نظرة عامة» tab of «إنجاز»: a cover with the day's progress, today's
/// next tasks, today's habits, the latest map and today's Focus card. On the
/// first visit it welcomes the user instead. It works offline and reads only
/// through its cubit's ports.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({
    super.key,
    required this.cubit,
    required this.scope,
    required this.stringsResolver,
    required this.habitsStringsResolver,
    required this.onOpenTasks,
    required this.onOpenHabits,
    required this.onOpenLatestMap,
    required this.onOpenFocus,
    required this.onAddFirstTask,
    this.clock,
  });

  final OverviewCubit cubit;
  final OverviewScope scope;
  final OverviewStringsResolver stringsResolver;
  final HabitsStringsResolver habitsStringsResolver;

  /// «كل المهام»: opens the Tasks tab.
  final VoidCallback onOpenTasks;

  /// «فتح العادات»: opens the Habits tab.
  final VoidCallback onOpenHabits;

  /// Opens the latest map in the editor.
  final VoidCallback onOpenLatestMap;

  /// Opens the Focus tab.
  final VoidCallback onOpenFocus;

  /// «أضف مهمتك الأولى»: opens the Tasks tab on a new task.
  final VoidCallback onAddFirstTask;

  /// The time of day for the greeting; the device's clock when null.
  final DateTime Function()? clock;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen>
    with WidgetsBindingObserver {
  /// Tasks checked a moment ago stay in their row, filled, before they leave.
  final Set<String> _held = {};
  final Map<String, Timer> _holdTimers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.cubit.load(widget.scope));
  }

  @override
  void didUpdateWidget(OverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) oldWidget.cubit.pause();
    if (oldWidget.scope != widget.scope || oldWidget.cubit != widget.cubit) {
      unawaited(widget.cubit.load(widget.scope));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.cubit.pause();
    for (final timer in _holdTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.cubit.resume();
  }

  OverviewStrings get _strings => widget.stringsResolver(context);

  void _hold(String id) {
    _holdTimers[id]?.cancel();
    setState(() => _held.add(id));
    _holdTimers[id] = Timer(AppMotion.completedRowHold, () {
      _holdTimers.remove(id);
      if (mounted) setState(() => _held.remove(id));
    });
  }

  void _release(String id) {
    _holdTimers.remove(id)?.cancel();
    if (mounted && _held.contains(id)) setState(() => _held.remove(id));
  }

  Future<void> _toggleTask(OverviewTask task) async {
    if (task.isCompleted) {
      _release(task.id);
      final toast = AppToast.of(context);
      final strings = _strings;
      final result = await widget.cubit.reopenTask(task.id);
      if (result.failureOrNull != null) {
        toast.show(strings.saveFailed, icon: AppIcons.alert);
      }
      return;
    }
    final toast = AppToast.of(context);
    final strings = _strings;
    final result = await widget.cubit.completeTask(task);
    final failure = result.failureOrNull;
    if (failure != null) {
      final stale = failure.messageKey == 'tasks.validation.stale_day';
      if (stale) widget.cubit.refresh();
      toast.show(
        stale ? strings.staleDay : strings.saveFailed,
        icon: stale ? AppIcons.info : AppIcons.alert,
      );
      return;
    }
    if (mounted) _hold(task.id);
    final xp = result.valueOrNull?.xp ?? 0;
    toast.show(
      xp > 0 ? strings.taskCompletedXp(xp) : strings.taskCompleted,
      icon: xp > 0 ? AppIcons.sparkle : AppIcons.check,
      actionLabel: strings.undo,
      actionKey: kOverviewUndoKey,
      duration: AppMotion.undoToast,
      onAction: () => _undo(task.id),
    );
  }

  Future<void> _undo(String id) async {
    final toast = AppToast.of(context);
    final strings = _strings;
    final result = await widget.cubit.reopenTask(id);
    _release(id);
    if (result.failureOrNull != null) {
      toast.show(strings.saveFailed, icon: AppIcons.alert);
    }
  }

  Future<void> _habit(Future<AppResult<void>> Function() write) async {
    final toast = AppToast.of(context);
    final habits = widget.habitsStringsResolver(context);
    final result = await write();
    if (result.failureOrNull != null) {
      toast.show(habits.saveFailed, icon: AppIcons.alert);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    return BlocBuilder<OverviewCubit, OverviewState>(
      bloc: widget.cubit,
      builder: (context, state) => switch (state) {
        OverviewLoading() => _Skeleton(label: strings.loading),
        OverviewFailure() => AppStatusView.error(
          key: kOverviewFailureKey,
          title: strings.loadFailed,
          actionLabel: strings.retry,
          onAction: () => unawaited(widget.cubit.retry()),
        ),
        OverviewReady() => _page(context, strings, state),
      },
    );
  }

  Widget _page(BuildContext context, OverviewStrings strings, OverviewReady s) {
    final habitStrings = widget.habitsStringsResolver(context);
    final now = (widget.clock ?? DateTime.now)();
    final first = s.isNewUser;
    final rows = [
      for (final task in s.todayTasks)
        if (!task.isCompleted || _held.contains(task.id)) task,
    ].take(kOverviewTaskRows).toList();
    final cover = OverviewCover(
      strings: strings,
      today: s.today,
      evening: now.hour >= kOverviewEveningHour,
      scheduled: s.scheduledToday,
      completed: s.completedToday,
      firstVisit: first,
      onAddFirstTask: widget.onAddFirstTask,
    );
    final tasks = OverviewTasksCard(
      strings: strings,
      tasks: rows,
      onToggle: _toggleTask,
      onOpenTasks: widget.onOpenTasks,
    );
    final habits = OverviewHabitsCard(
      strings: strings,
      habitStrings: habitStrings,
      habits: s.habits,
      due: s.dueHabitCount,
      done: s.doneHabitCount,
      onOpenHabits: widget.onOpenHabits,
      onToggle: (habit) => _habit(() => widget.cubit.toggleHabit(habit)),
      onIncrement: (habit) => _habit(() => widget.cubit.incrementHabit(habit)),
    );
    final map = s.latestMap == null
        ? null
        : OverviewMapCard(
            strings: strings,
            map: s.latestMap!,
            onOpen: widget.onOpenLatestMap,
          );
    final focus = OverviewFocusCard(
      strings: strings,
      focus: s.focus,
      nowUtc: widget.clock == null ? null : () => widget.clock!().toUtc(),
      onOpen: widget.onOpenFocus,
    );
    Widget entrance(int index, Widget card) =>
        AppStaggeredEntrance(index: index, child: card);
    return AppEntranceScope(
      pageKey: 'overview',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= AppLayout.railBreakpoint;
          final gap = wide ? AppSpacing.s4 : AppSpacing.s3;
          final pad = AppLayout.pagePaddingFor(constraints.maxWidth);
          Widget pair(Widget a, Widget? b) => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              SizedBox(width: gap),
              Expanded(child: b ?? const SizedBox.shrink()),
            ],
          );
          final List<Widget> body;
          if (first) {
            body = [entrance(0, OverviewIntroCard(strings: strings))];
          } else if (wide) {
            body = [
              pair(entrance(0, tasks), entrance(1, habits)),
              pair(
                map == null ? entrance(2, focus) : entrance(2, map),
                map == null ? null : entrance(3, focus),
              ),
            ];
          } else {
            body = [
              entrance(0, tasks),
              entrance(1, habits),
              if (map != null) entrance(2, map),
              entrance(map == null ? 2 : 3, focus),
            ];
          }
          return SingleChildScrollView(
            key: kOverviewScreenKey,
            padding: EdgeInsets.all(pad),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.overviewMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cover,
                    for (final part in body) ...[SizedBox(height: gap), part],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A calm skeleton of the page while it loads, announced once.
class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= AppLayout.railBreakpoint;
    Widget block(double height, Color color, BorderRadius radius) => Container(
      height: height,
      decoration: BoxDecoration(color: color, borderRadius: radius),
    );
    final gap = wide ? AppSpacing.s4 : AppSpacing.s3;
    final heights = AppSizes.overviewSkeleton;
    final cards = [
      for (final height in heights)
        Container(
          height: height,
          padding: const EdgeInsets.all(AppSpacing.s4),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadii.lgAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: 0.4,
                child: block(
                  AppSizes.skeletonLine * 1.5,
                  colors.skeleton,
                  AppRadii.smAll,
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              FractionallySizedBox(
                widthFactor: 0.85,
                child: block(
                  AppSizes.skeletonLine,
                  colors.skeleton,
                  AppRadii.smAll,
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              FractionallySizedBox(
                widthFactor: 0.7,
                child: block(
                  AppSizes.skeletonLine,
                  colors.skeleton,
                  AppRadii.smAll,
                ),
              ),
            ],
          ),
        ),
    ];
    return Semantics(
      key: kOverviewLoadingKey,
      label: label,
      liveRegion: true,
      container: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(AppLayout.pagePaddingFor(width)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.overviewMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  block(
                    wide
                        ? AppLayout.overviewCoverMiddle
                        : AppLayout.overviewCoverPhone,
                    colors.surfaceSecondary,
                    AppRadii.xlAll,
                  ),
                  SizedBox(height: gap),
                  if (wide) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards[0]),
                        SizedBox(width: gap),
                        Expanded(child: cards[1]),
                      ],
                    ),
                    SizedBox(height: gap),
                    cards[2],
                  ] else
                    for (final card in cards) ...[card, SizedBox(height: gap)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
