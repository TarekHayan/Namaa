/// The Foundation composition root: the one place where ports are bound to
/// adapters.
///
/// Domain never registers or resolves SDK instances; only this composition
/// surface wires implementations behind the ports
/// (specs/001-namaa-foundation/plan.md, Structure Decision).
///
/// Environment wiring (US1, T037):
/// - `unconfigured` keeps the safe-fail doubles.
/// - `test` wires the real adapters against the local Supabase stack with an
///   in-memory vault and a temporary encrypted database.
/// - `local` and `nonProduction` wire the real adapters: OS-protected vault,
///   application-support encrypted database, and Supabase adapters bound to
///   the validated environment configuration. A missing or invalid cloud
///   configuration degrades to the safe-fail cloud adapters so the app still
///   boots into a safe state.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:get_it/get_it.dart';
import 'package:namma_project/app/composition/adhkar_preview_adapters.dart';
import 'package:namma_project/app/composition/adhkar_qiyam_supplications_adapter.dart';
import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/app/composition/overview_preview_xp_adapter.dart';
import 'package:namma_project/app/composition/prayer_adhkar_times_adapter.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/composition/prayer_preview_xp_adapter.dart';
import 'package:namma_project/app/composition/prayer_qiyam_night_adapter.dart';
import 'package:namma_project/app/composition/project_task_readers.dart';
import 'package:namma_project/app/composition/qiyam_preview_adapters.dart';
import 'package:namma_project/app/composition/silent_sounds.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/composition/today_scope_resolver.dart';
import 'package:namma_project/app/composition/unconfigured_adapters.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/theme/app_digits.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/core/application/synchronization_engine.dart';
import 'package:namma_project/core/data/cloud/supabase/secure_supabase_storage.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_environment.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_session_adapter.dart';
import 'package:namma_project/core/data/cloud/supabase/supabase_sync_adapter.dart';
import 'package:namma_project/core/data/local/adhkar_unit_of_work.dart';
import 'package:namma_project/core/data/local/drift_local_store.dart';
import 'package:namma_project/core/data/local/focus_unit_of_work.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/local_intro_store.dart';
import 'package:namma_project/core/data/local/prayer_report_unit_of_work.dart';
import 'package:namma_project/core/data/local/qiyam_unit_of_work.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/core/data/sync/entity_dispatch_router.dart';
import 'package:namma_project/core/data/sync/synchronization_coordinator.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';
import 'package:namma_project/core/platform/connectivity_adapter.dart';
import 'package:namma_project/core/platform/default_connectivity_port.dart';
import 'package:namma_project/core/platform/platform_capability_reporter.dart';
import 'package:namma_project/core/platform/secure_credential_vault.dart';
import 'package:namma_project/features/achieve_overview/application/overview_ports.dart';
import 'package:namma_project/features/achieve_overview/data/focus_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/data/habits_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/data/projects_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/data/tasks_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/data/xp_overview_adapter.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/adhkar/application/adhkar_catalog_port.dart';
import 'package:namma_project/features/adhkar/application/adhkar_clock_port.dart';
import 'package:namma_project/features/adhkar/application/adhkar_commands.dart';
import 'package:namma_project/features/adhkar/application/adhkar_conflict_reader.dart';
import 'package:namma_project/features/adhkar/application/adhkar_identity_port.dart';
import 'package:namma_project/features/adhkar/application/adhkar_inbound_sync_port.dart';
import 'package:namma_project/features/adhkar/application/adhkar_repository.dart';
import 'package:namma_project/features/adhkar/application/adhkar_streak_service.dart';
import 'package:namma_project/features/adhkar/application/adhkar_sync_service.dart';
import 'package:namma_project/features/adhkar/application/adhkar_times_port.dart';
import 'package:namma_project/features/adhkar/application/my_adhkar_commands.dart';
import 'package:namma_project/features/adhkar/application/my_adhkar_identity_port.dart';
import 'package:namma_project/features/adhkar/application/my_adhkar_inbound_sync_port.dart';
import 'package:namma_project/features/adhkar/application/my_adhkar_repository.dart';
import 'package:namma_project/features/adhkar/data/adhkar_inbound_synchronizer.dart';
import 'package:namma_project/features/adhkar/data/adhkar_reconciler.dart';
import 'package:namma_project/features/adhkar/data/asset_adhkar_catalog.dart';
import 'package:namma_project/features/adhkar/data/drift_adhkar_repository.dart';
import 'package:namma_project/features/adhkar/data/drift_my_adhkar_repository.dart';
import 'package:namma_project/features/adhkar/data/my_adhkar_inbound_synchronizer.dart';
import 'package:namma_project/features/adhkar/data/my_adhkar_reconciler.dart';
import 'package:namma_project/features/adhkar/data/supabase_adhkar_gateway.dart';
import 'package:namma_project/features/adhkar/data/supabase_adhkar_reader.dart';
import 'package:namma_project/features/adhkar/data/supabase_adhkar_sync_adapter.dart';
import 'package:namma_project/features/adhkar/data/supabase_my_adhkar_gateway.dart';
import 'package:namma_project/features/adhkar/data/supabase_my_adhkar_reader.dart';
import 'package:namma_project/features/adhkar/data/supabase_my_adhkar_sync_adapter.dart';
import 'package:namma_project/features/adhkar/data/system_adhkar_clock.dart';
import 'package:namma_project/features/adhkar/data/uuid_adhkar_identity.dart';
import 'package:namma_project/features/adhkar/data/uuid_my_adhkar_identity.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_cubit.dart';
import 'package:namma_project/features/adhkar/presentation/my_adhkar_cubit.dart';
import 'package:namma_project/features/focus/application/complete_focus_session.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/application/focus_chime_port.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_completion_commit_port.dart';
import 'package:namma_project/features/focus/application/focus_display_port.dart';
import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:namma_project/features/focus/application/focus_inbound_sync_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_sync_service.dart';
import 'package:namma_project/features/focus/application/focus_task_actions_port.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_coordinator.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_state_port.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/application/focus_timer_state_port.dart';
import 'package:namma_project/features/focus/data/asset_focus_chime.dart';
import 'package:namma_project/features/focus/data/drift_focus_session_repository.dart';
import 'package:namma_project/features/focus/data/focus_inbound_synchronizer.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/data/preference_focus_task_plan_store.dart';
import 'package:namma_project/features/focus/data/preference_focus_timer_store.dart';
import 'package:namma_project/features/focus/data/supabase_focus_gateway.dart';
import 'package:namma_project/features/focus/data/supabase_focus_reader.dart';
import 'package:namma_project/features/focus/data/supabase_focus_sync_adapter.dart';
import 'package:namma_project/features/focus/data/system_focus_clock.dart';
import 'package:namma_project/features/focus/data/system_focus_display.dart';
import 'package:namma_project/features/focus/data/tasks_focus_actions_adapter.dart';
import 'package:namma_project/features/focus/data/tasks_focus_adapter.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/foundation/application/foundation_use_cases.dart';
import 'package:namma_project/features/foundation/application/locale_preferences.dart';
import 'package:namma_project/features/foundation/domain/foundation_entities.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_state.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/synchronization_cubit.dart';
import 'package:namma_project/features/habits/application/habit_commands.dart';
import 'package:namma_project/features/habits/application/habit_reconciliation.dart';
import 'package:namma_project/features/habits/application/habit_remote_reader.dart';
import 'package:namma_project/features/habits/application/habit_repository.dart';
import 'package:namma_project/features/habits/application/habit_sound_port.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';
import 'package:namma_project/features/habits/application/habit_sync_service.dart';
import 'package:namma_project/features/habits/data/asset_habit_sound.dart';
import 'package:namma_project/features/habits/data/drift_habit_repository.dart';
import 'package:namma_project/features/habits/data/habit_payload_codec.dart';
import 'package:namma_project/features/habits/data/habit_reconciler.dart';
import 'package:namma_project/features/habits/data/supabase_habit_reader.dart';
import 'package:namma_project/features/habits/data/supabase_habit_sync_adapter.dart';
import 'package:namma_project/features/habits/domain/habit.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/application/map_reconciliation.dart';
import 'package:namma_project/features/mind_maps/application/map_remote_reader.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/application/map_sync_service.dart';
import 'package:namma_project/features/mind_maps/data/drift_map_repository.dart';
import 'package:namma_project/features/mind_maps/data/map_payload_codec.dart';
import 'package:namma_project/features/mind_maps/data/map_reconciler.dart';
import 'package:namma_project/features/mind_maps/data/supabase_map_reader.dart';
import 'package:namma_project/features/mind_maps/data/supabase_map_sync_adapter.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/prayer/application/prayer_annual_schedule_port.dart';
import 'package:namma_project/features/prayer/application/prayer_clock_port.dart';
import 'package:namma_project/features/prayer/application/prayer_conflict_reader.dart';
import 'package:namma_project/features/prayer/application/prayer_context_service.dart';
import 'package:namma_project/features/prayer/application/prayer_day_boundaries.dart';
import 'package:namma_project/features/prayer/application/prayer_device_location_port.dart';
import 'package:namma_project/features/prayer/application/prayer_inbound_sync_port.dart';
import 'package:namma_project/features/prayer/application/prayer_preferences_commands.dart';
import 'package:namma_project/features/prayer/application/prayer_preferences_port.dart';
import 'package:namma_project/features/prayer/application/prayer_report_commands.dart';
import 'package:namma_project/features/prayer/application/prayer_report_identity_port.dart';
import 'package:namma_project/features/prayer/application/prayer_report_unit_of_work.dart';
import 'package:namma_project/features/prayer/application/prayer_repository.dart';
import 'package:namma_project/features/prayer/application/prayer_schedule_calculator_port.dart';
import 'package:namma_project/features/prayer/application/prayer_sync_service.dart';
import 'package:namma_project/features/prayer/data/adhan_prayer_calculator.dart';
import 'package:namma_project/features/prayer/data/aladhan_annual_schedule.dart';
import 'package:namma_project/features/prayer/data/drift_prayer_preferences.dart';
import 'package:namma_project/features/prayer/data/drift_prayer_repository.dart';
import 'package:namma_project/features/prayer/data/geolocator_prayer_location.dart';
import 'package:namma_project/features/prayer/data/prayer_day_boundaries_reader.dart';
import 'package:namma_project/features/prayer/data/prayer_inbound_synchronizer.dart';
import 'package:namma_project/features/prayer/data/prayer_reconciler.dart';
import 'package:namma_project/features/prayer/data/supabase_prayer_gateway.dart';
import 'package:namma_project/features/prayer/data/supabase_prayer_reader.dart';
import 'package:namma_project/features/prayer/data/supabase_prayer_sync_adapter.dart';
import 'package:namma_project/features/prayer/data/uuid_prayer_report_identity.dart';
import 'package:namma_project/features/prayer/data/zoned_prayer_clock.dart';
import 'package:namma_project/features/prayer/presentation/prayer_cubit.dart';
import 'package:namma_project/features/project_map/application/detach_task_links.dart';
import 'package:namma_project/features/project_map/application/linked_pair_reconciler.dart';
import 'package:namma_project/features/project_map/application/map_project_bridge.dart';
import 'package:namma_project/features/project_map/application/mirroring_map_repository.dart';
import 'package:namma_project/features/project_map/application/mirroring_project_repository.dart';
import 'package:namma_project/features/project_map/application/mirroring_task_repository.dart';
import 'package:namma_project/features/project_map/application/pair_store.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_names_port.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/application/project_sync_ports.dart';
import 'package:namma_project/features/projects/application/project_sync_service.dart';
import 'package:namma_project/features/projects/application/repository_project_names_port.dart';
import 'package:namma_project/features/projects/data/asset_completion_sound.dart';
import 'package:namma_project/features/projects/data/deleted_project_cleanup.dart';
import 'package:namma_project/features/projects/data/drift_project_repository.dart';
import 'package:namma_project/features/projects/data/drift_project_sync_store.dart';
import 'package:namma_project/features/projects/data/local_completion_sound_preference.dart';
import 'package:namma_project/features/projects/data/project_reconciler.dart';
import 'package:namma_project/features/projects/data/supabase_project_reader.dart';
import 'package:namma_project/features/projects/data/supabase_project_sync_adapter.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/qiyam/application/qiyam_clock_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_conflict_reader.dart';
import 'package:namma_project/features/qiyam/application/qiyam_identity_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_inbound_sync_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_night_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_repository.dart';
import 'package:namma_project/features/qiyam/application/qiyam_supplications_port.dart';
import 'package:namma_project/features/qiyam/application/qiyam_sync_service.dart';
import 'package:namma_project/features/qiyam/application/save_qiyam_night.dart';
import 'package:namma_project/features/qiyam/data/drift_qiyam_repository.dart';
import 'package:namma_project/features/qiyam/data/qiyam_inbound_synchronizer.dart';
import 'package:namma_project/features/qiyam/data/qiyam_reconciler.dart';
import 'package:namma_project/features/qiyam/data/supabase_qiyam_gateway.dart';
import 'package:namma_project/features/qiyam/data/supabase_qiyam_reader.dart';
import 'package:namma_project/features/qiyam/data/supabase_qiyam_sync_adapter.dart';
import 'package:namma_project/features/qiyam/data/system_qiyam_clock.dart';
import 'package:namma_project/features/qiyam/data/uuid_qiyam_identity.dart';
import 'package:namma_project/features/qiyam/presentation/qiyam_cubit.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart'
    show newUuidV4;
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_completion_unit_of_work.dart';
import 'package:namma_project/features/tasks/application/task_placement_names.dart';
import 'package:namma_project/features/tasks/application/task_reconciliation.dart';
import 'package:namma_project/features/tasks/application/task_remote_reader.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/application/task_sync_service.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/supabase_task_reader.dart';
import 'package:namma_project/features/tasks/data/supabase_task_sync_adapter.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/data/task_reconciler.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/today/application/today_actions.dart';
import 'package:namma_project/features/today/application/today_adhkar_qiyam_port.dart';
import 'package:namma_project/features/today/application/today_calendar_port.dart';
import 'package:namma_project/features/today/application/today_habits_port.dart';
import 'package:namma_project/features/today/application/today_prayer_port.dart';
import 'package:namma_project/features/today/application/today_tasks_port.dart';
import 'package:namma_project/features/today/application/today_xp_port.dart';
import 'package:namma_project/features/today/data/adhkar_qiyam_today_adapter.dart';
import 'package:namma_project/features/today/data/habits_today_adapter.dart';
import 'package:namma_project/features/today/data/prayer_today_adapter.dart';
import 'package:namma_project/features/today/data/system_today_calendar.dart';
import 'package:namma_project/features/today/data/tasks_today_adapter.dart';
import 'package:namma_project/features/today/data/xp_today_adapter.dart';
import 'package:namma_project/features/today/domain/today_scope.dart';
import 'package:namma_project/features/today/presentation/today_cubit.dart';
import 'package:namma_project/features/xp/application/award_ledger.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// The bundled, owner-approved Adhkar catalog (T006).
const String kAdhkarCatalogAsset = 'assets/religious/adhkar_catalog_v1.json';

