import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:namma_project/app/composition/adhkar_preview_adapters.dart';
import 'package:namma_project/app/composition/configure_dependencies.dart';
import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/composition/qiyam_preview_adapters.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/composition/today_scope_resolver.dart';
import 'package:namma_project/app/composition/unconfigured_adapters.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_session_adapter.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/platform/platform_capability_reporter.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/adhkar/application/adhkar_conflict_reader.dart';
import 'package:namma_project/features/adhkar/data/drift_my_adhkar_repository.dart';
import 'package:namma_project/features/adhkar/domain/adhkar_catalog.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_cubit.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_state.dart';
import 'package:namma_project/features/adhkar/presentation/my_adhkar_cubit.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_sync_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/asset_focus_chime.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/data/supabase_focus_reader.dart';
import 'package:namma_project/features/focus/data/system_focus_clock.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/foundation/domain/foundation_entities.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_state.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_state.dart';
import 'package:namma_project/features/qiyam/application/qiyam_conflict_reader.dart';
import 'package:namma_project/features/qiyam/presentation/qiyam_cubit.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_remote_reader.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_state.dart';
import 'package:namma_project/features/today/application/today_calendar_port.dart';
import 'package:namma_project/features/today/application/today_habits_port.dart';
import 'package:namma_project/features/today/application/today_tasks_port.dart';
import 'package:namma_project/features/today/application/today_xp_port.dart';
import 'package:namma_project/features/today/presentation/today_cubit.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:timezone/timezone.dart' as tz;

class _FailingSecureStore implements SecureKeyValueStore {
  @override
  Future<String?> read(String key) async =>
      throw StateError('simulated vault failure');

  @override
  Future<void> write(String key, String value) async =>
      throw StateError('simulated vault failure');

  @override
  Future<void> delete(String key) async =>
      throw StateError('simulated vault failure');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final getIt = GetIt.instance;

  setUp(() => getIt.reset());
  tearDown(() => getIt.reset());

  group('unconfigured composition root', () {
    test('resolves all six ports as safe-fail test doubles', () async {
      await configureDependencies(
        environment: FoundationEnvironment.unconfigured,
      );

      expect(getIt<LocalStorePort>(), isA<UnconfiguredLocalStore>());
      expect(getIt<CloudSessionPort>(), isA<UnconfiguredCloudSession>());
      expect(getIt<CloudSyncPort>(), isA<UnconfiguredCloudSync>());
      expect(getIt<CredentialVaultPort>(), isA<UnconfiguredCredentialVault>());
      expect(getIt<ConnectivityPort>(), isA<UnconfiguredConnectivity>());
      expect(
        getIt<PlatformCapabilityPort>(),
        isA<UnconfiguredPlatformCapability>(),
      );
    });

    test('resolves the bootstrap, locale, and theme Cubits', () async {
      await configureDependencies(
        environment: FoundationEnvironment.unconfigured,
      );

      expect(getIt<FoundationCubit>(), isA<FoundationCubit>());
      expect(getIt<FoundationCubit>(), isNot(same(getIt<FoundationCubit>())));
      expect(getIt<LocaleCubit>(), isA<LocaleCubit>());
      expect(getIt<LocaleCubit>(), isNot(same(getIt<LocaleCubit>())));
      expect(getIt<TaskCommands>(), isA<TaskCommands>());
      expect(getIt<AwardLedgerPort>(), isA<UnconfiguredAwardLedger>());
      expect(
        getIt<TaskCompletionUnitOfWork>(),
        isA<UnconfiguredTaskCompletionUnitOfWork>(),
      );
      expect(getIt<TaskCompletionService>(), isA<TaskCompletionService>());
      expect(
        getIt<TaskAwardRemoteReaderPort>(),
        isA<UnconfiguredTaskRemoteReader>(),
      );
      final firstTasksCubit = getIt<TasksCubit>();
      final secondTasksCubit = getIt<TasksCubit>();
      expect(firstTasksCubit, isA<TasksCubit>());
      expect(firstTasksCubit, isNot(same(secondTasksCubit)));
      await firstTasksCubit.close();
      await secondTasksCubit.close();
    });

    test('port operations report a blocking configuration failure', () async {
      await configureDependencies(
        environment: FoundationEnvironment.unconfigured,
      );

      final result = await getIt<LocalStorePort>().readPreference('locale');
      final failure = result.failureOrNull;
      expect(failure, isNotNull);
      expect(failure!.category, AppFailureCategory.configuration);
      expect(failure.recoverable, isFalse);
      expect(failure.messageKey, kFoundationUnconfiguredMessageKey);
      expect(failure.technicalCause, isNull);
    });

    test('credential vault operations never return secret material', () async {
      await configureDependencies(
        environment: FoundationEnvironment.unconfigured,
      );

      final read = await getIt<CredentialVaultPort>().readSecret('db-key');
      expect(read.valueOrNull, isNull);
      expect(read.failureOrNull, isNotNull);
    });
  });

