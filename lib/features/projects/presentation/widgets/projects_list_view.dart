import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_ink_surface.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_state.dart';
import 'package:namma_project/features/projects/presentation/projects_strings.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_parts.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_sheets.dart';

export 'project_parts.dart'
    show
        kProjectsListKey,
        kProjectsNewKey,
        kProjectsEmptyKey,
        kProjectsErrorKey,
        kProjectsRetryKey,
        kProjectsSkeletonKey,
        kProjectsFinishedHeadingKey,
        projectCardKey;

/// The «مشاريع» side of the Tasks tab: a card per project with one progress
/// ring, its count and deadline; finished projects under their own heading; an
/// empty state with «مشروع جديد»; a skeleton while loading and an error with
/// retry. It draws no frame of its own, so the tab can embed it.
///
/// Wiring: [cubit] is the list's cubit and [accountId] the signed-in account
/// (it calls `cubit.load`). [onOpenProject] runs when a card is tapped (the
/// card's key is `projectCardKey(project.id)`, for the card-to-page
/// transition). [onCreated] runs after «مشروع جديد» saved a project. The tab's
/// own add button opens the same sheet with [showNewProjectSheet].
class ProjectsListView extends StatefulWidget {
  const ProjectsListView({
    super.key,
    required this.cubit,
    required this.accountId,
    required this.stringsResolver,
    required this.onOpenProject,
    this.onOpenProjectFrom,
    this.onCreated,
    this.now,
    this.scrollController,
  });

  final ProjectsCubit cubit;
  final String accountId;
  final ProjectsStringsResolver stringsResolver;
  final ValueChanged<Project> onOpenProject;

  /// Runs instead of [onOpenProject] when set: the tapped project and the
  /// card's rectangle on screen, for the card-to-page motion.
  final void Function(Project project, Rect card)? onOpenProjectFrom;
  final ValueChanged<Project>? onCreated;

  /// The clock for «متأخر»; the device clock when null.
  final DateTime Function()? now;
  final ScrollController? scrollController;

  @override
  State<ProjectsListView> createState() => _ProjectsListViewState();
}

class _ProjectsListViewState extends State<ProjectsListView> {
  bool _showFinished = true;

  @override
  void initState() {
    super.initState();
    widget.cubit.load(widget.accountId);
  }

  @override
  void didUpdateWidget(ProjectsListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId ||
        oldWidget.cubit != widget.cubit) {
      widget.cubit.load(widget.accountId);
    }
  }

  void _create() => showNewProjectSheet(
    context,
    cubit: widget.cubit,
    stringsResolver: widget.stringsResolver,
    onCreated: widget.onCreated,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = widget.stringsResolver(context);
    return BlocBuilder<ProjectsCubit, ProjectsState>(
      bloc: widget.cubit,
      builder: (context, state) => switch (state) {
        ProjectsInitial() || ProjectsLoading() => _Frame(
          controller: widget.scrollController,
          children: [_Skeleton(label: l10n.listLoading)],
        ),
        ProjectsFailure() => _Frame(
          controller: widget.scrollController,
          children: [
            KeyedSubtree(
              key: kProjectsErrorKey,
              child: AppStatusView.error(
                title: l10n.listFailure,
                message: l10n.listFailureBody,
                actionLabel: l10n.retry,
                onAction: widget.cubit.retry,
              ),
            ),
          ],
        ),
        ProjectsReady(isEmpty: true) => _Frame(
          controller: widget.scrollController,
          children: [
            KeyedSubtree(
              key: kProjectsEmptyKey,
              child: AppEmptyCard(
                icon: AppIcons.project,
                title: l10n.listEmptyTitle,
                body: l10n.listEmptyBody,
                actionLabel: l10n.listNew,
                actionIcon: AppIcons.add,
                actionKey: kProjectsNewKey,
                onAction: _create,
                motif: true,
              ),
            ),
          ],
        ),
        final ProjectsReady ready => _ready(context, l10n, ready),
      },
    );
  }

  Widget _ready(BuildContext context, ProjectsStrings l10n, ProjectsReady r) {
    final today = projectToday((widget.now ?? DateTime.now)());
    Widget card(ProjectSummary summary) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: _ProjectCard(
        key: projectCardKey(summary.project.id),
        summary: summary,
        l10n: l10n,
        today: today,
        onTap: (card) {
          final from = widget.onOpenProjectFrom;
          if (from == null) {
            widget.onOpenProject(summary.project);
          } else {
            from(summary.project, card);
          }
        },
      ),
    );
    return _Frame(
      controller: widget.scrollController,
      children: [
        _Heading(
          title: l10n.listTitle,
          trailing: l10n.listActiveCount(r.active.length),
        ),
        for (final summary in r.active) card(summary),
        if (r.finished.isNotEmpty) ...[
          _Heading(
            key: kProjectsFinishedHeadingKey,
            title: l10n.listFinishedHeading,
            trailing: '${r.finished.length}',
            open: _showFinished,
            onTap: () => setState(() => _showFinished = !_showFinished),
          ),
          if (_showFinished) ...[
            for (final summary in r.finished) card(summary),
          ],
        ],
      ],
    );
  }
}