/// The environments the composition root can prepare.
enum FoundationEnvironment {
  unconfigured,
  local,
  test,
  nonProduction,
  tasksPreview,
}

/// Configures the dependency graph for [environment].
Future<void> configureDependencies({
  FoundationEnvironment environment = FoundationEnvironment.local,
  SecureKeyValueStore? secureStoreOverride,
  String? databasePathOverride,
  @visibleForTesting FocusNotificationsClient? focusNotificationsClientOverride,
  @visibleForTesting FocusDisplayPort? focusDisplayOverride,
  @visibleForTesting bool silentSounds = false,
}) async {
  useLatinDigits();
  final getIt = GetIt.instance;
  await getIt.reset();

  if (environment == FoundationEnvironment.unconfigured ||
      (environment == FoundationEnvironment.tasksPreview && kReleaseMode)) {
    _registerSafeFail(getIt);
    _registerUseCasesAndCubits(getIt);
    return;
  }

  // -- Real adapter wiring (test / local / nonProduction) -------------------

  try {
    final secureStore =
        secureStoreOverride ??
        (environment == FoundationEnvironment.test
            ? InMemorySecureKeyValueStore()
            : FlutterSecureKeyValueStore());
    final vault = SecureCredentialVault(store: secureStore);
    getIt.registerLazySingleton<CredentialVaultPort>(() => vault);

    final key = await resolveDatabaseKey(vault);
    final dbPath = databasePathOverride ?? await _databasePath(environment);
    final database = await FoundationDatabase.openEncrypted(
      path: dbPath,
      key: key,
    );
    getIt.registerSingleton<FoundationDatabase>(
      database,
      dispose: (value) => value.close(),
    );
    final preview = environment == FoundationEnvironment.tasksPreview;
    getIt.registerLazySingleton<PrayerPreferencesPort>(
      () => DriftPrayerPreferences(database),
    );
    final prayerRepository = DriftPrayerRepository(database);
    getIt.registerLazySingleton<PrayerRepository>(() => prayerRepository);
    getIt.registerLazySingleton<DriftPrayerRepository>(() => prayerRepository);
    // Adhkar/Qiyam stores (schema v10/v11). The Adhkar graph is registered
    // below with the Prayer schedule it depends on (T034); the Qiyam graph
    // is registered with it too (T049).
    final adhkarRepository = DriftAdhkarRepository(database);
    getIt.registerLazySingleton<AdhkarRepository>(() => adhkarRepository);
    getIt.registerLazySingleton<DriftAdhkarRepository>(() => adhkarRepository);
    getIt.registerLazySingleton<AdhkarConflictReader>(() => adhkarRepository);
    final qiyamRepository = DriftQiyamRepository(database);
    getIt.registerLazySingleton<QiyamRepository>(() => qiyamRepository);
    getIt.registerLazySingleton<DriftQiyamRepository>(() => qiyamRepository);
    getIt.registerLazySingleton<QiyamConflictReader>(() => qiyamRepository);
    final myAdhkarRepository = DriftMyAdhkarRepository(database);
    getIt.registerLazySingleton<MyAdhkarRepository>(() => myAdhkarRepository);
    getIt.registerLazySingleton<DriftMyAdhkarRepository>(
      () => myAdhkarRepository,
    );
    getIt.registerLazySingleton<PrayerConflictReader>(() => prayerRepository);
    getIt.registerLazySingleton<PrayerReportIdentityPort>(
      UuidPrayerReportIdentity.new,
    );
    getIt.registerLazySingleton<PrayerClockPort>(ZonedPrayerClock.new);
    getIt.registerLazySingleton<PrayerScheduleCalculatorPort>(
      AdhanPrayerCalculator.new,
    );
    getIt.registerLazySingleton<PrayerAnnualSchedulePort>(
      () => AlAdhanAnnualSchedule(database),
    );
    getIt.registerLazySingleton<PrayerPreferencesCommands>(
      () => PrayerPreferencesCommands(getIt<PrayerPreferencesPort>()),
    );
    getIt.registerLazySingleton<PrayerDeviceLocationPort>(
      GeolocatorPrayerLocation.new,
    );
    getIt.registerLazySingleton<PrayerContextService>(
      () => PrayerContextService(
        preferences: getIt<PrayerPreferencesPort>(),
        reports: getIt<PrayerRepository>(),
        calculator: getIt<PrayerScheduleCalculatorPort>(),
        annualSchedules: getIt<PrayerAnnualSchedulePort>(),
        clock: getIt<PrayerClockPort>(),
      ),
    );
    getIt.registerFactoryParam<PrayerCubit, String, void>(
      (ownerId, _) => PrayerCubit(
        context: getIt<PrayerContextService>(),
        ownerId: ownerId,
        onReportSaved: preview
            ? null
            : () => unawaited(getIt<PrayerSyncService>().synchronize()),
        reportCommands: (scopeValidator, ownerValidator) =>
            PrayerReportCommands(
              ownerId: ownerId,
              repository: getIt<PrayerRepository>(),
              unitOfWork: getIt<PrayerReportUnitOfWork>(),
              identity: getIt<PrayerReportIdentityPort>(),
              clock: getIt<PrayerClockPort>(),
              isCurrentScope: scopeValidator,
              isCurrentOwnerContext: ownerValidator,
              queueForSync: !preview,
            ),
      ),
    );
    final localStore = DriftLocalStore(database);
    getIt.registerLazySingleton<LocalStorePort>(() => localStore);
    // One instance for the whole app: it keeps the dismissed intros in
    // memory, so the frame and the preferences sheet must share it.
    getIt.registerLazySingleton<IntroStorePort>(
      () => LocalIntroStore(localStore),
    );
    const taskCodec = TaskPayloadCodec();
    const habitCodec = HabitPayloadCodec();
    getIt.registerLazySingleton<TaskPayloadCodec>(() => taskCodec);

    final cloud = preview
        ? null
        : await _cloudSessionFor(environment, secureStore: secureStore);
    final session = preview ? const TasksPreviewSession() : cloud!.adapter;
    getIt.registerLazySingleton<CloudSessionPort>(() => session);
    if (preview) {
      getIt.registerLazySingleton<HabitsPreviewSession>(
        () => const HabitsPreviewSession(),
      );
      getIt.registerLazySingleton<PrayerPreviewSession>(
        () => const PrayerPreviewSession(),
      );
      getIt.registerLazySingleton<AdhkarPreviewSession>(
        () => const AdhkarPreviewSession(),
      );
      getIt.registerLazySingleton<QiyamPreviewSession>(
        () => const QiyamPreviewSession(),
      );
      getIt.registerLazySingleton<FocusPreviewSession>(
        () => const FocusPreviewSession(),
      );
    }
    if (preview) {
      getIt.registerLazySingleton<CloudSyncPort>(() => UnconfiguredCloudSync());
      getIt.registerLazySingleton<TaskRemoteReaderPort>(
        () => UnconfiguredTaskRemoteReader(),
      );
      getIt.registerLazySingleton<TaskAwardRemoteReaderPort>(
        () => UnconfiguredTaskRemoteReader(),
      );
    } else {
      final foundationSync = SupabaseSyncAdapter(
        gateway: SupabaseProbeGatewayImpl(cloud!.client),
      );
      final taskGateway = SupabaseTaskGatewayImpl(cloud.client);
      final taskSyncAdapter = SupabaseTaskSyncAdapter(gateway: taskGateway);
      final habitGateway = SupabaseHabitGatewayImpl(cloud.client);
      final habitAdapter = SupabaseHabitSyncAdapter(gateway: habitGateway);
      final mapGateway = SupabaseMapGatewayImpl(cloud.client);
      final mapAdapter = SupabaseMapSyncAdapter(gateway: mapGateway);
      final projectGateway = SupabaseProjectGatewayImpl(cloud.client);
      final projectAdapter = SupabaseProjectSyncAdapter(
        gateway: projectGateway,
      );
      final prayerGateway = SupabasePrayerGatewayImpl(cloud.client);
      final prayerAdapter = SupabasePrayerSyncAdapter(
        gateway: prayerGateway,
        repository: prayerRepository,
      );
      final adhkarGateway = SupabaseAdhkarGatewayImpl(cloud.client);
      final adhkarAdapter = SupabaseAdhkarSyncAdapter(
        gateway: adhkarGateway,
        repository: adhkarRepository,
      );
      final qiyamGateway = SupabaseQiyamGatewayImpl(cloud.client);
      final qiyamAdapter = SupabaseQiyamSyncAdapter(
        gateway: qiyamGateway,
        repository: qiyamRepository,
      );
      final myAdhkarGateway = SupabaseMyAdhkarGatewayImpl(cloud.client);
      final myAdhkarAdapter = SupabaseMyAdhkarSyncAdapter(
        gateway: myAdhkarGateway,
        repository: myAdhkarRepository,
      );
      final focusGateway = SupabaseFocusGatewayImpl(cloud.client);
      getIt.registerLazySingleton<MyAdhkarInboundSyncPort>(
        () => MyAdhkarInboundSynchronizer(
          reader: SupabaseMyAdhkarReader(
            SupabaseMyAdhkarPageSource(cloud.client),
          ),
          reconciler: MyAdhkarReconciler(
            repository: myAdhkarRepository,
            localStore: localStore,
          ),
        ),
      );
      getIt.registerLazySingleton<SupabaseTaskGateway>(() => taskGateway);
      getIt.registerLazySingleton<SupabaseHabitGateway>(() => habitGateway);
      getIt.registerLazySingleton<SupabaseMapGateway>(() => mapGateway);
      getIt.registerLazySingleton<SupabaseProjectGateway>(() => projectGateway);
      getIt.registerLazySingleton<SupabasePrayerGateway>(() => prayerGateway);
      getIt.registerLazySingleton<CloudSyncPort>(
        () => EntityDispatchRouter(
          foundationAdapter: foundationSync,
          taskAdapter: taskSyncAdapter,
          habitAdapter: habitAdapter,
          habitDayAdapter: habitAdapter,
          mapAdapter: mapAdapter,
          projectAdapter: projectAdapter,
          prayerAdapter: prayerAdapter,
          adhkarAdapter: adhkarAdapter,
          qiyamAdapter: qiyamAdapter,
          myAdhkarAdapter: myAdhkarAdapter,
          focusAdapter: SupabaseFocusSyncAdapter(
            gateway: focusGateway,
            repository: getIt<DriftFocusSessionRepository>(),
          ),
        ),
      );
      final taskReader = SupabaseTaskReader(
        gateway: taskGateway,
        codec: taskCodec,
      );
      getIt.registerLazySingleton<TaskRemoteReaderPort>(() => taskReader);
      getIt.registerLazySingleton<TaskAwardRemoteReaderPort>(() => taskReader);
      getIt.registerLazySingleton<HabitRemoteReaderPort>(
        () => SupabaseHabitReader(gateway: habitGateway),
      );
      getIt.registerLazySingleton<ProjectRemoteReaderPort>(
        () => SupabaseProjectReader(gateway: projectGateway),
      );
      getIt.registerLazySingleton<MapRemoteReaderPort>(
        () => SupabaseMapReader(gateway: mapGateway),
      );
      getIt.registerLazySingleton<PrayerRemoteReader>(
        () => SupabasePrayerReader(cloud.client),
      );
      getIt.registerLazySingleton<AdhkarRemoteReader>(
        () => SupabaseAdhkarReader(cloud.client),
      );
      getIt.registerLazySingleton<QiyamRemoteReader>(
        () => SupabaseQiyamReader(cloud.client),
      );
      getIt.registerLazySingleton<FocusRemoteReader>(
        () => SupabaseFocusReader(cloud.client),
      );
    }

    getIt.registerLazySingleton<ConnectivityPort>(
      () => environment == FoundationEnvironment.test || preview
          ? DefaultConnectivityPort()
          : ConnectivityAdapter(Connectivity()),
    );
    getIt.registerLazySingleton<PlatformCapabilityPort>(
      () => PlatformCapabilityReporter(
        encryptedLocalStoreProbe: () async =>
            (await localStore.readPreference(
              FoundationPreferenceKey.locale.name,
            )).failureOrNull ==
            null,
        credentialVaultProbe: () async =>
            (await vault.readSecret(
              'namaa.foundation.capability_probe',
            )).failureOrNull ==
            null,
        supabaseInitializationProbe: () async =>
            !preview && (await session.initialize()).failureOrNull == null,
        offlineReconnectProbe: () async {
          final connectivity = getIt<ConnectivityPort>();
          connectivity.current;
          connectivity.changes;
          return true;
        },
      ),
    );

    getIt.registerLazySingleton<PendingSynchronizationEngine>(
      () => preview
          ? const TasksPreviewSynchronization()
          : SynchronizationCoordinator(
              localStore: localStore,
              cloudSession: session,
              cloudSync: getIt<CloudSyncPort>(),
            ),
    );

    // The pair bridge (011): the user-facing task, project and map stores are
    // the mirroring decorators over the inner Drift stores; sync reconcilers
    // and the project/map store of the bridge itself use the inner ones.
    final innerTasks = DriftTaskRepository(
      database: database,
      codec: taskCodec,
    );
    // Projects (011): stored like tasks, in the encrypted local database, in a
    // debug preview too, so the local trial keeps them.
    final projectStore = DriftProjectSyncStore(database: database);
    final innerProjects = DriftProjectRepository(
      database: database,
      tasks: innerTasks,
    );
    final mapRepository = DriftMapRepository(
      database: database,
      codec: const MapPayloadCodec(),
    );
    bool pairRtl() => PlatformDispatcher.instance.locale.languageCode == 'ar';
    getIt.registerLazySingleton<PairStore>(
      () => PairStore(
        maps: mapRepository,
        mapReader: mapRepository,
        projects: innerProjects,
        projectRecords: innerProjects,
        taskRecords: innerTasks,
        completions: DriftTaskCompletionUnitOfWork(
          database: database,
          tasks: innerTasks,
          awardLedger: getIt<AwardLedgerPort>(),
        ),
        session: session,
        transaction: innerTasks.runInTransaction,
      ),
    );
    getIt.registerLazySingleton<TaskRepository>(
      () => MirroringTaskRepository(
        inner: innerTasks,
        store: getIt<PairStore>(),
        nextId: newUuidV4,
        rtl: pairRtl,
      ),
    );
    getIt.registerLazySingleton<ProjectRepository>(
      () => MirroringProjectRepository(
        inner: innerProjects,
        store: getIt<PairStore>(),
        nextId: newUuidV4,
        rtl: pairRtl,
      ),
    );
    _registerProjectNames(getIt);
    getIt.registerLazySingleton<MapRepository>(
      () => MirroringMapRepository(
        inner: mapRepository,
        store: getIt<PairStore>(),
        nextId: newUuidV4,
      ),
    );
    getIt.registerLazySingleton<ProjectMapConverter>(
      () => ProjectMapConverter(store: getIt<PairStore>()),
    );
    getIt.registerLazySingleton<ProjectMapLinks>(
      () => ProjectMapLinks(projects: innerProjects, maps: mapRepository),
    );
    getIt.registerLazySingleton<MapProjectPort>(
      () => MapProjectBridge(
        projects: getIt<ProjectRepository>(),
        links: getIt<ProjectMapLinks>(),
        converter: getIt<ProjectMapConverter>(),
        commands: getIt<ProjectCommands>(),
        afterWrite: () {
          if (getIt.isRegistered<ProjectSyncService>()) {
            unawaited(getIt<ProjectSyncService>().synchronize());
          }
        },
      ),
    );
    getIt.registerLazySingleton<LinkedPairReconciler>(
      () => LinkedPairReconciler(
        store: getIt<PairStore>(),
        links: getIt<ProjectMapLinks>(),
      ),
    );
    getIt.registerLazySingleton<DetachTaskLinks>(
      () => DetachTaskLinks(
        store: getIt<PairStore>(),
        tasks: innerTasks,
        steps: innerTasks,
      ),
    );
    getIt.registerLazySingleton<LinkedPairPassGate>(
      () => LinkedPairPassGate(
        getIt<LinkedPairReconciler>(),
        detach: getIt<DetachTaskLinks>(),
      ),
    );
    getIt.registerLazySingleton<MapReconciliationStorePort>(
      () => mapRepository,
    );
    getIt.registerLazySingleton<MapConflictReaderPort>(() => mapRepository);
    getIt.registerLazySingleton<MapCommands>(
      () => MapCommands(
        repository: getIt<MapRepository>(),
        session: getIt<CloudSessionPort>(),
      ),
    );
    getIt.registerFactory<MapLibraryCubit>(
      () => MapLibraryCubit(
        repository: getIt<MapRepository>(),
        commands: getIt<MapCommands>(),
        session: getIt<CloudSessionPort>(),
        project: getIt<MapProjectPort>(),
        syncService: preview ? null : getIt<MapSyncService>(),
        conflictReader: getIt<MapConflictReaderPort>(),
      ),
    );
    final habitRepository = DriftHabitRepository(
      database: database,
      codec: habitCodec,
    );
    getIt.registerLazySingleton<HabitRepository>(() => habitRepository);
    getIt.registerLazySingleton<HabitReconciliationStorePort>(
      () => habitRepository,
    );
    getIt.registerLazySingleton<HabitConflictReaderPort>(() => habitRepository);
    getIt.registerLazySingleton<HabitCommands>(
      () => HabitCommands(
        repository: getIt<HabitRepository>(),
        session: preview
            ? getIt<HabitsPreviewSession>()
            : getIt<CloudSessionPort>(),
      ),
    );
    getIt.registerFactory<HabitsCubit>(
      () => HabitsCubit(
        repository: getIt<HabitRepository>(),
        commands: getIt<HabitCommands>(),
        syncService: preview ? null : getIt<HabitSyncService>(),
        conflictReader: getIt<HabitConflictReaderPort>(),
        localCalendar: () {
          final now = DateTime.now();
          return (
            localDate: habitLocalDate(now),
            utcOffsetMinutes: now.timeZoneOffset.inMinutes,
          );
        },
      ),
    );
    getIt.registerLazySingleton<HabitSoundPort>(
      silentSounds ? SilentHabitSound.new : AssetHabitSound.new,
    );
    getIt.registerLazySingleton<HabitSoundService>(
      () => HabitSoundService(
        sound: getIt<HabitSoundPort>(),
        isEnabled: () => getIt<CompletionSoundPreferencePort>().isEnabled(),
      ),
    );
    getIt.registerLazySingleton<DriftAwardLedger>(
      () => DriftAwardLedger(database),
    );
    getIt.registerLazySingleton<AwardLedgerPort>(
      () => getIt<DriftAwardLedger>(),
    );
    getIt.registerLazySingleton<SharedAwardLedgerPort>(
      () => getIt<DriftAwardLedger>(),
    );
    getIt.registerLazySingleton<PrayerReportUnitOfWork>(
      () => DriftPrayerReportUnitOfWork(
        database: database,
        reports: getIt<PrayerRepository>(),
        awards: getIt<SharedAwardLedgerPort>(),
      ),
    );
    // Adhkar and My Adhkar (T034). A debug preview counts locally under its
    // own owner and queues nothing for upload.
    getIt.registerLazySingleton<AdhkarCatalogPort>(
      () => AssetAdhkarCatalog(
        load: rootBundle.loadString,
        assetPath: kAdhkarCatalogAsset,
      ),
    );
    getIt.registerLazySingleton<AdhkarClockPort>(SystemAdhkarClock.new);
    getIt.registerLazySingleton<AdhkarIdentityPort>(UuidAdhkarIdentity.new);
    getIt.registerLazySingleton<MyAdhkarIdentityPort>(UuidMyAdhkarIdentity.new);
    getIt.registerLazySingleton<PrayerDayBoundariesPort>(
      () => PrayerDayBoundariesReader(
        preferences: getIt<PrayerPreferencesPort>(),
        annualSchedules: getIt<PrayerAnnualSchedulePort>(),
        calculator: getIt<PrayerScheduleCalculatorPort>(),
      ),
    );
    getIt.registerLazySingleton<AdhkarTimesPort>(() {
      final prayerTimes = PrayerAdhkarTimesAdapter(
        boundaries: getIt<PrayerDayBoundariesPort>(),
        preferences: getIt<PrayerPreferencesPort>(),
        clock: getIt<PrayerClockPort>(),
      );
      return preview ? AdhkarPreviewTimes(prayerTimes) : prayerTimes;
    });
    getIt.registerLazySingleton<AdhkarCountCommitPort>(
      () => DriftAdhkarUnitOfWork(
        database: database,
        repository: getIt<AdhkarRepository>(),
        awards: getIt<SharedAwardLedgerPort>(),
      ),
    );
    getIt.registerFactoryParam<AdhkarCommands, String, void>(
      (ownerId, _) => AdhkarCommands(
        ownerId: ownerId,
        times: getIt<AdhkarTimesPort>(),
        catalog: getIt<AdhkarCatalogPort>(),
        repository: getIt<AdhkarRepository>(),
        commits: getIt<AdhkarCountCommitPort>(),
        clock: getIt<AdhkarClockPort>(),
        identity: getIt<AdhkarIdentityPort>(),
        queueForSync: !preview,
      ),
    );
    getIt.registerFactoryParam<AdhkarCubit, String, void>(
      (ownerId, _) => AdhkarCubit(
        ownerId: ownerId,
        times: getIt<AdhkarTimesPort>(),
        catalog: getIt<AdhkarCatalogPort>(),
        repository: getIt<AdhkarRepository>(),
        commands: getIt<AdhkarCommands>(param1: ownerId),
        clock: getIt<AdhkarClockPort>(),
      ),
    );
    getIt.registerFactoryParam<MyAdhkarCommands, String, void>(
      (ownerId, _) => MyAdhkarCommands(
        ownerId: ownerId,
        clock: getIt<AdhkarClockPort>(),
        repository: getIt<MyAdhkarRepository>(),
        identity: getIt<MyAdhkarIdentityPort>(),
        queueForSync: !preview,
      ),
    );
    getIt.registerFactoryParam<MyAdhkarCubit, String, void>(
      (ownerId, _) => MyAdhkarCubit(
        ownerId: ownerId,
        repository: getIt<MyAdhkarRepository>(),
        commands: getIt<MyAdhkarCommands>(param1: ownerId),
      ),
    );
    // Qiyam (T049). A debug preview records locally under its own owner and
    // queues nothing for upload; its night follows the preview Prayer
    // location.
    getIt.registerLazySingleton<QiyamClockPort>(SystemQiyamClock.new);
    getIt.registerLazySingleton<QiyamIdentityPort>(UuidQiyamIdentity.new);
    getIt.registerLazySingleton<QiyamNightPort>(() {
      final prayerNights = PrayerQiyamNightAdapter(
        boundaries: getIt<PrayerDayBoundariesPort>(),
        preferences: getIt<PrayerPreferencesPort>(),
        clock: getIt<PrayerClockPort>(),
      );
      return preview ? QiyamPreviewNightPort(prayerNights) : prayerNights;
    });
    getIt.registerLazySingleton<QiyamSupplicationsPort>(
      () =>
          AdhkarQiyamSupplicationsAdapter(catalog: getIt<AdhkarCatalogPort>()),
    );
    getIt.registerLazySingleton<QiyamNightCommitPort>(
      () => DriftQiyamUnitOfWork(
        database: database,
        repository: getIt<QiyamRepository>(),
        awards: getIt<SharedAwardLedgerPort>(),
      ),
    );
    getIt.registerFactoryParam<QiyamCommandRunner, String, void>(
      (ownerId, _) => SaveQiyamNight(
        ownerId: ownerId,
        nightPort: getIt<QiyamNightPort>(),
        repository: getIt<QiyamRepository>(),
        commits: getIt<QiyamNightCommitPort>(),
        clock: getIt<QiyamClockPort>(),
        identity: getIt<QiyamIdentityPort>(),
        queueForSync: !preview,
      ),
    );
    getIt.registerFactoryParam<QiyamCubit, String, void>(
      (ownerId, _) => QiyamCubit(
        ownerId: ownerId,
        nightPort: getIt<QiyamNightPort>(),
        repository: getIt<QiyamRepository>(),
        supplications: getIt<QiyamSupplicationsPort>(),
        commands: getIt<QiyamCommandRunner>(param1: ownerId),
        clock: getIt<QiyamClockPort>(),
      ),
    );
    // Focus (T040). One app-scoped timer service starts listening to the
    // session at startup before Focus is shown; debug preview records
    // locally under its own owner and its outbox rows stay undispatched.
    getIt.registerLazySingleton<FocusClockPort>(SystemFocusClock.new);
    getIt.registerLazySingleton<FocusIdentityPort>(UuidFocusIdentity.new);
    getIt.registerLazySingleton<FocusTimerStatePort>(
      () => PreferenceFocusTimerStore(localStore),
    );
    getIt.registerLazySingleton<FocusTaskPlanStatePort>(
      () => PreferenceFocusTaskPlanStore(localStore),
    );
    getIt.registerLazySingleton<FocusCompletionCommitPort>(
      () => DriftFocusUnitOfWork(
        database: database,
        awards: getIt<SharedAwardLedgerPort>(),
      ),
    );
    getIt.registerLazySingleton<DriftFocusSessionRepository>(
      () => DriftFocusSessionRepository(
        database,
        awards: getIt<SharedAwardLedgerPort>(),
      ),
    );
    getIt.registerLazySingleton<FocusSessionRepository>(
      () => getIt<DriftFocusSessionRepository>(),
    );
    getIt.registerLazySingleton<FocusTasksPort>(() {
      final tasksAdapter = TasksFocusAdapter(
        repository: getIt<TaskRepository>(),
        projectNames: getIt<TaskPlacementNamesSource>(),
        session: preview
            ? const TasksPreviewSession()
            : getIt<CloudSessionPort>(),
      );
      return preview ? FocusPreviewTasks(tasksAdapter) : tasksAdapter;
    });
    // The two writes Focus makes to a task (its focus setup, and completing
    // it). The debug preview owner has no Tasks account behind it.
    if (!preview) {
      getIt.registerLazySingleton<FocusTaskActionsPort>(
        () => TasksFocusActionsAdapter(
          commands: getIt<TaskCommands>(),
          completionService: getIt<TaskCompletionService>(),
          syncService: getIt.isRegistered<TaskSyncService>()
              ? getIt<TaskSyncService>()
              : null,
        ),
      );
    }
    getIt.registerLazySingleton<CompleteFocusSession>(
      () => CompleteFocusSession(
        clock: getIt<FocusClockPort>(),
        identity: getIt<FocusIdentityPort>(),
        commit: getIt<FocusCompletionCommitPort>(),
        tasks: getIt<FocusTasksPort>(),
      ),
    );
    getIt.registerLazySingleton<FocusChimePort>(
      silentSounds ? SilentFocusChime.new : AssetFocusChime.new,
    );
    // Seed titles with the persisted app language before FocusTimerService
    // restores any running timer at startup, so rescheduled alerts match it.
    final initialLocaleResult = await RestoreLocalePreferenceUseCase(
      localStore: localStore,
    )();
    final initialLanguageCode =
        initialLocaleResult.valueOrNull?.languageCode ??
        FoundationPreferenceKey.locale.fallbackValue;
    final focusAlertTitles = LocalizedFocusAlertTitles()
      ..setLocale(Locale(initialLanguageCode));
    getIt.registerSingleton<LocalizedFocusAlertTitles>(focusAlertTitles);
    getIt.registerSingleton<FocusAlertTitles>(focusAlertTitles);

    // Automated tests avoid real platform channels/DLLs unless an explicit
    // seam override is supplied.
    final useNoopFocusClient =
        focusNotificationsClientOverride == null &&
        (environment == FoundationEnvironment.test ||
            Platform.environment.containsKey('FLUTTER_TEST'));
    final focusAlerts = LocalNotificationFocusAlerts(
      client: useNoopFocusClient
          ? const NoopFocusNotificationsClient()
          : focusNotificationsClientOverride,
    );
    await focusAlerts.initialize();
    getIt.registerSingleton<LocalNotificationFocusAlerts>(
      focusAlerts,
      dispose: (alerts) => alerts.dispose(),
    );
    getIt.registerSingleton<FocusAlertPort>(focusAlerts);
    // The full-screen timer changes the real window, so automated tests keep
    // the no-op unless a test supplies its own.
    getIt.registerSingleton<FocusDisplayPort>(
      focusDisplayOverride ??
          (environment == FoundationEnvironment.test ||
                  Platform.environment.containsKey('FLUTTER_TEST')
              ? const NoopFocusDisplay()
              : SystemFocusDisplay()),
    );

    getIt.registerSingleton<FocusTimerService>(
      FocusTimerService(
        session: preview
            ? getIt<FocusPreviewSession>()
            : getIt<CloudSessionPort>(),
        stateStore: getIt<FocusTimerStatePort>(),
        completeSession: getIt<CompleteFocusSession>(),
        clock: getIt<FocusClockPort>(),
        identity: getIt<FocusIdentityPort>(),
        chime: getIt<FocusChimePort>(),
        alerts: getIt<FocusAlertPort>(),
        alertTitles: getIt<FocusAlertTitles>(),
      ),
      dispose: (service) => service.dispose(),
    );
    // What a task's focus setup does to the timer lives for the whole app, so
    // it works while the Focus page is closed.
    // Lazy: it reads the Tasks writes, which are registered further down;
    // the app frame's done host creates it on the first frame.
    getIt.registerLazySingleton<FocusTaskPlanCoordinator>(
      () => FocusTaskPlanCoordinator(
        service: getIt<FocusTimerService>(),
        tasks: getIt<FocusTasksPort>(),
        sessions: getIt<FocusSessionRepository>(),
        store: getIt<FocusTaskPlanStatePort>(),
        actions: getIt.isRegistered<FocusTaskActionsPort>()
            ? getIt<FocusTaskActionsPort>()
            : null,
      ),
      dispose: (coordinator) => coordinator.dispose(),
    );
    getIt.registerFactoryParam<FocusCubit, String, void>(
      (ownerId, _) => FocusCubit(
        ownerId: ownerId,
        service: getIt<FocusTimerService>(),
        clock: getIt<FocusClockPort>(),
        tasks: getIt<FocusTasksPort>(),
        sessions: getIt<FocusSessionRepository>(),
        display: getIt<FocusDisplayPort>(),
        plans: getIt<FocusTaskPlanCoordinator>(),
      ),
    );
    getIt.registerLazySingleton<TodayTasksPort>(
      () => TasksTodayAdapter(
        getIt<TaskRepository>(),
        completionService: getIt<TaskCompletionService>(),
        syncService: preview ? null : getIt<TaskSyncService>(),
        projectNames: getIt<TaskPlacementNamesSource>(),
      ),
    );
    getIt.registerLazySingleton<TodayHabitsPort>(
      () => HabitsTodayAdapter(
        getIt<HabitRepository>(),
        commands: getIt<HabitCommands>(),
        syncService: preview ? null : getIt<HabitSyncService>(),
      ),
    );
    getIt.registerLazySingleton<TodayXpPort>(
      () => preview
          ? PrayerPreviewXpAdapter(getIt<SharedAwardLedgerPort>())
          : XpTodayAdapter(getIt<SharedAwardLedgerPort>()),
    );
    getIt.registerLazySingleton<TodayPrayerPort>(
      () => PrayerTodayAdapter(getIt<PrayerContextService>()),
    );
    getIt.registerLazySingleton<TodayAdhkarQiyamPort>(
      () => AdhkarQiyamTodayAdapter(
        times: getIt<AdhkarTimesPort>(),
        clock: getIt<AdhkarClockPort>(),
        catalog: getIt<AdhkarCatalogPort>(),
        adhkarRepository: getIt<AdhkarRepository>(),
        adhkarStreaks: AdhkarStreakService(
          repository: getIt<AdhkarRepository>(),
          catalog: getIt<AdhkarCatalogPort>(),
        ),
        nightPort: getIt<QiyamNightPort>(),
        qiyamClock: getIt<QiyamClockPort>(),
        qiyamRepository: getIt<QiyamRepository>(),
      ),
    );
    getIt.registerLazySingleton<OverviewTasksPort>(
      () => TasksOverviewAdapter(getIt<TaskRepository>()),
    );
    getIt.registerLazySingleton<OverviewProjectsPort>(
      () => ProjectsOverviewAdapter(getIt<ProjectRepository>()),
    );
    getIt.registerLazySingleton<OverviewHabitsPort>(
      () => HabitsOverviewAdapter(
        getIt<HabitRepository>(),
        syncService: preview ? null : getIt<HabitSyncService>(),
      ),
    );
    getIt.registerLazySingleton<OverviewFocusPort>(
      () => FocusOverviewAdapter(getIt<FocusSessionRepository>()),
    );
    getIt.registerLazySingleton<OverviewXpPort>(
      () => preview
          ? OverviewPreviewXpAdapter(getIt<SharedAwardLedgerPort>())
          : XpOverviewAdapter(getIt<SharedAwardLedgerPort>()),
    );
    getIt.registerFactory<OverviewCubit>(
      () => OverviewCubit(
        tasks: getIt<OverviewTasksPort>(),
        projects: getIt<OverviewProjectsPort>(),
        habits: getIt<OverviewHabitsPort>(),
        focus: getIt<OverviewFocusPort>(),
        xp: getIt<OverviewXpPort>(),
      ),
    );
    getIt.registerLazySingleton<TodayCalendarPort>(SystemTodayCalendar.new);
    getIt.registerLazySingleton<TodayActions>(
      () => TodayActions(
        tasks: getIt<TodayTasksPort>(),
        habits: getIt<TodayHabitsPort>(),
      ),
    );
    getIt.registerLazySingleton<TodayScopeResolver>(
      () => preview
          ? TodayScopeResolver.preview()
          : TodayScopeResolver.account(getIt<CloudSessionPort>()),
    );
    getIt.registerFactoryParam<TodayCubit, TodayScope, void>(
      (scope, _) => TodayCubit(
        scope: scope,
        calendar: getIt<TodayCalendarPort>(),
        tasks: getIt<TodayTasksPort>(),
        habits: getIt<TodayHabitsPort>(),
        xp: getIt<TodayXpPort>(),
        prayer: getIt<TodayPrayerPort>(),
        adhkarQiyam: getIt<TodayAdhkarQiyamPort>(),
        actions: getIt<TodayActions>(),
        sound: AppTodayTaskSound(getIt<CompletionSoundService>()),
      ),
    );
    getIt.registerLazySingleton<TaskCompletionUnitOfWork>(
      () => DriftTaskCompletionUnitOfWork(
        database: database,
        tasks: getIt<TaskRepository>(),
        awardLedger: getIt<AwardLedgerPort>(),
      ),
    );
    getIt.registerLazySingleton<TaskReconciliationPort>(
      () => TaskReconciler(
        repository: innerTasks,
        localStore: localStore,
        codec: taskCodec,
      ),
    );
    if (!preview) {
      getIt.registerLazySingleton<PrayerReconciler>(
        () => PrayerReconciler(
          repository: prayerRepository,
          localStore: localStore,
          awards: getIt<SharedAwardLedgerPort>(),
        ),
      );
      getIt.registerLazySingleton<PrayerInboundSyncPort>(
        () => PrayerInboundSynchronizer(
          reader: getIt<PrayerRemoteReader>(),
          reconciler: getIt<PrayerReconciler>(),
        ),
      );
      getIt.registerLazySingleton<PrayerSyncService>(
        () => PrayerSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          inbound: getIt<PrayerInboundSyncPort>(),
        ),
        dispose: (service) => service.dispose(),
      );
      // Domain-scoped Adhkar/Qiyam sync: a failure here never affects
      // Tasks, Habits, Maps or Prayer, and never the global status.
      getIt.registerLazySingleton<AdhkarReconciler>(
        () => AdhkarReconciler(
          repository: getIt<DriftAdhkarRepository>(),
          localStore: localStore,
          awards: getIt<SharedAwardLedgerPort>(),
        ),
      );
      getIt.registerLazySingleton<AdhkarInboundSyncPort>(
        () => AdhkarInboundSynchronizer(
          reader: getIt<AdhkarRemoteReader>(),
          reconciler: getIt<AdhkarReconciler>(),
        ),
      );
      getIt.registerLazySingleton<AdhkarSyncService>(
        () => AdhkarSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          inbound: getIt<AdhkarInboundSyncPort>(),
          myAdhkarInbound: getIt<MyAdhkarInboundSyncPort>(),
        ),
        dispose: (service) => service.dispose(),
      );
      getIt.registerLazySingleton<QiyamReconciler>(
        () => QiyamReconciler(
          repository: getIt<DriftQiyamRepository>(),
          localStore: localStore,
          awards: getIt<SharedAwardLedgerPort>(),
        ),
      );
      getIt.registerLazySingleton<QiyamInboundSyncPort>(
        () => QiyamInboundSynchronizer(
          reader: getIt<QiyamRemoteReader>(),
          reconciler: getIt<QiyamReconciler>(),
        ),
      );
      getIt.registerLazySingleton<QiyamSyncService>(
        () => QiyamSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          inbound: getIt<QiyamInboundSyncPort>(),
        ),
        dispose: (service) => service.dispose(),
      );
      getIt.registerLazySingleton<FocusInboundSyncPort>(
        () => FocusInboundSynchronizer(
          reader: getIt<FocusRemoteReader>(),
          database: database,
          awards: getIt<SharedAwardLedgerPort>(),
        ),
      );
      getIt.registerLazySingleton<FocusSyncService>(
        () => FocusSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          inbound: getIt<FocusInboundSyncPort>(),
        ),
        dispose: (service) => service.dispose(),
      );
      getIt.registerLazySingleton<MapReconciliationPort>(
        () => MapReconciler(
          store: getIt<MapReconciliationStorePort>(),
          localStore: localStore,
        ),
      );
      getIt.registerLazySingleton<MapSyncService>(
        () => MapSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          remoteReader: getIt<MapRemoteReaderPort>(),
          reconciler: getIt<MapReconciliationPort>(),
          completePassHooks: [
            getIt<LinkedPairPassGate>().hook(PairPassSource.maps),
          ],
        ),
        dispose: (service) => service.dispose(),
      );
      getIt.registerLazySingleton<HabitReconciliationPort>(
        () => HabitReconciler(
          store: getIt<HabitReconciliationStorePort>(),
          localStore: localStore,
        ),
      );
      getIt.registerLazySingleton<HabitSyncService>(
        () => HabitSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          remoteReader: getIt<HabitRemoteReaderPort>(),
          reconciler: getIt<HabitReconciliationPort>(),
        ),
        dispose: (service) => service.dispose(),
      );
    }
    if (!preview) {
      getIt.registerLazySingleton<ProjectReconciliationPort>(
        () => ProjectReconciler(store: projectStore, localStore: localStore),
      );
      getIt.registerLazySingleton<DeletedProjectCleanupPort>(
        () => DeletedProjectCleanup(
          projects: innerProjects,
          store: projectStore,
          tasks: innerTasks,
          localStore: localStore,
          encodeTask: const TaskPayloadCodec().encode,
        ),
      );
      getIt.registerLazySingleton<ProjectSyncService>(
        () => ProjectSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          remoteReader: getIt<ProjectRemoteReaderPort>(),
          reconciler: getIt<ProjectReconciliationPort>(),
          cleanup: getIt<DeletedProjectCleanupPort>(),
          completePassHooks: [
            getIt<LinkedPairPassGate>().hook(PairPassSource.projects),
          ],
        ),
        dispose: (service) => service.dispose(),
      );
      getIt.registerLazySingleton<TaskSyncService>(
        () => TaskSyncService(
          session: session,
          connectivity: getIt<ConnectivityPort>(),
          outbound: getIt<PendingSynchronizationEngine>(),
          remoteReader: getIt<TaskRemoteReaderPort>(),
          reconciler: getIt<TaskReconciliationPort>(),
          awardReader: getIt<TaskAwardRemoteReaderPort>(),
          awardLedger: getIt<AwardLedgerPort>(),
          completePassHooks: [
            getIt<LinkedPairPassGate>().hook(PairPassSource.tasks),
          ],
        ),
        dispose: (service) => service.dispose(),
      );
    }

    // Old links between ideas and tasks, and old steps, end once at start on
    // the local data, before any task can be edited (011 R11). A failure
    // never stops the app: the next complete pull runs it again.
    try {
      final context = (await session.obtainSyncContext()).valueOrNull;
      if (context != null) {
        await getIt<DetachTaskLinks>().run(context.accountId);
      }
    } on Object {
      // Nothing to do: it runs again after the next complete pull.
    }

    _registerUseCasesAndCubits(
      getIt,
      enableTaskSync: !preview,
      silentSounds: silentSounds,
    );
  } catch (error) {
    // If vault access, database opening, migration, or cloud configuration fails,
    // safe-fail doubles are registered with an initialization failure so the
    // application reaches a safe recoverable or blocking UI state instead of
    // crashing before runApp().
    await getIt.reset();
    _registerSafeFail(getIt);

    final AppFailure failure;
    if (error is AppFailure) {
      failure = error;
    } else if (error is ConfigurationError) {
      failure = AppFailure.blocking(
        category: AppFailureCategory.configuration,
        messageKey: kMessageKeyBootstrapBlocking,
        occurredAt: DateTime.now().toUtc(),
        technicalCause: error.message,
      );
    } else {
      failure = AppFailure.blocking(
        category: AppFailureCategory.persistence,
        messageKey: kMessageKeyBootstrapBlocking,
        occurredAt: DateTime.now().toUtc(),
        technicalCause: error.toString(),
      );
    }
    _registerUseCasesAndCubits(getIt, initializationFailure: failure);
  }
}

