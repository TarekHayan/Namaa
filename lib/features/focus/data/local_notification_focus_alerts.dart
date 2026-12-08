import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:timezone/timezone.dart' as tz;

/// Target platform classification used by [LocalNotificationFocusAlerts].
enum FocusAlertPlatform { android, iOS, macOS, windows, linux, other }

/// Returns the [FocusAlertPlatform] for the current host process.
FocusAlertPlatform currentFocusAlertPlatform() {
  if (Platform.isAndroid) return FocusAlertPlatform.android;
  if (Platform.isIOS) return FocusAlertPlatform.iOS;
  if (Platform.isMacOS) return FocusAlertPlatform.macOS;
  if (Platform.isWindows) return FocusAlertPlatform.windows;
  if (Platform.isLinux) return FocusAlertPlatform.linux;
  return FocusAlertPlatform.other;
}

/// Narrow seam over `flutter_local_notifications` so tests use a fake client.
abstract interface class FocusNotificationsClient {
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  });

  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails();

  Future<bool?> requestAndroidNotificationsPermission();

  Future<bool?> canScheduleExactAndroidNotifications();

  Future<bool?> requestAndroidExactAlarmsPermission();

  Future<bool?> requestDarwinPermissions({
    required bool alert,
    required bool sound,
    required bool badge,
  });

  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? payload,
  });

  Future<void> show({
    required int id,
    String? title,
    NotificationDetails? notificationDetails,
    String? payload,
  });

  Future<void> cancel({required int id});

  Future<void> cancelAll();
}

/// No-op [FocusNotificationsClient] used by automated tests so composition
/// setup never loads platform notification plugins or channels.
final class NoopFocusNotificationsClient implements FocusNotificationsClient {
  const NoopFocusNotificationsClient();

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  }) async => true;

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => null;

  @override
  Future<bool?> requestAndroidNotificationsPermission() async => false;

  @override
  Future<bool?> canScheduleExactAndroidNotifications() async => false;

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async => false;

  @override
  Future<bool?> requestDarwinPermissions({
    required bool alert,
    required bool sound,
    required bool badge,
  }) async => false;

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? payload,
  }) async {}

  @override
  Future<void> show({
    required int id,
    String? title,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {}

  @override
  Future<void> cancel({required int id}) async {}

  @override
  Future<void> cancelAll() async {}
}

final class _FlutterLocalNotificationsClient
    implements FocusNotificationsClient {
  _FlutterLocalNotificationsClient([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  }) => _plugin.initialize(
    settings: settings,
    onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
  );

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() =>
      _plugin.getNotificationAppLaunchDetails();

  @override
  Future<bool?> requestAndroidNotificationsPermission() {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return android?.requestNotificationsPermission() ?? Future<bool?>.value();
  }

  @override
  Future<bool?> canScheduleExactAndroidNotifications() {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return android?.canScheduleExactNotifications() ?? Future<bool?>.value();
  }

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return android?.requestExactAlarmsPermission() ?? Future<bool?>.value();
  }

  @override
  Future<bool?> requestDarwinPermissions({
    required bool alert,
    required bool sound,
    required bool badge,
  }) {
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return ios.requestPermissions(alert: alert, sound: sound, badge: badge);
    }
    final macos = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macos != null) {
      return macos.requestPermissions(alert: alert, sound: sound, badge: badge);
    }
    return Future<bool?>.value();
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? payload,
  }) => _plugin.zonedSchedule(
    id: id,
    scheduledDate: scheduledDate,
    notificationDetails: notificationDetails,
    androidScheduleMode: androidScheduleMode,
    title: title,
    payload: payload,
  );

  @override
  Future<void> show({
    required int id,
    String? title,
    NotificationDetails? notificationDetails,
    String? payload,
  }) => _plugin.show(
    id: id,
    title: title,
    notificationDetails: notificationDetails,
    payload: payload,
  );

  @override
  Future<void> cancel({required int id}) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

