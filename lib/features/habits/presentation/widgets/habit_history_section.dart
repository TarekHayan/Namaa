import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

const Key kHabitHistorySectionKey = Key('habit_history_section');
const Key kHabitStreakKey = Key('habit_streak');
const Key kHabitHistoryEmptyKey = Key('habit_history_empty');

/// «السجل والسلسلة» in the edit sheet (Direction A): current streak readout,
/// the 35-cell five-week square calendar starting on Saturday with 6 px gaps,
/// legend swatches, «لا توجد أيام مكتملة بعد» when empty, and the schedule
/// change log.
class HabitHistorySection extends StatelessWidget {
  const HabitHistorySection({
    super.key,
    required this.history,
    required this.localDate,
    required this.strings,
  });

  final HabitHistory history;

  /// Today on this device (`yyyy-MM-dd`).
  final String localDate;
  final HabitsStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final habit = history.habit;
    final order = habitWeekOrder(DateTime.saturday);
    final cells = habitHistoryStrip(
      habit: habit,
      completedDates: history.completedDates,
      today: localDate,
      weekOrder: order,
    );
    final changes = habitScheduleChanges(habit);
    return Column(
      key: kHabitHistorySectionKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.history,
          style: AppTypography.role(
            AppTextRole.labelStrong,
            colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '${history.currentStreak}',
              key: kHabitStreakKey,
              style: AppTypography.fixed(
                AppSizes.habitSheetStreakSize,
                FontWeight.w700,
                colors.streak,
                height: 1.15,
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Text(
                strings.currentStreak,
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        _Grid(habitId: habit.id, order: order, cells: cells, strings: strings),
        if (history.completedDates.isEmpty) ...[
          const SizedBox(height: AppSpacing.s2),
          Text(
            strings.noCompletedDays,
            key: kHabitHistoryEmptyKey,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.s3),
        _Legend(strings: strings),
        if (changes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.s3),
          for (var i = 0; i < changes.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.s1 + 2),
            _ChangeLine(
              key: ValueKey<String>('habit-schedule-change-$i'),
              date: strings.fromDate(
                HabitLabels.date(
                  changes[i].revision.effectiveLocalDate,
                  strings,
                ),
              ),
              text: HabitLabels.scheduleChange(changes[i], order, strings),
            ),
          ],
        ],
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.habitId,
    required this.order,
    required this.cells,
    required this.strings,
  });

  final String habitId;
  final List<int> order;
  final List<HabitStripCell> cells;
  final HabitsStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final weeks = cells.length ~/ 7;
    return Padding(
      padding: const EdgeInsets.all(AppSizes.outline),
      child: Column(
        children: [
          Row(
            children: [
              for (var column = 0; column < 7; column++) ...[
                if (column > 0)
                  const SizedBox(width: AppSizes.habitCalendarGap),
                Expanded(
                  child: Center(
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          strings.weekdayLetter(order[column]),
                          style: AppTypography.role(
                            AppTextRole.caption,
                            colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSizes.habitCalendarGap),
          for (var week = 0; week < weeks; week++) ...[
            if (week > 0) const SizedBox(height: AppSizes.habitCalendarGap),
            Row(
              children: [
                for (var column = 0; column < 7; column++) ...[
                  if (column > 0)
                    const SizedBox(width: AppSizes.habitCalendarGap),
                  Expanded(
                    child: _Cell(
                      habitId: habitId,
                      cell: cells[week * 7 + column],
                      strings: strings,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.habitId,
    required this.cell,
    required this.strings,
  });

  final String habitId;
  final HabitStripCell cell;
  final HabitsStrings strings;

  String _state() => switch (cell.kind) {
    HabitCellKind.done => strings.legendDone,
    HabitCellKind.open => strings.legendOpen,
    HabitCellKind.notDue => strings.legendNotDue,
    HabitCellKind.today =>
      cell.completed
          ? '${strings.legendToday}, ${strings.legendDone}'
          : strings.legendToday,
    HabitCellKind.future => '',
  };

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final key = ValueKey<String>(
      'habit-history-date-$habitId-${cell.localDate}',
    );
    if (cell.kind == HabitCellKind.future) {
      return AspectRatio(aspectRatio: 1, child: SizedBox(key: key));
    }

    final isToday = cell.kind == HabitCellKind.today;
    final done = cell.kind == HabitCellKind.done || (isToday && cell.completed);
    final notDue = cell.kind == HabitCellKind.notDue;
    final open =
        cell.kind == HabitCellKind.open || (isToday && !cell.completed);

    final decoration = BoxDecoration(
      color: done
          ? colors.primary
          : notDue
          ? colors.surfaceSecondary
          : null,
      borderRadius: AppRadii.smAll,
      border: open
          ? Border.all(color: colors.borderStrong, width: AppSizes.dotRingThin)
          : null,
      boxShadow: isToday
          ? [
              BoxShadow(
                color: colors.surface,
                spreadRadius: AppSizes.habitStreakRingGap,
              ),
              BoxShadow(
                color: colors.accentText,
                spreadRadius: AppSizes.outline,
              ),
            ]
          : null,
    );

    Widget? child;
    if (done) {
      child = LayoutBuilder(
        builder: (context, constraints) => Center(
          child: Icon(
            AppIcons.check,
            size: constraints.maxWidth * 0.55,
            color: colors.onAccentStrong,
          ),
        ),
      );
    } else if (notDue) {
      child = LayoutBuilder(
        builder: (context, constraints) => Center(
          child: Container(
            width: constraints.maxWidth * 0.35,
            height: AppSizes.habitOffDashHeight,
            decoration: BoxDecoration(
              color: colors.borderStrong,
              borderRadius: AppRadii.fullAll,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: strings.cellLabel(
        HabitLabels.date(cell.localDate, strings),
        _state(),
      ),
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(key: key, decoration: decoration, child: child),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.strings});

  final HabitsStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget swatch(BoxDecoration decoration) => SizedBox.square(
      dimension: AppSizes.legendSwatch,
      child: DecoratedBox(decoration: decoration),
    );
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSizes.habitCalendarGap),
        Flexible(
          child: Text(
            label,
            style: AppTypography.role(AppTextRole.caption, colors.textMuted),
          ),
        ),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.s3 + 2,
        runSpacing: AppSizes.habitCalendarGap,
        children: [
          item(
            swatch(
              BoxDecoration(
                color: colors.primary,
                borderRadius: AppRadii.habitLegendSwatchAll,
              ),
            ),
            strings.legendDone,
          ),
          item(
            swatch(
              BoxDecoration(
                borderRadius: AppRadii.habitLegendSwatchAll,
                border: Border.all(
                  color: colors.borderStrong,
                  width: AppSizes.dotRingThin,
                ),
              ),
            ),
            strings.legendOpen,
          ),
          item(
            swatch(
              BoxDecoration(
                color: colors.surfaceSecondary,
                borderRadius: AppRadii.habitLegendSwatchAll,
              ),
            ),
            strings.legendNotDue,
          ),
          item(
            swatch(
              BoxDecoration(
                borderRadius: AppRadii.habitLegendSwatchAll,
                border: Border.all(
                  color: colors.accentText,
                  width: AppSizes.dotRingThin,
                ),
              ),
            ),
            strings.legendToday,
          ),
        ],
      ),
    );
  }
}

class _ChangeLine extends StatelessWidget {
  const _ChangeLine({super.key, required this.date, required this.text});

  final String date;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return RichText(
      text: TextSpan(
        style: AppTypography.role(AppTextRole.caption, colors.textSecondary),
        children: [
          TextSpan(
            text: date,
            style: AppTypography.role(
              AppTextRole.captionStrong,
              colors.textMuted,
            ),
          ),
          const TextSpan(text: ' · '),
          TextSpan(text: text),
        ],
      ),
    );
  }
}
