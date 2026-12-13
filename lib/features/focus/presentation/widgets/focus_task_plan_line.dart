import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';

import '../../application/focus_tasks_port.dart';
import '../focus_state.dart';
import '../focus_strings.dart';
import '../focus_task_meta.dart';

const Key kFocusPlanLineKey = Key('focus_plan_line');
const Key kFocusPlanSessionKey = Key('focus_plan_session');
const Key kFocusPlanSummaryKey = Key('focus_plan_summary');
const Key kFocusPlanEditKey = Key('focus_plan_edit');
const Key kFocusPlanSetupKey = Key('focus_plan_setup');

/// Under the task field: what the linked task's focus setup is (which session
/// comes next and the lengths) with a small «تعديل الإعداد»; for a task with
/// a duration and no setup, a «ظبّط إعداد التركيز للمهمة» button. A task with
/// no duration (or none linked) shows nothing.
class FocusTaskPlanLine extends StatelessWidget {
  const FocusTaskPlanLine({
    super.key,
    required this.state,
    required this.strings,
    required this.canEdit,
    required this.onEdit,
  });

  final FocusState state;
  final FocusStrings strings;

  /// Whether the setup can be written (Tasks is reachable); without it the
  /// summary shows and the buttons do not.
  final bool canEdit;
  final void Function(FocusTaskOption task) onEdit;

  @override
  Widget build(BuildContext context) {
    final link = state.timer.taskLink;
    final task = link == null ? null : state.taskFor(link.taskId);
    final estimate = task?.estimatedMinutes;
    if (task == null || estimate == null || estimate < 1) {
      return const SizedBox.shrink();
    }
    final colors = AppColors.of(context);
    final plan = task.focusPlan;
    final session = plan == null
        ? null
        : formatFocusTaskProgress(state.progressFor(task.id), strings);
    return Padding(
      key: kFocusPlanLineKey,
      padding: const EdgeInsets.only(top: AppSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (plan != null) ...[
            if (session != null)
              Text(
                session,
                key: kFocusPlanSessionKey,
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  colors.textPrimary,
                ),
              ),
            const SizedBox(height: AppSpacing.s1),
            Text(
              strings.planSummary(
                plan.focusMinutes,
                plan.shortBreakMinutes,
                plan.longBreakMinutes,
                plan.longBreakEvery,
              ),
              key: kFocusPlanSummaryKey,
              style: AppTypography.role(
                AppTextRole.caption,
                colors.textSecondary,
              ),
            ),
          ],
          if (canEdit) ...[
            const SizedBox(height: AppSpacing.s2),
            AppButton(
              key: plan == null ? kFocusPlanSetupKey : kFocusPlanEditKey,
              label: plan == null ? strings.planSetup : strings.planEdit,
              icon: AppIcons.edit,
              look: AppButtonLook.refined,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              color: colors.primary,
              expanded: true,
              onPressed: () => onEdit(task),
            ),
          ],
        ],
      ),
    );
  }
}
