import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_priority_palette.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
import 'package:namma_project/app/widgets/app_progress_ring.dart';

import '../../domain/overview_models.dart';
import '../overview_strings.dart';

const Key kOverviewBriefCardKey = Key('overview_brief_card');
const Key kOverviewTodaySectionKey = Key('overview_today_section');
const Key kOverviewNumbersSectionKey = Key('overview_numbers_section');
const Key kOverviewAchievementsSectionKey = Key(
  'overview_achievements_section',
);
const Key kOverviewProjectsSectionKey = Key('overview_projects_section');
const Key kOverviewFocusCardKey = Key('overview_focus_card');
const Key kOverviewTasksCardKey = Key('overview_tasks_card');
const Key kOverviewHabitsCardKey = Key('overview_habits_card');
const Key kOverviewXpCardKey = Key('overview_xp_card');
const Key kOverviewAllProjectsKey = Key('overview_all_projects');
const Key kOverviewQuietCardKey = Key('overview_quiet_card');

Key overviewGroupKey(OverviewTodayGroupKind kind) =>
    Key('overview_group_${kind.name}');
Key overviewMoreKey(OverviewTodayGroupKind kind) =>
    Key('overview_more_${kind.name}');
Key overviewRowKey(String id) => Key('overview_row_$id');
Key overviewProjectKey(String id) => Key('overview_project_$id');
Key overviewBarKey(OverviewNumberCardKind kind, int index) =>
    Key('overview_bar_${kind.name}_$index');

/// Direction A brief card: date, greeting, rule-based brief sentence(s), and
/// today's progress ring (`done` of `total`).
class OverviewBriefCard extends StatelessWidget {
  const OverviewBriefCard({
    super.key,
    required this.strings,
    required this.brief,
    required this.animatedProgress,
    required this.animatedPercent,
  });

  final OverviewStrings strings;
  final OverviewBrief brief;
  final double animatedProgress;
  final int animatedPercent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final greeting = brief.isEvening
        ? strings.greetingEvening
        : strings.greetingMorning;
    final scaled = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return AppCard(
      key: kOverviewBriefCardKey,
      padding: const EdgeInsets.all(AppSizes.overviewBriefPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < AppLayout.overviewCompactWidth ||
              (scaled &&
                  constraints.maxWidth < AppLayout.overviewScaledCompactWidth);
          final textBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.dateLine(brief.today),
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s1 / 2),
              Semantics(
                header: true,
                child: Text(
                  greeting,
                  style: AppTypography.role(
                    AppTextRole.heading,
                    colors.textPrimary,
                  ).copyWith(fontSize: AppSizes.overviewBriefGreetingSize),
                ),
              ),
              const SizedBox(height: AppSpacing.s2 - AppSpacing.s1 / 2),
              Text(
                strings.briefText(brief),
                style: AppTypography.role(AppTextRole.body, colors.textPrimary)
                    .copyWith(
                      fontSize: AppSizes.overviewBriefTextSize,
                      fontWeight: FontWeight.w500,
                      height: 1.65,
                    ),
              ),
            ],
          );

          if (!brief.hasProgress) return textBlock;

          final ringSize = compact
              ? AppSizes.overviewBriefRingCompact
              : AppSizes.overviewBriefRing;
          final pctStyle =
              AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ).copyWith(
                fontSize: compact
                    ? AppSizes.overviewBriefPercentCompactSize
                    : AppSizes.overviewBriefPercentSize,
                fontFeatures: const [FontFeature.tabularFigures()],
              );
          final ring = AppProgressRing(
            progress: animatedProgress,
            strokeWidth: AppSizes.overviewBriefRingStroke,
            size: ringSize,
            strokeCap: StrokeCap.round,
            child: Center(
              child: Text(
                '$animatedPercent%',
                textDirection: TextDirection.ltr,
                style: pctStyle,
              ),
            ),
          );
          final fraction = Text(
            strings.progressFraction(brief.doneToday, brief.totalDueToday),
            style: AppTypography.role(
              AppTextRole.caption,
              colors.textSecondary,
            ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          );
          final ringBlock = Semantics(
            image: true,
            excludeSemantics: true,
            label: strings.progressSemantics(
              brief.doneToday,
              brief.totalDueToday,
              brief.progressPercent,
            ),
            child: compact
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ring,
                      const SizedBox(width: AppSpacing.s3),
                      Flexible(child: fraction),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ring,
                      const SizedBox(height: AppSpacing.s1),
                      fraction,
                    ],
                  ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                textBlock,
                const SizedBox(height: AppSpacing.s4),
                ringBlock,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: textBlock),
              const SizedBox(width: AppSpacing.s4),
              ringBlock,
            ],
          );
        },
      ),
    );
  }
}

