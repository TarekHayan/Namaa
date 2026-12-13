import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/app/widgets/app_icon_badge.dart';
import 'package:namma_project/app/widgets/app_staggered_entrance.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_switch_tile.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

import 'focus_cubit.dart';
import 'focus_state.dart';
import 'focus_strings.dart';
import 'widgets/focus_custom_lengths_sheet.dart';
import 'widgets/focus_fullscreen_page.dart';
import 'widgets/focus_history_row.dart';
import 'widgets/focus_presets.dart';
import 'widgets/focus_stats.dart';
import 'widgets/focus_task_field.dart';
import 'widgets/focus_task_picker.dart';
import 'widgets/focus_task_plan_line.dart';
import 'widgets/focus_timer_card.dart';

export 'widgets/focus_custom_lengths_sheet.dart'
    show
        kFocusCustomCancelKey,
        kFocusCustomFocusFieldKey,
        kFocusCustomLongFieldKey,
        kFocusCustomSaveKey,
        kFocusCustomSheetKey,
        kFocusCustomShortFieldKey,
        kFocusPlanEveryFieldKey,
        kFocusPlanFocusFieldKey,
        kFocusPlanLongFieldKey,
        kFocusPlanSheetKey,
        kFocusPlanShortFieldKey;
export 'widgets/focus_fullscreen_entry_button.dart'
    show kFocusFullscreenEntryKey;
export 'widgets/focus_fullscreen_page.dart'
    show
        kFocusFullscreenControlsKey,
        kFocusFullscreenCountdownKey,
        kFocusFullscreenEscHintKey,
        kFocusFullscreenExitKey,
        kFocusFullscreenPageKey,
        kFocusFullscreenPrimaryKey,
        kFocusFullscreenTaskKey;
export 'widgets/focus_presets.dart'
    show kFocusPreset25Key, kFocusPreset50Key, kFocusPresetCustomKey;
export 'widgets/focus_stats.dart' show kFocusStatsKey;
export 'widgets/focus_task_field.dart' show kFocusTaskFieldKey;
export 'widgets/focus_task_picker.dart'
    show kFocusNoTaskOptionKey, kFocusTaskPickerKey;
export 'widgets/focus_task_plan_line.dart'
    show
        kFocusPlanEditKey,
        kFocusPlanLineKey,
        kFocusPlanSessionKey,
        kFocusPlanSetupKey,
        kFocusPlanSummaryKey;
export 'widgets/focus_timer_card.dart'
    show
        kFocusChimeToggleKey,
        kFocusCountdownKey,
        kFocusMinusMinuteKey,
        kFocusModeFocusKey,
        kFocusModeLongBreakKey,
        kFocusModeSelectorKey,
        kFocusModeShortBreakKey,
        kFocusPlusMinuteKey,
        kFocusResetKey,
        kFocusSkipKey,
        kFocusStartPauseKey;

const Key kFocusScreenKey = Key('focus_screen');
const Key kFocusHistoryListKey = Key('focus_history_list');
const Key kFocusEmptyStateKey = Key('focus_empty_state');
const Key kFocusEmptyStartKey = Key('focus_empty_start');
const Key kFocusFloatingSwitchKey = Key('focus_floating_switch');
const Key kFocusFloatingSwitchTileKey = Key('focus_floating_switch_tile');
const Key kFocusTaskDonePanelKey = Key('focus_task_done_panel');
const Key kFocusTaskDoneYesKey = Key('focus_task_done_yes');
const Key kFocusTaskDoneNoKey = Key('focus_task_done_no');

/// The «التركيز» tab of «إنجاز»: displays the timer card, session settings,
/// all-time statistics, and completed-session history (or empty/loading/error
/// state) backed by a screen-scoped [FocusCubit]. Does not create or close
/// [cubit].
class FocusScreen extends StatefulWidget {
  const FocusScreen({
    super.key,
    required this.cubit,
    required this.stringsResolver,
  });

  final FocusCubit cubit;
  final FocusStringsResolver stringsResolver;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  StreamSubscription<FocusNotice>? _noticeSub;
  final FocusNode _entryFocus = FocusNode(debugLabel: 'focus_fullscreen_entry');
  bool _fullscreen = false;

