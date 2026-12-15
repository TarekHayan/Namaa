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
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_conflicts.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_side_panel_slot.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/navigation/owner_entry_intent.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/domain/habit_day.dart';
import 'package:namma_project/features/habits/presentation/habit_actions.dart';
import 'package:namma_project/features/habits/presentation/habit_sound_control.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_state.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_list_view.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_sheet.dart';

export 'widgets/habit_history_section.dart'
    show kHabitHistorySectionKey, kHabitHistoryEmptyKey, kHabitStreakKey;
export 'widgets/habit_list_view.dart'
    show
        kHabitsEmptyKey,
        kHabitsEmptyCreateKey,
        kHabitsProgressKey,
        kHabitsSummaryKey,
        kHabitsSyncingKey,
        kHabitsDueGroupKey,
        kHabitsNotDueGroupKey;
export 'widgets/habit_sheet.dart'
    show
        HabitSheet,
        kHabitSheetKey,
        kHabitSheetCloseKey,
        kHabitNameFieldKey,
        kHabitNameValidationKey,
        kHabitWeekdayValidationKey,
        kHabitScheduleNoteKey,
        kHabitDailyTargetKey,
        kHabitDailyTargetValidationKey,
        kHabitTargetDecreaseTenKey,
        kHabitTargetDecreaseKey,
        kHabitTargetIncreaseKey,
        kHabitTargetIncreaseTenKey,
        kHabitTargetReadOnlyKey,
        kHabitReminderButtonKey,
        kHabitReminderClearKey,
        kHabitReminderNoteKey,
        kHabitSaveButtonKey,
        kHabitCancelButtonKey,
        kHabitDiscardConfirmKey,
        kHabitKeepEditingKey,
        kHabitSheetFailureKey,
        kHabitChangedElsewhereKey,
        kHabitSheetDeleteKey,
        kHabitSheetDeleteConfirmationKey,
        kHabitSheetDeleteConfirmKey,
        kHabitSheetDeleteCancelKey;
export 'widgets/habit_today_section.dart' show kHabitTodaySectionKey;

const Key kHabitAddButtonKey = Key('habit_add_button');
const Key kHabitsSignedOutKey = Key('habits_signed_out');
const Key kHabitsLoadingKey = Key('habits_loading');
const Key kHabitsMobileLayoutKey = Key('habits_mobile_layout');
const Key kHabitsDesktopLayoutKey = Key('habits_desktop_layout');
const Key kHabitsSidePanelKey = Key('habits_side_panel');
const Key kHabitsConflictBannerKey = Key('habits_conflict_banner');
const Key kHabitsConflictViewKey = Key('habits_conflict_view');
const Key kHabitsConflictsPageKey = Key('habits_conflicts_page');
const Key kHabitsConflictsBackKey = Key('habits_conflicts_back');
const Key kHabitsSyncFailedBannerKey = Key('habits_sync_failed_banner');

