import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_choice_chip.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';

import '../../domain/focus_lengths.dart';
import '../../domain/focus_timer.dart';
import '../focus_state.dart';
import '../focus_strings.dart';

const Key kFocusPreset25Key = Key('focus_preset_25');
const Key kFocusPreset50Key = Key('focus_preset_50');
const Key kFocusPresetCustomKey = Key('focus_preset_custom');

/// Session-settings preset group (`25/5`, `50/10`, and `custom`, which opens
/// the custom-lengths sheet) below the timer card.
class FocusPresets extends StatelessWidget {
  const FocusPresets({
    super.key,
    required this.state,
    required this.strings,
    required this.nowUtc,
    required this.onSelectPreset,
    required this.onOpenCustom,
    this.embedded = false,
  });

  final FocusState state;
  final FocusStrings strings;
  final DateTime Function() nowUtc;
  final ValueChanged<FocusPreset> onSelectPreset;

  /// Opens the custom-lengths sheet; the custom chip calls it.
  final VoidCallback onOpenCustom;
  final bool embedded;

  Widget _buildWithNow(BuildContext context, DateTime now) {
    final colors = AppColors.of(context);
    Widget chip({
      required Key key,
      required FocusPreset preset,
      TextDirection? textDirection,
    }) {
      final selected = state.timer.preset == preset;
      final enabled = state.canChoosePreset(preset, now);
      return AppChoiceChip(
        key: key,
        label: strings.presetName(preset),
        selected: selected,
        compact: true,
        outlined: true,
        showCheckmark: true,
        radioGroup: true,
        textDirection: textDirection,
        onSelected: enabled
            ? (preset.lengths != null
                  ? () => onSelectPreset(preset)
                  : onOpenCustom)
            : null,
      );
    }

    final content = Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.radioGroup,
      label: strings.presetLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Text(
              strings.presetLabel,
              style: AppTypography.role(
                AppTextRole.labelStrong,
                colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Wrap(
            spacing: AppSpacing.s2,
            runSpacing: AppSpacing.s2,
            children: [
              chip(
                key: kFocusPreset25Key,
                preset: FocusPreset.p25x5,
                textDirection: TextDirection.ltr,
              ),
              chip(
                key: kFocusPreset50Key,
                preset: FocusPreset.p50x10,
                textDirection: TextDirection.ltr,
              ),
              chip(key: kFocusPresetCustomKey, preset: FocusPreset.custom),
            ],
          ),
        ],
      ),
    );
    return embedded
        ? content
        : AppCard(padding: const EdgeInsets.all(AppSpacing.s4), child: content);
  }

  @override
  Widget build(BuildContext context) {
    final timer = state.timer;
    if (timer.status == FocusTimerStatus.running) {
      return AppCountdownBuilder.running(
        endsAtUtc: timer.plannedEndUtc!,
        nowUtc: nowUtc,
        builder: (context, remaining) =>
            _buildWithNow(context, timer.plannedEndUtc!.subtract(remaining)),
      );
    }
    return _buildWithNow(context, nowUtc());
  }
}