/// Schedules, cancels and routes taps for Focus timer completion alerts.
final class LocalNotificationFocusAlerts implements FocusAlertPort {
  LocalNotificationFocusAlerts({
    FocusNotificationsClient? client,
    FocusAlertPlatform? platform,
    DateTime Function()? nowUtc,
  }) : _client = client ?? _FlutterLocalNotificationsClient(),
       _platform = platform ?? currentFocusAlertPlatform(),
       _nowUtc = nowUtc ?? _defaultNowUtc;

  /// Fixed notification ID so repeated schedules replace any prior alert.
  static const int notificationId = 1001;

  /// Payload identifying notifications belonging to the Focus timer.
  static const String notificationPayload = 'focus.timer.ended';

  /// Android notification channel identifier for Focus end alerts.
  static const String androidChannelId = 'focus_timer_end';

  /// Android notification channel name (required by the plugin).
  static const String androidChannelName = 'Focus timer';

  /// Android launcher icon resource used for notification display.
  static const String androidDefaultIcon = '@mipmap/ic_launcher';

  /// Unpackaged Windows app display name.
  static const String windowsAppName = 'Namaa';

  /// Unpackaged Windows Application User Model ID.
  static const String windowsAppUserModelId = 'com.example.nammaProject';

  /// Unpackaged Windows toast COM activator GUID.
  static const String windowsGuid = 'c8f2b1a4-7e3d-4b9a-9c5e-1f6d2e8a4b70';

  /// Default action label required by Linux notification initialization.
  static const String linuxDefaultActionName = 'Open Focus';

