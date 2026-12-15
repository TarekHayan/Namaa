import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';

import '../domain/overview_models.dart';
import 'overview_cubit.dart';
import 'overview_state.dart';
import 'overview_strings.dart';
import 'widgets/overview_cards.dart';

const Key kOverviewScreenKey = Key('overview_screen');
const Key kOverviewLoadingKey = Key('overview_loading');
const Key kOverviewFailureKey = Key('overview_failure');

/// The «نظرة عامة» tab of «إنجاز» (v2): a read-only daily secretary with the
/// brief card, «ما عليك اليوم», «أرقامك», «إنجازاتك هذا الأسبوع» and
/// «مشاريع قيد التنفيذ». Tapping any item navigates to its owning page.
class OverviewScreen extends StatefulWidget {
  const OverviewScreen({
    super.key,
    required this.cubit,
    required this.scope,
    required this.stringsResolver,
    required this.onOpenTasks,
    required this.onOpenProject,
    required this.onOpenAllProjects,
    required this.onOpenHabits,
    required this.onOpenFocus,
    this.clock,
  });

  final OverviewCubit cubit;
  final OverviewScope scope;
  final OverviewStringsResolver stringsResolver;

  final VoidCallback onOpenTasks;
  final ValueChanged<String> onOpenProject;
  final VoidCallback onOpenAllProjects;
  final VoidCallback onOpenHabits;
  final VoidCallback onOpenFocus;

  /// Optional clock override for tests.
  final DateTime Function()? clock;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _countController;
  late final AnimationController _ringController;
  late final AnimationController _barsController;
  late final AnimationController _returnController;

  OverviewSnapshot? _lastSnapshot;
  bool _entranceStarted = false;
  bool _barsStarted = false;
  bool _initializedFromDependencies = false;

  Map<OverviewNumberCardKind, int> _fromNumbers = const {};
  int _fromBriefPercent = 0;
  double _fromBriefProgress = 0;

  Map<OverviewTodayGroupKind, List<OverviewTodayRow>> _leavingByGroup =
      const {};
  bool _delayNumbersForReturn = false;

  ({OverviewNumberCardKind kind, int index})? _selectedBar;