void _registerSafeFail(GetIt getIt) {
  getIt.registerLazySingleton<LocalStorePort>(() => UnconfiguredLocalStore());
  getIt.registerLazySingleton<CloudSessionPort>(
    () => UnconfiguredCloudSession(),
  );
  getIt.registerLazySingleton<CloudSyncPort>(() => UnconfiguredCloudSync());
  getIt.registerLazySingleton<CredentialVaultPort>(
    () => UnconfiguredCredentialVault(),
  );
  getIt.registerLazySingleton<ConnectivityPort>(
    () => UnconfiguredConnectivity(),
  );
  getIt.registerLazySingleton<PlatformCapabilityPort>(
    () => UnconfiguredPlatformCapability(),
  );
  getIt.registerLazySingleton<PendingSynchronizationEngine>(
    () => UnconfiguredEngine(),
  );
  getIt.registerLazySingleton<TaskRepository>(
    () => UnconfiguredTaskRepository(),
  );
  getIt.registerLazySingleton<ProjectRepository>(
    () => UnconfiguredProjectRepository(),
  );
  _registerProjectNames(getIt);
  getIt.registerLazySingleton<UnconfiguredAwardLedger>(
    UnconfiguredAwardLedger.new,
  );
  getIt.registerLazySingleton<AwardLedgerPort>(
    () => getIt<UnconfiguredAwardLedger>(),
  );
  getIt.registerLazySingleton<SharedAwardLedgerPort>(
    () => getIt<UnconfiguredAwardLedger>(),
  );
  getIt.registerLazySingleton<TaskCompletionUnitOfWork>(
    () => UnconfiguredTaskCompletionUnitOfWork(),
  );
  getIt.registerLazySingleton<TaskRemoteReaderPort>(
    () => UnconfiguredTaskRemoteReader(),
  );
  getIt.registerLazySingleton<TaskAwardRemoteReaderPort>(
    () => UnconfiguredTaskRemoteReader(),
  );
  getIt.registerLazySingleton<TaskReconciliationPort>(
    () => UnconfiguredTaskReconciler(),
  );
  getIt.registerLazySingleton<TaskSyncService>(
    () => TaskSyncService(
      session: getIt<CloudSessionPort>(),
      connectivity: getIt<ConnectivityPort>(),
      outbound: getIt<PendingSynchronizationEngine>(),
      remoteReader: getIt<TaskRemoteReaderPort>(),
      reconciler: getIt<TaskReconciliationPort>(),
      awardReader: getIt<TaskAwardRemoteReaderPort>(),
      awardLedger: getIt<AwardLedgerPort>(),
    ),
    dispose: (service) => service.dispose(),
  );
}