/// The list's column: centered, capped at the page width, with page padding.
class _Frame extends StatelessWidget {
  const _Frame({required this.children, this.controller});

  final List<Widget> children;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = AppLayout.pagePaddingFor(width);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: AppLayout.columnMaxWidth + side * 2,
        ),
        child: ListView(
          key: kProjectsListKey,
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            side,
            AppSpacing.s2,
            side,
            AppSpacing.s8,
          ),
          children: children,
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({
    super.key,
    required this.title,
    required this.trailing,
    this.open,
    this.onTap,
  });

  final String title;
  final String trailing;
  final bool? open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s1,
        vertical: AppSpacing.s2,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget - 16),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.textPrimary,
                  ),
                ),
              ),
            ),
            Text(
              trailing,
              style: AppTypography.role(AppTextRole.caption, colors.textMuted),
            ),
            if (open != null) ...[
              const SizedBox(width: AppSpacing.s1),
              AnimatedRotation(
                turns: open! ? 0 : -0.25,
                duration: const Duration(milliseconds: 160),
                child: Icon(
                  AppIcons.expand,
                  size: AppSizes.iconMd,
                  color: colors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.mdAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
        child: Center(child: row),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    super.key,
    required this.summary,
    required this.l10n,
    required this.today,
    required this.onTap,
  });

  final ProjectSummary summary;
  final ProjectsStrings l10n;
  final DateTime today;

  /// Called with the card's rectangle on screen.
  final ValueChanged<Rect> onTap;

  void _tapped(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    onTap(
      box == null || !box.hasSize
          ? Rect.zero
          : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final project = summary.project;
    final count = summary.count;
    final deadline = projectDeadlineLabel(
      project,
      l10n,
      today: today,
      finished: summary.finished,
    );
    return Semantics(
      container: true,
      button: true,
      label: l10n.cardSemantics(project.name, count.done, count.total),
      excludeSemantics: true,
      onTap: () => _tapped(context),
      child: AppInkSurface(
        onTap: () => _tapped(context),
        color: summary.finished ? colors.accentSoft : colors.surface,
        borderColor: summary.finished ? colors.primary : colors.border,
        padding: const EdgeInsets.all(AppSpacing.s4),
        child: Row(
          children: [
            ProjectRing(count: count),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    textDirection: AppTypography.directionFor(
                      project.name,
                      Directionality.of(context),
                    ),
                    style: AppTypography.role(
                      AppTextRole.bodyStrong,
                      colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s1),
                  Wrap(
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        count.total == 0
                            ? l10n.cardNoTasks
                            : l10n.cardProgress(count.done, count.total),
                        style: AppTypography.role(
                          AppTextRole.captionStrong,
                          colors.textSecondary,
                        ),
                      ),
                      if (deadline != null)
                        ProjectChip(
                          label: deadline.text,
                          tone: deadline.overdue
                              ? AppPillTone.warning
                              : AppPillTone.neutral,
                          icon: AppIcons.deadline,
                        ),
                      if (summary.finished)
                        ProjectChip(
                          label: l10n.cardFinished,
                          tone: AppPillTone.accent,
                          icon: AppIcons.check,
                        ),
                      if (project.linkedMapId != null)
                        ProjectChip(
                          label: l10n.cardLinked,
                          icon: AppIcons.mindMaps,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Icon(
              AppIcons.chevronForward,
              size: AppSizes.iconMd,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      key: kProjectsSkeletonKey,
      label: label,
      liveRegion: true,
      container: true,
      excludeSemantics: true,
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              height: 84,
              margin: const EdgeInsets.only(bottom: AppSpacing.s3),
              padding: const EdgeInsets.all(AppSpacing.s4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: AppRadii.lgAll,
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: colors.skeleton,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: AppSizes.skeletonLine,
                          width: 160,
                          decoration: BoxDecoration(
                            color: colors.skeleton,
                            borderRadius: AppRadii.smAll,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s2),
                        Container(
                          height: AppSizes.skeletonTag,
                          width: 96,
                          decoration: BoxDecoration(
                            color: colors.skeleton,
                            borderRadius: AppRadii.smAll,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
