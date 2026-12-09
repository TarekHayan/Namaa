import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_complete_transition.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/app/widgets/app_pulse_glow.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

/// One habit in a list. It takes plain values and callbacks, not the cubit, so
/// the Today dashboard can reuse it.
///
/// A habit with a target of one shows the check circle (when it is due): a tap
/// checks in and a second tap undoes it. A habit with a counter shows a small
/// progress ring, «3 / 8» and, when it is due, a «+1» button that is disabled at
/// the target. A habit that is not due has no circle and no «+1», a quieter
/// name, and its counter shown quietly. Tapping the rest of the row calls
/// [onOpen]. The row is one keyboard stop: Enter opens it and Space checks in
/// or adds one.
class HabitRow extends StatefulWidget {
  const HabitRow({
    super.key,
    required this.id,
    required this.name,
    required this.weekdays,
    required this.streak,
    required this.target,
    required this.count,
    required this.done,
    required this.due,
    required this.strings,
    required this.onOpen,
    required this.onToggleCheck,
    required this.onIncrement,
    this.focusNode,
  });

  final String id;
  final String name;

  /// The days the habit repeats on (Monday is 1, Sunday is 7).
  final Set<int> weekdays;

  /// The current streak in days; a streak of zero is not shown.
  final int streak;

  /// The daily target; above one the habit is a counter.
  final int target;

  /// Today's count.
  final int count;

  /// Today is completed.
  final bool done;

  /// The habit is required today.
  final bool due;
  final HabitsStrings strings;
  final VoidCallback onOpen;

  /// The check circle was tapped (target of one).
  final VoidCallback onToggleCheck;

  /// «+1» was tapped (counter).
  final VoidCallback onIncrement;
  final FocusNode? focusNode;

  @override
  State<HabitRow> createState() => _HabitRowState();
}

class _HabitRowState extends State<HabitRow> {
  bool _focused = false;
  bool _glow = false;
  Timer? _glowTimer;

  bool get _counter => widget.target > 1;

  @override
  void didUpdateWidget(HabitRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A soft halo for a moment after the habit gets checked.
    if (widget.done && !oldWidget.done && !_counter) {
      _glowTimer?.cancel();
      setState(() => _glow = true);
      _glowTimer = Timer(AppMotion.completedRowHold, () {
        if (mounted) setState(() => _glow = false);
      });
    }
  }

  @override
  void dispose() {
    _glowTimer?.cancel();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      widget.onOpen();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (!widget.due) return KeyEventResult.ignored;
      if (_counter) {
        if (!widget.done) widget.onIncrement();
      } else {
        widget.onToggleCheck();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = widget.strings;
    final showCheck = !_counter && widget.due;
    final showRing = _counter && (widget.due || widget.count > 0);
    final Widget leading;
    if (showCheck) {
      leading = AppCheckMark(
        inkKey: ValueKey<String>(
          widget.done
              ? 'habit-undo-${widget.id}'
              : 'habit-complete-${widget.id}',
        ),
        done: widget.done,
        label: widget.done ? l10n.undoCheckIn : l10n.checkIn,
        emphasized: true,
        onTap: widget.onToggleCheck,
      );
    } else if (showRing) {
      leading = _CounterRing(
        count: widget.count,
        target: widget.target,
        due: widget.due,
        done: widget.done,
      );
    } else {
      leading = const SizedBox(width: AppSpacing.s4);
    }
    final order = HabitLabels.weekOrder(context);
    final ambient = Directionality.of(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.name,
          textDirection: AppTypography.directionFor(widget.name, ambient),
          style: AppTypography.role(
            AppTextRole.bodyStrong,
            widget.due ? colors.textPrimary : colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s1 / 2),
        Text(
          HabitLabels.rowLine(
            weekdays: widget.weekdays,
            streak: widget.streak,
            order: order,
            l10n: l10n,
          ),
          style: AppTypography.role(AppTextRole.caption, colors.textSecondary),
        ),
      ],
    );
    final plus = _counter && widget.due
        ? _PlusOne(
            id: widget.id,
            label: l10n.plusOne,
            enabled: !widget.done,
            onTap: widget.onIncrement,
          )
        : null;
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) => setState(() => _focused = focused),
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          Container(
            color: _glow ? colors.accentSoft : colors.surface,
            child: InkWell(
              key: ValueKey<String>('habit-${widget.id}'),
              canRequestFocus: false,
              onTap: widget.onOpen,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.listRow),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // With big text or a narrow window the count and «+1» go
                    // under the name so the name keeps room to wrap.
                    final stacked =
                        _counter &&
                        constraints.maxWidth <
                            AppSizes.counterInlineWidth *
                                MediaQuery.textScalerOf(context).scale(1);
                    return Row(
                      children: [
                        leading,
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.s3,
                            ),
                            child: stacked
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      text,
                                      const SizedBox(height: AppSpacing.s2),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _count(
                                              colors,
                                              l10n,
                                              inline: false,
                                            ),
                                          ),
                                          ?plus,
                                        ],
                                      ),
                                    ],
                                  )
                                : text,
                          ),
                        ),
                        if (!stacked && _counter)
                          _count(colors, l10n, inline: true),
                        if (!stacked && plus != null)
                          plus
                        else
                          const SizedBox(width: AppSpacing.s4),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          if (_focused)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colors.primary,
                      width: AppSizes.outline,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _count(AppColors colors, HabitsStrings l10n, {required bool inline}) =>
      Padding(
        padding: inline
            ? const EdgeInsets.symmetric(horizontal: AppSpacing.s2)
            : EdgeInsets.zero,
        child: Semantics(
          label: l10n.countOf(widget.count, widget.target),
          excludeSemantics: true,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${widget.count} / ${widget.target}',
              style: AppTypography.role(
                AppTextRole.labelStrong,
                !widget.due
                    ? colors.textMuted
                    : widget.done
                    ? colors.accentText
                    : colors.textPrimary,
              ),
            ),
          ),
        ),
      );
}

