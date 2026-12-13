import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
import 'package:namma_project/features/habits/application/habit_overview.dart';
import 'package:namma_project/features/habits/application/habit_queries.dart';
import 'package:namma_project/features/habits/presentation/habit_labels.dart';
import 'package:namma_project/features/habits/presentation/habits_strings.dart';

const Key kHabitHistorySectionKey = Key('habit_history_section');
const Key kHabitStreakKey = Key('habit_streak');
const Key kHabitHistoryEmptyKey = Key('habit_history_empty');

/// «السجل والسلسلة» in the edit sheet: the streak (zero is shown here), the
/// last five weeks as a grid of days, its legend, «لا توجد أيام مكتملة بعد»
/// when nothing was completed, and the schedule record, newest first.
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
    final order = HabitLabels.weekOrder(context);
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
        Divider(height: 1, color: colors.border),
        const SizedBox(height: AppSpacing.s4),
        Text(
          strings.history,
          style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.s3),
        Row(
          children: [
            Icon(
              AppIcons.streak,
              size: AppSizes.iconMd,
              color: colors.accentText,
            ),
            const SizedBox(width: AppSpacing.s2),
            Expanded(
              child: Text(
                strings.streak(history.currentStreak),
                key: kHabitStreakKey,
                style: AppTypography.role(
                  AppTextRole.heading,
                  colors.accentText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        _Grid(habitId: habit.id, order: order, cells: cells, strings: strings),
        if (history.completedDates.isEmpty) ...[
          const SizedBox(height: AppSpacing.s3),
          Text(
            strings.noCompletedDays,
            key: kHabitHistoryEmptyKey,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.s3),
        _Legend(strings: strings),
        for (var i = 0; i < changes.length; i++) ...[
          const SizedBox(height: AppSpacing.s3),
          _ChangeCard(
            key: ValueKey<String>('habit-schedule-change-$i'),
            date: strings.fromDate(
              HabitLabels.date(changes[i].revision.effectiveLocalDate, strings),
            ),
            text: HabitLabels.scheduleChange(changes[i], order, strings),
          ),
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
    return Column(
      children: [
        Row(
          children: [
            for (final day in order)
              Expanded(
                child: Center(
                  child: ExcludeSemantics(
                    child: Text(
                      strings.weekdayLetter(day),
                      style: AppTypography.role(
                        AppTextRole.captionStrong,
                        colors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s1),
        for (var week = 0; week < weeks; week++) ...[
          if (week > 0) const SizedBox(height: AppSpacing.s1),
          Row(
            children: [
              for (var column = 0; column < 7; column++) ...[
                if (column > 0) const SizedBox(width: AppSpacing.s1),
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
      return SizedBox(key: key, height: AppSizes.stripCell);
    }
    final decoration = switch (cell.kind) {
      HabitCellKind.done => BoxDecoration(
        color: colors.primary,
        borderRadius: AppRadii.smAll,
      ),
      HabitCellKind.open => BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: AppRadii.smAll,
        border: Border.all(
          color: colors.borderStrong,
          width: AppSizes.dotRingThin,
        ),
      ),
      HabitCellKind.today => BoxDecoration(
        color: cell.completed ? colors.primary : colors.surfaceSecondary,
        borderRadius: AppRadii.smAll,
        border: Border.all(color: colors.primary, width: AppSizes.outline),
      ),
      _ => null,
    };
    Widget box = SizedBox(
      key: key,
      height: AppSizes.stripCell,
      child: decoration == null ? null : DecoratedBox(decoration: decoration),
    );
    if (cell.kind == HabitCellKind.notDue) {
      box = AppDashedBorder(
        color: colors.border,
        radius: AppRadii.sm,
        width: 1,
        child: box,
      );
    }
    return Semantics(
      label: strings.cellLabel(
        HabitLabels.date(cell.localDate, strings),
        _state(),
      ),
      excludeSemantics: true,
      child: box,
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.strings});

  final HabitsStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadii.sm / 2);
    Widget box([BoxDecoration? decoration]) => SizedBox(
      width: AppSizes.legendSwatch,
      height: AppSizes.legendSwatch,
      child: decoration == null ? null : DecoratedBox(decoration: decoration),
    );
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSpacing.s1 * 1.5),
        Flexible(
          child: Text(
            label,
            style: AppTypography.role(
              AppTextRole.caption,
              colors.textSecondary,
            ),
          ),
        ),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: AppSpacing.s3 + AppSpacing.s1 / 2,
        runSpacing: AppSpacing.s1 * 1.5,
        children: [
          item(
            box(BoxDecoration(color: colors.primary, borderRadius: radius)),
            strings.legendDone,
          ),
          item(
            box(
              BoxDecoration(
                color: colors.surfaceSecondary,
                borderRadius: radius,
                border: Border.all(
                  color: colors.borderStrong,
                  width: AppSizes.dotRingThin,
                ),
              ),
            ),
            strings.legendOpen,
          ),
          item(
            AppDashedBorder(
              color: colors.border,
              radius: AppRadii.sm / 2,
              width: 1,
              child: box(),
            ),
            strings.legendNotDue,
          ),
          item(
            box(
              BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: colors.primary,
                  width: AppSizes.outline,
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

class _ChangeCard extends StatelessWidget {
  const _ChangeCard({super.key, required this.date, required this.text});

  final String date;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return AppCard(
      tone: AppCardTone.secondary,
      radius: AppRadii.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            date,
            style: AppTypography.role(
              AppTextRole.captionStrong,
              colors.textSecondary,
            ),
          ),
          Text(
            text,
            style: AppTypography.role(AppTextRole.label, colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