  static final Duration _barsTotalDuration =
      AppMotion.overviewBarDelayBase +
      AppMotion.overviewBarDelayStep * 6 +
      AppMotion.overviewBarCardDelayStep * 3 +
      AppMotion.overviewBarGrow;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _entranceController = AnimationController(
      vsync: this,
      duration: AppMotion.overviewEnterTotal,
    );
    _countController = AnimationController(
      vsync: this,
      duration: AppMotion.overviewCountUp,
    );
    _ringController = AnimationController(
      vsync: this,
      duration: AppMotion.overviewRing,
    );
    _barsController = AnimationController(
      vsync: this,
      duration: _barsTotalDuration,
    );
    _returnController =
        AnimationController(
          vsync: this,
          duration: AppMotion.overviewReturnTotal,
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {
              _leavingByGroup = const {};
              _delayNumbersForReturn = false;
            });
          }
        });
    unawaited(widget.cubit.load(widget.scope));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromDependencies) {
      _initializedFromDependencies = true;
      final state = widget.cubit.state;
      if (state is OverviewReady) {
        _onReadySnapshot(state.snapshot);
      }
    }
  }

  @override
  void didUpdateWidget(OverviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cubit != widget.cubit) oldWidget.cubit.pause();
    if (oldWidget.scope != widget.scope || oldWidget.cubit != widget.cubit) {
      _lastSnapshot = null;
      _entranceStarted = false;
      _barsStarted = false;
      _leavingByGroup = const {};
      _delayNumbersForReturn = false;
      _selectedBar = null;
      unawaited(widget.cubit.load(widget.scope));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.cubit.pause();
    _entranceController.dispose();
    _countController.dispose();
    _ringController.dispose();
    _barsController.dispose();
    _returnController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.cubit.resume();
  }

  bool get _reduced => AppMotion.reduced(context);

  void _onReadySnapshot(OverviewSnapshot next) {
    final prev = _lastSnapshot;
    if (identical(prev, next)) return;
    _lastSnapshot = next;

    // Clear selected bar if that card disappeared or selected index became ghost.
    final sel = _selectedBar;
    if (sel != null) {
      OverviewNumberCard? card;
      for (final c in next.numberCards) {
        if (c.kind == sel.kind) {
          card = c;
          break;
        }
      }
      if (card == null ||
          sel.index < 0 ||
          sel.index >= card.bars.length ||
          card.bars[sel.index].isGhost) {
        _selectedBar = null;
      }
    }

    final reduced = _reduced;

    if (prev == null) {
      _fromNumbers = const {};
      _fromBriefPercent = 0;
      _fromBriefProgress = 0;
      _leavingByGroup = const {};
      _delayNumbersForReturn = false;

      if (!_entranceStarted) {
        _entranceStarted = true;
        _entranceController.duration = reduced
            ? AppMotion.overviewReducedFade
            : AppMotion.overviewEnterTotal;
        unawaited(_entranceController.forward(from: 0));
      }

      if (reduced) {
        _countController.value = 1;
        _ringController.value = 1;
      } else {
        _countController.duration = AppMotion.overviewCountUp;
        _ringController.duration = AppMotion.overviewRing;
        unawaited(_countController.forward(from: 0));
        unawaited(_ringController.forward(from: 0));
      }

      if (next.numberCards.isNotEmpty && !_barsStarted) {
        _barsStarted = true;
        _barsController.duration = _barsTotalDuration;
        unawaited(_barsController.forward(from: 0));
      }
      return;
    }

    // Check for a finished task leaving «ما عليك اليوم».
    final disappeared = prev.openTaskIds.difference(next.openTaskIds);
    final finishedTask =
        disappeared.isNotEmpty &&
        (next.tasksDoneToday > prev.tasksDoneToday ||
            _tasksCompletedToday(next) > _tasksCompletedToday(prev));

    if (finishedTask) {
      final leaving = <OverviewTodayGroupKind, List<OverviewTodayRow>>{};
      for (final group in prev.todayGroups) {
        final rows = <OverviewTodayRow>[
          for (final row in group.rows)
            if (row is OverviewTaskRow && disappeared.contains(row.id)) row,
        ];
        if (rows.isNotEmpty) leaving[group.kind] = rows;
      }
      _fromNumbers = _currentDisplayedNumbers(prev);
      _fromBriefPercent = _currentDisplayedPercent(prev);
      _fromBriefProgress = _currentDisplayedProgress(prev);
      _leavingByGroup = leaving;
      _delayNumbersForReturn = !reduced;

      if (reduced) {
        _countController.value = 1;
        _ringController.value = 1;
        _returnController.duration = AppMotion.overviewReducedFade;
        unawaited(_returnController.forward(from: 0));
      } else {
        _returnController.duration = AppMotion.overviewReturnTotal;
        unawaited(_returnController.forward(from: 0));
      }
    } else {
      _fromNumbers = _currentDisplayedNumbers(prev);
      _fromBriefPercent = _currentDisplayedPercent(prev);
      _fromBriefProgress = _currentDisplayedProgress(prev);
      _leavingByGroup = const {};
      _delayNumbersForReturn = false;

      if (reduced) {
        _countController.value = 1;
        _ringController.value = 1;
      } else {
        _countController.duration = AppMotion.overviewCountUpdate;
        _ringController.duration = AppMotion.overviewRing;
        unawaited(_countController.forward(from: 0));
        unawaited(_ringController.forward(from: 0));
      }
    }

    if (next.numberCards.isNotEmpty && !_barsStarted) {
      _barsStarted = true;
      _barsController.duration = _barsTotalDuration;
      unawaited(_barsController.forward(from: 0));
    }
  }

  int _tasksCompletedToday(OverviewSnapshot snapshot) {
    for (final card in snapshot.numberCards) {
      if (card.kind == OverviewNumberCardKind.tasks) {
        return card.bars.isEmpty ? 0 : (card.bars.last.value ?? 0);
      }
    }
    return snapshot.tasksDoneToday;
  }

  double _briefInterpolationT() {
    if (_reduced) return 1.0;
    if (_delayNumbersForReturn) {
      final totalMs = AppMotion.overviewReturnTotal.inMilliseconds;
      final start =
          AppMotion.overviewReturnNumbersDelay.inMilliseconds / totalMs;
      final end =
          (AppMotion.overviewReturnNumbersDelay +
                  AppMotion.overviewReturnNumbers)
              .inMilliseconds /
          totalMs;
      return AppMotion.standard.transform(
        ((_returnController.value - start) / (end - start)).clamp(0.0, 1.0),
      );
    }
    return AppMotion.standard.transform(_ringController.value.clamp(0.0, 1.0));
  }

  double _numberInterpolationT() {
    if (_reduced) return 1.0;
    if (_delayNumbersForReturn) {
      return _briefInterpolationT();
    }
    return AppMotion.standard.transform(_countController.value.clamp(0.0, 1.0));
  }

  double _currentDisplayedProgress(OverviewSnapshot snapshot) {
    final target = snapshot.brief.hasProgress
        ? (snapshot.brief.doneToday / snapshot.brief.totalDueToday).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final t = _briefInterpolationT();
    return _fromBriefProgress + (target - _fromBriefProgress) * t;
  }

  int _currentDisplayedPercent(OverviewSnapshot snapshot) {
    final target = snapshot.brief.progressPercent;
    final t = _numberInterpolationT();
    return (_fromBriefPercent + (target - _fromBriefPercent) * t).round();
  }

  Map<OverviewNumberCardKind, int> _currentDisplayedNumbers(
    OverviewSnapshot snapshot,
  ) {
    final t = _numberInterpolationT();
    return {
      for (final card in snapshot.numberCards)
        card.kind:
            ((_fromNumbers[card.kind] ?? 0) +
                    (card.todayValue - (_fromNumbers[card.kind] ?? 0)) * t)
                .round(),
    };
  }

  void _toggleBar(OverviewNumberCardKind kind, int index) {
    setState(() {
      if (_selectedBar != null &&
          _selectedBar!.kind == kind &&
          _selectedBar!.index == index) {
        _selectedBar = null;
      } else {
        _selectedBar = (kind: kind, index: index);
      }
    });
  }

  void _handleTapRow(OverviewTodayRow row) {
    switch (row) {
      case OverviewTaskRow(:final projectId):
        if (projectId != null) {
          widget.onOpenProject(projectId);
        } else {
          widget.onOpenTasks();
        }
      case OverviewHabitRow():
        widget.onOpenHabits();
    }
  }

  void _handleTapMore(OverviewTodayGroupKind kind) {
    switch (kind) {
      case OverviewTodayGroupKind.late:
      case OverviewTodayGroupKind.todayTasks:
      case OverviewTodayGroupKind.comingDeadlines:
        widget.onOpenTasks();
      case OverviewTodayGroupKind.habitsLeft:
        widget.onOpenHabits();
    }
  }

  VoidCallback? _cardTapCallback(OverviewNumberCardKind kind) => switch (kind) {
    OverviewNumberCardKind.tasks => widget.onOpenTasks,
    OverviewNumberCardKind.focus => widget.onOpenFocus,
    OverviewNumberCardKind.habits => widget.onOpenHabits,
    OverviewNumberCardKind.xp => null,
  };

  @override
  Widget build(BuildContext context) {
    final strings = widget.stringsResolver(context);
    return BlocConsumer<OverviewCubit, OverviewState>(
      bloc: widget.cubit,
      listener: (context, state) {
        if (state is OverviewReady) {
          _onReadySnapshot(state.snapshot);
        }
      },
      builder: (context, state) => switch (state) {
        OverviewLoading() => _Skeleton(label: strings.loading),
        OverviewFailure() => AppStatusView.error(
          key: kOverviewFailureKey,
          title: strings.loadFailed,
          message: strings.loadFailedBody,
          actionLabel: strings.retry,
          onAction: () => unawaited(widget.cubit.retry()),
        ),
        OverviewReady(:final snapshot) => _buildReady(
          context,
          strings,
          snapshot,
        ),
      },
    );
  }

  Widget _buildReady(
    BuildContext context,
    OverviewStrings strings,
    OverviewSnapshot snapshot,
  ) {
    final reduced = _reduced;
    final listenable = Listenable.merge([
      _countController,
      _ringController,
      _returnController,
    ]);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isDesktop = width >= AppLayout.desktopBreakpoint;
        final isWideNumbers = width >= AppLayout.railBreakpoint;
        final EdgeInsets padding;
        if (width >= AppLayout.sideBarBreakpoint) {
          padding = const EdgeInsets.fromLTRB(
            AppLayout.overviewPaddingDesktopH,
            AppLayout.overviewPaddingDesktopTop,
            AppLayout.overviewPaddingDesktopH,
            AppLayout.overviewPaddingDesktopBottom,
          );
        } else if (isDesktop) {
          padding = const EdgeInsets.fromLTRB(
            AppLayout.overviewPadding1024H,
            AppLayout.overviewPadding1024Top,
            AppLayout.overviewPadding1024H,
            AppLayout.overviewPadding1024Bottom,
          );
        } else {
          padding = const EdgeInsets.fromLTRB(
            AppLayout.overviewPaddingPhoneH,
            AppLayout.overviewPaddingPhoneTop,
            AppLayout.overviewPaddingPhoneH,
            AppLayout.overviewPaddingPhoneBottom,
          );
        }

        final sectionGap = isDesktop
            ? AppLayout.overviewSectionGapDesktop
            : AppLayout.overviewSectionGap;
        final colGap = width >= AppLayout.sideBarBreakpoint
            ? AppLayout.overviewColumnGapDesktop
            : AppLayout.overviewColumnGap1024;

        final briefWidget = _SectionEntrance(
          index: 0,
          reduced: reduced,
          controller: _entranceController,
          child: AnimatedBuilder(
            animation: listenable,
            builder: (context, _) => OverviewBriefCard(
              strings: strings,
              brief: snapshot.brief,
              animatedProgress: _currentDisplayedProgress(snapshot),
              animatedPercent: _currentDisplayedPercent(snapshot),
            ),
          ),
        );

        final todaySection = _SectionEntrance(
          index: 1,
          reduced: reduced,
          controller: _entranceController,
          child: KeyedSubtree(
            key: kOverviewTodaySectionKey,
            child: _buildTodaySection(strings, snapshot),
          ),
        );

        final numbersSection =
            (snapshot.isNewUser || snapshot.numberCards.isNotEmpty)
            ? _SectionEntrance(
                index: 2,
                reduced: reduced,
                controller: _entranceController,
                child: KeyedSubtree(
                  key: kOverviewNumbersSectionKey,
                  child: _buildNumbersSection(
                    strings,
                    snapshot,
                    twoColumns: isWideNumbers,
                    listenable: listenable,
                  ),
                ),
              )
            : null;

        final achievementsSection =
            (snapshot.isNewUser || snapshot.achievements.isNotEmpty)
            ? _SectionEntrance(
                index: 3,
                reduced: reduced,
                controller: _entranceController,
                child: KeyedSubtree(
                  key: kOverviewAchievementsSectionKey,
                  child: _buildAchievementsSection(strings, snapshot),
                ),
              )
            : null;

        final projectsSection =
            (!snapshot.isNewUser && snapshot.projectsInProgress.isNotEmpty)
            ? _SectionEntrance(
                index: 4,
                reduced: reduced,
                controller: _entranceController,
                child: KeyedSubtree(
                  key: kOverviewProjectsSectionKey,
                  child: _buildProjectsSection(strings, snapshot),
                ),
              )
            : null;

        final secondaryColumnChildren = <Widget>[
          ?numbersSection,
          ?achievementsSection,
          ?projectsSection,
        ];

        return SingleChildScrollView(
          key: kOverviewScreenKey,
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.overviewMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  briefWidget,
                  SizedBox(height: sectionGap),
                  if (isDesktop && secondaryColumnChildren.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: AppLayout.overviewTodayFlex,
                          child: todaySection,
                        ),
                        SizedBox(width: colGap),
                        Expanded(
                          flex: AppLayout.overviewSecondaryFlex,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (
                                var i = 0;
                                i < secondaryColumnChildren.length;
                                i++
                              ) ...[
                                if (i > 0) SizedBox(height: sectionGap),
                                secondaryColumnChildren[i],
                              ],
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    todaySection,
                    for (final sec in secondaryColumnChildren) ...[
                      SizedBox(height: sectionGap),
                      sec,
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodaySection(
    OverviewStrings strings,
    OverviewSnapshot snapshot,
  ) {
    final groups = <Widget>[];
    final existingKinds = {for (final g in snapshot.todayGroups) g.kind};

    for (final group in snapshot.todayGroups) {
      groups.add(
        OverviewTodayGroupBlock(
          strings: strings,
          today: snapshot.today,
          group: group,
          leavingRows: _leavingByGroup[group.kind] ?? const [],
          returnAnimation: _returnController,
          onTapRow: _handleTapRow,
          onTapMore: () => _handleTapMore(group.kind),
        ),
      );
    }

    // If the last row of a group just left, render its leaving group briefly
    // until _returnController finishes collapsing it.
    for (final entry in _leavingByGroup.entries) {
      if (existingKinds.contains(entry.key) || entry.value.isEmpty) continue;
      groups.add(
        OverviewTodayGroupBlock(
          strings: strings,
          today: snapshot.today,
          group: OverviewTodayGroup(
            kind: entry.key,
            totalCount: 0,
            rows: const [],
            overflowCount: 0,
          ),
          leavingRows: entry.value,
          returnAnimation: _returnController,
          onTapRow: _handleTapRow,
          onTapMore: () => _handleTapMore(entry.key),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverviewSectionHeading(strings.onYouTodayTitle),
        const SizedBox(height: AppSpacing.s3 - AppSpacing.s1 / 2),
        if (snapshot.isNewUser)
          OverviewExplanationCard(
            title: strings.newTodayTitle,
            body: strings.newTodayBody,
          )
        else if (groups.isEmpty)
          OverviewQuietCard(
            text: snapshot.mode == OverviewPageMode.allDone
                ? strings.allDoneMessage(
                    snapshot.tasksDoneToday,
                    snapshot.habitsDoneToday,
                  )
                : strings.quietDayMessage,
          )
        else
          for (var i = 0; i < groups.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s4),
            groups[i],
          ],
      ],
    );
  }

  Widget _buildNumbersSection(
    OverviewStrings strings,
    OverviewSnapshot snapshot, {
    required bool twoColumns,
    required Listenable listenable,
  }) {
    if (snapshot.isNewUser) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverviewSectionHeading(strings.numbersTitle),
          const SizedBox(height: AppSpacing.s3 - AppSpacing.s1 / 2),
          OverviewExplanationCard(
            title: strings.newNumbersTitle,
            body: strings.newNumbersBody,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverviewSectionHeading(strings.numbersTitle),
        const SizedBox(height: AppSpacing.s3 - AppSpacing.s1 / 2),
        AnimatedBuilder(
          animation: listenable,
          builder: (context, _) {
            final displayed = _currentDisplayedNumbers(snapshot);
            Widget cardAt(int i) {
              final card = snapshot.numberCards[i];
              return OverviewNumberCardView(
                strings: strings,
                card: card,
                cardIndex: i,
                animatedTodayValue: displayed[card.kind] ?? card.todayValue,
                barsAnimation: _barsController,
                selectedBarIndex: _selectedBar?.kind == card.kind
                    ? _selectedBar!.index
                    : null,
                onSelectBar: (barIndex) => _toggleBar(card.kind, barIndex),
                onTapCard: _cardTapCallback(card.kind),
              );
            }

            if (!twoColumns) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < snapshot.numberCards.length; i++) ...[
                    if (i > 0)
                      const SizedBox(height: AppLayout.overviewNumbersGridGap),
                    cardAt(i),
                  ],
                ],
              );
            }

            final rows = <Widget>[];
            for (var i = 0; i < snapshot.numberCards.length; i += 2) {
              final hasSecond = i + 1 < snapshot.numberCards.length;
              rows.add(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: cardAt(i)),
                    const SizedBox(width: AppLayout.overviewNumbersGridGap),
                    Expanded(
                      child: hasSecond
                          ? cardAt(i + 1)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var r = 0; r < rows.length; r++) ...[
                  if (r > 0)
                    const SizedBox(height: AppLayout.overviewNumbersGridGap),
                  rows[r],
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildAchievementsSection(
    OverviewStrings strings,
    OverviewSnapshot snapshot,
  ) {
    if (snapshot.isNewUser) {
      return OverviewExplanationCard(
        title: strings.newAchievementsTitle,
        body: strings.newAchievementsBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverviewSectionHeading(strings.achievementsTitle),
        const SizedBox(height: AppSpacing.s3 - AppSpacing.s1 / 2),
        OverviewAchievementsCard(
          strings: strings,
          achievements: snapshot.achievements,
        ),
      ],
    );
  }

  Widget _buildProjectsSection(
    OverviewStrings strings,
    OverviewSnapshot snapshot,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OverviewSectionHeading(strings.projectsTitle),
      const SizedBox(height: AppSpacing.s3 - AppSpacing.s1 / 2),
      OverviewProjectsCard(
        strings: strings,
        projects: snapshot.projectsInProgress,
        onOpenProject: widget.onOpenProject,
        onOpenAllProjects: widget.onOpenAllProjects,
      ),
    ],
  );
}

class _SectionEntrance extends StatelessWidget {
  const _SectionEntrance({
    required this.index,
    required this.reduced,
    required this.controller,
    required this.child,
  });

  final int index;
  final bool reduced;
  final AnimationController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final totalMs = AppMotion.overviewEnterTotal.inMilliseconds;
    final delayMs = math.min(
      index * AppMotion.overviewEnterDelayStep.inMilliseconds,
      AppMotion.overviewEnterMaxDelay.inMilliseconds,
    );
    final start = (delayMs / totalMs).clamp(0.0, 0.99);
    final end =
        ((delayMs + AppMotion.overviewEnterSection.inMilliseconds) / totalMs)
            .clamp(start + 0.01, 1.0);

    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, inner) {
        if (reduced) {
          return Opacity(opacity: controller.value, child: inner);
        }
        final t = AppMotion.standard.transform(
          ((controller.value - start) / (end - start)).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, AppMotion.overviewEnterRise * (1 - t)),
            child: inner,
          ),
        );
      },
    );
  }
}

