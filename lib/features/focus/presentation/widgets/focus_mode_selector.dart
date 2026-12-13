import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';

import '../../domain/focus_mode.dart';
import '../focus_strings.dart';

const Key kFocusModeSelectorKey = Key('focus_mode_selector');
const Key kFocusModeFocusKey = Key('focus_mode_focus');
const Key kFocusModeShortBreakKey = Key('focus_mode_short_break');
const Key kFocusModeLongBreakKey = Key('focus_mode_long_break');

/// Segmented mode selector at the top of the Focus timer card. Stacks
/// vertically at compact widths with 200% text scaling as in the canvas.
class FocusModeSelector extends StatelessWidget {
  const FocusModeSelector({
    super.key,
    required this.selectedMode,
    required this.enabled,
    required this.strings,
    required this.onSelectMode,
  });

  final FocusMode selectedMode;
  final bool enabled;
  final FocusStrings strings;
  final ValueChanged<FocusMode> onSelectMode;

  static bool _usesVerticalLayout(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return MediaQuery.textScalerOf(context).scale(1) >= 2 &&
        width < AppLayout.focusScaledCompactWidth;
  }

  @override
  Widget build(BuildContext context) {
    return AppSegmentedControl(
      key: kFocusModeSelectorKey,
      direction: _usesVerticalLayout(context) ? Axis.vertical : Axis.horizontal,
      compact: true,
      semanticLabel: strings.modeGroupLabel,
      radioGroup: true,
      selectedIndex: selectedMode.index,
      onChanged: enabled
          ? (index) => onSelectMode(FocusMode.values[index])
          : null,
      segments: [
        AppSegment(
          key: kFocusModeFocusKey,
          label: strings.modeName(FocusMode.focus),
        ),
        AppSegment(
          key: kFocusModeShortBreakKey,
          label: strings.modeName(FocusMode.shortBreak),
        ),
        AppSegment(
          key: kFocusModeLongBreakKey,
          label: strings.modeName(FocusMode.longBreak),
        ),
      ],
    );
  }
}
