import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_card_link.dart';
import 'package:namma_project/app/widgets/app_check_mark.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_linear_progress.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';
import 'package:namma_project/features/habits/presentation/widgets/habit_row.dart';

import '../../domain/overview_models.dart';
import '../overview_strings.dart';

const Key kOverviewTasksCardKey = Key('overview_tasks_card');
const Key kOverviewAllTasksKey = Key('overview_all_tasks');
const Key kOverviewNoOpenKey = Key('overview_no_open');
const Key kOverviewHabitsCardKey = Key('overview_habits_card');
const Key kOverviewOpenHabitsKey = Key('overview_open_habits');
const Key kOverviewMapCardKey = Key('overview_map_card');
const Key kOverviewFocusCardKey = Key('overview_focus_card');
const Key kOverviewAllMapsKey = Key('overview_all_maps');
const Key kOverviewOpenFocusKey = Key('overview_open_focus');
const Key kOverviewIntroCardKey = Key('overview_intro_card');

/// The most task rows the card shows.
const int kOverviewTaskRows = 3;

/// The most habit rows the card shows.
const int kOverviewHabitRows = 3;

/// A card's heading with an action at its end.
class _CardHeading extends StatelessWidget {
  const _CardHeading({required this.title, required this.action});

  final String title;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.s4,
        end: AppSpacing.s2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: AppTypography.role(
                  AppTextRole.heading,
                  colors.textPrimary,
                ),
              ),
            ),
          ),
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: action,
            ),
          ),
        ],
      ),
    );
  }
}

/// «مهام اليوم»: the next open tasks of today, each checked off in place.
class OverviewTasksCard extends StatelessWidget {
  const OverviewTasksCard({
    super.key,
    required this.strings,
    required this.tasks,
    required this.onToggle,
    required this.onOpenTasks,
  });

  final OverviewStrings strings;

  /// The rows to show: open tasks, and ones just checked that have not yet
  /// moved away.
  final List<OverviewTask> tasks;
  final ValueChanged<OverviewTask> onToggle;
  final VoidCallback onOpenTasks;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: kOverviewTasksCardKey,
      elevated: true,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeading(
            title: strings.todayTitle,
            action: AppCardLink(
              key: kOverviewAllTasksKey,
              label: strings.allTasks,
              onPressed: onOpenTasks,
            ),
          ),
          if (tasks.isEmpty)
            _NoOpenTasks(text: strings.noOpenTasks)
          else
            for (final task in tasks)
              _TaskRow(
                strings: strings,
                task: task,
                onToggle: onToggle,
                onOpen: onOpenTasks,
              ),
        ],
      ),
    );
  }
}