  static const DarwinInitializationSettings _darwinInitSettings =
      DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
        defaultPresentAlert: false,
        defaultPresentSound: false,
        defaultPresentBadge: false,
        defaultPresentBanner: false,
        defaultPresentList: false,
      );

  static const DarwinNotificationDetails _darwinDetails =
      DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        // Sound is on so the background notification carries the default
        // sound; the service never schedules while the app is in the
        // foreground, so it cannot overlap the in-app chime.
        presentSound: true,
        presentBanner: false,
        presentList: false,
      );

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  final FocusNotificationsClient _client;
  final FocusAlertPlatform _platform;
  final DateTime Function() _nowUtc;
  final StreamController<void> _tapController =
      StreamController<void>.broadcast();

  bool _initialized = false;
  bool _pendingTap = false;
  bool _disposed = false;
  Timer? _linuxTimer;

  /// Emits whenever the user taps a Focus end notification while running.
  Stream<void> get taps => _tapController.stream;

  /// Returns and clears whether the app was launched from a Focus notification.
  bool consumePendingTap() {
    final pending = _pendingTap;
    _pendingTap = false;
    return pending;
  }

  /// Initializes platform notification settings and checks launch tap details.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _client.initialize(
        settings: InitializationSettings(
          android: const AndroidInitializationSettings(androidDefaultIcon),
          iOS: _darwinInitSettings,
          macOS: _darwinInitSettings,
          linux: const LinuxInitializationSettings(
            defaultActionName: linuxDefaultActionName,
          ),
          windows: const WindowsInitializationSettings(
            appName: windowsAppName,
            appUserModelId: windowsAppUserModelId,
            guid: windowsGuid,
          ),
        ),
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );
      // Linux does not implement launch-details lookup and throws at runtime.
      if (_platform != FocusAlertPlatform.linux) {
        final launchDetails = await _client.getNotificationAppLaunchDetails();
        if (launchDetails != null &&
            launchDetails.didNotificationLaunchApp &&
            _isFocusTap(launchDetails.notificationResponse)) {
          _pendingTap = true;
        }
      }
    } catch (_) {}
  }

  @override
  bool get schedulesWhenClosed => _platform != FocusAlertPlatform.linux;

  @override
  Future<FocusAlertPermission> requestPermissionOnce() async {
    try {
      switch (_platform) {
        case FocusAlertPlatform.android:
          final granted = await _client.requestAndroidNotificationsPermission();
          if (granted == null) return FocusAlertPermission.unsupported;
          if (!granted) return FocusAlertPermission.denied;
          final exactAllowed =
              await _client.canScheduleExactAndroidNotifications() ?? false;
          if (!exactAllowed) {
            await _client.requestAndroidExactAlarmsPermission();
          }
          return FocusAlertPermission.granted;
        case FocusAlertPlatform.iOS:
        case FocusAlertPlatform.macOS:
          final granted = await _client.requestDarwinPermissions(
            alert: true,
            sound: true,
            badge: false,
          );
          if (granted == null) return FocusAlertPermission.unsupported;
          return granted
              ? FocusAlertPermission.granted
              : FocusAlertPermission.denied;
        case FocusAlertPlatform.windows:
        case FocusAlertPlatform.linux:
          return FocusAlertPermission.granted;
        case FocusAlertPlatform.other:
          return FocusAlertPermission.unsupported;
      }
    } catch (_) {
      return FocusAlertPermission.unsupported;
    }
  }

  @override
  Future<void> scheduleEnd({
    required DateTime endsAtUtc,
    required FocusMode mode,
    required String title,
  }) async {
    _cancelLinuxTimer();
    try {
      if (_platform == FocusAlertPlatform.linux) {
        final remaining = endsAtUtc.toUtc().difference(_nowUtc());
        final delay = remaining.isNegative ? Duration.zero : remaining;
        _linuxTimer = Timer(delay, () {
          if (_disposed) return;
          unawaited(_showNow(title));
        });
        return;
      }

      var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
      if (_platform == FocusAlertPlatform.android) {
        final exactAllowed =
            await _client.canScheduleExactAndroidNotifications() ?? false;
        if (exactAllowed) {
          scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
        }
      }

      await _client.zonedSchedule(
        id: notificationId,
        scheduledDate: tz.TZDateTime.from(endsAtUtc.toUtc(), tz.UTC),
        notificationDetails: _notificationDetails(),
        androidScheduleMode: scheduleMode,
        title: title,
        payload: notificationPayload,
      );
    } catch (_) {}
  }

  @override
  Future<void> cancel() async {
    _cancelLinuxTimer();
    try {
      await _client.cancel(id: notificationId);
    } catch (_) {}
  }

  @override
  Future<void> dismissShown() async {
    _cancelLinuxTimer();
    try {
      // Unpackaged Windows cancel(id) only removes scheduled toasts; cancelAll clears shown ones.
      if (_platform == FocusAlertPlatform.windows) {
        await _client.cancelAll();
      } else {
        await _client.cancel(id: notificationId);
      }
    } catch (_) {}
  }

  /// Releases timers and tap stream resources held by this adapter.
  Future<void> dispose() async {
    _disposed = true;
    _cancelLinuxTimer();
    if (!_tapController.isClosed) {
      await _tapController.close();
    }
  }

  Future<void> _showNow(String title) async {
    try {
      await _client.show(
        id: notificationId,
        title: title,
        notificationDetails: _notificationDetails(),
        payload: notificationPayload,
      );
    } catch (_) {}
  }

  NotificationDetails _notificationDetails() => const NotificationDetails(
    android: AndroidNotificationDetails(
      androidChannelId,
      androidChannelName,
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
    ),
    iOS: _darwinDetails,
    macOS: _darwinDetails,
    linux: LinuxNotificationDetails(defaultActionName: linuxDefaultActionName),
    windows: WindowsNotificationDetails(),
  );

  void _handleNotificationResponse(NotificationResponse response) {
    if (_disposed || _tapController.isClosed) return;
    if (_isFocusTap(response)) {
      _tapController.add(null);
    }
  }

  bool _isFocusTap(NotificationResponse? response) {
    if (response == null) return false;
    if (response.notificationResponseType ==
        NotificationResponseType.notificationDismissed) {
      return false;
    }
    if (response.payload != null) {
      return response.payload == notificationPayload;
    }
    return response.id == notificationId;
  }

  void _cancelLinuxTimer() {
    _linuxTimer?.cancel();
    _linuxTimer = null;
  }
}
