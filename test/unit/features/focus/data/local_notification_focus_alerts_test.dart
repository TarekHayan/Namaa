import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  group('LocalNotificationFocusAlerts', () {
    test(
      'initialize configures platform settings with Darwin foreground presentation off and Windows constants',
      () async {
        final fakeClient = _FakeFocusNotificationsClient();
        final alerts = LocalNotificationFocusAlerts(
          client: fakeClient,
          platform: FocusAlertPlatform.windows,
        );

        await alerts.initialize();
        await alerts.initialize();

        expect(fakeClient.initializeCallCount, 1);
        final settings = fakeClient.initializedSettings!;
        expect(
          settings.android?.defaultIcon,
          LocalNotificationFocusAlerts.androidDefaultIcon,
        );
        expect(settings.iOS?.requestAlertPermission, isFalse);
        expect(settings.iOS?.requestSoundPermission, isFalse);
        expect(settings.iOS?.requestBadgePermission, isFalse);
        expect(settings.iOS?.defaultPresentAlert, isFalse);
        expect(settings.iOS?.defaultPresentSound, isFalse);
        expect(settings.iOS?.defaultPresentBadge, isFalse);
        expect(settings.iOS?.defaultPresentBanner, isFalse);
        expect(settings.iOS?.defaultPresentList, isFalse);
        expect(settings.macOS?.defaultPresentAlert, isFalse);
        expect(settings.macOS?.defaultPresentSound, isFalse);
        expect(settings.macOS?.defaultPresentBadge, isFalse);
        expect(
          settings.linux?.defaultActionName,
          LocalNotificationFocusAlerts.linuxDefaultActionName,
        );
        expect(
          settings.windows?.appName,
          LocalNotificationFocusAlerts.windowsAppName,
        );
        expect(
          settings.windows?.appUserModelId,
          LocalNotificationFocusAlerts.windowsAppUserModelId,
        );
        expect(
          settings.windows?.guid,
          LocalNotificationFocusAlerts.windowsGuid,
        );
        final guid = settings.windows!.guid;
        expect(guid.length, 36);
        expect(guid[8], '-');
        expect(guid[13], '-');
        expect(guid[18], '-');
        expect(guid[23], '-');

        await alerts.dispose();
      },
    );

    test(
      'Android schedules exactAllowWhileIdle when exact alarms are allowed and inexactAllowWhileIdle otherwise',
      () async {
        final fakeClient = _FakeFocusNotificationsClient()
          ..canScheduleExact = true;
        final alerts = LocalNotificationFocusAlerts(
          client: fakeClient,
          platform: FocusAlertPlatform.android,
        );
        final endsAtUtc = DateTime.utc(2026, 12, 3, 18, 25);

        await alerts.scheduleEnd(
          mode: FocusMode.focus,
          title: 'Focus session finished',
          endsAtUtc: endsAtUtc,
        );

        expect(fakeClient.scheduledCalls, hasLength(1));
        final exactCall = fakeClient.scheduledCalls.single;
        expect(exactCall.id, LocalNotificationFocusAlerts.notificationId);
        expect(exactCall.title, 'Focus session finished');
        expect(
          exactCall.payload,
          LocalNotificationFocusAlerts.notificationPayload,
        );
        expect(exactCall.scheduledDate.location, tz.UTC);
        expect(
          exactCall.scheduledDate.millisecondsSinceEpoch,
          endsAtUtc.millisecondsSinceEpoch,
        );
        expect(
          exactCall.androidScheduleMode,
          AndroidScheduleMode.exactAllowWhileIdle,
        );
        expect(
          exactCall.notificationDetails.android?.channelId,
          LocalNotificationFocusAlerts.androidChannelId,
        );
        expect(
          exactCall.notificationDetails.android?.channelName,
          LocalNotificationFocusAlerts.androidChannelName,
        );
        expect(exactCall.notificationDetails.android?.actions, isNull);
        expect(exactCall.notificationDetails.iOS?.presentAlert, isFalse);
        expect(exactCall.notificationDetails.iOS?.presentSound, isTrue);
        expect(exactCall.notificationDetails.iOS?.presentBadge, isFalse);
        expect(exactCall.notificationDetails.iOS?.presentBanner, isFalse);
        expect(exactCall.notificationDetails.iOS?.presentList, isFalse);
        expect(exactCall.notificationDetails.macOS?.presentAlert, isFalse);
        expect(exactCall.notificationDetails.macOS?.presentSound, isTrue);
        expect(exactCall.notificationDetails.macOS?.presentBadge, isFalse);
        expect(exactCall.notificationDetails.macOS?.presentBanner, isFalse);
        expect(exactCall.notificationDetails.macOS?.presentList, isFalse);

        fakeClient.canScheduleExact = false;
        await alerts.scheduleEnd(
          mode: FocusMode.focus,
          title: 'انتهت جلسة التركيز',
          endsAtUtc: endsAtUtc.add(const Duration(minutes: 5)),
        );

        expect(fakeClient.scheduledCalls, hasLength(2));
        expect(
          fakeClient.scheduledCalls.last.androidScheduleMode,
          AndroidScheduleMode.inexactAllowWhileIdle,
        );
        expect(fakeClient.scheduledCalls.last.title, 'انتهت جلسة التركيز');

        await alerts.dispose();
      },
    );

    test(
      'non-Android zonedSchedule does not query Android exact alarm permission and keeps Darwin foreground presentation off except sound',
      () async {
        final fakeClient = _FakeFocusNotificationsClient()
          ..canScheduleExact = true;
        final alerts = LocalNotificationFocusAlerts(
          client: fakeClient,
          platform: FocusAlertPlatform.iOS,
        );

        await alerts.scheduleEnd(
          mode: FocusMode.shortBreak,
          title: 'Break finished',
          endsAtUtc: DateTime.utc(2026, 12, 3, 18, 30),
        );

        expect(fakeClient.canScheduleExactCalls, 0);
        expect(fakeClient.scheduledCalls, hasLength(1));
        final call = fakeClient.scheduledCalls.single;
        expect(call.scheduledDate.location, tz.UTC);
        expect(call.notificationDetails.iOS?.presentAlert, isFalse);
        expect(call.notificationDetails.iOS?.presentSound, isTrue);
        expect(call.notificationDetails.iOS?.presentBanner, isFalse);
        expect(call.notificationDetails.iOS?.presentList, isFalse);

        await alerts.dispose();
      },
    );

    group('requestPermissionOnce', () {
      test(
        'Android requests POST_NOTIFICATIONS then opens exact alarm setting once when not allowed',
        () async {
          final fakeClient = _FakeFocusNotificationsClient()
            ..androidNotificationsPermissionResult = true
            ..canScheduleExact = false
            ..androidExactAlarmPermissionResult = false;
          final alerts = LocalNotificationFocusAlerts(
            client: fakeClient,
            platform: FocusAlertPlatform.android,
          );

          final result = await alerts.requestPermissionOnce();

          expect(result, FocusAlertPermission.granted);
          expect(fakeClient.requestAndroidNotificationsCalls, 1);
          expect(fakeClient.canScheduleExactCalls, 1);
          expect(fakeClient.requestAndroidExactAlarmsCalls, 1);
          await alerts.dispose();
        },
      );

      test(
        'Android does not request exact alarms when already allowed',
        () async {
          final fakeClient = _FakeFocusNotificationsClient()
            ..androidNotificationsPermissionResult = true
            ..canScheduleExact = true;
          final alerts = LocalNotificationFocusAlerts(
            client: fakeClient,
            platform: FocusAlertPlatform.android,
          );

          final result = await alerts.requestPermissionOnce();

          expect(result, FocusAlertPermission.granted);
          expect(fakeClient.requestAndroidNotificationsCalls, 1);
          expect(fakeClient.requestAndroidExactAlarmsCalls, 0);
          await alerts.dispose();
        },
      );

      test(
        'Android returns denied and skips exact alarm setting when notifications are denied',
        () async {
          final fakeClient = _FakeFocusNotificationsClient()
            ..androidNotificationsPermissionResult = false
            ..canScheduleExact = false;
          final alerts = LocalNotificationFocusAlerts(
            client: fakeClient,
            platform: FocusAlertPlatform.android,
          );

          final result = await alerts.requestPermissionOnce();

          expect(result, FocusAlertPermission.denied);
          expect(fakeClient.requestAndroidExactAlarmsCalls, 0);
          await alerts.dispose();
        },
      );

      test(
        'Android returns unsupported when platform plugin returns null',
        () async {
          final fakeClient = _FakeFocusNotificationsClient()
            ..androidNotificationsPermissionResult = null;
          final alerts = LocalNotificationFocusAlerts(
            client: fakeClient,
            platform: FocusAlertPlatform.android,
          );

          expect(
            await alerts.requestPermissionOnce(),
            FocusAlertPermission.unsupported,
          );
          await alerts.dispose();
        },
      );

      test(
        'Darwin requests alert and sound and maps granted, denied and unsupported',
        () async {
          for (final platform in [
            FocusAlertPlatform.iOS,
            FocusAlertPlatform.macOS,
          ]) {
            final client = _FakeFocusNotificationsClient()
              ..darwinPermissionResult = true;
            final alerts = LocalNotificationFocusAlerts(
              client: client,
              platform: platform,
            );

            expect(
              await alerts.requestPermissionOnce(),
              FocusAlertPermission.granted,
            );
            expect(client.lastDarwinAlert, isTrue);
            expect(client.lastDarwinSound, isTrue);
            expect(client.lastDarwinBadge, isFalse);

            client.darwinPermissionResult = false;
            expect(
              await alerts.requestPermissionOnce(),
              FocusAlertPermission.denied,
            );

            client.darwinPermissionResult = null;
            expect(
              await alerts.requestPermissionOnce(),
              FocusAlertPermission.unsupported,
            );

            await alerts.dispose();
          }
        },
      );

      test(
        'desktop platforms grant without prompting; other is unsupported',
        () async {
          for (final platform in [
            FocusAlertPlatform.windows,
            FocusAlertPlatform.linux,
          ]) {
            final alerts = LocalNotificationFocusAlerts(
              client: _FakeFocusNotificationsClient(),
              platform: platform,
            );
            expect(
              await alerts.requestPermissionOnce(),
              FocusAlertPermission.granted,
            );
            await alerts.dispose();
          }

          final other = LocalNotificationFocusAlerts(
            client: _FakeFocusNotificationsClient(),
            platform: FocusAlertPlatform.other,
          );
          expect(
            await other.requestPermissionOnce(),
            FocusAlertPermission.unsupported,
          );
          await other.dispose();
        },
      );
    });

    test(
      'schedulesWhenClosed is false on Linux and true on every other platform',
      () async {
        for (final platform in FocusAlertPlatform.values) {
          final alerts = LocalNotificationFocusAlerts(
            client: _FakeFocusNotificationsClient(),
            platform: platform,
          );
          expect(
            alerts.schedulesWhenClosed,
            platform != FocusAlertPlatform.linux,
          );
          await alerts.dispose();
        }
      },
    );

    test(
      'Linux scheduleEnd arms in-process timer calling show at end, and cancel disarms it',
      () {
        fakeAsync((async) {
          var now = DateTime.utc(2026, 12, 3, 12);
          final fakeClient = _FakeFocusNotificationsClient();
          final alerts = LocalNotificationFocusAlerts(
            client: fakeClient,
            platform: FocusAlertPlatform.linux,
            nowUtc: () => now,
          );

          unawaited(
            alerts.scheduleEnd(
              mode: FocusMode.focus,
              title: 'Focus session finished',
              endsAtUtc: now.add(const Duration(minutes: 5)),
            ),
          );
          async.flushMicrotasks();
          expect(fakeClient.zonedScheduleErrorCount, 0);
          expect(fakeClient.scheduledCalls, isEmpty);
          expect(fakeClient.shownCalls, isEmpty);

          async.elapse(const Duration(minutes: 4, seconds: 59));
          expect(fakeClient.shownCalls, isEmpty);

          now = now.add(const Duration(minutes: 5));
          async.elapse(const Duration(seconds: 1));
          expect(fakeClient.shownCalls, hasLength(1));
          expect(
            fakeClient.shownCalls.single.id,
            LocalNotificationFocusAlerts.notificationId,
          );
          expect(fakeClient.shownCalls.single.title, 'Focus session finished');
          expect(
            fakeClient.shownCalls.single.payload,
            LocalNotificationFocusAlerts.notificationPayload,
          );

          unawaited(
            alerts.scheduleEnd(
              mode: FocusMode.shortBreak,
              title: 'Break finished',
              endsAtUtc: now.add(const Duration(minutes: 2)),
            ),
          );
          async.flushMicrotasks();
          unawaited(alerts.cancel());
          async.flushMicrotasks();

          async.elapse(const Duration(minutes: 5));
          expect(fakeClient.shownCalls, hasLength(1));
          expect(
            fakeClient.cancelledIds,
            contains(LocalNotificationFocusAlerts.notificationId),
          );

          unawaited(alerts.dispose());
        });
      },
    );

    test(
      'cancel and dismissShown clear scheduled or shown notifications (Windows uses cancelAll on dismissShown)',
      () async {
        final windowsClient = _FakeFocusNotificationsClient();
        final windowsAlerts = LocalNotificationFocusAlerts(
          client: windowsClient,
          platform: FocusAlertPlatform.windows,
        );
        await windowsAlerts.cancel();
        expect(windowsClient.cancelledIds, [
          LocalNotificationFocusAlerts.notificationId,
        ]);
        expect(windowsClient.cancelAllCalls, 0);

        await windowsAlerts.dismissShown();
        expect(windowsClient.cancelAllCalls, 1);
        await windowsAlerts.dispose();

        final androidClient = _FakeFocusNotificationsClient();
        final androidAlerts = LocalNotificationFocusAlerts(
          client: androidClient,
          platform: FocusAlertPlatform.android,
        );
        await androidAlerts.dismissShown();
        expect(androidClient.cancelledIds, [
          LocalNotificationFocusAlerts.notificationId,
        ]);
        expect(androidClient.cancelAllCalls, 0);
        await androidAlerts.dispose();
      },
    );

    test(
      'exposes live taps (including Windows selectedNotificationAction) and launch tap, while ignoring dismissed and foreign payloads',
      () async {
        final fakeClient = _FakeFocusNotificationsClient()
          ..launchDetails = const NotificationAppLaunchDetails(
            true,
            notificationResponse: NotificationResponse(
              notificationResponseType:
                  NotificationResponseType.selectedNotificationAction,
              id: LocalNotificationFocusAlerts.notificationId,
              payload: LocalNotificationFocusAlerts.notificationPayload,
            ),
          );
        final alerts = LocalNotificationFocusAlerts(
          client: fakeClient,
          platform: FocusAlertPlatform.windows,
        );

        var tapCount = 0;
        final sub = alerts.taps.listen((_) => tapCount++);

        await alerts.initialize();
        expect(alerts.consumePendingTap(), isTrue);
        expect(alerts.consumePendingTap(), isFalse);

        fakeClient.emitTap(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            id: LocalNotificationFocusAlerts.notificationId,
            payload: LocalNotificationFocusAlerts.notificationPayload,
          ),
        );
        fakeClient.emitTap(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            id: LocalNotificationFocusAlerts.notificationId,
            payload: LocalNotificationFocusAlerts.notificationPayload,
          ),
        );
        fakeClient.emitTap(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.notificationDismissed,
            id: LocalNotificationFocusAlerts.notificationId,
            payload: LocalNotificationFocusAlerts.notificationPayload,
          ),
        );
        fakeClient.emitTap(
          const NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotification,
            id: 99,
            payload: 'other.feature.payload',
          ),
        );

        await Future<void>.delayed(Duration.zero);
        expect(tapCount, 2);

        await sub.cancel();
        await alerts.dispose();
      },
    );

    test(
      'Linux initialize skips getNotificationAppLaunchDetails because Linux throws UnimplementedError',
      () async {
        final fakeClient = _FakeFocusNotificationsClient()
          ..throwOnLaunchDetails = UnimplementedError();
        final alerts = LocalNotificationFocusAlerts(
          client: fakeClient,
          platform: FocusAlertPlatform.linux,
        );

        await expectLater(alerts.initialize(), completes);
        expect(fakeClient.launchDetailsCalls, 0);
        expect(alerts.consumePendingTap(), isFalse);
        await alerts.dispose();
      },
    );

    test('every method swallows platform errors', () async {
      final failingClient = _FakeFocusNotificationsClient()
        ..throwOnInitialize = StateError('init boom')
        ..throwOnLaunchDetails = StateError('launch boom')
        ..throwOnPermission = StateError('perm boom')
        ..throwOnSchedule = StateError('schedule boom')
        ..throwOnShow = StateError('show boom')
        ..throwOnCancel = StateError('cancel boom')
        ..throwOnCancelAll = StateError('cancelAll boom');

      final alerts = LocalNotificationFocusAlerts(
        client: failingClient,
        platform: FocusAlertPlatform.android,
      );

      await expectLater(alerts.initialize(), completes);
      expect(
        await alerts.requestPermissionOnce(),
        FocusAlertPermission.unsupported,
      );
      await expectLater(
        alerts.scheduleEnd(
          mode: FocusMode.focus,
          title: 'Focus',
          endsAtUtc: DateTime.utc(2026, 12, 3, 19),
        ),
        completes,
      );
      await expectLater(alerts.cancel(), completes);
      await expectLater(alerts.dismissShown(), completes);
      await alerts.dispose();

      final darwinAlerts = LocalNotificationFocusAlerts(
        client: failingClient,
        platform: FocusAlertPlatform.iOS,
      );
      expect(
        await darwinAlerts.requestPermissionOnce(),
        FocusAlertPermission.unsupported,
      );
      await darwinAlerts.dispose();

      final windowsAlerts = LocalNotificationFocusAlerts(
        client: failingClient,
        platform: FocusAlertPlatform.windows,
      );
      await expectLater(windowsAlerts.dismissShown(), completes);
      await windowsAlerts.dispose();

      fakeAsync((async) {
        final linuxAlerts = LocalNotificationFocusAlerts(
          client: failingClient,
          platform: FocusAlertPlatform.linux,
          nowUtc: () => DateTime.utc(2026, 12, 3, 12),
        );
        unawaited(
          linuxAlerts.scheduleEnd(
            mode: FocusMode.focus,
            title: 'Focus',
            endsAtUtc: DateTime.utc(2026, 12, 3, 12, 1),
          ),
        );
        async.elapse(const Duration(minutes: 1));
        unawaited(linuxAlerts.dispose());
      });
    });
  });
}