  /// Counts the focus sessions that ended while this page was open; the timer
  /// card plays its end moment for each. [_endPoints] is that moment's points
  /// text.
  int _endMoment = 0;
  String? _endPoints;
  Timer? _dayTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDayChange();
    widget.cubit.today.addListener(_onDayChanged);
    _noticeSub = widget.cubit.notices.listen(_onNotice);
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(FocusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) {
      oldWidget.cubit.today.removeListener(_onDayChanged);
      widget.cubit.today.addListener(_onDayChanged);
      unawaited(_noticeSub?.cancel());
      _noticeSub = widget.cubit.notices.listen(_onNotice);
      _scheduleDayChange();
    }
  }

  void _onDayChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleDayChange() {
    _dayTimer?.cancel();
    _dayTimer = Timer(widget.cubit.untilNextLocalDay(), () {
      if (!mounted) return;
      widget.cubit.refreshToday();
      _scheduleDayChange();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      widget.cubit.refreshToday();
      _scheduleDayChange();
    }
  }

  void _enterFullscreen() {
    if (_fullscreen) return;
    setState(() => _fullscreen = true);
    unawaited(widget.cubit.enterFullscreen());
  }

  /// Any exit (the button, Esc, device back) goes through here, so the
  /// window, the wakelock and the system bars are always given back, and the
  /// focus returns to the entry button.
  void _exitFullscreen() {
    if (!_fullscreen) return;
    setState(() => _fullscreen = false);
    unawaited(widget.cubit.exitFullscreen());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _entryFocus.requestFocus();
    });
  }

  Future<bool> _onBack() async {
    if (!_fullscreen) return false;
    _exitFullscreen();
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dayTimer?.cancel();
    widget.cubit.today.removeListener(_onDayChanged);
    if (_fullscreen) unawaited(widget.cubit.exitFullscreen());
    _entryFocus.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    unawaited(_noticeSub?.cancel());
    super.dispose();
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final state = widget.cubit.state;
    if (state.historyStatus != FocusLoadStatus.ready ||
        !state.hasMoreHistory ||
        state.loadingMoreHistory) {
      return;
    }
    if (_scrollController.position.extentAfter <=
        AppSizes.focusHistoryLoadMoreThreshold) {
      unawaited(widget.cubit.loadMoreHistory());
    }
  }

  /// «المهمة خلصت؟» after the last focus session of a planned task. «أيوه»
  /// completes the task through Tasks; «لسه» keeps it open.
  Future<void> _askTaskDone(
    String taskId,
    String title,
    FocusStrings strings,
  ) async {
    final done = await showAppConfirmDialog(
      context: context,
      title: strings.taskDoneTitle,
      body: strings.taskDoneBody(title),
      cancelLabel: strings.taskDoneNo,
      confirmLabel: strings.taskDoneYes,
      destructive: false,
      panelKey: kFocusTaskDonePanelKey,
      confirmKey: kFocusTaskDoneYesKey,
      cancelKey: kFocusTaskDoneNoKey,
    );
    if (done != true || !mounted) return;
    final completed = await widget.cubit.completeTask(taskId);
    if (!mounted) return;
    AppToast.of(context).show(
      completed ? strings.taskDoneCompleted : strings.taskDoneFailed,
      icon: completed ? AppIcons.check : AppIcons.alert,
    );
  }

  void _onNotice(FocusNotice notice) {
    if (!mounted) return;
    // The question is asked even over the full-screen timer.
    if (notice case FocusTaskFinishedNotice(:final taskId, :final title)) {
      unawaited(_askTaskDone(taskId, title, widget.stringsResolver(context)));
      return;
    }
    if (!TickerMode.valuesOf(context).enabled) return;
    final strings = widget.stringsResolver(context);
    switch (notice) {
      case FocusTaskFinishedNotice():
        break;
      case FocusPlanSaveFailedNotice():
        AppToast.of(context).show(strings.planSaveFailed, icon: AppIcons.alert);
      case FocusCompletedNotice(:final xp):
        setState(() {
          _endMoment++;
          _endPoints = strings.xpAwarded(xp);
        });
        AppToast.of(context).show(strings.completed(xp));
      case FocusCompletedCappedNotice():
        setState(() {
          _endMoment++;
          _endPoints = null;
        });
        AppToast.of(context).show(strings.completedCapped);
      case FocusBreakFinishedNotice():
        AppToast.of(context).show(strings.breakFinished);
      case FocusSaveFailedNotice():
        AppToast.of(context).show(strings.saveFailed, icon: AppIcons.alert);
      case FocusStartedNotice(:final mode, :final minutes):
        _announce(strings.announceStarted(mode, minutes));
      case FocusPausedNotice(:final minutes):
        _announce(strings.announcePaused(minutes));
      case FocusResumedNotice(:final minutes):
        _announce(strings.announceResumed(minutes));
      case FocusModeChangedNotice(:final mode, :final minutes):
        _announce(strings.announceModeChanged(mode, minutes));
    }
  }

  void _announce(String text) {
    final view = View.maybeOf(context);
    if (view == null) return;
    SemanticsService.sendAnnouncement(view, text, Directionality.of(context));
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = widget.stringsResolver(context);
    final page = Scaffold(
      key: kFocusScreenKey,
      backgroundColor: colors.clear,
      body: BlocBuilder<FocusCubit, FocusState>(
        bloc: widget.cubit,
        builder: (context, state) => switch (state.loadStatus) {
          FocusLoadStatus.loading => _FocusSkeleton(label: strings.loading),
          FocusLoadStatus.failed => AppStatusView.error(
            title: strings.loadError,
            actionLabel: strings.retry,
            onAction: () => unawaited(widget.cubit.retry()),
          ),
          FocusLoadStatus.ready => _buildReady(context, state, strings),
        },
      ),
    );
    final stack = Stack(
      fit: StackFit.expand,
      children: [
        // The page stays mounted under the full-screen timer so its scroll
        // position and sheets come back as they were.
        Offstage(
          offstage: _fullscreen,
          // Tooltips live in the root overlay, which Offstage does not hide,
          // so a hovered or focused button underneath would show its tooltip
          // over the full-screen layer.
          child: TooltipVisibility(
            visible: !_fullscreen,
            child: ExcludeSemantics(
              excluding: _fullscreen,
              child: ExcludeFocus(
                excluding: _fullscreen,
                child: TickerMode(enabled: !_fullscreen, child: page),
              ),
            ),
          ),
        ),
        if (_fullscreen)
          Positioned.fill(
            child: AppFullScreen(
              child: FocusFullscreenPage(
                cubit: widget.cubit,
                stringsResolver: widget.stringsResolver,
                onExit: _exitFullscreen,
              ),
            ),
          ),
      ],
    );
    // Outside a Router (a bare MaterialApp) there is no dispatcher to
    // listen to.
    if (Router.maybeOf(context) == null) return stack;
    return BackButtonListener(onBackButtonPressed: _onBack, child: stack);
  }

  Widget _buildReady(
    BuildContext context,
    FocusState state,
    FocusStrings strings,
  ) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= AppLayout.desktopBreakpoint;
    final gap = width >= AppLayout.railBreakpoint
        ? AppSpacing.s6
        : AppSpacing.s4;
    final today = widget.cubit.today.value;

    final timerColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FocusTimerCard(
          state: state,
          strings: strings,
          nowUtc: widget.cubit.nowUtc,
          onStart: () => unawaited(widget.cubit.start()),
          onPause: () => unawaited(widget.cubit.pause()),
          onResume: () => unawaited(widget.cubit.resume()),
          onRetry: () => unawaited(widget.cubit.retry()),
          onSelectMode: (mode) => unawaited(widget.cubit.selectMode(mode)),
          onNudge: (delta) => unawaited(widget.cubit.nudge(delta)),
          onReset: () => unawaited(widget.cubit.reset()),
          onSkip: () => unawaited(widget.cubit.skip()),
          onToggleChime: () => unawaited(widget.cubit.toggleChime()),
          onEnterFullscreen: _enterFullscreen,
          fullscreenFocusNode: _entryFocus,
          endMoment: _endMoment,
          endPoints: _endPoints,
        ),
        SizedBox(height: gap),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              FocusPresets(
                embedded: true,
                state: state,
                strings: strings,
                nowUtc: widget.cubit.nowUtc,
                onSelectPreset: (preset) =>
                    unawaited(widget.cubit.selectPreset(preset)),
                onOpenCustom: () => showFocusCustomLengthsSheet(
                  context,
                  cubit: widget.cubit,
                  strings: strings,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              FocusTaskField(
                state: state,
                strings: strings,
                nowUtc: widget.cubit.nowUtc,
                onOpenPicker: () => showFocusTaskPicker(
                  context,
                  cubit: widget.cubit,
                  strings: strings,
                  onSelect: (task) => unawaited(widget.cubit.linkTask(task)),
                ),
              ),
              FocusTaskPlanLine(
                state: state,
                strings: strings,
                canEdit: widget.cubit.canEditTaskPlan,
                onEdit: (task) => showFocusTaskPlanSheet(
                  context,
                  cubit: widget.cubit,
                  strings: strings,
                  task: task,
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
              AppSwitchTile(
                key: kFocusFloatingSwitchTileKey,
                switchKey: kFocusFloatingSwitchKey,
                label: strings.floatingTimer,
                subtitle: strings.floatingTimerHint,
                value: state.floatingTimer,
                onChanged: (enabled) =>
                    unawaited(widget.cubit.setFloatingTimer(enabled)),
              ),
            ],
          ),
        ),
      ],
    );

    final historyColumn = switch (state.historyStatus) {
      FocusLoadStatus.loading => _FocusHistorySkeleton(
        label: strings.loading,
        gap: gap,
      ),
      FocusLoadStatus.failed => _FocusHistoryErrorCard(
        strings: strings,
        onRetry: () => unawaited(widget.cubit.retryHistory()),
      ),
      FocusLoadStatus.ready =>
        state.history.isEmpty
            ? _FocusEmptyCard(
                strings: strings,
                onStart: () => unawaited(widget.cubit.startFromEmpty()),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FocusStats(totals: state.totals, strings: strings),
                  SizedBox(height: gap),
                  _FocusHistoryCard(
                    state: state,
                    today: today,
                    strings: strings,
                  ),
                ],
              ),
    };

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.all(AppLayout.pagePaddingFor(width)),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: desktop
                ? AppLayout.overviewMaxWidth
                : AppLayout.columnMaxWidth,
          ),
          child: desktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: AppLayout.focusDesktopLeftWidth,
                      child: timerColumn,
                    ),
                    SizedBox(width: gap),
                    Expanded(child: historyColumn),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    timerColumn,
                    SizedBox(height: gap),
                    historyColumn,
                  ],
                ),
        ),
      ),
    );
  }
}