/// Section header («ما عليك اليوم», «أرقامك», «إنجازاتك هذا الأسبوع», etc.).
class OverviewSectionHeading extends StatelessWidget {
  const OverviewSectionHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1 / 2),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: AppTypography.role(AppTextRole.heading, colors.textPrimary)
              .copyWith(
                fontSize: AppSizes.overviewSectionHeadingSize,
                height: 1.3,
              ),
        ),
      ),
    );
  }
}

/// One group in «ما عليك اليوم» with up to 5 read-only rows and optional «و N أخرى».
class OverviewTodayGroupBlock extends StatelessWidget {
  const OverviewTodayGroupBlock({
    super.key,
    required this.strings,
    required this.today,
    required this.group,
    required this.onTapRow,
    required this.onTapMore,
    this.leavingRows = const [],
    this.returnAnimation,
  });

  final OverviewStrings strings;
  final DateTime today;
  final OverviewTodayGroup group;
  final ValueChanged<OverviewTodayRow> onTapRow;
  final VoidCallback onTapMore;
  final List<OverviewTodayRow> leavingRows;
  final Animation<double>? returnAnimation;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLate = group.kind == OverviewTodayGroupKind.late;
    final totalCount = group.totalCount;
    final reduced = AppMotion.reduced(context);

    final children = <Widget>[];
    void addDividerIfNeeded() {
      if (children.isNotEmpty) {
        children.add(Divider(height: 1, thickness: 1, color: colors.border));
      }
    }

    for (final row in group.rows) {
      addDividerIfNeeded();
      children.add(
        _TodayRowTile(
          key: overviewRowKey(row.id),
          strings: strings,
          today: today,
          row: row,
          onTap: () => onTapRow(row),
        ),
      );
    }

    final anim = returnAnimation;
    if (leavingRows.isNotEmpty && anim != null) {
      for (final leaving in leavingRows) {
        addDividerIfNeeded();
        children.add(
          _LeavingRow(
            animation: anim,
            reduced: reduced,
            child: _TodayRowTile(
              strings: strings,
              today: today,
              row: leaving,
              onTap: () {},
            ),
          ),
        );
      }
    }

    if (group.hasMore) {
      addDividerIfNeeded();
      children.add(
        _MoreRowTile(
          key: overviewMoreKey(group.kind),
          label: strings.moreRows(group.overflowCount),
          semanticsLabel: strings.moreRowsSemantics(group.overflowCount),
          onTap: onTapMore,
        ),
      );
    }

