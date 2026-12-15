import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';

/// Top summary header for the Habits tab (Direction A): big today count (or
/// check face when all due habits are done), calm line, «عادة جديدة» pill,
/// and the joined 6 px progress bar underneath.
class HabitTodayCard extends StatefulWidget {
  const HabitTodayCard({
    super.key,
    required this.done,
    required this.total,
    required this.strings,
    required this.onCreate,
    required this.addButtonKey,
    required this.summaryKey,
    required this.progressKey,
    this.syncingVisible = false,
    this.syncingKey,
    this.motion,
  });

  final int done;
  final int total;
  final HabitsStrings strings;
  final VoidCallback onCreate;
  final Key addButtonKey;
  final Key summaryKey;
  final Key progressKey;
  final bool syncingVisible;
  final Key? syncingKey;
  final HabitMotionEvent? motion;

  @override
  State<HabitTodayCard> createState() => _HabitTodayCardState();
}

class _HabitTodayCardState extends State<HabitTodayCard>
    with TickerProviderStateMixin {
  late final AnimationController _bar;
  late final AnimationController _allDoneCtrl;

  late double _barFrom = _targetProgress();
  late double _barTo = _barFrom;
  Duration _barDelay = Duration.zero;
  Duration _allDoneDelay = Duration.zero;
  bool _playingAllDone = false;
  bool _boundEntrance = false;

  bool get _allDone => widget.total > 0 && widget.done >= widget.total;

  double _targetProgress() =>
      widget.total == 0 ? 0.0 : (widget.done / widget.total).clamp(0.0, 1.0);

  double _currentBarProgress(HabitEntranceController? entrance) {
    final animation = entrance?.animation;
    if (entrance != null &&
        animation != null &&
        animation.value < 1.0 &&
        !_bar.isAnimating) {
      final totalUs = AppMotion.habitEnterBar.inMicroseconds;
      final scopeUs = entrance.totalDuration.inMicroseconds;
      final raw = ((animation.value * scopeUs) / totalUs).clamp(0.0, 1.0);
      return _barTo * AppMotion.standard.transform(raw);
    }
    final duration = _bar.duration ?? Duration.zero;
    if (duration <= Duration.zero) return _barTo;
    final elapsedUs = (_bar.value * duration.inMicroseconds).round();
    final activeLen = duration - _barDelay;
    if (activeLen <= Duration.zero) return _barTo;
    final raw =
        ((elapsedUs - _barDelay.inMicroseconds) / activeLen.inMicroseconds)
            .clamp(0.0, 1.0);
    final t = AppMotion.standard.transform(raw);
    return _barFrom + (_barTo - _barFrom) * t;
  }

  @override
  void initState() {
    super.initState();
    _bar = AnimationController(vsync: this, value: 1);
    _allDoneCtrl = AnimationController(vsync: this);
    _allDoneCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _playingAllDone = false);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_boundEntrance) {
      _boundEntrance = true;
      final entrance = HabitEntranceScope.maybeOf(context);
      if (entrance != null) {
        entrance.startOnce(reduced: AppMotion.reduced(context));
      }
    }
  }

  @override
  void didUpdateWidget(HabitTodayCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = AppMotion.reduced(context);
    final nextProgress = _targetProgress();
    final progressChanged = (nextProgress - _barTo).abs() > 0.0001;
    final motion = widget.motion;

    if (progressChanged) {
      final triggered =
          motion != null && motion.nonce != oldWidget.motion?.nonce;
      if (reduced || !triggered) {
        _bar.stop();
        _barFrom = nextProgress;
        _barTo = nextProgress;
        _bar.value = 1;
      } else {
        final forward = nextProgress > _barTo && motion.forward;
        _barFrom = _currentBarProgress(null);
        _barTo = nextProgress;
        _barDelay = forward
            ? motion.chainBaseDelay + AppMotion.habitTodayDelay
            : Duration.zero;
        final moveDuration = forward
            ? AppMotion.habitTodayProgress
            : AppMotion.habitUndoProgress;
        _bar
          ..duration = _barDelay + moveDuration
          ..forward(from: 0);
      }
    }

    final wasAllDone = oldWidget.total > 0 && oldWidget.done >= oldWidget.total;
    if (!wasAllDone && _allDone) {
      final triggered = motion != null && motion.forward;
      if (!reduced && triggered) {
        _allDoneDelay = motion.chainBaseDelay + AppMotion.habitAllDoneDelay;
        _playingAllDone = true;
        _allDoneCtrl
          ..duration = _allDoneDelay + AppMotion.habitAllDoneCard
          ..forward(from: 0);
      }
    } else if (wasAllDone && !_allDone) {
      _allDoneCtrl.stop();
      _playingAllDone = false;
    }
  }

  @override
  void dispose() {
    _bar.dispose();
    _allDoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final scaledText =
        MediaQuery.textScalerOf(context).scale(AppSizes.habitBaseTextSize) >=
        AppSizes.habitLargeTextSize;
    final entrance = reduced ? null : HabitEntranceScope.maybeOf(context);
    final entranceAnim = entrance?.animation;

    final Widget content = LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            scaledText || constraints.maxWidth < AppLayout.habitCompactWidth;

        return AnimatedBuilder(
          animation: Listenable.merge([_bar, _allDoneCtrl, ?entranceAnim]),
          builder: (context, _) {
            final allDoneElapsedUs = _playingAllDone
                ? (_allDoneCtrl.value *
                              (_allDoneCtrl.duration ?? Duration.zero)
                                  .inMicroseconds)
                          .round() -
                      _allDoneDelay.inMicroseconds
                : -1;
            final showDoneFace =
                _allDone && (!_playingAllDone || allDoneElapsedUs >= 0);

            double cardScale = 1.0;
            double checkProgress = 1.0;
            double borderAlpha = 0.0;
            if (_playingAllDone && allDoneElapsedUs >= 0) {
              final p =
                  (allDoneElapsedUs / AppMotion.habitAllDoneCard.inMicroseconds)
                      .clamp(0.0, 1.0);
              final pulse = p < 0.4
                  ? AppMotion.standard.transform(p / 0.4)
                  : 1 - AppMotion.standard.transform((p - 0.4) / 0.6);
              cardScale = 1 + (AppMotion.habitAllDoneScale - 1) * pulse;
              final checkRaw =
                  (allDoneElapsedUs /
                          AppMotion.habitAllDoneCheck.inMicroseconds)
                      .clamp(0.0, 1.0);
              checkProgress = AppMotion.standard.transform(checkRaw);
              final borderRaw =
                  (allDoneElapsedUs /
                          AppMotion.habitAllDoneBorder.inMicroseconds)
                      .clamp(0.0, 1.0);
              borderAlpha = 1 - borderRaw;
            }

            final lead = _lead(
              colors,
              compact,
              showDoneFace: showDoneFace,
              checkProgress: checkProgress,
            );
            final status = _status(colors, showDoneFace: showDoneFace);
            final createButton = _createPill(colors, compact);
            final bar = Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s2),
              child: KeyedSubtree(
                key: widget.progressKey,
                child: AppLinearProgress(
                  progress: _currentBarProgress(entrance),
                  height: AppSizes.habitTodayBarHeight,
                  trackColor: colors.track,
                  fillColor: showDoneFace ? colors.streak : colors.primary,
                ),
              ),
            );

            return Transform.scale(
              scale: cardScale,
              child: Container(
                padding: const EdgeInsets.only(
                  left: AppSizes.habitTodayPaddingH,
                  right: AppSizes.habitTodayPaddingH,
                  top: AppSpacing.s1,
                  bottom: AppSpacing.s3,
                ),
                decoration: borderAlpha > 0
                    ? BoxDecoration(
                        borderRadius: AppRadii.lgAll,
                        border: Border.all(
                          color: colors.accentBorderStrong.withValues(
                            alpha: borderAlpha,
                          ),
                        ),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (compact) ...[
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: lead,
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      status,
                      const SizedBox(height: AppSpacing.s2),
                      createButton,
                    ] else
                      Row(
                        children: [
                          lead,
                          const SizedBox(width: AppSizes.habitCardHeaderGap),
                          Expanded(child: status),
                          const SizedBox(width: AppSizes.habitCardHeaderGap),
                          createButton,
                        ],
                      ),
                    bar,
                    if (widget.syncingVisible) ...[
                      const SizedBox(height: AppSpacing.s2),
                      AppSyncingNote(
                        key: widget.syncingKey,
                        text: widget.strings.syncing,
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    return content;
  }

  Widget _lead(
    AppColors colors,
    bool compact, {
    required bool showDoneFace,
    required double checkProgress,
  }) {
    if (showDoneFace) {
      return SizedBox.square(
        dimension: AppSizes.habitTodayDoneIcon,
        child: Center(
          child: HabitDrawnCheck(
            size: AppSizes.habitTodayDoneCheck,
            color: colors.primary,
            strokeWidth: AppSizes.habitTodayBarHeight / 2,
            progress: checkProgress,
          ),
        ),
      );
    }
    final countSize = compact
        ? AppSizes.habitTodayCountCompactSize
        : AppSizes.habitTodayCountSize;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: AppSizes.habitTodayDoneIcon),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '${widget.done}',
            style: AppTypography.fixed(
              countSize,
              FontWeight.w700,
              colors.textPrimary,
              height: 1.0,
            ).copyWith(letterSpacing: AppSizes.habitTodayCountTracking),
          ),
          const SizedBox(width: AppSizes.habitCalendarGap),
          Text(
            widget.strings.ofTotal(widget.total),
            style: AppTypography.role(AppTextRole.label, colors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _status(AppColors colors, {required bool showDoneFace}) {
    final headline = widget.total == 0
        ? widget.strings.noneDue
        : (showDoneFace
              ? widget.strings.allDone
              : widget.strings.summary(widget.done, widget.total));
    final color = showDoneFace ? colors.textPrimary : colors.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          headline,
          key: widget.summaryKey,
          style: AppTypography.fixed(
            AppSizes.habitTodayTextSize,
            FontWeight.w600,
            color,
            height: 1.45,
          ),
        ),
        if (showDoneFace) ...[
          const SizedBox(height: AppSizes.habitTextGap),
          Text(
            widget.strings.countOf(widget.done, widget.total),
            style: AppTypography.role(AppTextRole.caption, colors.textMuted),
          ),
        ],
      ],
    );
  }

  Widget _createPill(AppColors colors, bool compact) {
    final minHeight = compact
        ? AppSizes.touchTarget
        : AppSizes.habitTodayButtonHeight;
    return HabitPressScale(
      scale: AppMotion.habitButtonPressScale,
      child: Semantics(
        button: true,
        label: widget.strings.create,
        child: Material(
          color: colors.clear,
          child: InkWell(
            key: widget.addButtonKey,
            onTap: widget.onCreate,
            borderRadius: AppRadii.fullAll,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: AppSizes.touchTarget,
                minHeight: minHeight,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.habitTodayButtonPaddingH,
                ),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: AppRadii.fullAll,
                  border: Border.all(color: colors.accentBorderStrong),
                ),
                child: Row(
                  mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      AppIcons.add,
                      size: AppSizes.iconSm,
                      color: colors.accentText,
                    ),
                    const SizedBox(width: AppSizes.habitCalendarGap),
                    // Large text wraps inside the pill instead of overflowing.
                    Flexible(
                      child: Text(
                        widget.strings.create,
                        textAlign: TextAlign.center,
                        style: AppTypography.role(
                          AppTextRole.labelStrong,
                          colors.accentText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
