import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_sheet.dart';

/// Builds the sheet for the placement the host chose; [close] closes the
/// host.
typedef TaskSheetBuilder =
    Widget Function(TaskSheetPlacement placement, VoidCallback close);

/// Opens the task sheet as a 92% bottom sheet on a phone and as a centered
/// dialog from the wide breakpoint. The desktop side panel is not a route: the
/// Tasks page draws it beside the list.
Future<void> showTaskSheet(BuildContext context, TaskSheetBuilder builder) {
  if (AppLayout.isWide(context)) {
    return showAppDialog<void>(
      context: context,
      maxWidth: AppLayout.taskDialogWidth,
      inset: AppLayout.dialogInset,
      builder: (dialogContext) {
        final height = math.min(
          MediaQuery.sizeOf(dialogContext).height - AppLayout.dialogInset * 2,
          AppLayout.taskDialogMaxHeight,
        );
        return SizedBox(
          height: height,
          child: AppSheetPanel(
            fullyRounded: true,
            child: builder(
              TaskSheetPlacement.dialog,
              () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
    );
  }
  return showAppBottomSheet<void>(
    context: context,
    useSafeArea: true,
    enableDrag: false,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: FractionallySizedBox(
        heightFactor: AppLayout.tallSheetHeightFactor,
        child: AppSheetPanel(
          child: builder(
            TaskSheetPlacement.bottomSheet,
            () => Navigator.of(sheetContext).pop(),
          ),
        ),
      ),
    ),
  );
}
