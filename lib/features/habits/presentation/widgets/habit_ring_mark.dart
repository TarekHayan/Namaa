import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';

/// Circular ring mark shared between [HabitCard] (56 px) and [HabitSheet]'s
/// summary header (64 px). Animates counter progress sweeps without queueing,
/// filled-circle + drawn checkmark on completion, and quiet shrink on undo.
class HabitRingMark extends StatefulWidget {
  const HabitRingMark({
    super.key,
    required this.count,
    required this.target,
    required this.done,
    required this.size,
    required this.strokeWidth,
    required this.checkSize,
    required this.countFontSize,
    required this.targetFontSize,
    this.motion,
  });

  final int count;
  final int target;
  final bool done;
  final double size;
  final double strokeWidth;
  final double checkSize;
  final double countFontSize;
  final double targetFontSize;
  final HabitMotionEvent? motion;

  @override
  State<HabitRingMark> createState() => _HabitRingMarkState();
}

class _HabitRingMarkState extends State<HabitRingMark>
    with TickerProviderStateMixin {
  late final AnimationController _ring;
  late final AnimationController _complete;

  late double _ringFrom = _targetProgress();
  late double _ringTo = _ringFrom;
  bool _playingComplete = false;
  bool _playingUndo = false;
  Duration _completeDelay = Duration.zero;
  int _counterNonce = 0;
  int _counterDir = 1;

  double _targetProgress() {
    if (widget.done) return 1.0;
    if (widget.target > 1) {
      return (widget.count / widget.target).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  double _currentRingValue() {
    final t = AppMotion.standard.transform(_ring.value);
    return _ringFrom + (_ringTo - _ringFrom) * t;
  }

  @override
  void initState() {
    super.initState();
    _ring = AnimationController(
      vsync: this,
      duration: AppMotion.habitRingStep,
      value: 1,
    );
    _complete = AnimationController(vsync: this);
    _complete.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _playingComplete = false;
          _playingUndo = false;
        });
      }
    });
  }

  @override
  void didUpdateWidget(HabitRingMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = AppMotion.reduced(context);
    final nextProgress = _targetProgress();
    final progressChanged =
        (nextProgress - _ringTo).abs() > 0.0001 ||
        oldWidget.count != widget.count;

    if (progressChanged) {
      if (reduced) {
        _ring.stop();
        _ringFrom = nextProgress;
        _ringTo = nextProgress;
        _ring.value = 1;
      } else {
        _ringFrom = _currentRingValue();
        _ringTo = nextProgress;
        final undo = nextProgress < _ringFrom;
        _ring
          ..duration = undo
              ? AppMotion.habitUndoCircle
              : AppMotion.habitRingStep
          ..forward(from: 0);
      }
    }

    if (oldWidget.count != widget.count && widget.motion != null) {
      _counterNonce = widget.motion!.nonce;
      _counterDir = widget.count >= oldWidget.count ? 1 : -1;
    }

    if (oldWidget.done != widget.done) {
      if (reduced || widget.motion == null) {
        _complete.stop();
        _playingComplete = false;
        _playingUndo = false;
      } else if (widget.done) {
        _playingUndo = false;
        _playingComplete = true;
        _completeDelay = widget.motion!.chainBaseDelay;
        final total =
            _completeDelay +
            AppMotion.habitCheckDelay +
            AppMotion.habitCheckDraw;
        final fillEnd = _completeDelay + AppMotion.completeCircle;
        final overall = total > fillEnd ? total : fillEnd;
        _complete
          ..duration = overall
          ..forward(from: 0);
      } else {
        _playingComplete = false;
        _playingUndo = true;
        _completeDelay = Duration.zero;
        _complete
          ..duration = AppMotion.habitUndoCircle
          ..forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    _complete.dispose();
    super.dispose();
  }

  double _span(Duration start, Duration len, Curve curve) {
    final duration = _complete.duration ?? Duration.zero;
    if (duration <= Duration.zero || len <= Duration.zero) return 1.0;
    final elapsedUs = (_complete.value * duration.inMicroseconds).round();
    final raw = ((elapsedUs - start.inMicroseconds) / len.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    return curve.transform(raw);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: Listenable.merge([_ring, _complete]),
        builder: (context, _) {
          final ringProgress = _currentRingValue();
          return AppProgressRing(
            progress: ringProgress,
            strokeWidth: widget.strokeWidth,
            strokeCap: StrokeCap.round,
            size: widget.size,
            child: _centerChild(colors),
          );
        },
      ),
    );
  }

  Widget _centerChild(AppColors colors) {
    if (_playingComplete) {
      final fillT = _span(
        _completeDelay,
        AppMotion.completeCircle,
        AppMotion.standard,
      );
      final checkT = _span(
        _completeDelay + AppMotion.habitCheckDelay,
        AppMotion.habitCheckDraw,
        AppMotion.standard,
      );
      final scale =
          AppMotion.habitFillFrom + (1 - AppMotion.habitFillFrom) * fillT;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (widget.target > 1 && fillT < 1)
            Opacity(opacity: 1 - fillT, child: _counterText(colors))
          else if (widget.target <= 1 && fillT < 1)
            Opacity(opacity: 1 - fillT, child: _ghostCheck(colors)),
          Opacity(
            opacity: fillT,
            child: Transform.scale(
              scale: scale,
              child: _filledCheckDisc(colors, checkProgress: checkT),
            ),
          ),
        ],
      );
    }

    if (_playingUndo) {
      final undoT = _span(
        Duration.zero,
        AppMotion.habitUndoCircle,
        AppMotion.accelerate,
      );
      final scale = 1 - (1 - AppMotion.habitUndoCircleScale) * undoT;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (widget.target > 1)
            Opacity(opacity: undoT, child: _counterText(colors))
          else
            Opacity(opacity: undoT, child: _ghostCheck(colors)),
          Opacity(
            opacity: 1 - undoT,
            child: Transform.scale(
              scale: scale,
              child: _filledCheckDisc(colors, checkProgress: 1 - undoT),
            ),
          ),
        ],
      );
    }

    if (widget.done) {
      return _filledCheckDisc(colors, checkProgress: 1.0);
    }
    if (widget.target <= 1) {
      return _ghostCheck(colors);
    }
    return _counterText(colors);
  }

  Widget _filledCheckDisc(AppColors colors, {required double checkProgress}) =>
      Container(
        margin: const EdgeInsets.all(AppSizes.habitCardRingFillInset),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary,
        ),
        alignment: Alignment.center,
        child: HabitDrawnCheck(
          size: widget.checkSize,
          color: colors.onAccentStrong,
          strokeWidth: widget.checkSize * 0.11,
          progress: checkProgress,
        ),
      );

  Widget _ghostCheck(AppColors colors) => Center(
    child: HabitDrawnCheck(
      size: widget.checkSize,
      color: colors.textMuted.withValues(alpha: AppSizes.habitGhostCheckAlpha),
      strokeWidth: widget.checkSize * 0.11,
    ),
  );

  Widget _counterText(AppColors colors) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.s2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HabitRollText(
                text: '${widget.count}',
                eventNonce: _counterNonce,
                direction: _counterDir,
                duration: AppMotion.habitCountRoll,
                distance: AppMotion.habitCountDistance,
                builder: (context, value) => Text(
                  value,
                  style: AppTypography.fixed(
                    widget.countFontSize,
                    FontWeight.w700,
                    colors.textPrimary,
                    height: 1.05,
                  ),
                ),
              ),
              Text(
                '${widget.target}',
                style: AppTypography.fixed(
                  widget.targetFontSize,
                  FontWeight.w500,
                  colors.textMuted,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