class _NoOpenTasks extends StatelessWidget {
  const _NoOpenTasks({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      key: kOverviewNoOpenKey,
      constraints: const BoxConstraints(minHeight: AppSizes.listRow),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: AppSizes.iconLg,
            height: AppSizes.iconLg,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              AppIcons.check,
              size: AppSizes.markIcon,
              color: colors.onAccentStrong,
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Text(
              text,
              style: AppTypography.role(AppTextRole.body, colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.strings,
    required this.task,
    required this.onToggle,
    required this.onOpen,
  });

  final OverviewStrings strings;
  final OverviewTask task;
  final ValueChanged<OverviewTask> onToggle;

  /// Tapping the row (not the check) opens the Tasks tab.
  final VoidCallback onOpen;

  String get _meta {
    final minute = task.scheduledMinuteOfDay;
    final time = minute == null ? null : strings.time(minute);
    final first = task.isUrgentImportant ? strings.doFirst : null;
    if (time != null && first != null) return '$time · $first';
    return time ?? first ?? strings.today;
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.listRow),
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.s4),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          AppCheckMark(
            inkKey: ValueKey<String>('overview-task-${task.id}'),
            done: task.isCompleted,
            emphasized: true,
            label: strings.completeTask(task.title),
            onTap: () => onToggle(task),
          ),
          const SizedBox(width: AppSpacing.s1),
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: AppTypography.directionFor(
                        task.title,
                        Directionality.of(context),
                      ),
                      style: AppTypography.role(
                        AppTextRole.body,
                        task.isCompleted
                            ? colors.textSecondary
                            : colors.textPrimary,
                      ),
                    ),
                    Text(
                      _meta,
                      style: AppTypography.role(
                        task.isUrgentImportant
                            ? AppTextRole.captionStrong
                            : AppTextRole.caption,
                        task.isUrgentImportant
                            ? colors.accentText
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «العادات»: how many due habits are done, a progress bar and the due habits
/// as the Habits tab's own rows.
class OverviewHabitsCard extends StatelessWidget {
  const OverviewHabitsCard({
    super.key,
    required this.strings,
    required this.habitStrings,
    required this.habits,
    required this.due,
    required this.done,
    required this.onOpenHabits,
    required this.onToggle,
    required this.onIncrement,
  });

  final OverviewStrings strings;
  final HabitsStrings habitStrings;

  /// Every habit; the card lists the due ones.
  final List<OverviewHabit> habits;
  final int due;
  final int done;
  final VoidCallback onOpenHabits;
  final ValueChanged<OverviewHabit> onToggle;
  final ValueChanged<OverviewHabit> onIncrement;

  /// The habits to list: those still to do first, up to the card's limit.
  static List<OverviewHabit> rowsFor(List<OverviewHabit> habits) {
    final dueNow = [
      for (final habit in habits)
        if (habit.due) habit,
    ];
    final open = [
      for (final habit in dueNow)
        if (!habit.done) habit,
    ];
    final finished = [
      for (final habit in dueNow)
        if (habit.done) habit,
    ];
    return [...open, ...finished].take(kOverviewHabitRows).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rows = rowsFor(habits);
    final line = habits.isEmpty
        ? habitStrings.empty
        : due == 0
        ? habitStrings.noneDue
        : habitStrings.summary(done, due);
    return AppCard(
      key: kOverviewHabitsCardKey,
      elevated: true,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeading(
            title: strings.habitsTitle,
            action: AppCardLink(
              key: kOverviewOpenHabitsKey,
              label: strings.allHabits,
              onPressed: onOpenHabits,
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s4,
              0,
              AppSpacing.s4,
              AppSpacing.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line,
                  style: AppTypography.role(
                    AppTextRole.label,
                    colors.textSecondary,
                  ),
                ),
                if (due > 0) ...[
                  const SizedBox(height: AppSpacing.s2),
                  AppLinearProgress(
                    progress: done / due,
                    height: AppSizes.meterHeight,
                  ),
                ],
              ],
            ),
          ),
          for (final habit in rows) ...[
            Divider(height: 1, color: colors.border),
            HabitRow(
              key: ValueKey<String>('overview-habit-${habit.id}'),
              id: habit.id,
              name: habit.name,
              weekdays: habit.weekdays,
              streak: habit.streak,
              target: habit.target,
              count: habit.count,
              done: habit.done,
              due: habit.due,
              strings: habitStrings,
              onOpen: onOpenHabits,
              onToggleCheck: () => onToggle(habit),
              onIncrement: () => onIncrement(habit),
            ),
          ],
        ],
      ),
    );
  }
}

/// «آخر خريطة»: the most recently edited map with its progress. A tap opens
/// it in the editor.
class OverviewMapCard extends StatelessWidget {
  const OverviewMapCard({
    super.key,
    required this.strings,
    required this.map,
    required this.onOpen,
  });

