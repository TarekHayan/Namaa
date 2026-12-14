import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_dates.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';

/// Keys the tests (and the wiring) look for.
const Key kProjectsListKey = Key('projects_list');
const Key kProjectsNewKey = Key('projects_new');
const Key kProjectsEmptyKey = Key('projects_empty');
const Key kProjectsErrorKey = Key('projects_error');
const Key kProjectsRetryKey = Key('projects_retry');
const Key kProjectsSkeletonKey = Key('projects_skeleton');
const Key kProjectsFinishedHeadingKey = Key('projects_finished_heading');
const Key kProjectPageKey = Key('project_page');
const Key kProjectBackKey = Key('project_back');
const Key kProjectMenuKey = Key('project_menu');
const Key kProjectProgressKey = Key('project_progress');
const Key kProjectGoneKey = Key('project_gone');
const Key kProjectEmptyKey = Key('project_empty');
const Key kProjectAddFieldKey = Key('project_add_field');
const Key kProjectAddSubmitKey = Key('project_add_submit');
const Key kProjectMenuEditKey = Key('project_menu_edit');
const Key kProjectMenuMapKey = Key('project_menu_map');
const Key kProjectMenuDeleteKey = Key('project_menu_delete');
const Key kProjectDeleteBothKey = Key('project_delete_both');
const Key kProjectDeleteConfirmKey = Key('project_delete_confirm');
const Key kProjectUndoKey = Key('project_undo');

Key projectCardKey(String id) => Key('project-card-$id');
Key branchRowKey(String id) => Key('branch-$id');
Key branchMenuKey(String id) => Key('branch-menu-$id');
Key branchMenuMoveKey(String id) => Key('branch-menu-move-$id');
Key branchMenuDeleteKey(String id) => Key('branch-menu-delete-$id');
Key branchMenuEditKey(String id) => Key('branch-menu-edit-$id');
Key taskRowKey(String id) => Key('ptask-$id');
Key taskCheckKey(String id) => Key('ptask-check-$id');
Key taskMenuKey(String id) => Key('ptask-menu-$id');
Key taskMenuMoveKey(String id) => Key('ptask-menu-move-$id');
Key taskMenuDeleteKey(String id) => Key('ptask-menu-delete-$id');
Key taskMenuEditKey(String id) => Key('ptask-menu-edit-$id');
Key taskNoteIconKey(String id) => Key('ptask-note-$id');
Key taskMenuNoteKey(String id) => Key('ptask-menu-note-$id');
Key noteRowKey(String id) => Key('pnote-$id');
Key noteMenuKey(String id) => Key('pnote-menu-$id');
Key noteMenuDeleteKey(String id) => Key('pnote-menu-delete-$id');
Key noteMenuEditKey(String id) => Key('pnote-menu-edit-$id');
Key addLineKey(String? branchId) => Key('padd-line-${branchId ?? 'root'}');
Key addKindKey(String kind) => Key('padd-kind-$kind');
Key moveOptionKey(String? branchId) => Key('move-option-${branchId ?? 'root'}');

/// The local calendar day of today, from [now].
DateTime projectToday(DateTime now) => DateTime(now.year, now.month, now.day);

/// «الموعد 12 ديسمبر» or «متأخر · 12 ديسمبر» for a project's deadline.
({String text, bool overdue})? projectDeadlineLabel(
  Project project,
  ProjectsStrings l10n, {
  required DateTime today,
  required bool finished,
}) {
  final deadline = project.deadline;
  if (deadline == null) return null;
  final day = ProjectDates.deadlineDay(
    deadline,
    project.deadlineUtcOffsetMinutes,
  );
  final late = !finished && day.isBefore(today);
  final text = l10n.formatDay(day);
  return (
    text: late ? l10n.cardOverdue(text) : l10n.cardDeadline(text),
    overdue: late,
  );
}

/// A small status chip: the deadline, «مكتمل», «خريطة».
class ProjectChip extends StatelessWidget {
  const ProjectChip({
    super.key,
    required this.label,
    this.tone = AppPillTone.neutral,
    this.icon,
  });

  final String label;
  final AppPillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => AppPill(
    label: label,
    tone: tone,
    icon: icon,
    textRole: AppTextRole.captionStrong,
    minHeight: 24,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
  );
}

/// The one progress display of a project: a ring with the percentage.
class ProjectRing extends StatelessWidget {
  const ProjectRing({super.key, required this.count, this.semantics});

  final ProjectCount count;
  final String? semantics;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final percent = (count.fraction * 100).round();
    return Semantics(
      label: semantics,
      excludeSemantics: semantics != null,
      child: SizedBox(
        width: 52,
        height: 52,
        child: AppProgressRing(
          progress: count.fraction,
          strokeWidth: 6,
          size: 52,
          strokeCap: StrokeCap.round,
          child: Center(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '$percent%',
                style: AppTypography.role(
                  AppTextRole.captionStrong,
                  colors.accentText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The chevron that turns when a branch opens.
class ProjectArrow extends StatelessWidget {
  const ProjectArrow({super.key, required this.open, required this.duration});

  final bool open;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AnimatedRotation(
      turns: open ? 0.5 : 0,
      duration: duration,
      curve: Curves.easeOutCubic,
      child: Icon(
        AppIcons.expand,
        size: AppSizes.icon,
        color: colors.textSecondary,
      ),
    );
  }
}
