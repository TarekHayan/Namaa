import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sentry/sentry.dart';

/// Where crash and error reports go. It comes only from the build:
/// `--dart-define=NAMAA_SENTRY_DSN=...`, so it never sits in the repository.
/// A build without it sends nothing.
const String kSentryDsn = String.fromEnvironment('NAMAA_SENTRY_DSN');

/// Runs [app] with error reports on when the build carries a Sentry DSN.
///
/// It uses the pure Dart Sentry client (no native plugin), so it builds the
/// same on every platform. A report holds the error, where it happened in the
/// code, the app version, the operating system and the pages opened before
/// it. It never holds what the person wrote (task, habit or map text),
/// screenshots, console output or anything that identifies them.
Future<void> runWithErrorReports(Future<void> Function() app) async {
  if (kSentryDsn.isEmpty) {
    await app();
    return;
  }
  await Sentry.init((options) {
    options
      ..dsn = kSentryDsn
      ..environment = const String.fromEnvironment(
        'NAMAA_SENTRY_ENVIRONMENT',
        defaultValue: 'trial',
      )
      ..release = const String.fromEnvironment(
        'NAMAA_RELEASE',
        defaultValue: 'namaa@1.0.0+1',
      )
      ..sendDefaultPii = false
      ..enablePrintBreadcrumbs = false
      ..tracesSampleRate = 0
      ..beforeSend = _withoutPersonalData;
  });

  // Flutter's framework errors (build, layout, paint) and uncaught async
  // errors are reported, and still shown in the console as before.
  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    unawaited(
      Sentry.captureException(details.exception, stackTrace: details.stack),
    );
    previousFlutterError?.call(details);
  };
  final previousPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(Sentry.captureException(error, stackTrace: stack));
    return previousPlatformError?.call(error, stack) ?? false;
  };
  await app();
}

/// With error reports on, notes which page was opened, so a report shows the
/// steps before it (page names only, never their arguments).
class ErrorReportSteps extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _note('open', route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _note('close', route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _note('open', newRoute);
  }

  void _note(String action, Route<dynamic> route) {
    final name = route.settings.name;
    if (name == null) return;
    unawaited(
      Sentry.addBreadcrumb(
        Breadcrumb(category: 'navigation', message: '$action $name'),
      ),
    );
  }
}

SentryEvent? _withoutPersonalData(SentryEvent event, Hint hint) => event
  ..user = null
  ..serverName = null;