  group('normal application composition', () {
    test('local Tasks trial works without sign-in and keeps work', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'namaa_tasks_preview_',
      );
      final dbPath = <String>[
        tempDir.path,
        'foundation_encrypted.db',
      ].join(Platform.pathSeparator);
      final secureStore = InMemorySecureKeyValueStore();
      addTearDown(() async {
        await getIt.reset();
        await tempDir.delete(recursive: true);
      });

      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: secureStore,
        databasePathOverride: dbPath,
      );
      expect(getIt<CloudSessionPort>(), isA<TasksPreviewSession>());
      expect(getIt<TodayTasksPort>(), isNotNull);
      expect(getIt<TodayHabitsPort>(), isNotNull);
      expect(getIt<TodayXpPort>(), isNotNull);
      expect(getIt<TodayCalendarPort>(), isNotNull);
      final todayScope = await getIt<TodayScopeResolver>().resolveInitial();
      expect(todayScope?.taskOwnerId, kTasksPreviewAccountId);
      expect(todayScope?.habitOwnerId, isNot(kTasksPreviewAccountId));
      expect(todayScope?.prayerOwnerId, kPrayerPreviewAccountId);
      expect(getIt<PrayerPreviewSession>(), isNotNull);
      final todayCubit = getIt<TodayCubit>(param1: todayScope);
      expect(todayCubit.state.scope, same(todayScope));
      await todayCubit.close();
      expect(getIt<CloudSyncPort>(), isA<UnconfiguredCloudSync>());
      expect(getIt.isRegistered<TaskSyncService>(), isFalse);
      final session = getIt<CloudSessionPort>();
      expect((await session.initialize()).failureOrNull, isNull);
      expect(
        (await session.obtainSyncContext()).valueOrNull?.accountId,
        kTasksPreviewAccountId,
      );

      final tasksCubit = getIt<TasksCubit>();
      final ready = tasksCubit.stream
          .firstWhere((state) => state is TasksReady)
          .timeout(const Duration(seconds: 5));
      await tasksCubit.load(kTasksPreviewAccountId);
      await ready;
      final created = await tasksCubit.createTask(
        const CreateTaskInput(title: 'Trial task'),
      );
      expect(created.failureOrNull, isNull);
      final taskId = created.valueOrNull!.id;

      await tasksCubit.close();
      await getIt.reset();
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: secureStore,
        databasePathOverride: dbPath,
      );
      final restored = await getIt<TaskRepository>().readTask(
        accountId: kTasksPreviewAccountId,
        taskId: taskId,
      );
      expect(restored.valueOrNull?.title, 'Trial task');
    });

    test(
      'Mind Maps uses the Tasks preview owner and survives restart',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'namaa_maps_preview_',
        );
        final dbPath = <String>[
          tempDir.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator);
        final secureStore = InMemorySecureKeyValueStore();
        addTearDown(() async {
          await getIt.reset();
          await tempDir.delete(recursive: true);
        });
        await configureDependencies(
          environment: FoundationEnvironment.tasksPreview,
          secureStoreOverride: secureStore,
          databasePathOverride: dbPath,
        );
        expect(getIt<MapRepository>(), isA<DriftMapRepository>());
        final created = await getIt<MapCommands>().createMap(
          title: 'Preview map',
        );
        expect(created.failureOrNull, isNull);
        expect(created.valueOrNull!.ownerId, kTasksPreviewAccountId);
        final cubit = getIt<MapLibraryCubit>();
        final ready = cubit.stream.firstWhere(
          (state) => state is MapLibraryReady,
        );
        await cubit.load(kTasksPreviewAccountId);
        expect(
          (await ready as MapLibraryReady).maps.single.map.title,
          'Preview map',
        );
        await cubit.close();
        await getIt.reset();
        await configureDependencies(
          environment: FoundationEnvironment.tasksPreview,
          secureStoreOverride: secureStore,
          databasePathOverride: dbPath,
        );
        final restored = await getIt<MapRepository>().readGraph(
          ownerId: kTasksPreviewAccountId,
          mapId: created.valueOrNull!.id,
        );
        expect(
          restored.valueOrNull?.nodes.single.id,
          created.valueOrNull!.centralNodeId,
        );
      },
    );

    test('Adhkar preview counts locally with the real catalog and uploads '
        'nothing', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'namaa_adhkar_preview_',
      );
      final dbPath = <String>[
        tempDir.path,
        'foundation_encrypted.db',
      ].join(Platform.pathSeparator);
      addTearDown(() async {
        await getIt.reset();
        await tempDir.delete(recursive: true);
      });
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: dbPath,
      );
      expect(getIt<AdhkarPreviewSession>(), isNotNull);
      expect(getIt<AdhkarConflictReader>(), isNotNull);
      expect(getIt<DriftMyAdhkarRepository>(), isNotNull);
      expect(
        (await getIt<AdhkarPreviewSession>().obtainSyncContext())
            .valueOrNull
            ?.accountId,
        kAdhkarPreviewAccountId,
      );

      final cubit = getIt<AdhkarCubit>(param1: kAdhkarPreviewAccountId);
      addTearDown(cubit.close);
      await cubit.load();
      final catalog = cubit.state.catalog!;
      expect(catalog.itemsOf(AdhkarList.morning), hasLength(25));
      expect(catalog.itemsOf(AdhkarList.evening), hasLength(23));
      // No Prayer location is saved for the preview, so counting is
      // unrestricted on the device day.
      expect(cubit.state.clock?.morningCountable, isTrue);

      final first = catalog.itemsOf(AdhkarList.morning).first;
      await cubit.increment(first.itemId, cubit.state.clock!.day!);
      expect(cubit.state.countOf(first.itemId), 1);
      expect(cubit.state.itemStatus[first.itemId], AdhkarActionStatus.saved);

      final database = getIt<FoundationDatabase>();
      expect(
        await database.rawScalar('SELECT count(*) FROM adhkar_item_counts'),
        1,
        reason: 'the count is stored locally',
      );
      expect(
        await database.rawScalar('SELECT count(*) FROM pending_changes'),
        0,
        reason: 'a preview count queues nothing for upload',
      );

      final mine = getIt<MyAdhkarCubit>(param1: kAdhkarPreviewAccountId);
      addTearDown(mine.close);
      await mine.load();
      expect(mine.state.loadFailed, isFalse);
    });

    test('Qiyam preview records locally with the real supplications and '
        'uploads nothing', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'namaa_qiyam_preview_',
      );
      final dbPath = <String>[
        tempDir.path,
        'foundation_encrypted.db',
      ].join(Platform.pathSeparator);
      addTearDown(() async {
        await getIt.reset();
        await tempDir.delete(recursive: true);
      });
      await configureDependencies(
        environment: FoundationEnvironment.tasksPreview,
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: dbPath,
      );
      expect(getIt<QiyamPreviewSession>(), isNotNull);
      expect(getIt<QiyamConflictReader>(), isNotNull);
      expect(
        (await getIt<QiyamPreviewSession>().obtainSyncContext())
            .valueOrNull
            ?.accountId,
        kQiyamPreviewAccountId,
      );

      final cubit = getIt<QiyamCubit>(param1: kQiyamPreviewAccountId);
      addTearDown(cubit.close);
      await cubit.load();
      // The reviewed catalog ships the Witr supplication and the Qunut.
      expect(cubit.state.supplications.map((s) => s.id), ['s1', 's2']);
      // No Prayer location is saved for the preview, so the night follows
      // the device rule and recording works.
      expect(cubit.state.night?.editable, isTrue);

      await cubit.answerYes();
      expect(cubit.state.form?.performed, isTrue);
      expect(cubit.state.actionStatus, isNotNull);

      final database = getIt<FoundationDatabase>();
      expect(
        await database.rawScalar('SELECT count(*) FROM qiyam_nights'),
        1,
        reason: 'the record is stored locally',
      );
      expect(
        await database.rawScalar(
          "SELECT count(*) FROM xp_awards WHERE source = 'qiyam_done'",
        ),
        1,
        reason: 'the one award is stored locally',
      );
      expect(
        await database.rawScalar('SELECT count(*) FROM pending_changes'),
        0,
        reason: 'a preview record queues nothing for upload',
      );
    });

    test(
      'Focus preview initializes timer service at startup under its owner',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'namaa_focus_preview_',
        );
        addTearDown(() async {
          await getIt.reset();
          await tempDir.delete(recursive: true);
        });
        final dbPath = <String>[
          tempDir.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator);

        await configureDependencies(
          environment: FoundationEnvironment.tasksPreview,
          secureStoreOverride: InMemorySecureKeyValueStore(),
          databasePathOverride: dbPath,
        );

        expect(getIt<FocusPreviewSession>(), isNotNull);
        expect(
          (await getIt<FocusPreviewSession>().obtainSyncContext())
              .valueOrNull
              ?.accountId,
          kFocusPreviewAccountId,
        );
        expect(getIt.isRegistered<FocusTimerService>(), isTrue);
        expect(getIt<FocusAlertTitles>(), isA<LocalizedFocusAlertTitles>());
        expect(
          getIt<FocusAlertTitles>().titleFor(FocusMode.focus),
          'Focus session finished',
        );
        expect(getIt.isRegistered<FocusRemoteReader>(), isFalse);
        expect(getIt.isRegistered<FocusInboundSyncPort>(), isFalse);
        expect(getIt.isRegistered<FocusSyncService>(), isFalse);
        final service = getIt<FocusTimerService>();
        if (service.current.loadStatus != FocusTimerLoadStatus.ready) {
          await service.state.firstWhere(
            (view) => view.loadStatus == FocusTimerLoadStatus.ready,
          );
        }
        expect(service.current.owner, kFocusPreviewAccountId);
        final cubit = getIt<FocusCubit>(param1: kFocusPreviewAccountId);
        addTearDown(cubit.close);
        expect(cubit.state.timer, service.current.timer);
      },
    );

    test('default launch resolves real Foundation adapters', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'namaa_normal_launch_',
      );
      final dbPath = <String>[
        tempDir.path,
        'foundation_encrypted.db',
      ].join(Platform.pathSeparator);

      // Normal startup uses real Foundation adapters by default.
      await configureDependencies(
        secureStoreOverride: InMemorySecureKeyValueStore(),
        databasePathOverride: dbPath,
      );

      expect(getIt<LocalStorePort>(), isA<DriftLocalStore>());
      expect(getIt<CloudSessionPort>(), isA<SupabaseSessionAdapter>());
      expect(getIt.isRegistered<TodayTasksPort>(), isTrue);
      expect(getIt.isRegistered<TodayHabitsPort>(), isTrue);
      expect(getIt.isRegistered<TodayXpPort>(), isTrue);
      expect(getIt.isRegistered<TodayCalendarPort>(), isTrue);
      expect(getIt.isRegistered<TodayCubit>(), isTrue);
      expect(await getIt<TodayScopeResolver>().resolveInitial(), isNull);
      expect(getIt<CloudSyncPort>(), isA<EntityDispatchRouter>());
      expect(getIt<TaskRepository>(), isA<DriftTaskRepository>());
      expect(getIt<TaskCommands>(), isA<TaskCommands>());
      expect(getIt<AwardLedgerPort>(), isA<DriftAwardLedger>());
      expect(
        getIt<TaskCompletionUnitOfWork>(),
        isA<DriftTaskCompletionUnitOfWork>(),
      );
      expect(getIt<TaskCompletionService>(), isA<TaskCompletionService>());
      expect(getIt.isRegistered<TaskAwardRemoteReaderPort>(), isTrue);
      expect(getIt.isRegistered<TaskSyncService>(), isTrue);
      expect(getIt<FocusClockPort>(), isA<SystemFocusClock>());
      expect(getIt<FocusIdentityPort>(), isA<UuidFocusIdentity>());
      expect(getIt<FocusTimerStatePort>(), isA<PreferenceFocusTimerStore>());
      expect(getIt<FocusCompletionCommitPort>(), isNotNull);
      expect(
        getIt<FocusSessionRepository>(),
        isA<DriftFocusSessionRepository>(),
      );
      expect(getIt<CompleteFocusSession>(), isA<CompleteFocusSession>());
      expect(getIt<FocusChimePort>(), isA<AssetFocusChime>());
      expect(getIt<FocusAlertTitles>(), isA<LocalizedFocusAlertTitles>());
      expect(getIt.isRegistered<FocusTimerService>(), isTrue);
      expect(getIt.isRegistered<FocusRemoteReader>(), isTrue);
      expect(getIt.isRegistered<FocusInboundSyncPort>(), isTrue);
      expect(getIt.isRegistered<FocusSyncService>(), isTrue);
      expect(getIt.isRegistered<TasksCubit>(), isTrue);
      expect(getIt<CredentialVaultPort>(), isA<SecureCredentialVault>());
      expect(
        getIt<PlatformCapabilityPort>(),
        isA<PlatformCapabilityReporter>(),
      );
      expect(getIt<FoundationCubit>(), isA<FoundationCubit>());
      expect(getIt<LocaleCubit>(), isA<LocaleCubit>());

      // Close the opened database
      final store = getIt<LocalStorePort>() as DriftLocalStore;
      await store.database.close();
      await tempDir.delete(recursive: true);
    });

    test(
      'vault access failure reaches a safe blocking state instead of crashing',
      () async {
        await configureDependencies(secureStoreOverride: _FailingSecureStore());

        // Registers safe-fail doubles so the app remains valid.
        expect(getIt<LocalStorePort>(), isA<UnconfiguredLocalStore>());
        final cubit = getIt<FoundationCubit>();
        expect(cubit.state, isA<FoundationStartup>());

        await cubit.bootstrap();
        expect(
          cubit.state,
          anyOf(
            isA<FoundationBlockingFailure>(),
            isA<FoundationRecoverableFailure>(),
          ),
        );
      },
    );

    test(
      'database opening failure reaches a safe failure state instead of crashing',
      () async {
        await configureDependencies(
          secureStoreOverride: InMemorySecureKeyValueStore(),
          // Pointing to an invalid directory path causes database open to fail.
          databasePathOverride: '\x00invalid_db_path',
        );

        expect(getIt<LocalStorePort>(), isA<UnconfiguredLocalStore>());
        final cubit = getIt<FoundationCubit>();
        await cubit.bootstrap();
        expect(
          cubit.state,
          anyOf(
            isA<FoundationBlockingFailure>(),
            isA<FoundationRecoverableFailure>(),
          ),
        );
      },
    );

    test('can be reconfigured repeatedly without throwing', () async {
      await configureDependencies(
        environment: FoundationEnvironment.unconfigured,
      );
      await configureDependencies(environment: FoundationEnvironment.test);

      expect(getIt<LocalStorePort>(), isA<DriftLocalStore>());
      expect(getIt<CloudSessionPort>(), isA<SupabaseSessionAdapter>());

      final store = getIt<LocalStorePort>() as DriftLocalStore;
      await store.database.close();
    });

    test(
      'initializes Focus alerts once at startup and seeds saved Arabic locale before timer restore',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'namaa_focus_alerts_init_',
        );
        final dbPath = [
          tempDir.path,
          'foundation_encrypted.db',
        ].join(Platform.pathSeparator);
        final secureStore = InMemorySecureKeyValueStore();

        try {
          await configureDependencies(
            environment: FoundationEnvironment.tasksPreview,
            secureStoreOverride: secureStore,
            databasePathOverride: dbPath,
          );
          await getIt<LocalStorePort>().savePreference(
            FoundationPreferenceKey.locale.name,
            'ar',
          );
          final runningTimer = FocusTimer.initial().start(
            DateTime.now().toUtc(),
            '00000000-0000-4000-8000-000000000099',
          );
          await getIt<FocusTimerStatePort>().save(
            FocusTimerSnapshot(
              owner: kFocusPreviewAccountId,
              timer: runningTimer,
            ),
          );

          final fakeClient = _CompositionFakeNotificationsClient();
          await configureDependencies(
            environment: FoundationEnvironment.tasksPreview,
            secureStoreOverride: secureStore,
            databasePathOverride: dbPath,
            focusNotificationsClientOverride: fakeClient,
          );

          expect(fakeClient.initializeCalls, 1);
          expect(getIt<FocusAlertPort>(), isA<LocalNotificationFocusAlerts>());
          expect(
            getIt<FocusAlertTitles>().titleFor(FocusMode.focus),
            'انتهت جلسة التركيز',
          );
          // The end alert is scheduled only in the background (one sound per end).
          await getIt<FocusTimerService>().setAppForeground(false);
          // Linux arms an in-process timer instead of a scheduled notification,
          // so the client sees no zonedSchedule call there.
          if (!Platform.isLinux) {
            await _waitUntil(
              () => fakeClient.scheduledTitles.isNotEmpty,
              'the end alert to be scheduled',
            );
            expect(fakeClient.scheduledTitles, contains('انتهت جلسة التركيز'));
          }

          // Invalid/unsupported stored locale falls back to English like LocaleCubit.
          await getIt<LocalStorePort>().savePreference(
            FoundationPreferenceKey.locale.name,
            'fr',
          );
          final fallbackClient = _CompositionFakeNotificationsClient();
          await configureDependencies(
            environment: FoundationEnvironment.tasksPreview,
            secureStoreOverride: secureStore,
            databasePathOverride: dbPath,
            focusNotificationsClientOverride: fallbackClient,
          );
          expect(
            getIt<FocusAlertTitles>().titleFor(FocusMode.focus),
            'Focus session finished',
          );
          await getIt<FocusTimerService>().setAppForeground(false);
          if (!Platform.isLinux) {
            await _waitUntil(
              () => fallbackClient.scheduledTitles.isNotEmpty,
              'the end alert to be scheduled',
            );
            expect(
              fallbackClient.scheduledTitles,
              contains('Focus session finished'),
            );
          }
        } finally {
          await getIt.reset();
          await tempDir.delete(recursive: true);
        }
      },
    );
  });
}

/// Polls [done] until it holds, failing after a bounded real-time deadline.
Future<void> _waitUntil(bool Function() done, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

class _CompositionFakeNotificationsClient implements FocusNotificationsClient {
  int initializeCalls = 0;
  final List<String?> scheduledTitles = <String?>[];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    void Function(NotificationResponse response)?
    onDidReceiveNotificationResponse,
  }) async {
    initializeCalls += 1;
    return true;
  }

  @override
  Future<NotificationAppLaunchDetails?>
  getNotificationAppLaunchDetails() async => null;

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
  }) async {
    scheduledTitles.add(title);
  }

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
