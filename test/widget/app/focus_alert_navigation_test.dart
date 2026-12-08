import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:namma_project/app/app.dart';
import 'package:namma_project/app/composition/configure_dependencies.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  Future<void> pumpUntilTrue(
    WidgetTester tester,
    bool Function() done,
    String what,
  ) async {
    for (var i = 0; i < 150; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
      if (done()) return;
    }
    fail('timed out waiting for $what');
  }

  testWidgets('tapping a live Focus notification navigates to Focus route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('namaa_focus_tap_live_'),
    ))!;
    addTearDown(() async {
      await GetIt.instance.reset();
      await tester.runAsync(() => temp.delete(recursive: true));
    });

    final fakeClient = _WidgetFakeNotificationsClient();
    await tester.runAsync(
      () => configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: [
          temp.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator),
        focusNotificationsClientOverride: fakeClient,
      ),
    );

    await tester.pumpWidget(const FoundationApp());
    await pumpUntilTrue(
      tester,
      () => find.byIcon(Icons.wb_sunny_rounded).evaluate().isNotEmpty,
      'Home hub loaded',
    );
    expect(find.byKey(kFocusScreenKey), findsNothing);

    fakeClient.emitTap(
      const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        id: LocalNotificationFocusAlerts.notificationId,
        payload: LocalNotificationFocusAlerts.notificationPayload,
      ),
    );

    await pumpUntilTrue(
      tester,
      () => find.byKey(kFocusScreenKey).evaluate().isNotEmpty,
      'Focus screen after live notification tap',
    );
    expect(find.byKey(kFocusScreenKey), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets(
    'launching from a Focus notification opens directly on Focus route',
    // Linux has no launch-details lookup, so a launch tap cannot occur there.
    skip: Platform.isLinux,
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final temp = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('namaa_focus_tap_launch_'),
      ))!;
      addTearDown(() async {
        await GetIt.instance.reset();
        await tester.runAsync(() => temp.delete(recursive: true));
      });

      final fakeClient = _WidgetFakeNotificationsClient()
        ..launchDetails = const NotificationAppLaunchDetails(
          true,
          notificationResponse: NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            id: LocalNotificationFocusAlerts.notificationId,
            payload: LocalNotificationFocusAlerts.notificationPayload,
          ),
        );

      await tester.runAsync(
        () => configureDependencies(
          environment: FoundationEnvironment.tasksPreview,
          secureStoreOverride: InMemorySecureKeyValueStore(),
          databasePathOverride: [
            temp.path,
            'foundation_encrypted.db',
          ].join(Platform.pathSeparator),
          focusNotificationsClientOverride: fakeClient,
        ),
      );

      await tester.pumpWidget(const FoundationApp());
      await pumpUntilTrue(
        tester,
        () => find.byKey(kFocusScreenKey).evaluate().isNotEmpty,
        'Focus screen after launch notification tap',
      );
      // Stay settled across LocaleCubit restoration (frame 2 router rebuild).
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(kFocusScreenKey), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    },
  );
}

class _WidgetFakeNotificationsClient implements FocusNotificationsClient {
  NotificationAppLaunchDetails? launchDetails;
  void Function(NotificationResponse)? _onTap;

  void emitTap(NotificationResponse response) {
    _onTap?.call(response);
  }

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  }) async {
    _onTap = onDidReceiveNotificationResponse;
    return true;
  }

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => launchDetails;

  @override
  Future<bool?> requestAndroidNotificationsPermission() async => true;

  @override
  Future<bool?> canScheduleExactAndroidNotifications() async => false;

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async => false;

  @override
  Future<bool?> requestDarwinPermissions({
    required bool alert,
    required bool sound,
    required bool badge,
  }) async => true;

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