/// The small progress ring of a counter, in the place of the check circle:
/// filled with a check once the target is reached, quiet while the habit is
/// not due.
class _CounterRing extends StatelessWidget {
  const _CounterRing({
    required this.count,
    required this.target,
    required this.due,
    required this.done,
  });

  final int count;
  final int target;
  final bool due;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: AppSizes.completeButton,
        height: AppSizes.completeButton,
        child: Center(
          child: AppProgressRing(
            progress: count / target,
            strokeWidth: AppSizes.counterRingStroke,
            size: AppSizes.counterRing,
            fill: due ? null : colors.textMuted,
            duration: reduced ? Duration.zero : AppMotion.counterRingStep,
            curve: AppMotion.standard,
            child: Center(
              // Reaching the target plays its own moment after the ring's last
              // step: the check appears and a glow pulses.
              child: AppCompleteTransition(
                done: done,
                completeTotal:
                    AppMotion.counterRingStep + AppMotion.counterPulse,
                undoTotal: AppMotion.completeFadeReduced,
                builder: (context, frame) => _CounterCore(
                  frame: frame,
                  fill: colors.primary,
                  empty: colors.surface,
                  check: colors.onAccentStrong,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The core of the counter ring at one frame: empty, or filled with a check.
class _CounterCore extends StatelessWidget {
  const _CounterCore({
    required this.frame,
    required this.fill,
    required this.empty,
    required this.check,
  });

  final AppCompleteFrame frame;
  final Color fill;
  final Color empty;
  final Color check;

  @override
  Widget build(BuildContext context) {
    final reduced = frame.reduced;
    final start = reduced ? Duration.zero : AppMotion.counterRingStep;
    final shown = frame.amount(
      completeStart: start,
      completeLength: reduced
          ? AppMotion.completeFadeReduced
          : AppMotion.counterCheck,
      completeCurve: reduced ? Curves.linear : AppMotion.standard,
      undoLength: AppMotion.completeFadeReduced,
    );
    final pulse = frame.completing && !reduced
        ? frame.span(
            AppMotion.counterRingStep,
            AppMotion.counterPulse,
            AppMotion.standard,
          )
        : 0.0;
    const size = AppSizes.counterRingCore;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (pulse > 0)
            AppPulseGlow(
              progress: pulse,
              size: size,
              spread: AppMotion.counterPulseSpread,
            ),
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(shape: BoxShape.circle, color: empty),
          ),
          if (shown > 0)
            Opacity(
              opacity: shown,
              child: Transform.scale(
                scale: reduced
                    ? 1
                    : AppMotion.counterCheckFrom +
                          (1 - AppMotion.counterCheckFrom) * shown,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill,
                  ),
                  child: Icon(
                    AppIcons.check,
                    size: AppSizes.counterRingIcon,
                    color: check,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The «+1» button of a counter that is due; disabled at the target.
class _PlusOne extends StatelessWidget {
  const _PlusOne({
    required this.id,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String id;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.s2),
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        onTap: enabled ? onTap : null,
        child: Focus(
          canRequestFocus: false,
          descendantsAreFocusable: false,
          child: Material(
            color: enabled ? colors.primary : colors.surfaceSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadii.mdAll,
              side: enabled
                  ? BorderSide.none
                  : BorderSide(color: colors.border),
            ),
            child: InkWell(
              key: ValueKey<String>('habit-increment-$id'),
              customBorder: RoundedRectangleBorder(
                borderRadius: AppRadii.mdAll,
              ),
              onTap: enabled ? onTap : null,
              child: SizedBox(
                width: AppSizes.stepButtonWidth,
                height: AppSizes.stepButtonHeight,
                child: Center(
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '+1',
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        enabled ? colors.onAccentStrong : colors.textMuted,
                      ),
                    ),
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