/// The Habits tab of «إنجاز» (Direction A): Today's summary card, due and
/// not-due habit cards, coordinated tap feedback (motion, haptics, and
/// preloaded sounds), and the create/edit sheet or 440 px desktop side panel.
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    required this.cubit,
    required this.accountId,
    required this.stringsResolver,
    this.session,
    this.entryIntent,
    this.sound,
  });

  final HabitsCubit cubit;
  final String? accountId;
  final HabitsStringsResolver stringsResolver;

  /// Closes an open sheet when the account changes.
  final CloudSessionPort? session;
  final OwnerEntryIntent? entryIntent;

  /// Plays habit sounds on forward user taps; null stays silent.
  final HabitSoundControl? sound;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin
    implements HabitActions {
  bool _intentConsumed = false;
  bool _showConflicts = false;
  bool _syncingVisible = false;
  Timer? _syncingTimer;
  final Map<String, FocusNode> _rowNodes = {};
  final Map<String, GlobalKey> _ringAnchorKeys = {};
  final Map<String, GlobalKey> _titleAnchorKeys = {};
  String? _returnFocusTo;

  late final HabitEntranceController _entrance;

  // Optimistic counts keyed by habit id, kept until their latest write lands
  // or reverts cleanly on failure.
  final Map<String, int> _optimisticCounts = {};
  final Map<String, int> _opTokens = {};
  final Map<String, HabitMotionEvent> _cardMotions = {};
  HabitMotionEvent? _todayMotion;
  int _motionNonce = 0;

  /// The habit the side panel is open for (null creates); the panel is closed
  /// while [_panelOpen] is false.
  bool _panelOpen = false;
  Habit? _panelHabit;
  int _panelRevision = 0;
  AppSheetController _panelHandle = AppSheetController();

  @override
  void initState() {
    super.initState();
    _entrance = HabitEntranceController(vsync: this);
    WidgetsBinding.instance.addObserver(this);
    widget.sound?.prepare();
    if (widget.accountId != null) widget.cubit.load(widget.accountId!);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.cubit.resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.cubit.pause();
    _syncingTimer?.cancel();
    _entrance.dispose();
    for (final node in _rowNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(HabitsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entryIntent != oldWidget.entryIntent ||
        widget.accountId != oldWidget.accountId) {
      _intentConsumed = false;
    }
    if (widget.accountId != oldWidget.accountId) {
      _panelOpen = false;
      _showConflicts = false;
      _optimisticCounts.clear();
      _opTokens.clear();
      _cardMotions.clear();
      _todayMotion = null;
    }
    if (widget.accountId != null && widget.accountId != oldWidget.accountId) {
      widget.cubit.load(widget.accountId!);
    }
  }

  HabitsStrings get _l10n => widget.stringsResolver(context);

  FocusNode _focusNodeFor(String habitId) =>
      _rowNodes.putIfAbsent(habitId, FocusNode.new);

  GlobalKey _ringKeyFor(String habitId) =>
      _ringAnchorKeys.putIfAbsent(habitId, GlobalKey.new);

  GlobalKey _titleKeyFor(String habitId) =>
      _titleAnchorKeys.putIfAbsent(habitId, GlobalKey.new);

  void _onState(HabitsState state) {
    if (state is! HabitsReady) return;
    if (state.syncSnapshot.status == HabitSyncStatus.synchronizing) {
      _syncingTimer ??= Timer(AppMotion.syncNoteDelay, () {
        if (mounted) setState(() => _syncingVisible = true);
      });
    } else {
      _syncingTimer?.cancel();
      _syncingTimer = null;
      if (_syncingVisible) setState(() => _syncingVisible = false);
    }
    final known = {for (final item in state.today) item.habit.id};
    final gone = [
      for (final id in _rowNodes.keys)
        if (!known.contains(id)) id,
    ];
    if (gone.isNotEmpty) {
      for (final id in gone) {
        _ringAnchorKeys.remove(id);
        _titleAnchorKeys.remove(id);
        _optimisticCounts.remove(id);
        _opTokens.remove(id);
        _cardMotions.remove(id);
      }
      final nodes = [for (final id in gone) _rowNodes.remove(id)!];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final node in nodes) {
          node.dispose();
        }
      });
    }
  }

  List<HabitToday> _displayEntries(HabitsReady state) {
    if (_optimisticCounts.isEmpty) return state.today;
    final accountId = widget.accountId ?? state.accountId;
    return [
      for (final item in state.today) _applyOptimistic(item, accountId, state),
    ];
  }

  HabitToday _applyOptimistic(
    HabitToday item,
    String accountId,
    HabitsReady state,
  ) {
    final overrideCount = _optimisticCounts[item.habit.id];
    if (overrideCount == null) return item;
    final habit = item.habit;
    final target = habit.dailyTarget;
    final wasDone = item.isCompleted;
    final nowDone = item.isDue && overrideCount >= target;
    final nextCount = overrideCount.clamp(0, target);
    final rawStreak = item.currentStreak;
    final nextStreak = !wasDone && nowDone
        ? rawStreak + 1
        : wasDone && !nowDone && rawStreak > 0
        ? rawStreak - 1
        : rawStreak;

    final now = DateTime.now().toUtc();
    final day = HabitDay.restore(
      accountId: accountId,
      habitId: habit.id,
      localDate: state.localDate,
      completedAt: nowDone ? now : null,
      count: nextCount,
      // An undone day keeps no due-state evidence.
      earnedWhileDue: nowDone,
      earnedAgainstRevisionId: nowDone
          ? habit.currentRevision.revisionId
          : null,
      recordedUtcOffsetMinutes: now.toLocal().timeZoneOffset.inMinutes,
      updatedAt: now,
    );

    final dates = List<String>.of(item.history.completedDates);
    if (nowDone && !dates.contains(state.localDate)) {
      dates.insert(0, state.localDate);
    } else if (!nowDone) {
      dates.remove(state.localDate);
    }

    return HabitToday(
      habit: habit,
      isDue: item.isDue,
      day: day,
      history: HabitHistory(
        habit: habit,
        currentStreak: nextStreak,
        isTodayPending: item.isDue && !nowDone,
        completedDates: dates,
      ),
    );
  }

  HabitToday? _currentDisplayEntry(String habitId) {
    final state = widget.cubit.state;
    if (state is! HabitsReady) return null;
    for (final item in _displayEntries(state)) {
      if (item.habit.id == habitId) return item;
    }
    return null;
  }

  void _consumeIntent(HabitsReady state) {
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
      if (intent == OwnerEntryIntent.newHabit) _openSheet();
    });
  }

  Rect? _rectOf(GlobalKey key) {
    final ro = key.currentContext?.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  Widget _sheet(
    AppSheetPlacement placement,
    VoidCallback close, {
    Key? key,
    Habit? habit,
    AppSheetController? handle,
    Rect? sourceRingRect,
    Rect? sourceTitleRect,
  }) => HabitSheet(
    key: key,
    cubit: widget.cubit,
    stringsResolver: widget.stringsResolver,
    accountId: widget.accountId!,
    session: widget.session,
    actions: this,
    placement: placement,
    onClose: close,
    handle: handle,
    habit: habit,
    entryFor: _currentDisplayEntry,
    motionFor: (id) => _cardMotions[id],
    sourceRingRect: sourceRingRect,
    sourceTitleRect: sourceTitleRect,
  );

  Future<void> _openSheet({Habit? habit}) async {
    _entrance.interrupt();
    unawaited(HapticFeedback.selectionClick());
    _returnFocusTo = habit?.id;
    if (MediaQuery.sizeOf(context).width >= AppLayout.sideBarBreakpoint) {
      if (_panelOpen && _panelHandle.isDirty) {
        _panelHandle.requestClose();
        return;
      }
      setState(() {
        _panelOpen = true;
        _panelHabit = habit;
        _panelRevision++;
        _panelHandle = AppSheetController();
      });
      return;
    }
    final ringRect = habit == null ? null : _rectOf(_ringKeyFor(habit.id));
    final titleRect = habit == null ? null : _rectOf(_titleKeyFor(habit.id));
    await showAppSheetHost(
      context,
      (placement, close) => _sheet(
        placement,
        close,
        habit: habit,
        sourceRingRect: ringRect,
        sourceTitleRect: titleRect,
      ),
      heightFactor: AppLayout.habitSheetHeightFactor,
    );
    _restoreFocus();
  }

  void _closePanel() {
    if (!mounted) return;
    setState(() => _panelOpen = false);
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

  bool _report(AppResult<Object?> result, AppToast toast, HabitsStrings l10n) {
    final failure = result.failureOrNull;
    if (failure == null) return true;
    if (failure.messageKey == 'habits.validation.stale_day') {
      widget.cubit.resume();
    }
    toast.show(l10n.saveFailed, icon: AppIcons.alert);
    return false;
  }

  Future<bool> _performCountChange(
    String habitId,
    int Function(HabitToday current) nextCount,
    Future<AppResult<HabitDay>> Function() execute,
  ) async {
    _entrance.interrupt();
    final toast = AppToast.of(context);
    final l10n = _l10n;
    final state = widget.cubit.state;
    if (state is! HabitsReady) {
      return _report(await execute(), toast, l10n);
    }

    final display = _displayEntries(state);
    HabitToday? entry;
    for (final item in display) {
      if (item.habit.id == habitId) {
        entry = item;
        break;
      }
    }
    if (entry == null) {
      return _report(await execute(), toast, l10n);
    }

    final target = entry.habit.dailyTarget;
    final fromCount = (entry.day?.count ?? 0).clamp(0, target);
    final toCount = nextCount(entry).clamp(0, target);
    final completesHabit =
        entry.isDue && fromCount < target && toCount >= target;
    final undoneHabit = entry.isDue && fromCount >= target && toCount < target;
    final due = HabitGroups.of(display).due;
    final completesAllDue =
        completesHabit &&
        due.isNotEmpty &&
        due.every((h) => h.habit.id == habitId || h.isCompleted);
    final streakAfter = completesHabit
        ? entry.currentStreak + 1
        : entry.currentStreak;
    final reachedMilestone =
        completesHabit && HabitSoundService.milestones.contains(streakAfter);

    if (entry.isDue && toCount > fromCount) {
      final soundRequest = habitTapSoundRequest(
        countBefore: fromCount,
        countAfter: toCount,
        target: target,
        isDue: entry.isDue,
        currentStreakBefore: entry.currentStreak,
        completesAllDue: completesAllDue,
      );
      widget.sound?.play(soundRequest);
      if (completesAllDue || reachedMilestone) {
        unawaited(HapticFeedback.mediumImpact());
      } else if (completesHabit) {
        unawaited(HapticFeedback.lightImpact());
      } else {
        unawaited(HapticFeedback.selectionClick());
      }
    }

    HabitMotionEvent? event;
    if (toCount != fromCount) {
      final nonce = ++_motionNonce;
      event = HabitMotionEvent(
        nonce: nonce,
        fromCount: fromCount,
        toCount: toCount,
        target: target,
        completedAllDue: completesAllDue,
        reachedMilestone: reachedMilestone,
      );
      setState(() {
        _optimisticCounts[habitId] = toCount;
        _cardMotions[habitId] = event!;
        if (completesHabit || undoneHabit) _todayMotion = event;
      });
    }

    final op = (_opTokens[habitId] ?? 0) + 1;
    _opTokens[habitId] = op;
    final result = await execute();
    if (!mounted) return result.failureOrNull == null;

    if (_opTokens[habitId] == op) {
      if (result.failureOrNull == null) {
        _optimisticCounts.remove(habitId);
      } else {
        setState(() {
          _optimisticCounts.remove(habitId);
          if (event != null) {
            final nonce = ++_motionNonce;
            final revert = HabitMotionEvent(
              nonce: nonce,
              fromCount: toCount,
              toCount: fromCount,
              target: target,
              completedAllDue: false,
              reachedMilestone: false,
              isRevert: true,
            );
            _cardMotions[habitId] = revert;
            if (completesHabit || undoneHabit) _todayMotion = revert;
          }
        });
      }
    }
    return _report(result, toast, l10n);
  }

  @override
  Future<bool> checkIn(String habitId) => _performCountChange(
    habitId,
    (current) => current.habit.dailyTarget,
    () => widget.cubit.completeToday(habitId),
  );

  @override
  Future<bool> undo(String habitId) => _performCountChange(
    habitId,
    (_) => 0,
    () => widget.cubit.undoToday(habitId),
  );

  @override
  Future<bool> adjust(String habitId, int delta) => _performCountChange(
    habitId,
    (current) => (current.day?.count ?? 0) + delta,
    () => widget.cubit.adjustToday(habitId, delta),
  );

  @override
  Future<bool> delete(String habitId) async {
    _entrance.interrupt();
    final toast = AppToast.of(context);
    final l10n = _l10n;
    return _report(
      await widget.cubit.deleteHabit(habitId, confirmed: true),
      toast,
      l10n,
    );
  }

  Future<void> _toggleCheck(HabitToday item) async {
    if (item.isCompleted) {
      await undo(item.habit.id);
    } else {
      await checkIn(item.habit.id);
    }
  }

  Future<bool> _onBack() async {
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (_showConflicts) {
      setState(() => _showConflicts = false);
      return true;
    }
    if (_panelOpen) {
      _panelHandle.requestClose();
      return true;
    }
    return false;
  }

  EdgeInsets _pagePadding(BuildContext context) => EdgeInsets.fromLTRB(
    AppLayout.pagePaddingFor(MediaQuery.sizeOf(context).width),
    AppSpacing.s4,
    AppLayout.pagePaddingFor(MediaQuery.sizeOf(context).width),
    AppSpacing.s6,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final accountId = widget.accountId;
    if (accountId == null) {
      return Scaffold(
        body: Center(
          child: Text(
            l10n.signInRequired,
            key: kHabitsSignedOutKey,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final page = BlocConsumer<HabitsCubit, HabitsState>(
      bloc: widget.cubit,
      listener: (context, state) => _onState(state),
      builder: (context, state) {
        final colors = AppColors.of(context);
        final padding = _pagePadding(context);
        final sidePadding = padding.left;
        Widget loading() => Scaffold(
          backgroundColor: colors.clear,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: AppLayout.columnMaxWidth + sidePadding * 2,
                ),
                child: Semantics(
                  key: kHabitsLoadingKey,
                  container: true,
                  liveRegion: true,
                  label: l10n.loading,
                  child: ListView(
                    padding: padding,
                    children: const [
                      _SkeletonBlock(height: AppSizes.habitSkeletonTodayHeight),
                      SizedBox(height: AppSizes.habitCardGap),
                      _SkeletonBlock(height: AppSizes.habitSkeletonCardHeight),
                      SizedBox(height: AppSizes.habitCardGap),
                      _SkeletonBlock(height: AppSizes.habitSkeletonCardHeight),
                      SizedBox(height: AppSizes.habitCardGap),
                      _SkeletonBlock(height: AppSizes.habitSkeletonCardHeight),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        return switch (state) {
          HabitsInitial() || HabitsLoading() => loading(),
          HabitsFailure() => Scaffold(
            backgroundColor: colors.clear,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: AppLayout.columnMaxWidth + sidePadding * 2,
                  ),
                  child: ListView(
                    padding: padding,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: AppCard(
                          tone: AppCardTone.error,
                          radius: AppRadii.lgXl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s4,
                            vertical: AppSpacing.s6,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.alert,
                                size: AppSizes.touchTarget,
                                color: colors.error,
                              ),
                              const SizedBox(height: AppSpacing.s2),
                              Text(
                                l10n.loadFailure,
                                textAlign: TextAlign.center,
                                style: AppTypography.role(
                                  AppTextRole.heading,
                                  colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s2),
                              Text(
                                l10n.loadFailureBody,
                                textAlign: TextAlign.center,
                                style: AppTypography.role(
                                  AppTextRole.label,
                                  colors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.s4),
                              AppButton(
                                label: l10n.retry,
                                variant: AppButtonVariant.danger,
                                look: AppButtonLook.refined,
                                tuning: const AppButtonTuning(
                                  radius: AppRadii.lg,
                                ),
                                onPressed: () =>
                                    widget.cubit.load(accountId, force: true),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          HabitsReady(accountId: final owner) when owner != accountId =>
            loading(),
          HabitsReady() => _ready(context, state, l10n),
        };
      },
    );
    if (Router.maybeOf(context) == null) return page;
    return BackButtonListener(onBackButtonPressed: _onBack, child: page);
  }

  Widget _ready(BuildContext context, HabitsReady state, HabitsStrings l10n) {
    _consumeIntent(state);
    final colors = AppColors.of(context);
    if (_showConflicts) {
      return AppConflictsPage(
        pageKey: kHabitsConflictsPageKey,
        backKey: kHabitsConflictsBackKey,
        title: l10n.conflictsTitle,
        backLabel: l10n.conflictsBack,
        footer: l10n.conflictsFooter,
        onBack: () => setState(() => _showConflicts = false),
        entries: [
          for (final conflict in state.conflicts)
            AppConflictEntryCard(
              titleKey: ValueKey<String>('habit-conflict-${conflict.id}'),
              title: l10n.conflictEntry,
              active: AppConflictVersionCard(
                label: l10n.conflictActive,
                activeVersion: true,
                child: _conflictLabel(conflict.activeLabel),
              ),
              saved: AppConflictVersionCard(
                label: l10n.conflictSaved,
                activeVersion: false,
                child: _conflictLabel(conflict.retainedLabel),
              ),
            ),
        ],
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    final panelMode = width >= AppLayout.sideBarBreakpoint;
    final padding = _pagePadding(context);
    final sidePadding = padding.left;
    final displayToday = _displayEntries(state);
    final actions = HabitRowActions(
      onOpen: (item) => _openSheet(habit: item.habit),
      onToggleCheck: _toggleCheck,
      onIncrement: (item) => adjust(item.habit.id, 1),
      onDecrement: (item) => adjust(item.habit.id, -1),
    );
    final hasBanners =
        state.conflicts.isNotEmpty ||
        state.syncSnapshot.status == HabitSyncStatus.failed;
    final Widget? pinned = !hasBanners
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              AppSpacing.s4,
              sidePadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.conflicts.isNotEmpty)
                  KeyedSubtree(
                    key: kHabitsConflictBannerKey,
                    child: AppBanner(
                      message: l10n.conflictNotice,
                      icon: AppIcons.alert,
                      actionLabel: l10n.conflictView,
                      actionKey: kHabitsConflictViewKey,
                      onAction: () => setState(() => _showConflicts = true),
                    ),
                  ),
                if (state.syncSnapshot.status == HabitSyncStatus.failed) ...[
                  if (state.conflicts.isNotEmpty)
                    const SizedBox(height: AppSpacing.s2),
                  KeyedSubtree(
                    key: kHabitsSyncFailedBannerKey,
                    child: AppBanner(
                      message: l10n.syncFailed,
                      icon: AppIcons.offline,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.s3),
              ],
            ),
          );
    final main = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppLayout.columnMaxWidth + sidePadding * 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?pinned,
            Expanded(
              child: HabitListView(
                today: displayToday,
                strings: l10n,
                actions: actions,
                focusNodeFor: _focusNodeFor,
                syncingVisible: _syncingVisible,
                onCreate: _openSheet,
                addButtonKey: kHabitAddButtonKey,
                selectedHabitId: panelMode && _panelOpen
                    ? _panelHabit?.id
                    : null,
                entranceController: _entrance,
                motionFor: (id) => _cardMotions[id],
                todayMotion: _todayMotion,
                ringKeyFor: _ringKeyFor,
                titleKeyFor: _titleKeyFor,
                padding: hasBanners
                    ? EdgeInsets.fromLTRB(
                        sidePadding,
                        0,
                        sidePadding,
                        AppSpacing.s6,
                      )
                    : padding,
              ),
            ),
          ],
        ),
      ),
    );
    final layoutKey = width >= AppLayout.wideBreakpoint
        ? kHabitsDesktopLayoutKey
        : kHabitsMobileLayoutKey;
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
                open: panelMode && _panelOpen,
                builder: (context) => Container(
                  key: kHabitsSidePanelKey,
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
                    habit: _panelHabit,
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

  Widget _conflictLabel(String label) => Builder(
    builder: (context) => Text(
      label,
      textDirection: AppTypography.directionFor(
        label,
        Directionality.of(context),
      ),
      style: AppTypography.role(
        AppTextRole.bodyStrong,
        AppColors.of(context).textPrimary,
      ),
    ),
  );
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.lgXlAll,
          border: Border.all(color: colors.border),
        ),
      ),
    );
  }
}
