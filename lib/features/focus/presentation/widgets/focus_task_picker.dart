import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_radio_row.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';

import '../../application/focus_tasks_port.dart';
import '../focus_cubit.dart';
import '../focus_state.dart';
import '../focus_strings.dart';
import '../focus_task_meta.dart';

const Key kFocusTaskPickerKey = Key('focus_task_picker');
const Key kFocusNoTaskOptionKey = Key('focus_no_task_option');

/// Opens the Focus task picker as an adaptive sheet (bottom sheet on phones,
/// 480 px centered dialog from [AppLayout.wideBreakpoint]) reading live open
/// tasks from [cubit].
Future<void> showFocusTaskPicker(
  BuildContext context, {
  required FocusCubit cubit,
  required FocusStrings strings,
  required ValueChanged<FocusTaskOption?> onSelect,
}) => showAppAdaptiveSheet<void>(
  context,
  dialogMaxWidth: AppLayout.pickerDialogWidth,
  (sheetContext) => _FocusTaskPickerSheet(
    cubit: cubit,
    strings: strings,
    onSelect: onSelect,
    onClose: () => Navigator.of(sheetContext).pop(),
  ),
);

class _FocusTaskPickerSheet extends StatelessWidget {
  const _FocusTaskPickerSheet({
    required this.cubit,
    required this.strings,
    required this.onSelect,
    required this.onClose,
  });

  final FocusCubit cubit;
  final FocusStrings strings;
  final ValueChanged<FocusTaskOption?> onSelect;
  final VoidCallback onClose;

  void _choose(FocusTaskOption? task) {
    onSelect(task);
    onClose();
  }

  @override
  Widget build(BuildContext context) {
    final phone = !AppLayout.isWide(context);
    final placement = phone
        ? AppSheetPlacement.bottomSheet
        : AppSheetPlacement.dialog;
    final maxHeight =
        MediaQuery.sizeOf(context).height *
        (phone
            ? AppLayout.pickerPhoneMaxHeightFactor
            : AppLayout.pickerDialogMaxHeightFactor);

    return AppSheetPanel(
      fullyRounded: !phone,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SizedBox(
            width: double.infinity,
            child: ValueListenableBuilder<DateTime>(
              valueListenable: cubit.today,
              builder: (context, today, _) =>
                  BlocBuilder<FocusCubit, FocusState>(
                    bloc: cubit,
                    builder: (context, state) {
                      final selectedTaskId = state.timer.taskLink?.taskId;
                      return AppSheetFrame(
                        sheetKey: kFocusTaskPickerKey,
                        title: strings.taskPickerTitle,
                        closeLabel: strings.close,
                        placement: placement,
                        onRequestClose: onClose,
                        canPop: true,
                        sizeToContent: true,
                        bodyPadding: const EdgeInsets.fromLTRB(
                          AppSpacing.s3,
                          AppSizes.pickerListTop,
                          AppSpacing.s3,
                          AppSpacing.s4,
                        ),
                        body: Semantics(
                          container: true,
                          explicitChildNodes: true,
                          role: SemanticsRole.radioGroup,
                          label: strings.taskPickerTitle,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppRadioRow(
                                key: kFocusNoTaskOptionKey,
                                title: strings.noTask,
                                selected: selectedTaskId == null,
                                muted: true,
                                onTap: () => _choose(null),
                              ),
                              for (final entry in _entries(state.openTasks))
                                switch (entry) {
                                  _Heading(:final name) => _ProjectHeading(
                                    name: name,
                                  ),
                                  _Choice(:final task) => AppRadioRow(
                                    title: task.title,
                                    meta: formatFocusTaskMeta(
                                      task,
                                      today,
                                      strings,
                                      progress: state.progressFor(task.id),
                                    ),
                                    selected: selectedTaskId == task.id,
                                    onTap: () => _choose(task),
                                  ),
                                },
                              if (state.openTasks.isEmpty)
                                _EmptyOpenTasks(strings: strings),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of the picker's list: a project's heading, which cannot be
/// picked, or a task that can.
sealed class _Entry {
  const _Entry();
}

final class _Heading extends _Entry {
  const _Heading(this.name);

  final String name;
}

final class _Choice extends _Entry {
  const _Choice(this.task);

  final FocusTaskOption task;
}

/// Standalone tasks first, then each project's open tasks under its name
/// (projects by name, tasks in the order given).
List<_Entry> _entries(List<FocusTaskOption> tasks) {
  final byProject = <String, List<FocusTaskOption>>{};
  final entries = <_Entry>[];
  for (final task in tasks) {
    final project = task.projectName;
    if (project == null) {
      entries.add(_Choice(task));
    } else {
      (byProject[project] ??= []).add(task);
    }
  }
  final names = byProject.keys.toList()..sort();
  for (final name in names) {
    entries.add(_Heading(name));
    entries.addAll(byProject[name]!.map(_Choice.new));
  }
  return entries;
}

class _ProjectHeading extends StatelessWidget {
  const _ProjectHeading({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.s4,
          AppSpacing.s4,
          AppSpacing.s4,
          AppSpacing.s1,
        ),
        child: Text(
          name,
          key: ValueKey<String>('focus-picker-project-$name'),
          style: AppTypography.role(
            AppTextRole.labelStrong,
            colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _EmptyOpenTasks extends StatelessWidget {
  const _EmptyOpenTasks({required this.strings});

  final FocusStrings strings;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s4,
        AppSpacing.s5,
        AppSpacing.s4,
        AppSpacing.s2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppSizes.pickerEmptyTile,
            height: AppSizes.pickerEmptyTile,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: AppRadii.mdLgAll,
            ),
            child: Center(
              child: Icon(
                AppIcons.tasks,
                size: AppSizes.pickerEmptyIcon,
                color: colors.accentText,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            strings.noOpenTasks,
            textAlign: TextAlign.center,
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          Text(
            strings.noOpenTasksHint,
            textAlign: TextAlign.center,
            style: AppTypography.role(AppTextRole.label, colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