void _registerUseCasesAndCubits(
  GetIt getIt, {
  AppFailure? initializationFailure,
  bool enableTaskSync = true,
  bool silentSounds = false,
}) {
  getIt.registerLazySingleton<TaskCommands>(
    () => TaskCommands(
      repository: getIt<TaskRepository>(),
      session: getIt<CloudSessionPort>(),
    ),
  );
  getIt.registerLazySingleton<TaskCompletionService>(
    () => TaskCompletionService(
      repository: getIt<TaskRepository>(),
      unitOfWork: getIt<TaskCompletionUnitOfWork>(),
      session: getIt<CloudSessionPort>(),
    ),
  );
  _registerProjects(
    getIt,
    enableSync: enableTaskSync,
    silentSounds: silentSounds,
  );
  getIt.registerLazySingleton<BootstrapUseCase>(
    () => BootstrapUseCase(
      cloudSession: getIt<CloudSessionPort>(),
      initializationFailure: initializationFailure,
    ),
  );
  getIt.registerLazySingleton<SynchronizePendingUseCase>(
    () => SynchronizePendingUseCase(getIt<PendingSynchronizationEngine>()),
  );
  getIt.registerLazySingleton<RestoreLocalePreferenceUseCase>(
    () => RestoreLocalePreferenceUseCase(localStore: getIt<LocalStorePort>()),
  );
  getIt.registerLazySingleton<SaveLocalePreferenceUseCase>(
    () => SaveLocalePreferenceUseCase(localStore: getIt<LocalStorePort>()),
  );
  getIt.registerFactory<FoundationCubit>(
    () => FoundationCubit(getIt<BootstrapUseCase>()),
  );
  getIt.registerFactory<LocaleCubit>(
    () => LocaleCubit(
      restore: getIt<RestoreLocalePreferenceUseCase>(),
      save: getIt<SaveLocalePreferenceUseCase>(),
    ),
  );
  getIt.registerFactory<SynchronizationCubit>(
    () => SynchronizationCubit(
      synchronize: getIt<SynchronizePendingUseCase>(),
      connectivity: getIt<ConnectivityPort>(),
    ),
  );
  getIt.registerFactory<TasksCubit>(
    () => TasksCubit(
      repository: getIt<TaskRepository>(),
      commands: getIt<TaskCommands>(),
      completionService: getIt<TaskCompletionService>(),
      awardLedger: getIt<AwardLedgerPort>(),
      localDate: _systemLocalDate,
      syncService: enableTaskSync ? getIt<TaskSyncService>() : null,
      projectNames: getIt<TaskPlacementNamesSource>(),
    ),
  );
}