class _FocusHistoryCard extends StatelessWidget {
  const _FocusHistoryCard({
    required this.state,
    required this.today,
    required this.strings,
  });

  final FocusState state;
  final DateTime today;
  final FocusStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppEntranceScope(
      pageKey: 'focus',
      child: Semantics(
        key: kFocusHistoryListKey,
        container: true,
        explicitChildNodes: true,
        label: strings.historyTitle,
        child: AppCard(
          radius: AppRadii.lgXl,
          elevated: true,
          child: ClipRRect(
            borderRadius: AppRadii.lgXlAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.s4,
                      AppSizes.focusHistoryHeadTop,
                      AppSpacing.s4,
                      AppSizes.focusHistoryHeadBottom,
                    ),
                    child: Text(
                      strings.historyTitle,
                      style: AppTypography.role(
                        AppTextRole.heading,
                        colors.textPrimary,
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < state.history.length; i++)
                  AppStaggeredEntrance(
                    index: i,
                    child: FocusHistoryRow(
                      entry: state.history[i],
                      today: today,
                      strings: strings,
                      showTopDivider: i > 0,
                    ),
                  ),
                if (state.loadingMoreHistory)
                  _FocusLoadingMoreRow(label: strings.loadingMore),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusLoadingMoreRow extends StatelessWidget {
  const _FocusLoadingMoreRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppSizes.focusHistoryLoadMoreMinHeight,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s2,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: AppSizes.focusHistorySpinner,
              child: CircularProgressIndicator(
                strokeWidth: AppSizes.focusHistorySpinnerStroke,
                color: colors.primary,
                backgroundColor: colors.borderStrong,
              ),
            ),
            const SizedBox(width: AppSizes.focusHistorySpinnerGap),
            Flexible(
              child: Text(
                label,
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusEmptyCard extends StatelessWidget {
  const _FocusEmptyCard({required this.strings, required this.onStart});

  final FocusStrings strings;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: strings.historyTitle,
      child: AppCard(
        key: kFocusEmptyStateKey,
        radius: AppRadii.lgXl,
        elevated: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s5,
          vertical: AppSpacing.s6,
        ),
        child: AppEmptyState(
          icon: AppIcons.focusTimer,
          padding: EdgeInsets.zero,
          spacing: AppSpacing.s3,
          bodyMaxWidth: AppSizes.focusEmptyBodyMaxWidth,
          illustration: const AppWorldScene(moment: AppSceneMoment.empty),
          body: strings.emptyTitle,
          action: AppButton(
            key: kFocusEmptyStartKey,
            label: strings.emptyStart,
            icon: AppIcons.play,
            look: AppButtonLook.refined,
            tuning: const AppButtonTuning(
              radius: AppRadii.mdLg,
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.s6,
                vertical: AppSpacing.s1,
              ),
            ),
            onPressed: onStart,
          ),
        ),
      ),
    );
  }
}

class _FocusHistoryErrorCard extends StatelessWidget {
  const _FocusHistoryErrorCard({required this.strings, required this.onRetry});

  final FocusStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      liveRegion: true,
      child: AppCard(
        radius: AppRadii.lgXl,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s5,
          vertical: AppSpacing.s8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: AppIcons.offline,
              size: AppSizes.focusErrorBadge,
              iconSize: AppSizes.icon,
              tone: AppBadgeTone.error,
              bordered: false,
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              strings.historyErrorTitle,
              textAlign: TextAlign.center,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Text(
              strings.historyErrorBody,
              textAlign: TextAlign.center,
              style: AppTypography.role(
                AppTextRole.label,
                colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            AppButton(
              label: strings.retry,
              look: AppButtonLook.refined,
              size: AppButtonSize.small,
              tuning: const AppButtonTuning(
                minHeight: AppSizes.buttonSmall,
                radius: AppRadii.md,
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.s6,
                  vertical: AppSpacing.s1,
                ),
              ),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusHistorySkeleton extends StatelessWidget {
  const _FocusHistorySkeleton({required this.label, required this.gap});

  final String label;
  final double gap;

  static const List<(double, double)> _rows = [
    (0.30, 0.55),
    (0.38, 0.45),
    (0.26, 0.60),
    (0.34, 0.50),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: Container(
                      height: AppSizes.focusSkeletonStatHeight,
                      decoration: BoxDecoration(
                        color: colors.skeleton,
                        borderRadius: AppRadii.lgAll,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: gap),
            AppCard(
              radius: AppRadii.lgXl,
              child: ClipRRect(
                borderRadius: AppRadii.lgXlAll,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < _rows.length; i++)
                      Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSizes.focusHistoryRowMinHeight,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s4,
                        ),
                        decoration: i == 0
                            ? null
                            : BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: colors.border),
                                ),
                              ),
                        child: Row(
                          children: [
                            Container(
                              width: AppSizes.focusHistoryTile,
                              height: AppSizes.focusHistoryTile,
                              decoration: BoxDecoration(
                                color: colors.skeleton,
                                borderRadius: AppRadii.mdAll,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s3),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FractionallySizedBox(
                                    widthFactor: _rows[i].$1,
                                    child: Container(
                                      height: AppSizes.focusSkeletonTitleHeight,
                                      decoration: BoxDecoration(
                                        color: colors.skeleton,
                                        borderRadius: AppRadii.smAll,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.s2),
                                  FractionallySizedBox(
                                    widthFactor: _rows[i].$2,
                                    child: Container(
                                      height: AppSizes.focusSkeletonSubHeight,
                                      decoration: BoxDecoration(
                                        color: colors.skeleton,
                                        borderRadius: AppRadii.smAll,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s3),
                            Container(
                              width: AppSizes.focusSkeletonPointsWidth,
                              height: AppSizes.skeletonLine,
                              decoration: BoxDecoration(
                                color: colors.skeleton,
                                borderRadius: AppRadii.smAll,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusSkeleton extends StatelessWidget {
  const _FocusSkeleton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final narrow = focusUsesFullWidthPrimary(context, width);
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(AppLayout.pagePaddingFor(width)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.columnMaxWidth,
              ),
              child: SizedBox(
                width: double.infinity,
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.s4),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final ring = focusRingGeometry(
                        width,
                        constraints.maxWidth,
                      );
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: ring.diameter,
                            height: ring.diameter,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surfaceTertiary,
                                width: ring.strokeWidth,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Container(
                            width: narrow
                                ? double.infinity
                                : AppSizes.focusPrimaryButtonMinWidth,
                            height: AppSizes.focusPrimaryButtonHeight,
                            decoration: BoxDecoration(
                              color: colors.surfaceTertiary,
                              borderRadius: AppRadii.lgAll,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