class _ScheduledCall {
  _ScheduledCall({
    required this.id,
    required this.scheduledDate,
    required this.notificationDetails,
    required this.androidScheduleMode,
    required this.title,
    required this.payload,
  });

  final int id;
  final tz.TZDateTime scheduledDate;
  final NotificationDetails notificationDetails;
  final AndroidScheduleMode androidScheduleMode;
  final String? title;
  final String? payload;
}

class _ShownCall {
  _ShownCall({
    required this.id,
    required this.title,
    required this.notificationDetails,
    required this.payload,
  });

  final int id;
  final String? title;
  final NotificationDetails? notificationDetails;
  final String? payload;
}

class _FakeFocusNotificationsClient implements FocusNotificationsClient {
  int initializeCallCount = 0;
  InitializationSettings? initializedSettings;
  void Function(NotificationResponse)? _onTap;
  NotificationAppLaunchDetails? launchDetails;
  int launchDetailsCalls = 0;

  bool? androidNotificationsPermissionResult = true;
  bool? canScheduleExact = false;
  bool? androidExactAlarmPermissionResult = false;
  bool? darwinPermissionResult = true;

  int requestAndroidNotificationsCalls = 0;
  int canScheduleExactCalls = 0;
  int requestAndroidExactAlarmsCalls = 0;
  bool? lastDarwinAlert;
  bool? lastDarwinSound;
  bool? lastDarwinBadge;

