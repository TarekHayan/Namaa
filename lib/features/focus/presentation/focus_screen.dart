import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/app/widgets/app_toast.dart';

import 'focus_cubit.dart';
import 'focus_state.dart';
import 'focus_strings.dart';
import 'widgets/focus_presets.dart';
import 'widgets/focus_task_field.dart';
import 'widgets/focus_task_picker.dart';
import 'widgets/focus_timer_card.dart';

export 'widgets/focus_presets.dart'
    show kFocusPreset25Key, kFocusPreset50Key, kFocusPresetCustomKey;
export 'widgets/focus_task_field.dart' show kFocusTaskFieldKey;
export 'widgets/focus_task_picker.dart'
    show kFocusNoTaskOptionKey, kFocusTaskPickerKey;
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

/// The «التركيز» tab of «إنجاز»: displays the timer card (loading skeleton,
/// error state with retry, or live countdown card) backed by a screen-scoped
/// [FocusCubit]. Does not create or close [cubit].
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

class _FocusScreenState extends State<FocusScreen> {
  StreamSubscription<FocusNotice>? _noticeSub;

  @override
  void initState() {
    super.initState();
    _noticeSub = widget.cubit.notices.listen(_onNotice);
  }

  @override
  void didUpdateWidget(FocusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) {
      unawaited(_noticeSub?.cancel());
      _noticeSub = widget.cubit.notices.listen(_onNotice);
    }
  }

  @override
  void dispose() {
    unawaited(_noticeSub?.cancel());
    super.dispose();
  }

  void _onNotice(FocusNotice notice) {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    final strings = widget.stringsResolver(context);
    switch (notice) {
      case FocusCompletedNotice(:final xp):
        AppToast.of(context).show(strings.completed(xp));
      case FocusCompletedCappedNotice():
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
    return Scaffold(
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
          FocusLoadStatus.ready => _pageBody(
            context,
            Column(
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
                  onSelectMode: (mode) =>
                      unawaited(widget.cubit.selectMode(mode)),
                  onNudge: (delta) => unawaited(widget.cubit.nudge(delta)),
                  onReset: () => unawaited(widget.cubit.reset()),
                  onSkip: () => unawaited(widget.cubit.skip()),
                  onToggleChime: () => unawaited(widget.cubit.toggleChime()),
                ),
                SizedBox(
                  height:
                      MediaQuery.sizeOf(context).width >=
                          AppLayout.railBreakpoint
                      ? AppSpacing.s6
                      : AppSpacing.s4,
                ),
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
                          onSelect: (task) =>
                              unawaited(widget.cubit.linkTask(task)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        },
      ),
    );
  }

  Widget _pageBody(BuildContext context, Widget child) {
    final width = MediaQuery.sizeOf(context).width;
    return SingleChildScrollView(
      padding: EdgeInsets.all(AppLayout.pagePaddingFor(width)),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.columnMaxWidth),
          child: SizedBox(width: double.infinity, child: child),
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