    return Column(
      key: overviewGroupKey(group.kind),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1 / 2),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  strings.groupTitle(group.kind),
                  style: AppTypography.role(
                    AppTextRole.labelStrong,
                    isLate ? colors.warningText : colors.textPrimary,
                  ).copyWith(fontSize: AppSizes.overviewGroupTitleSize),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s2,
                  vertical: AppSpacing.s1 / 2,
                ),
                decoration: BoxDecoration(
                  color: isLate
                      ? colors.warningSoft
                      : colors.textPrimary.withValues(
                          alpha: AppSizes.overviewCountBadgeAlpha,
                        ),
                  borderRadius: AppRadii.fullAll,
                ),
                child: Text(
                  '$totalCount',
                  style:
                      AppTypography.role(
                        AppTextRole.captionStrong,
                        isLate ? colors.warningText : colors.textSecondary,
                      ).copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        AppCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: AppRadii.lgAll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

class _LeavingRow extends StatelessWidget {
  const _LeavingRow({
    required this.animation,
    required this.reduced,
    required this.child,
  });

  final Animation<double> animation;
  final bool reduced;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dir = Directionality.of(context);
    final sign = dir == TextDirection.rtl ? -1.0 : 1.0;
    final totalMs = AppMotion.overviewReturnTotal.inMilliseconds;
    final fadeEnd = AppMotion.overviewReturnRowFade.inMilliseconds / totalMs;
    final collapseEnd =
        (AppMotion.overviewReturnRowFade + AppMotion.overviewReturnCollapse)
            .inMilliseconds /
        totalMs;
    final reducedEnd = AppMotion.overviewReducedFade.inMilliseconds / totalMs;

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, inner) {
        if (reduced) {
          final t = Curves.linear.transform(
            (animation.value / reducedEnd).clamp(0.0, 1.0),
          );
          if (animation.value >= reducedEnd) return const SizedBox.shrink();
          return Opacity(opacity: 1 - t, child: inner);
        }
        final fadeT = AppMotion.accelerate.transform(
          (animation.value / fadeEnd).clamp(0.0, 1.0),
        );
        final collapseT = AppMotion.standard.transform(
          ((animation.value - fadeEnd) / (collapseEnd - fadeEnd)).clamp(
            0.0,
            1.0,
          ),
        );
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.topStart,
            heightFactor: 1 - collapseT,
            child: Opacity(
              opacity: 1 - fadeT,
              child: Transform.translate(
                offset: Offset(
                  sign * AppMotion.overviewReturnRowSlide * fadeT,
                  0,
                ),
                child: inner,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TodayRowTile extends StatelessWidget {
  const _TodayRowTile({
    super.key,
    required this.strings,
    required this.today,
    required this.row,
    required this.onTap,
  });

  final OverviewStrings strings;
  final DateTime today;
  final OverviewTodayRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final Widget mark;
    final List<({String text, Color color, bool bold, bool ltr, bool wrapOne})>
    metas = [];
    String? prioritySemantics;

    switch (row) {
      case final OverviewTaskRow taskRow:
        if (taskRow.isDeadlineOnly) {
          mark = _IconMarkTile(
            fill: colors.accentSoft,
            icon: AppIcons.time,
            iconColor: colors.accentText,
          );
        } else {
          final (tone, icon) = _priorityLook(colors, taskRow.priority);
          mark = _IconMarkTile(
            fill: tone.color.withValues(
              alpha: AppSizes.overviewPriorityFillAlpha,
            ),
            icon: icon,
            iconColor: tone.color,
          );
          prioritySemantics = strings.priorityName(taskRow.priority);
        }
        if (taskRow.scheduledMinuteOfDay != null) {
          metas.add((
            text: strings.time(taskRow.scheduledMinuteOfDay!),
            color: colors.textPrimary,
            bold: true,
            ltr: true,
            wrapOne: false,
          ));
        }
        if (taskRow.daysLate != null) {
          metas.add((
            text: strings.lateDaysMeta(taskRow.daysLate!),
            color: colors.warningText,
            bold: true,
            ltr: false,
            wrapOne: false,
          ));
        }
        if (taskRow.isDeadlineOnly && taskRow.daysUntilDeadline != null) {
          metas.add((
            text: strings.deadlineInDaysMeta(taskRow.daysUntilDeadline!),
            color: colors.accentText,
            bold: false,
            ltr: false,
            wrapOne: false,
          ));
        } else if (taskRow.deadlineLocal != null) {
          metas.add((
            text: strings.taskDeadlineMeta(taskRow.deadlineLocal!, today),
            color: colors.accentText,
            bold: false,
            ltr: false,
            wrapOne: false,
          ));
        }
        if (taskRow.projectName != null && taskRow.projectName!.isNotEmpty) {
          metas.add((
            text: taskRow.projectName!,
            color: colors.textSecondary,
            bold: false,
            ltr: false,
            wrapOne: true,
          ));
        }
      case final OverviewHabitRow habitRow:
        final share = math.max(
          AppSizes.overviewHabitMarkMinShare,
          habitRow.target <= 0
              ? 0.0
              : (habitRow.count / habitRow.target).clamp(0.0, 1.0),
        );
        mark = _HabitLevelMarkTile(share: share);
        final status = habitRow.target <= 1
            ? strings.habitNotLoggedYet
            : strings.habitCounterMeta(habitRow.count, habitRow.target);
        metas.add((
          text: status,
          color: colors.textSecondary,
          bold: false,
          ltr: false,
          wrapOne: false,
        ));
    }

    final semanticParts = <String>[
      row.title,
      for (final m in metas) m.text,
      ?prioritySemantics,
    ];

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticParts.join(', '),
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          hoverColor: colors.surfaceSecondary,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.overviewRowMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.overviewRowPaddingH,
                vertical: AppSizes.overviewRowPaddingV,
              ),
              child: Row(
                children: [
                  mark,
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          row.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textDirection: AppTypography.directionFor(
                            row.title,
                            Directionality.of(context),
                          ),
                          style: AppTypography.role(
                            AppTextRole.bodyStrong,
                            colors.textPrimary,
                          ).copyWith(fontWeight: FontWeight.w600, height: 1.35),
                        ),
                        if (metas.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s1 / 2),
                          Wrap(
                            spacing: AppSpacing.s3 - AppSpacing.s1 / 2,
                            runSpacing: AppSpacing.s1 / 2,
                            children: [
                              for (final meta in metas)
                                Text(
                                  meta.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textDirection: meta.ltr
                                      ? TextDirection.ltr
                                      : meta.wrapOne
                                      ? AppTypography.directionFor(
                                          meta.text,
                                          Directionality.of(context),
                                        )
                                      : null,
                                  style:
                                      AppTypography.role(
                                        meta.bold
                                            ? AppTextRole.captionStrong
                                            : AppTextRole.caption,
                                        meta.color,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Icon(
                    AppIcons.chevronForward,
                    size: AppSizes.overviewMarkIcon,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreRowTile extends StatelessWidget {
  const _MoreRowTile({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticsLabel,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          hoverColor: colors.surfaceSecondary,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.overviewMoreMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.overviewRowPaddingH,
                vertical: AppSpacing.s2,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppTypography.role(
                        AppTextRole.labelStrong,
                        colors.accentText,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Icon(
                    AppIcons.chevronForward,
                    size: AppSizes.overviewMarkIcon,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconMarkTile extends StatelessWidget {
  const _IconMarkTile({
    required this.fill,
    required this.icon,
    required this.iconColor,
  });

  final Color fill;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.overviewMarkTile,
    height: AppSizes.overviewMarkTile,
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(AppSizes.overviewMarkRadius),
    ),
    alignment: Alignment.center,
    child: Icon(icon, size: AppSizes.overviewMarkIcon, color: iconColor),
  );
}

class _HabitLevelMarkTile extends StatelessWidget {
  const _HabitLevelMarkTile({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.overviewMarkRadius),
      child: Container(
        width: AppSizes.overviewMarkTile,
        height: AppSizes.overviewMarkTile,
        color: colors.textPrimary.withValues(
          alpha: AppSizes.overviewCountBadgeAlpha,
        ),
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: share,
          widthFactor: 1,
          child: ColoredBox(
            color: colors.primary.withValues(
              alpha: AppSizes.overviewHabitFillAlpha,
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet / all-done card under «ما عليك اليوم».
class OverviewQuietCard extends StatelessWidget {
  const OverviewQuietCard({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      key: kOverviewQuietCardKey,
      padding: const EdgeInsets.all(AppSizes.overviewBriefPadding),
      child: Text(
        text,
        style: AppTypography.role(
          AppTextRole.body,
          colors.textSecondary,
        ).copyWith(height: 1.65),
      ),
    );
  }
}

/// Dashed explanation card shown on a new user's first visit with no data.
class OverviewExplanationCard extends StatelessWidget {
  const OverviewExplanationCard({
    super.key,
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppDashedBorder(
      color: colors.borderStrong,
      radius: AppRadii.lgXl,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.overviewBriefPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppTypography.role(
                AppTextRole.bodyStrong,
                colors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.s1 + AppSpacing.s1 / 2),
            Text(
              body,
              style: AppTypography.role(
                AppTextRole.label,
                colors.textSecondary,
              ).copyWith(height: 1.65),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card in «أرقامك» (Direction A): hero value, subtitle, 7 interactive
/// daily bars, week/day readout, and calm 14-day comparison.
class OverviewNumberCardView extends StatelessWidget {
  const OverviewNumberCardView({
    super.key,
    required this.strings,
    required this.card,
    required this.cardIndex,
    required this.animatedTodayValue,
    required this.barsAnimation,
    required this.selectedBarIndex,
    required this.onSelectBar,
    this.onTapCard,
  });

  final OverviewStrings strings;
  final OverviewNumberCard card;
  final int cardIndex;
  final int animatedTodayValue;
  final Animation<double> barsAnimation;
  final int? selectedBarIndex;
  final ValueChanged<int> onSelectBar;
  final VoidCallback? onTapCard;

  Key get _cardKey => switch (card.kind) {
    OverviewNumberCardKind.tasks => kOverviewTasksCardKey,
    OverviewNumberCardKind.focus => kOverviewFocusCardKey,
    OverviewNumberCardKind.habits => kOverviewHabitsCardKey,
    OverviewNumberCardKind.xp => kOverviewXpCardKey,
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final label = strings.cardTitle(card.kind);
    final heroParts = _heroParts();
    final sub = _subtitle();
    final selectedBar =
        selectedBarIndex != null &&
            selectedBarIndex! >= 0 &&
            selectedBarIndex! < card.bars.length &&
            !card.bars[selectedBarIndex!].isGhost
        ? card.bars[selectedBarIndex!]
        : null;
    final readoutText = selectedBar == null
        ? strings.weekReadout(card.kind, card.weekSummaryValue)
        : strings.dayReadout(card.kind, selectedBar.date, selectedBar.value!);
    final deltaText = strings.cardDelta(card);

    final nonGhostVals = [
      for (final b in card.bars)
        if (b.value != null) b.value!,
    ];
    final maxVal = nonGhostVals.isEmpty
        ? 1
        : math.max(1, nonGhostVals.reduce(math.max));

    final topSection = Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s1 / 2),
          Wrap(
            spacing: AppSpacing.s1 + AppSpacing.s1 / 2,
            runSpacing: AppSpacing.s1 / 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final part in heroParts)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      part.value,
                      style:
                          AppTypography.role(
                            AppTextRole.display,
                            colors.textPrimary,
                          ).copyWith(
                            fontSize: AppSizes.overviewHeroNumberSize,
                            height: 1.1,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (part.unit.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.s1),
                      Text(
                        part.unit,
                        style: AppTypography.role(
                          AppTextRole.label,
                          colors.textSecondary,
                        ).copyWith(fontSize: AppSizes.overviewHeroUnitSize),
                      ),
                    ],
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            sub,
            style: AppTypography.role(
              AppTextRole.caption,
              colors.textSecondary,
            ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );

    final Widget headerArea = onTapCard == null
        ? topSection
        : Semantics(
            button: true,
            label:
                '$label: ${heroParts.map((e) => '${e.value} ${e.unit}'.trim()).join(' ')}. $sub',
            child: InkWell(
              onTap: onTapCard,
              borderRadius: AppRadii.smAll,
              hoverColor: colors.textPrimary.withValues(
                alpha: AppSizes.overviewBarHoverAlpha,
              ),
              child: topSection,
            ),
          );

    return AppCard(
      key: _cardKey,
      padding: const EdgeInsets.fromLTRB(
        AppSizes.overviewNumberCardPaddingH,
        AppSizes.overviewNumberCardPaddingTop,
        AppSizes.overviewNumberCardPaddingH,
        AppSizes.overviewNumberCardPaddingBottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          headerArea,
          const SizedBox(height: AppSpacing.s2),
          Row(
            children: [
              for (var i = 0; i < card.bars.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSizes.overviewBarColumnGap),
                Expanded(
                  child: _DayBarColumn(
                    key: overviewBarKey(card.kind, i),
                    strings: strings,
                    kind: card.kind,
                    bar: card.bars[i],
                    barIndex: i,
                    cardIndex: cardIndex,
                    maxVal: maxVal,
                    selected: selectedBarIndex == i,
                    reduced: reduced,
                    barsAnimation: barsAnimation,
                    onTap: card.bars[i].isGhost ? null : () => onSelectBar(i),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.s1),
          AnimatedSwitcher(
            duration: reduced
                ? AppMotion.overviewReducedFade
                : AppMotion.overviewDaySelect,
            switchInCurve: AppMotion.standard,
            switchOutCurve: AppMotion.accelerate,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [...previousChildren, ?currentChild],
            ),
            child: Text(
              readoutText,
              key: ValueKey<String>(
                '${card.kind.name}_${selectedBarIndex ?? 'week'}_$readoutText',
              ),
              style: AppTypography.role(AppTextRole.caption, colors.textPrimary)
                  .copyWith(
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          const SizedBox(height: AppSpacing.s1 / 2),
          Text(
            deltaText,
            style: AppTypography.role(
              AppTextRole.caption,
              colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  List<({String value, String unit})> _heroParts() {
    switch (card.kind) {
      case OverviewNumberCardKind.tasks:
      case OverviewNumberCardKind.habits:
        if (card.todayTotal == 0) return const [(value: '—', unit: '')];
        return [
          (
            value: '$animatedTodayValue',
            unit: strings.ofTotalUnit(card.todayTotal),
          ),
        ];
      case OverviewNumberCardKind.focus:
        if (card.todayValue == 0) return const [(value: '—', unit: '')];
        final h = animatedTodayValue ~/ 60;
        final m = animatedTodayValue % 60;
        return [
          if (h > 0) (value: '$h', unit: strings.hoursShort),
          if (m > 0 || h == 0) (value: '$m', unit: strings.minutesShort),
        ];
      case OverviewNumberCardKind.xp:
        if (card.todayValue == 0) return const [(value: '—', unit: '')];
        return [(value: '$animatedTodayValue', unit: strings.xpUnit)];
    }
  }

  String _subtitle() {
    switch (card.kind) {
      case OverviewNumberCardKind.tasks:
        return card.todayTotal > 0
            ? strings.tasksTodaySub
            : strings.tasksNoneTodaySub;
      case OverviewNumberCardKind.focus:
        return card.todayTotal > 0
            ? strings.focusSessionsSub(card.todayTotal)
            : strings.focusNoneTodaySub;
      case OverviewNumberCardKind.habits:
        final base = card.todayTotal > 0
            ? strings.habitsCommitmentSub(card.todayCommitmentPercent)
            : strings.habitsNoneTodaySub;
        if (card.longestStreak > 0) {
          return '$base · ${strings.longestStreakLabel(card.longestStreak)}';
        }
        return base;
      case OverviewNumberCardKind.xp:
        return card.todayValue > 0
            ? strings.xpTodaySub
            : strings.xpNoneTodaySub;
    }
  }
}

class _DayBarColumn extends StatelessWidget {
  const _DayBarColumn({
    super.key,
    required this.strings,
    required this.kind,
    required this.bar,
    required this.barIndex,
    required this.cardIndex,
    required this.maxVal,
    required this.selected,
    required this.reduced,
    required this.barsAnimation,
    this.onTap,
  });

  final OverviewStrings strings;
  final OverviewNumberCardKind kind;
  final OverviewBarPoint bar;
  final int barIndex;
  final int cardIndex;
  final int maxVal;
  final bool selected;
  final bool reduced;
  final Animation<double> barsAnimation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final totalMs =
        AppMotion.overviewBarDelayBase.inMilliseconds +
        6 * AppMotion.overviewBarDelayStep.inMilliseconds +
        3 * AppMotion.overviewBarCardDelayStep.inMilliseconds +
        AppMotion.overviewBarGrow.inMilliseconds;
    final delayMs =
        AppMotion.overviewBarDelayBase.inMilliseconds +
        barIndex * AppMotion.overviewBarDelayStep.inMilliseconds +
        cardIndex * AppMotion.overviewBarCardDelayStep.inMilliseconds;
    final start = (delayMs / totalMs).clamp(0.0, 0.99);
    final end = ((delayMs + AppMotion.overviewBarGrow.inMilliseconds) / totalMs)
        .clamp(start + 0.01, 1.0);

    final double heightPx;
    if (bar.isGhost) {
      heightPx =
          AppSizes.overviewBarTrackHeight * AppSizes.overviewBarGhostShare;
    } else if (bar.value == 0) {
      heightPx = AppSizes.overviewBarZeroHeight;
    } else {
      final ratio = math.max(
        AppSizes.overviewBarMinFillShare,
        bar.value! / maxVal,
      );
      heightPx = AppSizes.overviewBarTrackHeight * ratio;
    }

    final Widget barVisual;
    if (bar.isGhost) {
      barVisual = AppDashedBorder(
        color: colors.textPrimary.withValues(
          alpha: AppSizes.overviewBarGhostAlpha,
        ),
        radius: AppSizes.overviewBarTopRadius,
        child: SizedBox(height: heightPx, width: double.infinity),
      );
    } else {
      final Color fill;
      final BorderRadius radius;
      if (bar.value == 0) {
        fill = colors.textPrimary.withValues(
          alpha: AppSizes.overviewBarZeroAlpha,
        );
        radius = BorderRadius.circular(AppSizes.overviewBarBottomRadius);
      } else {
        fill = bar.isToday
            ? colors.primary
            : colors.primary.withValues(alpha: AppSizes.overviewBarPastAlpha);
        radius = const BorderRadius.vertical(
          top: Radius.circular(AppSizes.overviewBarTopRadius),
          bottom: Radius.circular(AppSizes.overviewBarBottomRadius),
        );
      }
      barVisual = AnimatedContainer(
        duration: reduced ? Duration.zero : AppMotion.overviewBarChange,
        curve: AppMotion.standard,
        height: heightPx,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: selected
              ? Border.all(
                  color: colors.textPrimary,
                  width: AppSizes.overviewBarSelectedBorder,
                )
              : null,
        ),
      );
    }

    final animatedBar = AnimatedBuilder(
      animation: barsAnimation,
      child: FractionallySizedBox(
        widthFactor: AppSizes.overviewBarWidthShare,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.overviewBarMinWidth,
            maxWidth: AppSizes.overviewBarMaxWidth,
          ),
          child: barVisual,
        ),
      ),
      builder: (context, child) {
        if (reduced) {
          final fadeEnd =
              AppMotion.overviewReducedFade.inMilliseconds / totalMs;
          final t = (barsAnimation.value / fadeEnd).clamp(0.0, 1.0);
          return Opacity(opacity: t, child: child);
        }
        final t = AppMotion.standard.transform(
          ((barsAnimation.value - start) / (end - start)).clamp(0.0, 1.0),
        );
        return Transform.scale(
          scaleY: t,
          alignment: Alignment.bottomCenter,
          child: child,
        );
      },
    );

    final columnContent = AnimatedContainer(
      duration: reduced ? Duration.zero : AppMotion.overviewDaySelect,
      curve: AppMotion.standard,
      constraints: const BoxConstraints(
        minHeight: AppSizes.overviewBarColumnMinHeight,
      ),
      padding: const EdgeInsets.only(top: AppSpacing.s1 / 2),
      decoration: BoxDecoration(
        color: selected
            ? colors.primary.withValues(
                alpha: AppSizes.overviewBarSelectedBgAlpha,
              )
            : null,
        borderRadius: AppRadii.smAll,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: AppSizes.overviewBarTrackHeight,
            width: double.infinity,
            child: Align(alignment: Alignment.bottomCenter, child: animatedBar),
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            strings.shortWeekday(bar.date.weekday),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style:
                AppTypography.role(
                  AppTextRole.caption,
                  bar.isToday ? colors.textPrimary : colors.textSecondary,
                ).copyWith(
                  fontSize: AppSizes.overviewWeekdayLabelSize,
                  fontWeight: bar.isToday ? FontWeight.w700 : FontWeight.w500,
                  height: 1.2,
                ),
          ),
          const SizedBox(height: AppSpacing.s1 / 2),
          Container(
            width: AppSizes.overviewBarTodayDot,
            height: AppSizes.overviewBarTodayDot,
            decoration: BoxDecoration(
              color: bar.isToday ? colors.primary : colors.clear,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: !bar.isGhost,
      selected: selected,
      excludeSemantics: true,
      label: strings.barSemantics(
        kind: kind,
        date: bar.date,
        isToday: bar.isToday,
        value: bar.value,
      ),
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.smAll,
          hoverColor: colors.textPrimary.withValues(
            alpha: AppSizes.overviewBarHoverAlpha,
          ),
          child: columnContent,
        ),
      ),
    );
  }
}

/// «إنجازاتك هذا الأسبوع»: only lines that are true.
class OverviewAchievementsCard extends StatelessWidget {
  const OverviewAchievementsCard({
    super.key,
    required this.strings,
    required this.achievements,
  });

  final OverviewStrings strings;
  final List<OverviewAchievement> achievements;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s1 + AppSpacing.s1 / 2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < achievements.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.border),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSizes.overviewRowPaddingV,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AppSizes.overviewAchievementTile,
                    height: AppSizes.overviewAchievementTile,
                    margin: const EdgeInsets.only(top: AppSpacing.s1 / 2),
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: BorderRadius.circular(
                        AppSizes.overviewAchievementRadius,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      AppIcons.sparkle,
                      size: AppSizes.overviewMarkIcon,
                      color: colors.accentText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3 - AppSpacing.s1 / 2),
                  Expanded(
                    child: Text(
                      strings.achievementText(achievements[i]),
                      style: AppTypography.role(
                        AppTextRole.label,
                        colors.textPrimary,
                      ).copyWith(height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// «مشاريع قيد التنفيذ»: up to 3 open projects plus «كل المشاريع».
class OverviewProjectsCard extends StatelessWidget {
  const OverviewProjectsCard({
    super.key,
    required this.strings,
    required this.projects,
    required this.onOpenProject,
    required this.onOpenAllProjects,
  });

  final OverviewStrings strings;
  final List<OverviewProjectItem> projects;
  final ValueChanged<String> onOpenProject;
  final VoidCallback onOpenAllProjects;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: AppRadii.lgAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < projects.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: colors.border),
              _ProjectRowTile(
                key: overviewProjectKey(projects[i].id),
                strings: strings,
                project: projects[i],
                onTap: () => onOpenProject(projects[i].id),
              ),
            ],
            Divider(height: 1, thickness: 1, color: colors.border),
            _MoreRowTile(
              key: kOverviewAllProjectsKey,
              label: strings.allProjects,
              semanticsLabel: strings.allProjects,
              onTap: onOpenAllProjects,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectRowTile extends StatelessWidget {
  const _ProjectRowTile({
    super.key,
    required this.strings,
    required this.project,
    required this.onTap,
  });

  final OverviewStrings strings;
  final OverviewProjectItem project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final fractionText = strings.progressFraction(
      project.doneTasks,
      project.totalTasks,
    );
    final nextText = project.nextOpenTaskTitle == null
        ? null
        : strings.projectNextTask(project.nextOpenTaskTitle!);
    final dateText =
        project.nearestDate == null || project.daysUntilNearestDate == null
        ? null
        : strings.projectNearestDate(
            project.nearestDate!,
            project.daysUntilNearestDate!,
          );

    final semanticParts = <String>[
      project.name,
      fractionText,
      ?nextText,
      ?dateText,
    ];

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: semanticParts.join(', '),
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          hoverColor: colors.surfaceSecondary,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.overviewRowMinHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.overviewRowPaddingH,
                vertical: AppSizes.overviewRowPaddingV,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                project.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textDirection: AppTypography.directionFor(
                                  project.name,
                                  Directionality.of(context),
                                ),
                                style:
                                    AppTypography.role(
                                      AppTextRole.bodyStrong,
                                      colors.textPrimary,
                                    ).copyWith(
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s2),
                            Text(
                              fractionText,
                              style:
                                  AppTypography.role(
                                    AppTextRole.caption,
                                    colors.textSecondary,
                                  ).copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s1),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSizes.overviewProjectBarHeight / 2,
                          ),
                          child: Container(
                            height: AppSizes.overviewProjectBarHeight,
                            color: colors.textPrimary.withValues(
                              alpha: AppSizes.overviewTrackAlpha,
                            ),
                            alignment: AlignmentDirectional.centerStart,
                            child: FractionallySizedBox(
                              widthFactor: project.fraction.clamp(0.0, 1.0),
                              heightFactor: 1,
                              child: ColoredBox(color: colors.primary),
                            ),
                          ),
                        ),
                        if (nextText != null || dateText != null) ...[
                          const SizedBox(height: AppSpacing.s1),
                          Wrap(
                            spacing: AppSpacing.s3 - AppSpacing.s1 / 2,
                            runSpacing: AppSpacing.s1 / 2,
                            children: [
                              if (nextText != null)
                                Text(
                                  nextText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.role(
                                    AppTextRole.caption,
                                    colors.textSecondary,
                                  ),
                                ),
                              if (dateText != null)
                                Text(
                                  dateText,
                                  style:
                                      AppTypography.role(
                                        AppTextRole.caption,
                                        colors.accentText,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Icon(
                    AppIcons.chevronForward,
                    size: AppSizes.overviewMarkIcon,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

(AppPriorityTone, IconData) _priorityLook(
  AppColors colors,
  OverviewPriority priority,
) => switch (priority) {
  OverviewPriority.doFirst => (
    colors.priority(AppPriority.doFirst),
    AppIcons.priorityDo,
  ),
  OverviewPriority.schedule => (
    colors.priority(AppPriority.schedule),
    AppIcons.prioritySchedule,
  ),
  OverviewPriority.delegate => (
    colors.priority(AppPriority.delegate),
    AppIcons.priorityDelegate,
  ),
  OverviewPriority.eliminate => (
    colors.priority(AppPriority.eliminate),
    AppIcons.priorityEliminate,
  ),
};
