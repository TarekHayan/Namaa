import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_select_field.dart';

import '../../domain/focus_timer.dart';
import '../focus_state.dart';
import '../focus_strings.dart';

const Key kFocusTaskFieldKey = Key('focus_task_field');

/// Labeled read-only task field inside the Focus session settings card.
///
/// Shows the linked task's title snapshot or [FocusStrings.noTask] as a
/// placeholder, and stays disabled whenever [FocusState.canLinkTask] is false.
class FocusTaskField extends StatefulWidget {
  const FocusTaskField({
    super.key,
    required this.state,
    required this.strings,
    required this.nowUtc,
    required this.onOpenPicker,
  });

  final FocusState state;
  final FocusStrings strings;
  final DateTime Function() nowUtc;
  final Future<void> Function() onOpenPicker;

  @override
  State<FocusTaskField> createState() => _FocusTaskFieldState();
}

class _FocusTaskFieldState extends State<FocusTaskField> {
  final FocusNode _fieldFocusNode = FocusNode();

  @override
  void dispose() {
    _fieldFocusNode.dispose();
    super.dispose();
  }

  Future<void> _openPicker() async {
    await widget.onOpenPicker();
    if (mounted && _fieldFocusNode.canRequestFocus) {
      _fieldFocusNode.requestFocus();
    }
  }

  Widget _buildWithNow(BuildContext context, DateTime now) {
    final colors = AppColors.of(context);
    final taskLink = widget.state.timer.taskLink;
    final enabled = widget.state.canLinkTask(now);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.strings.taskLabel,
            style: AppTypography.role(
              AppTextRole.labelStrong,
              colors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        AppSelectField(
          key: kFocusTaskFieldKey,
          focusNode: _fieldFocusNode,
          value: taskLink?.titleSnapshot ?? widget.strings.noTask,
          icon: AppIcons.tasks,
          isPlaceholder: taskLink == null,
          semanticsLabel: widget.strings.taskLabel,
          dialogHint: widget.strings.taskPickerTitle,
          onTap: enabled ? _openPicker : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final timer = widget.state.timer;
    if (timer.status == FocusTimerStatus.running) {
      return AppCountdownBuilder.running(
        endsAtUtc: timer.plannedEndUtc!,
        nowUtc: widget.nowUtc,
        builder: (context, remaining) =>
            _buildWithNow(context, timer.plannedEndUtc!.subtract(remaining)),
      );
    }
    return _buildWithNow(context, widget.nowUtc());
  }
}