/// The names of project tasks for Today, Focus and the Tasks tab. Registered
/// with the Projects repository, because Focus reads them at startup.
void _registerProjectNames(GetIt getIt) {
  getIt.registerLazySingleton<ProjectNamesPort>(
    () => RepositoryProjectNamesPort(getIt<ProjectRepository>()),
  );
  getIt.registerLazySingleton<TaskPlacementNamesSource>(
    () => ProjectsTaskNamesSource(getIt<ProjectNamesPort>()),
  );
}

/// Projects (011): commands, the completion sound and the two cubits. A debug
/// preview keeps its projects in the local database and starts no sync.
void _registerProjects(
  GetIt getIt, {
  required bool enableSync,
  bool silentSounds = false,
}) {
  getIt.registerLazySingleton<ProjectCommands>(
    () => ProjectCommands(
      repository: getIt<ProjectRepository>(),
      session: getIt<CloudSessionPort>(),
    ),
  );
  getIt.registerLazySingleton<CompletionSoundPort>(
    silentSounds ? SilentCompletionSound.new : AssetCompletionSound.new,
  );
  getIt.registerLazySingleton<CompletionSoundPreferencePort>(
    () => LocalCompletionSoundPreference(getIt<LocalStorePort>()),
  );
  getIt.registerLazySingleton<CompletionSoundService>(
    () => CompletionSoundService(
      sound: getIt<CompletionSoundPort>(),
      preference: getIt<CompletionSoundPreferencePort>(),
      treeOfTask: (taskId) async {
        final context = await getIt<CloudSessionPort>().obtainSyncContext();
        final owner = context.valueOrNull?.accountId;
        if (owner == null) return null;
        final tree = await getIt<ProjectRepository>().treeOfTask(owner, taskId);
        return tree.valueOrNull;
      },
    ),
  );
  void afterWrite() {
    if (enableSync) unawaited(getIt<ProjectSyncService>().synchronize());
  }

  getIt.registerFactory<ProjectsCubit>(
    () => ProjectsCubit(
      repository: getIt<ProjectRepository>(),
      commands: getIt<ProjectCommands>(),
      afterWrite: afterWrite,
    ),
  );
  getIt.registerFactory<ProjectPageCubit>(
    () => ProjectPageCubit(
      repository: getIt<ProjectRepository>(),
      commands: getIt<ProjectCommands>(),
      completeTask: (taskId, {expectedAccountId}) =>
          getIt<TaskCompletionService>().completeTask(
            taskId,
            expectedAccountId: expectedAccountId,
          ),
      reopenTask: (taskId, {expectedAccountId}) =>
          getIt<TaskCompletionService>().reopenTask(
            taskId,
            expectedAccountId: expectedAccountId,
          ),
      editTaskNote: (taskId, note, {expectedAccountId}) =>
          getIt<TaskCommands>().editTask(
            EditTaskInput(
              taskId: taskId,
              description: note,
              clearDescription: note == null,
            ),
            expectedAccountId: expectedAccountId,
          ),
      sound: getIt<CompletionSoundService>(),
      afterWrite: afterWrite,
    ),
  );
}

