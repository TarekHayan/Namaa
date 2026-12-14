import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_motion.dart';

const Key kHabitTodaySectionKey = Key('habit_today_section');

/// «اليوم» in the edit sheet (Direction A): a 52 px check button when the
/// target is 1, or a 168 px progress ring with −1, +1, +5 and reset buttons at
/// 52 px height when the target is greater than 1.
class HabitTodaySection extends StatefulWidget {
  const HabitTodaySection({
    super.key,
    required this.id,
    required this.strings,
    required this.target,
    required this.count,
    required this.done,
    required this.due,
    required this.busy,
    required this.onAdjust,
    required this.onReset,
    required this.onCheckIn,
  });

  final String id;
  final HabitsStrings strings;
  final int target;
  final int count;
  final bool done;
  final bool due;

  /// A change is being saved: the buttons wait.
  final bool busy;
  final ValueChanged<int> onAdjust;
  final VoidCallback onReset;
  final VoidCallback onCheckIn;

  bool get _counter => target > 1;

  /// Whether the section has anything to show.
  bool get visible => _counter ? (due || count > 0) : (due || done);

  @override
  State<HabitTodaySection> createState() => _HabitTodaySectionState();
}

class _HabitTodaySectionState extends State<HabitTodaySection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ring;
  late double _ringFrom = _progress();
  late double _ringTo = _ringFrom;
  int _countNonce = 0;
  int _countDir = 1;

  double _progress() =>
      widget.target <= 0 ? 0.0 : (widget.count / widget.target).clamp(0.0, 1.0);

  double _currentRing() {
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
  }

  @override
  void didUpdateWidget(HabitTodaySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reduced = AppMotion.reduced(context);
    final nextProgress = _progress();
    if ((nextProgress - _ringTo).abs() > 0.0001 ||
        oldWidget.count != widget.count) {
      if (reduced) {
        _ring.stop();
        _ringFrom = nextProgress;
        _ringTo = nextProgress;
        _ring.value = 1;
      } else {
        _ringFrom = _currentRing();
        _ringTo = nextProgress;
        final undo = nextProgress < _ringFrom;
        _ring
          ..duration = undo
              ? AppMotion.habitUndoProgress
              : AppMotion.habitRingStep
          ..forward(from: 0);
      }
      if (oldWidget.count != widget.count && !reduced) {
        _countNonce++;
        _countDir = widget.count >= oldWidget.count ? 1 : -1;
      }
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    return Semantics(
      container: true,
      label: widget.strings.today,
      child: Column(
        key: kHabitTodaySectionKey,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.strings.today,
            style: AppTypography.role(
              AppTextRole.labelStrong,
              colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          if (widget._counter)
            _counterBody(context, colors)
          else
            _checkBody(colors),
        ],
      ),
    );
  }

  Widget _counterBody(BuildContext context, AppColors colors) {
    final canAdd = widget.due && !widget.done && !widget.busy;
    final canSubtract = widget.count > 0 && !widget.busy;
    final scaledText =
        MediaQuery.textScalerOf(context).scale(AppSizes.habitBaseTextSize) >=
        AppSizes.habitLargeTextSize;

    final ring = Semantics(
      label: widget.strings.countOf(widget.count, widget.target),
      child: AnimatedBuilder(
        animation: _ring,
        builder: (context, child) => AppProgressRing(
          size: AppSizes.habitSheetRing,
          strokeWidth: AppSizes.habitSheetRingStroke,
          strokeCap: StrokeCap.round,
          progress: _currentRing(),
          child: child,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: HabitRollText(
                      text: '${widget.count}',
                      eventNonce: _countNonce,
                      direction: _countDir,
                      duration: AppMotion.habitCountRoll,
                      distance: AppMotion.habitCountDistance,
                      builder: (context, value) => Text(
                        value,
                        key: ValueKey<String>('habit-sheet-count-${widget.id}'),
                        style: AppTypography.fixed(
                          AppSizes.habitSheetCountSize,
                          FontWeight.w700,
                          colors.textPrimary,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    widget.strings.ofTotal(widget.target),
                    style: AppTypography.role(
                      AppTextRole.label,
                      colors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      children: [
        ring,
        const SizedBox(height: AppSpacing.s4),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoRows =
                scaledText ||
                constraints.maxWidth < AppLayout.habitCompactWidth;
            final minusOne = _ToolButton(
              buttonKey: ValueKey<String>('habit-decrement-${widget.id}'),
              label: '−1',
              semanticLabel: widget.strings.minusOne,
              ltr: true,
              onPressed: canSubtract ? () => widget.onAdjust(-1) : null,
            );
            final plusOne = _ToolButton(
              buttonKey: ValueKey<String>('habit-sheet-increment-${widget.id}'),
              label: '+1',
              semanticLabel: widget.strings.plusOne,
              primary: true,
              ltr: true,
              onPressed: canAdd ? () => widget.onAdjust(1) : null,
            );
            final plusFive = _ToolButton(
              buttonKey: ValueKey<String>('habit-plus-five-${widget.id}'),
              label: '+5',
              semanticLabel: widget.strings.plusFive,
              ltr: true,
              onPressed: canAdd ? () => widget.onAdjust(5) : null,
            );
            final resetBtn = _ToolButton(
              buttonKey: ValueKey<String>('habit-reset-${widget.id}'),
              label: widget.strings.reset,
              semanticLabel: widget.strings.reset,
              onPressed: canSubtract ? widget.onReset : null,
            );

            if (twoRows) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: minusOne),
                      const SizedBox(width: AppSpacing.s2),
                      Expanded(child: plusOne),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s2),
                  Row(
                    children: [
                      Expanded(child: plusFive),
                      const SizedBox(width: AppSpacing.s2),
                      Expanded(child: resetBtn),
                    ],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: minusOne),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: plusOne),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: plusFive),
                const SizedBox(width: AppSpacing.s2),
                Expanded(child: resetBtn),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _checkBody(AppColors colors) {
    if (widget.done) {
      return HabitPressScale(
        scale: AppMotion.habitButtonPressScale,
        enabled: !widget.busy,
        child: AppButton(
          key: ValueKey<String>('habit-sheet-undo-${widget.id}'),
          label: widget.strings.doneToday,
          semanticLabel: widget.strings.undoCheckIn,
          icon: AppIcons.check,
          look: AppButtonLook.refined,
          variant: AppButtonVariant.secondary,
          fill: colors.accentSoft,
          color: colors.accentText,
          expanded: true,
          tuning: const AppButtonTuning(radius: AppRadii.lg),
          onPressed: widget.busy ? null : widget.onReset,
        ),
      );
    }
    final enabled = !widget.busy && widget.due;
    return HabitPressScale(
      scale: AppMotion.habitButtonPressScale,
      enabled: enabled,
      child: AppButton(
        key: ValueKey<String>('habit-sheet-complete-${widget.id}'),
        label: widget.strings.checkIn,
        icon: AppIcons.check,
        look: AppButtonLook.refined,
        expanded: true,
        tuning: const AppButtonTuning(radius: AppRadii.lg),
        onPressed: enabled ? widget.onCheckIn : null,
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.buttonKey,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.primary = false,
    this.ltr = false,
  });

  final Key buttonKey;
  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool primary;
  final bool ltr;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null;
    final background = primary ? colors.primary : colors.surfaceSecondary;
    final foreground = primary ? colors.onAccentStrong : colors.textPrimary;

    Widget labelWidget = Text(
      label,
      textAlign: TextAlign.center,
      style: AppTypography.fixed(
        AppSizes.habitTodayTextSize,
        FontWeight.w700,
        foreground,
        height: 1.2,
      ),
    );
    if (ltr) {
      labelWidget = Directionality(
        textDirection: TextDirection.ltr,
        child: labelWidget,
      );
    }

    return HabitPressScale(
      scale: AppMotion.habitButtonPressScale,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.4,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: semanticLabel,
          child: Material(
            color: colors.clear,
            child: InkWell(
              key: buttonKey,
              onTap: onPressed,
              borderRadius: AppRadii.lgAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.buttonMedium,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: AppSpacing.s1,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: AppRadii.lgAll,
                    border: Border.all(
                      color: primary ? colors.primary : colors.borderStrong,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: labelWidget,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
