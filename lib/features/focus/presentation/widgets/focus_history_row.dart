import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';

import '../../application/focus_session_repository.dart';
import '../focus_history_when.dart';
import '../focus_strings.dart';

/// Read-only completed Focus session row inside the history card (FR-012).
///
/// Displays the session duration, stored task title or placeholder, formatted
/// local completion date/time, and awarded XP. Collapses the leading icon tile
/// and moves points beneath the timestamp below
/// [AppLayout.focusHistoryStackWidth] at 200% text scaling.
class FocusHistoryRow extends StatelessWidget {
  const FocusHistoryRow({
    super.key,
    required this.entry,
    required this.today,
    required this.strings,
    this.showTopDivider = true,
  });

  final FocusHistoryEntry entry;
  final DateTime today;
  final FocusStrings strings;
  final bool showTopDivider;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final session = entry.session;
    final hasTask = session.taskTitle != null;
    final lengthText = strings.sessionMinutes(session.durationMinutes);
    final taskText = session.taskTitle ?? strings.noTask;
    final whenText = formatFocusHistoryWhen(session, today, strings);
    final pointsText = strings.xpAwarded(entry.xp);

    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final wrapTask = textScale >= 2;
    final taskColor = hasTask ? colors.textSecondary : colors.textMuted;
    final pointsColor = entry.xp == 0
        ? colors.textSecondary
        : colors.accentText;
    final pointsStyle = AppTypography.role(
      AppTextRole.labelStrong,
      pointsColor,
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$lengthText\n$taskText\n$whenText\n$pointsText',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              wrapTask &&
              constraints.maxWidth < AppLayout.focusHistoryStackWidth;
          return Container(
            constraints: const BoxConstraints(
              minHeight: AppSizes.focusHistoryRowMinHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s4,
              vertical: AppSpacing.s3,
            ),
            decoration: showTopDivider
                ? BoxDecoration(
                    border: Border(top: BorderSide(color: colors.border)),
                  )
                : null,
            child: Row(
              crossAxisAlignment: stacked
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                if (!stacked) ...[
                  Container(
                    width: AppSizes.focusHistoryTile,
                    height: AppSizes.focusHistoryTile,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: AppRadii.mdAll,
                    ),
                    child: Center(
                      child: Icon(
                        AppIcons.focusTimer,
                        size: AppSizes.iconMd,
                        color: colors.accentText,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                ],
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lengthText,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSizes.focusHistoryLineGap),
                      Text(
                        taskText,
                        maxLines: wrapTask ? null : 1,
                        overflow: wrapTask
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        textDirection: hasTask
                            ? AppTypography.directionFor(
                                taskText,
                                Directionality.of(context),
                              )
                            : null,
                        style: AppTypography.role(AppTextRole.label, taskColor),
                      ),
                      const SizedBox(height: AppSizes.focusHistoryLineGap),
                      Text(
                        whenText,
                        style: AppTypography.role(
                          AppTextRole.caption,
                          colors.textSecondary,
                        ),
                      ),
                      if (stacked) ...[
                        const SizedBox(height: AppSizes.focusHistoryLineGap),
                        Text(pointsText, style: pointsStyle),
                      ],
                    ],
                  ),
                ),
                if (!stacked) ...[
                  const SizedBox(width: AppSpacing.s3),
                  Text(
                    pointsText,
                    maxLines: 1,
                    softWrap: false,
                    style: pointsStyle,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
