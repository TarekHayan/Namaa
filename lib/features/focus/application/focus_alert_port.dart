import 'package:namma_project/features/focus/domain/focus_mode.dart';

/// Result of asking the device OS for notification permission.
enum FocusAlertPermission { granted, denied, unsupported }

/// Supplies the localized notification title for a [FocusMode] at scheduling
/// time without coupling [FocusTimerService] to Flutter's `BuildContext`.
abstract interface class FocusAlertTitles {
  String titleFor(FocusMode mode);
}

/// Schedules and clears the single end-of-timer device notification (FR-021).
abstract interface class FocusAlertPort {
  Future<FocusAlertPermission> requestPermissionOnce();

  Future<void> scheduleEnd({
    required DateTime endsAtUtc,
    required FocusMode mode,
    required String title,
  });

  Future<void> cancel();

  Future<void> dismissShown();

  bool get schedulesWhenClosed;
}
