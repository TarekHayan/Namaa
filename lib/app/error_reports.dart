import 'package:sentry_flutter/sentry_flutter.dart';

export 'package:sentry_flutter/sentry_flutter.dart'
    show SentryNavigatorObserver;

/// Where crash and error reports go. It comes only from the build:
/// `--dart-define=NAMAA_SENTRY_DSN=...`, so it never sits in the repository.
/// A build without it sends nothing.
const String kSentryDsn = String.fromEnvironment('NAMAA_SENTRY_DSN');

/// Runs [app] with error reports on when the build carries a Sentry DSN.
///
/// A report holds the error, where it happened in the code, the app version
/// and the kind of device. It never holds what the person wrote (task, habit
/// or map text), screenshots, the screen's widget tree, console output or
/// anything that identifies them.
Future<void> runWithErrorReports(Future<void> Function() app) async {
  if (kSentryDsn.isEmpty) {
    await app();
    return;
  }
  await SentryFlutter.init((options) {
    options
      ..dsn = kSentryDsn
      ..environment = const String.fromEnvironment(
        'NAMAA_SENTRY_ENVIRONMENT',
        defaultValue: 'trial',
      )
      ..sendDefaultPii = false
      // The widget tree is off by default (attachViewHierarchy).
      ..attachScreenshot = false
      ..enablePrintBreadcrumbs = false
      ..tracesSampleRate = 0
      ..beforeSend = _withoutPersonalData;
  }, appRunner: app);
}

SentryEvent? _withoutPersonalData(SentryEvent event, Hint hint) =>
    event.copyWith(user: SentryUser(), serverName: '');