/// Calm loading skeleton matching the v2 section heights and responsive grid.
class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final heights = AppSizes.overviewSkeleton;
    Widget card(double height) => Container(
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
            child: Container(
              height: AppSizes.skeletonLine * 1.4,
              decoration: BoxDecoration(
                color: colors.skeleton,
                borderRadius: AppRadii.smAll,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s3),
          FractionallySizedBox(
            widthFactor: 0.85,
            child: Container(
              height: AppSizes.skeletonLine,
              decoration: BoxDecoration(
                color: colors.skeleton,
                borderRadius: AppRadii.smAll,
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      key: kOverviewLoadingKey,
      label: label,
      liveRegion: true,
      container: true,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isDesktop = width >= AppLayout.desktopBreakpoint;
            final gap = isDesktop
                ? AppLayout.overviewSectionGapDesktop
                : AppLayout.overviewSectionGap;
            final colGap = width >= AppLayout.sideBarBreakpoint
                ? AppLayout.overviewColumnGapDesktop
                : AppLayout.overviewColumnGap1024;
            final padding = EdgeInsets.symmetric(
              horizontal: isDesktop
                  ? AppLayout.overviewPadding1024H
                  : AppLayout.overviewPaddingPhoneH,
              vertical: AppLayout.overviewPaddingPhoneTop,
            );

            return SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: padding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.overviewMaxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      card(heights[0]),
                      SizedBox(height: gap),
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: AppLayout.overviewTodayFlex,
                              child: card(heights[1]),
                            ),
                            SizedBox(width: colGap),
                            Expanded(
                              flex: AppLayout.overviewSecondaryFlex,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  card(heights[2]),
                                  SizedBox(height: gap),
                                  card(heights[3]),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        card(heights[1]),
                        SizedBox(height: gap),
                        card(heights[2]),
                        SizedBox(height: gap),
                        card(heights[3]),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