  final OverviewStrings strings;
  final OverviewMap map;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: strings.mapLabel(map.title, map.completedCount, map.nodeCount),
      excludeSemantics: true,
      onTap: onOpen,
      child: AppCard(
        key: kOverviewMapCardKey,
        elevated: true,
        child: InkWell(
          onTap: onOpen,
          borderRadius: AppRadii.lgAll,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _IconTile(icon: AppIcons.mindMaps),
                    const SizedBox(width: AppSpacing.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  strings.lastMap,
                                  style: AppTypography.role(
                                    AppTextRole.captionStrong,
                                    colors.textSecondary,
                                  ),
                                ),
                              ),
                              Flexible(
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: AppCardLink(
                                    key: kOverviewAllMapsKey,
                                    label: strings.allMaps,
                                    onPressed: onOpen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            map.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: AppTypography.directionFor(
                              map.title,
                              Directionality.of(context),
                            ),
                            style: AppTypography.role(
                              AppTextRole.bodyStrong,
                              colors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s3),
                Row(
                  children: [
                    Expanded(
                      child: AppLinearProgress(
                        progress: map.progressPercent / 100,
                        height: AppSizes.meterHeight,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Flexible(
                      child: Text(
                        strings.mapProgress(
                          map.completedCount,
                          map.nodeCount,
                          map.progressPercent,
                        ),
                        style: AppTypography.role(
                          AppTextRole.captionStrong,
                          colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

DateTime _systemUtcNow() => DateTime.now().toUtc();

/// «التركيز»: today's Focus sessions and minutes, plus any running or paused
/// timer. Tapping opens the Focus tab.
class OverviewFocusCard extends StatelessWidget {
  const OverviewFocusCard({
    super.key,
    required this.strings,
    required this.focus,
    required this.onOpen,
    this.nowUtc,
  });

  final OverviewStrings strings;
  final OverviewFocus focus;
  final VoidCallback onOpen;
  final DateTime Function()? nowUtc;

  @override
  Widget build(BuildContext context) {
    final live = focus.live;
    if (live == null) {
      return _buildCard(context, liveLine: null);
    }
    if (live.isRunning) {
      return AppCountdownBuilder.running(
        endsAtUtc: live.plannedEndUtc!,
        nowUtc: nowUtc ?? _systemUtcNow,
        builder: (context, remaining) {
          final formatted = AppCountdownFormat.format(remaining);
          return _buildCard(
            context,
            liveLine: (
              text: strings.focusLive(live.mode, formatted),
              paused: false,
            ),
          );
        },
      );
    }
    return AppCountdownBuilder.still(
      remaining: live.remaining!,
      builder: (context, remaining) {
        final formatted = AppCountdownFormat.format(remaining);
        return _buildCard(
          context,
          liveLine: (
            text: strings.focusPaused(live.mode, formatted),
            paused: true,
          ),
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required ({String text, bool paused})? liveLine,
  }) {
    final colors = AppColors.of(context);
    final hasToday = focus.todaySessions > 0;
    final summaryText = hasToday
        ? strings.focusToday(focus.todaySessions, focus.todayMinutes)
        : strings.focusNone;
    final summaryStyle = liveLine != null
        ? AppTypography.role(AppTextRole.label, colors.textSecondary)
        : AppTypography.role(
            AppTextRole.bodyStrong,
            hasToday ? colors.textPrimary : colors.textSecondary,
          );
    final semanticLabel = liveLine != null
        ? strings.focusSemanticsLive(liveLine.text, summaryText)
        : strings.focusSemantics(summaryText);
    final liveColor = liveLine?.paused == true
        ? colors.warningText
        : colors.accentText;

    return Semantics(
      button: true,
      enabled: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onOpen,
      child: AppCard(
        key: kOverviewFocusCardKey,
        radius: AppRadii.lgXl,
        elevated: true,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadii.lgXlAll,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            borderRadius: AppRadii.lgXlAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s4,
                vertical: AppSpacing.s3,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSizes.worldTile,
                    height: AppSizes.worldTile,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: AppRadii.smAll,
                    ),
                    child: Icon(
                      AppIcons.focusTimer,
                      size: AppSizes.iconMd,
                      color: colors.accentText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.focusTitle,
                                style: AppTypography.role(
                                  AppTextRole.caption,
                                  colors.textSecondary,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Flexible(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: AppCardLink(
                                  key: kOverviewOpenFocusKey,
                                  label: strings.openFocus,
                                  onPressed: onOpen,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (liveLine != null) ...[
                          const SizedBox(height: AppSpacing.s1),
                          Row(
                            children: [
                              Icon(
                                liveLine.paused
                                    ? AppIcons.pause
                                    : AppIcons.focusTimer,
                                size: AppSizes.iconSm,
                                color: liveColor,
                              ),
                              const SizedBox(width: AppSpacing.s1),
                              Expanded(
                                child: Text(
                                  liveLine.text,
                                  style:
                                      AppTypography.role(
                                        AppTextRole.bodyStrong,
                                        liveColor,
                                      ).copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s1),
                        Text(summaryText, style: summaryStyle),
                      ],
                    ),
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

/// «ما ستجده في «إنجاز»»: what the three tools are, for the first visit.
class OverviewIntroCard extends StatelessWidget {
  const OverviewIntroCard({super.key, required this.strings});

  final OverviewStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final items = [
      (AppIcons.tasks, strings.tasksName, strings.introTasks),
      (AppIcons.habits, strings.habitsName, strings.introHabits),
      (AppIcons.mindMaps, strings.mapsName, strings.introMaps),
    ];
    return AppCard(
      key: kOverviewIntroCardKey,
      elevated: true,
      padding: const EdgeInsets.all(AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              strings.whatHere,
              style: AppTypography.role(
                AppTextRole.labelStrong,
                colors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          for (final item in items)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.optionTile),
              child: Row(
                children: [
                  _IconTile(icon: item.$1),
                  const SizedBox(width: AppSpacing.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          style: AppTypography.role(
                            AppTextRole.bodyStrong,
                            colors.textPrimary,
                          ),
                        ),
                        Text(
                          item.$3,
                          style: AppTypography.role(
                            AppTextRole.label,
                            colors.textSecondary,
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

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: AppSizes.worldTile,
      height: AppSizes.worldTile,
      decoration: BoxDecoration(
        color: colors.accentSoft,
        borderRadius: AppRadii.mdAll,
      ),
      child: Icon(icon, size: AppSizes.iconMd, color: colors.accentText),
    );
  }
}