DateTime _systemLocalDate() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// Cloud session adapter bound to the validated environment configuration,
/// together with its client for the sync adapter.
///
/// A missing or invalid non-production configuration (for example no
/// injected `NAMAA_SUPABASE_URL`) falls back to the local-stack binding so
/// the app still boots safely; cloud operations then fail recoverably until
/// a valid configuration is provided.
Future<({SupabaseSessionAdapter adapter, SupabaseClient client})>
_cloudSessionFor(
  FoundationEnvironment environment, {
  required SecureKeyValueStore secureStore,
}) async {
  final config = switch (environment) {
    FoundationEnvironment.local ||
    FoundationEnvironment.test => _localStackConfig(),
    FoundationEnvironment.nonProduction => _nonProductionConfig(),
    _ => _localStackConfig(),
  };
  final client = environment == FoundationEnvironment.test
      ? createSupabaseClient(config)
      : await createPersistentSupabaseClient(
          config,
          sessionStorage: SecureSupabaseSessionStorage(
            store: secureStore,
            persistSessionKey: 'namaa.supabase.${config.url.host}.session',
          ),
          pkceStorage: SecureSupabasePkceStorage(store: secureStore),
        );
  return (
    adapter: SupabaseSessionAdapter(gateway: SupabaseAuthGatewayImpl(client)),
    client: client,
  );
}

