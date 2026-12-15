/// The whole app on a real encrypted database (the debug-preview graph, no
/// network) for the Projects device tests: it opens, restarts on the same data,
/// and drives the screens by key.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:namma_project/app/app.dart';
import 'package:namma_project/app/composition/configure_dependencies.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/frame/app_intro_content.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/prayer/application/prayer_preferences_commands.dart';
import 'package:namma_project/features/prayer/domain/prayer_city.dart';
import 'package:namma_project/features/tasks/presentation/widgets/tasks_side_switch.dart';

/// The key of the boundary the screenshots are taken from.
const Key kProjectsAppShotKey = Key('projects_app_shot');

final class ProjectsAppHarness {
  ProjectsAppHarness({this.language = 'ar', this.shots = false});

  final String language;

  /// Wrap the app in a repaint boundary so a screenshot can be taken.
  final bool shots;

  /// Kept across restarts: it holds the database key.
  final InMemorySecureKeyValueStore vault = InMemorySecureKeyValueStore();
  late Directory temp;
  bool _open = false;

  GetIt get getIt => GetIt.instance;

  String get _dbPath =>
      [temp.path, 'foundation_encrypted.db'].join(Platform.pathSeparator);

  /// Opens the app at [size] (a logical size at 1 pixel per logical pixel).
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.viewInsets = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('namaa_projects_app_'),
    ))!;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await GetIt.instance.reset();
      await tester.runAsync(() => temp.delete(recursive: true));
    });
    await _start(tester, firstTime: true);
  }

  /// Closes the app and opens it again on the same database, as a restart.
  Future<void> restart(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await _start(tester, firstTime: false);
  }

  Future<void> _start(WidgetTester tester, {required bool firstTime}) async {
    await tester.runAsync(() async {
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: vault,
        databasePathOverride: _dbPath,
        focusNotificationsClientOverride: const NoopFocusNotificationsClient(),
        silentSounds: true,
      );
      if (firstTime) {
        final achieveIntro = AppIntroContent.of(AppWorld.achieve)!;
        await getIt<IntroStorePort>().dismiss([
          achieveIntro.welcomeId,
          for (final route in achieveIntro.cards.keys)
            achieveIntro.cardId(route),
        ]);
        await getIt<LocaleCubit>().selectLanguage(language);
        await getIt<PrayerPreferencesCommands>().confirm(
          ownerId: kPrayerPreviewAccountId,
          city: PrayerCity(
            provider: 'manual',
            providerCityId: 'cairo',
            name: 'Cairo',
            countryCode: 'EG',
            countryName: 'Egypt',
            latitude: 30.0444,
            longitude: 31.2357,
            timeZoneId: 'Africa/Cairo',
          ),
          method: 'egyptian',
          expectedRevision: null,
          nowUtc: DateTime.utc(2026, 12, 1, 9),
        );
      }
    });
    _open = true;
    await tester.pumpWidget(
      shots
          ? const RepaintBoundary(
              key: kProjectsAppShotKey,
              child: FoundationApp(),
            )
          : const FoundationApp(),
    );
  }

  bool get isOpen => _open;

  // --- waiting and tapping ---------------------------------------------------

  Future<void> pumpUntilTrue(
    WidgetTester tester,
    bool Function() done,
    String what,
  ) async {
    for (var i = 0; i < 250; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
      if (done()) return;
    }
    fail('timed out waiting for $what');
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder, [String? what]) =>
      pumpUntilTrue(
        tester,
        () => finder.evaluate().isNotEmpty,
        what ?? finder.toString(),
      );

  Future<void> pumpUntilGone(
    WidgetTester tester,
    Finder finder, [
    String? what,
  ]) => pumpUntilTrue(
    tester,
    () => finder.evaluate().isEmpty,
    'gone: ${what ?? finder}',
  );

  /// Lets animations and async reads finish.
  Future<void> settle(WidgetTester tester, [int ms = 600]) async {
    for (var elapsed = 0; elapsed < ms; elapsed += 40) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await pumpUntil(tester, target);
    await Scrollable.ensureVisible(
      tester.element(target.first),
      alignment: 0.5,
    );
    await tester.pump(const Duration(milliseconds: 100));
    final hittable = target.hitTestable();
    for (var i = 0; i < 50 && hittable.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(target.first);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tapAndWait(
    WidgetTester tester,
    Finder target,
    Finder destination, [
    String? what,
  ]) async {
    await tap(tester, target);
    await pumpUntil(tester, destination, what);
  }

  Future<void> type(WidgetTester tester, Finder field, String text) async {
    await pumpUntil(tester, field);
    await tester.enterText(field, text);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester, 300);
  }

  // --- going places ------------------------------------------------------------

  AppFrameWorld get home => AppFrameDestinations.worlds[0];
  AppFrameWorld get achieve => AppFrameDestinations.worlds[1];

  /// Opens the «إنجاز» tab of [route]: the bar tab on a phone or tablet, the
  /// side-bar item on a wide window.
  Future<void> goTab(WidgetTester tester, String route) async {
    final tab = achieve.tabFor(route)!;
    Finder target() => find.byKey(tab.key).evaluate().isNotEmpty
        ? find.byKey(tab.key)
        : find.byKey(tab.sideBarKey);
    if (target().evaluate().isEmpty) {
      await tap(tester, find.byKey(achieve.slotKey));
    }
    await tap(tester, target());
  }

  /// «إنجاز» then its Tasks tab, on the «مشاريع» side when [projects].
  Future<void> openTasks(WidgetTester tester, {bool projects = false}) async {
    await goTab(tester, kTasksRoute);
    await pumpUntil(tester, find.byKey(kTasksSideSwitchKey), 'Tasks tab');
    await tap(
      tester,
      find.byKey(projects ? kTasksSideProjectsKey : kTasksSideTasksKey),
    );
    await settle(tester);
  }
}
