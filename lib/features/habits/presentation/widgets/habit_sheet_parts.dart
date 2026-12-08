import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

/// The most a daily target can be.
const int kHabitMaxTarget = 9999;

/// «أيام التكرار»: seven round single-letter toggles in the order of the
/// week. The full day name is each toggle's screen-reader label. [error]
/// outlines the toggles that are off in the error color. [firstFocus] goes on
/// the first toggle so a failed save can move the focus there.
class HabitDayToggles extends StatelessWidget {
  const HabitDayToggles({
    super.key,
    required this.strings,
    required this.order,
    required this.selected,
    required this.onToggle,
    this.error = false,
    this.firstFocus,
  });

  final HabitsStrings strings;
  final List<int> order;
  final Set<int> selected;
  final ValueChanged<int> onToggle;
  final bool error;
  final FocusNode? firstFocus;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: strings.daysLabel,
    child: Row(
      children: [
        for (var i = 0; i < order.length; i++)
          Expanded(
            child: Center(
              child: _DayToggle(
                weekday: order[i],
                strings: strings,
                on: selected.contains(order[i]),
                error: error,
                focusNode: i == 0 ? firstFocus : null,
                onTap: () => onToggle(order[i]),
              ),
            ),
          ),
      ],
    ),
  );
}

class _DayToggle extends StatefulWidget {
  const _DayToggle({
    required this.weekday,
    required this.strings,
    required this.on,
    required this.error,
    required this.onTap,
    this.focusNode,
  });

  final int weekday;
  final HabitsStrings strings;
  final bool on;
  final bool error;
  final VoidCallback onTap;
  final FocusNode? focusNode;

  @override
  State<_DayToggle> createState() => _DayToggleState();
}

class _DayToggleState extends State<_DayToggle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final on = widget.on;
    return Semantics(
      button: true,
      toggled: on,
      label: widget.strings.weekday(widget.weekday),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppSizes.dayToggle,
          maxHeight: AppSizes.dayToggle,
          minWidth: AppSizes.dayToggle / 2,
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? colors.primary : null,
              border: on
                  ? null
                  : Border.all(
                      color: widget.error ? colors.error : colors.borderStrong,
                      width: widget.error ? AppSizes.dotRingThin : 1,
                    ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey<String>('habit-weekday-${widget.weekday}'),
                focusNode: widget.focusNode,
                customBorder: const CircleBorder(),
                onTap: widget.onTap,
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: _focused
                        ? Border.all(
                            color: on ? colors.onAccentStrong : colors.primary,
                            width: AppSizes.outline,
                          )
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      widget.strings.weekdayLetter(widget.weekday),
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        on ? colors.onAccentStrong : colors.textPrimary,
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

/// Turns Arabic-Indic digits typed on an Arabic keyboard into Latin ones and
/// drops everything else.
class HabitLatinDigitsFormatter extends TextInputFormatter {
  const HabitLatinDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final buffer = StringBuffer();
    var offset = newValue.selection.baseOffset;
    for (var i = 0; i < newValue.text.length; i++) {
      final unit = newValue.text.codeUnitAt(i);
      final digit = switch (unit) {
        >= 0x30 && <= 0x39 => unit - 0x30,
        >= 0x0660 && <= 0x0669 => unit - 0x0660,
        >= 0x06F0 && <= 0x06F9 => unit - 0x06F0,
        _ => -1,
      };
      if (digit >= 0) {
        buffer.write(digit);
      } else if (i < newValue.selection.baseOffset) {
        offset--;
      }
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
    );
  }
}

/// «الهدف اليومي» when creating: a number field between a − and a + button.
/// The caller owns the [controller] and the clamping of [onStep].
class HabitTargetStepper extends StatelessWidget {
  const HabitTargetStepper({
    super.key,
    required this.strings,
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.onStep,
    required this.onChanged,
    this.fieldKey,
    this.decreaseKey,
    this.increaseKey,
  });

  final HabitsStrings strings;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool error;

  /// −1 or +1 was pressed.
  final ValueChanged<int> onStep;
  final VoidCallback onChanged;
  final Key? fieldKey;
  final Key? decreaseKey;
  final Key? increaseKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        _StepButton(
          key: decreaseKey,
          icon: AppIcons.minus,
          label: strings.targetDecrease,
          onTap: () => onStep(-1),
        ),
        const SizedBox(width: AppSpacing.s2),
        SizedBox(
          width: AppSizes.stepperField,
          child: Semantics(
            label: strings.targetLabel,
            child: TextField(
              key: fieldKey,
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              inputFormatters: [
                const HabitLatinDigitsFormatter(),
                // One digit more than a target can have, so a too big number
                // can be typed and then refused with a message.
                LengthLimitingTextInputFormatter(
                  kHabitMaxTarget.toString().length + 1,
                ),
              ],
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
              decoration: appFilledFieldDecoration(colors, error: error),
              onChanged: (_) => onChanged(),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        _StepButton(
          key: increaseKey,
          icon: AppIcons.add,
          label: strings.targetIncrease,
          onTap: () => onStep(1),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.surfaceSecondary,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.mdAll,
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: AppRadii.mdAll),
          onTap: onTap,
          child: SizedBox(
            width: AppSizes.touchTarget,
            height: AppSizes.touchTarget,
            child: Icon(icon, size: AppSizes.iconMd, color: colors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// «الهدف اليومي» when editing: the target as a read-only line with a lock.
class HabitTargetReadOnly extends StatelessWidget {
  const HabitTargetReadOnly({super.key, required this.text, this.valueKey});

  final String text;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.mdAll,
      ),
      child: Row(
        children: [
          Icon(AppIcons.locked, size: AppSizes.iconSm, color: colors.textMuted),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Text(
              text,
              key: valueKey,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A quiet note with an info icon (the inactive-notifications note).
class HabitInfoNote extends StatelessWidget {
  const HabitInfoNote({super.key, required this.text, this.noteKey});

  final String text;
  final Key? noteKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      key: noteKey,
      tone: AppCardTone.secondary,
      radius: AppRadii.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s1 / 2),
            child: Icon(
              AppIcons.info,
              size: AppSizes.iconSm,
              color: colors.info,
            ),
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: Text(
              text,
              style: AppTypography.role(
                AppTextRole.caption,
                colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