SupabaseEnvironmentConfig _localStackConfig() {
  const key = String.fromEnvironment('NAMAA_LOCAL_SUPABASE_PUBLISHABLE_KEY');
  return SupabaseEnvironmentConfig.localStack(
    publishableKey: key.isEmpty ? kLocalStackFallbackKey : key,
  );
}

SupabaseEnvironmentConfig _nonProductionConfig() {
  try {
    return SupabaseEnvironmentConfig.isolatedNonProduction();
  } on ConfigurationError {
    // An unconfigured non-production run must still boot safely; cloud
    // operations against the local stack fail recoverably instead.
    return SupabaseEnvironmentConfig.localStack(
      publishableKey: kLocalStackFallbackKey,
    );
  }
}

/// Temporary encrypted database for the test environment; the
/// application-support directory for device environments.
Future<String> _databasePath(FoundationEnvironment environment) async {
  if (environment == FoundationEnvironment.test) {
    final temp = await Directory.systemTemp.createTemp('namaa_test_db_');
    return <String>[
      temp.path,
      'foundation_encrypted.db',
    ].join(Platform.pathSeparator);
  }
  final support = await getApplicationSupportDirectory();
  return <String>[
    support.path,
    'foundation_encrypted.db',
  ].join(Platform.pathSeparator);
}
