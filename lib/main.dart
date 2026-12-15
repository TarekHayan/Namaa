import 'dart:io' show Platform;

import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/composition/configure_dependencies.dart';
import 'app/error_reports.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The Focus full-screen timer takes the app window itself full screen, which
  // needs the window manager on desktop only.
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    await windowManager.ensureInitialized();
  }

  // Debug launches open a local trial without an account or cloud.
  // Release builds always use the real session boundary.
  const previewTasks = bool.fromEnvironment(
    'NAMAA_TASKS_PREVIEW',
    defaultValue: kDebugMode,
  );

  // Initialize the Foundation environment safely. If vault access,
  // encrypted database opening, migration, or configuration fails,
  // configureDependencies handles it safely so the app still reaches a safe
  // blocking/recoverable Foundation state rather than crashing before runApp().
  await configureDependencies(
    environment: previewTasks && !kReleaseMode
        ? FoundationEnvironment.tasksPreview
        : FoundationEnvironment.local,
  );

  // DevicePreview is off by default; it is used for the final multi-screen
  // review of a feature: --dart-define=NAMAA_DEVICE_PREVIEW=true.
  final enableDevicePreview =
      !kReleaseMode && const bool.fromEnvironment('NAMAA_DEVICE_PREVIEW');

  // A build with a Sentry DSN sends crash and error reports, without personal
  // data (see error_reports.dart).
  await runWithErrorReports(
    () async => runApp(
      DevicePreview(
        enabled: enableDevicePreview,
        builder: (context) => const FoundationApp(),
      ),
    ),
  );
}
