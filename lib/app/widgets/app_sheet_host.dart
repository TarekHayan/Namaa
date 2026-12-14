import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_layout.dart';
import 'app_sheets.dart';

/// How a form sheet (the task sheet, the habit sheet) sits on screen, which
/// decides its chrome.
enum AppSheetPlacement {
  /// A bottom sheet on a phone: it has a drag handle you can pull down.
  bottomSheet,

  /// A centered dialog.
  dialog,

  /// A panel inside the page, next to the list.
  panel,
}

/// A way for the page that hosts a form sheet to ask it about unsaved changes
/// and to close it politely. The sheet attaches its callbacks while it is on
/// screen.
final class AppSheetController {
  bool Function() _isDirty = () => false;
  VoidCallback _requestClose = () {};

  /// Called by the sheet when it appears.
  void attach({
    required bool Function() isDirty,
    required VoidCallback requestClose,
  }) {
    _isDirty = isDirty;
    _requestClose = requestClose;
  }

  /// Whether the sheet holds changes that «حفظ» has not saved.
  bool get isDirty => _isDirty();

  /// Closes the sheet, or asks to discard its changes first.
  void requestClose() => _requestClose();
}

/// Builds the sheet for the placement the host chose; [close] closes the
/// host.
typedef AppSheetBuilder =
    Widget Function(AppSheetPlacement placement, VoidCallback close);

/// Opens a form sheet as a 92% bottom sheet on a phone and as a centered
/// dialog from the wide breakpoint. The desktop side panel is not a route: the
/// page draws it beside its list, in a [AppLayout.sidePanelWidth] column, from
/// [AppLayout.sideBarBreakpoint].
Future<void> showAppSheetHost(
  BuildContext context,
  AppSheetBuilder builder, {
  double heightFactor = AppLayout.tallSheetHeightFactor,
  bool sizeToContent = false,
}) {
  if (AppLayout.isWide(context)) {
    return showAppDialog<void>(
      context: context,
      maxWidth: AppLayout.sheetDialogWidth,
      inset: AppLayout.dialogInset,
      builder: (dialogContext) {
        final height = math.min(
          MediaQuery.sizeOf(dialogContext).height - AppLayout.dialogInset * 2,
          AppLayout.sheetDialogMaxHeight,
        );
        final panel = AppSheetPanel(
          fullyRounded: true,
          child: builder(
            AppSheetPlacement.dialog,
            () => Navigator.of(dialogContext).pop(),
          ),
        );
        return sizeToContent
            ? ConstrainedBox(
                constraints: BoxConstraints(maxHeight: height),
                child: panel,
              )
            : SizedBox(height: height, child: panel);
      },
    );
  }
  return showAppBottomSheet<void>(
    context: context,
    useSafeArea: true,
    enableDrag: false,
    builder: (sheetContext) {
      final maxHeight = MediaQuery.sizeOf(sheetContext).height * heightFactor;
      final panel = AppSheetPanel(
        child: builder(
          AppSheetPlacement.bottomSheet,
          () => Navigator.of(sheetContext).pop(),
        ),
      );
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: sizeToContent
            ? ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: panel,
              )
            : FractionallySizedBox(heightFactor: heightFactor, child: panel),
      );
    },
  );
}