  final List<_ScheduledCall> scheduledCalls = <_ScheduledCall>[];
  final List<_ShownCall> shownCalls = <_ShownCall>[];
  final List<int> cancelledIds = <int>[];
  int cancelAllCalls = 0;
  int zonedScheduleErrorCount = 0;

  Object? throwOnInitialize;
  Object? throwOnLaunchDetails;
  Object? throwOnPermission;
  Object? throwOnSchedule;
  Object? throwOnShow;
  Object? throwOnCancel;
  Object? throwOnCancelAll;

  void emitTap(NotificationResponse response) {
    _onTap?.call(response);
  }

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  }) async {
    initializeCallCount += 1;
    initializedSettings = settings;
    _onTap = onDidReceiveNotificationResponse;
    if (throwOnInitialize != null) throw throwOnInitialize!;
    return true;
  }

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async {
    launchDetailsCalls += 1;
    if (throwOnLaunchDetails != null) throw throwOnLaunchDetails!;
    return launchDetails;
  }

  @override
  Future<bool?> requestAndroidNotificationsPermission() async {
    requestAndroidNotificationsCalls += 1;
    if (throwOnPermission != null) throw throwOnPermission!;
    return androidNotificationsPermissionResult;
  }

  @override
  Future<bool?> canScheduleExactAndroidNotifications() async {
    canScheduleExactCalls += 1;
    if (throwOnPermission != null) throw throwOnPermission!;
    return canScheduleExact;
  }

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async {
    requestAndroidExactAlarmsCalls += 1;
    if (throwOnPermission != null) throw throwOnPermission!;
    return androidExactAlarmPermissionResult;
  }

  @override
  Future<bool?> requestDarwinPermissions({
    required bool alert,
    required bool sound,
    required bool badge,
  }) async {
    lastDarwinAlert = alert;
    lastDarwinSound = sound;
    lastDarwinBadge = badge;
    if (throwOnPermission != null) throw throwOnPermission!;
    return darwinPermissionResult;
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails notificationDetails,
    required AndroidScheduleMode androidScheduleMode,
    String? title,
    String? payload,
  }) async {
    if (throwOnSchedule != null) {
      zonedScheduleErrorCount += 1;
      throw throwOnSchedule!;
    }
    scheduledCalls.add(
      _ScheduledCall(
        id: id,
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode: androidScheduleMode,
        title: title,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    if (throwOnShow != null) throw throwOnShow!;
    shownCalls.add(
      _ShownCall(
        id: id,
        title: title,
        notificationDetails: notificationDetails,
        payload: payload,
      ),
    );
  }

  @override
  Future<void> cancel({required int id}) async {
    if (throwOnCancel != null) throw throwOnCancel!;
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {
    if (throwOnCancelAll != null) throw throwOnCancelAll!;
    cancelAllCalls += 1;
  }
}
