/// Foundation startup and failure shell with the scoped Today ready root.
/// Boot errors surface as safe startup state rather than uncaught exceptions
/// (specs/001-namaa-foundation/contracts/application-boundaries.md).
library;

import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_project/app/composition/adhkar_preview_adapters.dart';
import 'package:namma_project/app/composition/focus_preview_adapters.dart';
import 'package:namma_project/app/composition/habits_preview_adapters.dart';
import 'package:namma_project/app/composition/habits_sound_control.dart';
import 'package:namma_project/app/composition/map_task_details.dart';
import 'package:namma_project/app/composition/mind_maps_sound_control.dart';
import 'package:namma_project/app/composition/prayer_preview_adapters.dart';
import 'package:namma_project/app/composition/qiyam_preview_adapters.dart';
import 'package:namma_project/app/composition/tasks_projects_side.dart';
import 'package:namma_project/app/composition/today_scope_resolver.dart';
import 'package:namma_project/app/frame/app_frame.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/habits_strings_adapter.dart';
import 'package:namma_project/app/l10n/mind_maps_strings_adapter.dart';
import 'package:namma_project/app/l10n/overview_strings_adapter.dart';
import 'package:namma_project/app/l10n/tasks_strings_adapter.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/app/preferences/app_preferences_sheet.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/routing/owner_entry_intent.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_status_bar_inset.dart';
import 'package:namma_project/app/widgets/app_status_view.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_cubit.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_state.dart';
import 'package:namma_project/features/adhkar/application/adhkar_catalog_port.dart';
import 'package:namma_project/features/adhkar/application/adhkar_conflict_reader.dart';
import 'package:namma_project/features/adhkar/application/adhkar_sync_service.dart';
import 'package:namma_project/features/adhkar/data/drift_my_adhkar_repository.dart';
import 'package:namma_project/features/adhkar/domain/adhkar_conflict_evidence.dart';
import 'package:namma_project/features/adhkar/domain/my_dhikr.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_conflicts_view.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_cubit.dart';
import 'package:namma_project/features/adhkar/presentation/adhkar_screen.dart';
import 'package:namma_project/features/adhkar/presentation/my_adhkar_cubit.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_session_repository.dart';
import 'package:namma_project/features/focus/application/focus_sync_service.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_coordinator.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/data/local_notification_focus_alerts.dart';
import 'package:namma_project/features/focus/presentation/focus_cubit.dart';
import 'package:namma_project/features/focus/presentation/focus_floating_timer.dart';
import 'package:namma_project/features/focus/presentation/focus_screen.dart';
import 'package:namma_project/features/focus/presentation/widgets/focus_task_done_host.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/foundation_state.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/synchronization_cubit.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';
import 'package:namma_project/features/habits/presentation/habit_sound_control.dart';
import 'package:namma_project/features/habits/presentation/habits_cubit.dart';
import 'package:namma_project/features/habits/presentation/habits_screen.dart';
import 'package:namma_project/features/mind_maps/application/map_commands.dart';
import 'package:namma_project/features/mind_maps/application/map_project_port.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_cubit.dart';
import 'package:namma_project/features/mind_maps/presentation/map_library_screen.dart';
import 'package:namma_project/features/prayer/application/prayer_conflict_reader.dart';
import 'package:namma_project/features/prayer/application/prayer_device_location_port.dart';
import 'package:namma_project/features/prayer/application/prayer_preferences_commands.dart';
import 'package:namma_project/features/prayer/application/prayer_sync_service.dart';
import 'package:namma_project/features/prayer/domain/prayer_conflict_evidence.dart';
import 'package:namma_project/features/prayer/presentation/prayer_cubit.dart';
import 'package:namma_project/features/prayer/presentation/prayer_screen.dart';
import 'package:namma_project/features/project_map/application/project_map_converter.dart';
import 'package:namma_project/features/project_map/application/project_map_links.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/application/project_repository.dart';
import 'package:namma_project/features/projects/application/project_sync_service.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/qiyam/application/qiyam_conflict_reader.dart';
import 'package:namma_project/features/qiyam/application/qiyam_sync_service.dart';
import 'package:namma_project/features/qiyam/domain/qiyam_conflict_evidence.dart';
import 'package:namma_project/features/qiyam/presentation/qiyam_cubit.dart';
import 'package:namma_project/features/qiyam/presentation/qiyam_screen.dart';
import 'package:namma_project/features/tasks/presentation/task_focus_stats.dart';
import 'package:namma_project/features/tasks/presentation/tasks_cubit.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/today/application/today_adhkar_qiyam_port.dart';
import 'package:namma_project/features/today/application/today_xp_port.dart';
import 'package:namma_project/features/today/domain/today_adhkar_qiyam_reference.dart';
import 'package:namma_project/features/today/domain/today_scope.dart';
import 'package:namma_project/features/today/presentation/dashboard_preview_data.dart';
import 'package:namma_project/features/today/presentation/today_cubit.dart';
import 'package:namma_project/features/today/presentation/today_screen.dart';
import 'package:namma_project/features/today/presentation/widgets/prayer_track_hub.dart';

export 'theme/app_theme.dart' show kProjectFontFamily;

/// Keys used by tests to locate the shell states.
const Key kFoundationRootStartupKey = Key('foundation_root_startup');
const Key kFoundationRootReadyKey = Key('foundation_root_ready');
const Key kFoundationRootFailureKey = Key('foundation_root_failure');
const Key kFoundationTasksNavigationKey = Key('foundation_tasks_navigation');
const Key kFoundationHabitsNavigationKey = Key('foundation_habits_navigation');
const Key kFoundationMindMapsNavigationKey = Key(
  'foundation_mind_maps_navigation',
);

class FoundationApp extends StatefulWidget {
  const FoundationApp({
    super.key,
    this.cubitOverride,
    this.localeCubitOverride,
    this.synchronizationCubitOverride,
  });

  /// Optional direct injection for widget tests; when null, the Cubit is
  /// resolved from the composition root.
  final FoundationCubit? cubitOverride;

  /// Optional locale binding for widget tests. Production resolves it from
  /// the composition root and restores the persisted Foundation preference.
  final LocaleCubit? localeCubitOverride;

  /// Optional synchronization binding for widget tests. Production resolves it
  /// from the composition root and starts it after a successful bootstrap.
  final SynchronizationCubit? synchronizationCubitOverride;

  @override
  State<FoundationApp> createState() => _FoundationAppState();
}

class _FoundationAppState extends State<FoundationApp> {
  FoundationCubit? _cubit;
  LocaleCubit? _localeCubit;
  SynchronizationCubit? _synchronizationCubit;

  /// True only when this shell resolved the Cubit from the composition root.
  ///
  /// An injected `cubitOverride` stays owned by its caller (BlocProvider.value
  /// semantics); only a shell-resolved Cubit is closed here.
  bool _ownsCubit = false;
  bool _ownsLocaleCubit = false;
  bool _ownsSynchronizationCubit = false;

  /// Set when the composition root itself cannot provide a Cubit; the shell
  /// then renders a safe blocking failure instead of crashing.
  bool _bootFailed = false;
  bool _openFocusOnLaunch = false;

  @override
  void initState() {
    super.initState();
    final getIt = GetIt.instance;
    if (getIt.isRegistered<LocalNotificationFocusAlerts>()) {
      _openFocusOnLaunch = getIt<LocalNotificationFocusAlerts>()
          .consumePendingTap();
    }
    unawaited(_boot());
  }

  @override
  void dispose() {
    if (_ownsCubit) {
      unawaited(_cubit?.close());
      _cubit = null;
    }
    if (_ownsSynchronizationCubit) {
      unawaited(_synchronizationCubit?.close());
      _synchronizationCubit = null;
    }
    if (_ownsLocaleCubit) {
      unawaited(_localeCubit?.close());
      _localeCubit = null;
    }
    super.dispose();
  }

  Future<void> _boot() async {
    FoundationCubit? cubit;
    try {
      cubit = widget.cubitOverride ?? GetIt.instance<FoundationCubit>();
    } catch (_) {
      if (mounted) {
        setState(() => _bootFailed = true);
      }
      return;
    }
    final bool owns = !identical(cubit, widget.cubitOverride);
    if (!mounted) {
      // The shell unmounted before bootstrap; release the instance we own.
      if (owns) {
        unawaited(cubit.close());
      }
      return;
    }
    _ownsCubit = owns;
    setState(() => _cubit = cubit);
    await _restoreLocale();
    // Bootstrap failures are mapped to failure states inside the Cubit.
    await cubit.bootstrap();
    if (!mounted || cubit.state is! FoundationReady) {
      return;
    }

    // A caller that injects only the bootstrap Cubit is exercising the shell
    // in isolation. The production path never takes this branch: it resolves
    // both Cubits from the composition root.
    if (widget.cubitOverride != null &&
        widget.synchronizationCubitOverride == null) {
      return;
    }

    try {
      final synchronizationCubit =
          widget.synchronizationCubitOverride ??
          GetIt.instance<SynchronizationCubit>();
      _ownsSynchronizationCubit = !identical(
        synchronizationCubit,
        widget.synchronizationCubitOverride,
      );
      _synchronizationCubit = synchronizationCubit;
      synchronizationCubit.start();
      _startFocusSync();
    } catch (_) {
      // A configured Foundation must start its retry orchestration. Treat a
      // missing binding as a safe startup failure instead of silently running
      // a local-only shell that never synchronizes.
      if (mounted) {
        setState(() => _bootFailed = true);
      }
    }
  }

  /// Builds the Focus sync service at app start (not on the first Focus
  /// visit) so completed sessions sync on sign-in and reconnect. A Focus
  /// failure never blocks startup.
  void _startFocusSync() {
    try {
      if (GetIt.instance.isRegistered<FocusSyncService>()) {
        GetIt.instance<FocusSyncService>();
      }
    } catch (_) {}
  }

  /// Resolves and restores the app-wide locale independently from bootstrap.
  ///
  /// A missing locale registration must not stop the safe Foundation shell
  /// from launching; English remains the deterministic root fallback until
  /// the application composition is available.
  Future<void> _restoreLocale() async {
    LocaleCubit? cubit;
    try {
      cubit = widget.localeCubitOverride ?? GetIt.instance<LocaleCubit>();
    } catch (_) {
      return;
    }
    final owns = !identical(cubit, widget.localeCubitOverride);
    if (!mounted) {
      if (owns) {
        unawaited(cubit.close());
      }
      return;
    }
    _ownsLocaleCubit = owns;
    setState(() => _localeCubit = cubit);
    await cubit.restore();
  }

  @override
  Widget build(BuildContext context) {
    final home = _bootFailed
        ? const _SafeFailureShell(messageKey: kMessageKeyBootstrapBlocking)
        : _cubit == null
        ? const _StartupShell()
        : BlocProvider.value(value: _cubit!, child: const _FoundationShell());
    final localeCubit = _localeCubit;
    Widget appFor(Locale locale) => _LocalizedFoundationApp(
      locale: locale,
      home: home,
      openFocusOnLaunch: _openFocusOnLaunch,
    );

    if (localeCubit == null) return appFor(const Locale('en'));
    return BlocProvider.value(
      value: localeCubit,
      child: BlocBuilder<LocaleCubit, LocaleState>(
        builder: (context, state) => appFor(Locale(state.languageCode)),
      ),
    );
  }
}

/// The root MaterialApp configuration for the two approved Foundation
/// languages. Flutter's localization delegates provide RTL/LTR directionality
/// for the whole tree; individual widgets never force direction manually.
class _LocalizedFoundationApp extends StatefulWidget {
  const _LocalizedFoundationApp({
    required this.locale,
    required this.home,
    this.openFocusOnLaunch = false,
  });

  final Locale locale;
  final Widget home;
  final bool openFocusOnLaunch;

  @override
  State<_LocalizedFoundationApp> createState() =>
      _LocalizedFoundationAppState();
}

class _LocalizedFoundationAppState extends State<_LocalizedFoundationApp> {
  late final FoundationAppRouter _router;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<void>? _focusAlertTapSub;
  FocusFloatingTimerCubit? _focusFloatingCubit;

  @override
  void initState() {
    super.initState();
    _syncFocusAlertLocale();
    final getIt = GetIt.instance;
    final overviewAvailable =
        getIt.isRegistered<CloudSessionPort>() &&
        getIt.isRegistered<OverviewCubit>();
    final tasksAvailable =
        getIt.isRegistered<CloudSessionPort>() &&
        getIt.isRegistered<TasksCubit>();
    final habitsAvailable =
        getIt.isRegistered<HabitsCubit>() &&
        getIt.isRegistered<CloudSessionPort>();
    final mindMapsAvailable =
        getIt.isRegistered<MapLibraryCubit>() &&
        getIt.isRegistered<CloudSessionPort>();
    final prayerAvailable =
        getIt.isRegistered<PrayerCubit>() &&
        getIt.isRegistered<CloudSessionPort>();
    final adhkarAvailable =
        getIt.isRegistered<AdhkarCubit>() &&
        getIt.isRegistered<MyAdhkarCubit>() &&
        getIt.isRegistered<CloudSessionPort>();
    final qiyamAvailable =
        getIt.isRegistered<QiyamCubit>() &&
        getIt.isRegistered<CloudSessionPort>();
    final focusAvailable =
        getIt.isRegistered<FocusCubit>() &&
        getIt.isRegistered<FocusTimerService>() &&
        getIt.isRegistered<CloudSessionPort>();
    if (getIt.isRegistered<FocusTimerService>()) {
      final focusService = getIt<FocusTimerService>();
      _lifecycle = AppLifecycleListener(
        onResume: () {
          unawaited(focusService.setAppForeground(true));
          unawaited(focusService.recheck());
        },
        onInactive: () => unawaited(focusService.setAppForeground(false)),
        onHide: () => unawaited(focusService.setAppForeground(false)),
        // A desktop window closed while in the foreground: schedule the end
        // alert before the process exits.
        onExitRequested: () async {
          await focusService.setAppForeground(false);
          return AppExitResponse.exit;
        },
      );
      if (getIt.isRegistered<FocusClockPort>()) {
        _focusFloatingCubit = FocusFloatingTimerCubit(
          service: focusService,
          clock: getIt<FocusClockPort>(),
        );
      }
    }
    _router = FoundationAppRouter(
      rootBuilder: (_) => widget.home,
      frame: AppFrameServices(
        onPreferences: (context) => showAppPreferencesSheet(
          context,
          introStore: _introStore(),
          sounds: _completionSounds(),
        ),
        introStore: _introStore(),
        focusOverlay: _focusFloatingCubit == null
            ? null
            : (context) => FocusFloatingTimer(
                cubit: _focusFloatingCubit!,
                stringsResolver: resolveFocusStrings,
                onOpenFocus: () => GoRouter.of(context).go(kFocusRoute),
              ),
        pageHost: getIt.isRegistered<FocusTaskPlanCoordinator>()
            ? (context, child) => FocusTaskDoneHost(
                coordinator: getIt<FocusTaskPlanCoordinator>(),
                stringsResolver: resolveFocusStrings,
                onUserCompleted: getIt.isRegistered<CompletionSoundService>()
                    ? (taskId) => unawaited(
                        getIt<CompletionSoundService>().onUserFinished(taskId),
                      )
                    : null,
                child: child,
              )
            : null,
        sideBarStore: getIt.isRegistered<LocalStorePort>()
            ? _LocalSideBarStore(getIt<LocalStorePort>())
            : null,
        watchPoints: _watchPoints(),
        serenityOverview: (context) => PrayerTrackHub(
          watchAdhkarQiyam: _trackAdhkarQiyam(),
          onPrayer: () => GoRouter.of(context).go(kPrayerRoute),
          onAdhkar: adhkarAvailable
              ? () => GoRouter.of(context).go(kAdhkarRoute)
              : null,
          onQiyam: qiyamAvailable
              ? () => GoRouter.of(context).go(kQiyamRoute)
              : null,
        ),
      ),
      overviewSession: overviewAvailable ? getIt<CloudSessionPort>() : null,
      overviewBuilder: overviewAvailable
          ? (_, accountId) => _OverviewRouteScope(
              key: ValueKey(accountId),
              accountId: accountId,
            )
          : null,
      cloudSession: tasksAvailable ? getIt<CloudSessionPort>() : null,
      tasksBuilder: tasksAvailable
          ? (_, accountId) => _TasksRouteScope(accountId: accountId)
          : null,
      habitsSession: habitsAvailable
          ? (getIt.isRegistered<HabitsPreviewSession>()
                ? getIt<HabitsPreviewSession>()
                : getIt<CloudSessionPort>())
          : null,
      habitsBuilder: habitsAvailable
          ? (_, accountId) => _HabitsRouteScope(
              key: ValueKey(accountId),
              accountId: accountId,
            )
          : null,
      mindMapsSession: mindMapsAvailable ? getIt<CloudSessionPort>() : null,
      mindMapsBuilder: mindMapsAvailable
          ? (_, accountId) => _MindMapsRouteScope(
              key: ValueKey(accountId),
              accountId: accountId,
            )
          : null,
      prayerSession: prayerAvailable
          ? (getIt.isRegistered<PrayerPreviewSession>()
                ? getIt<PrayerPreviewSession>()
                : getIt<CloudSessionPort>())
          : null,
      prayerBuilder: prayerAvailable
          ? (_, accountId) => _PrayerRouteScope(
              key: ValueKey(accountId),
              accountId: accountId,
            )
          : null,
      adhkarSession: adhkarAvailable
          ? (getIt.isRegistered<AdhkarPreviewSession>()
                ? getIt<AdhkarPreviewSession>()
                : getIt<CloudSessionPort>())
          : null,
      adhkarBuilder: adhkarAvailable
          ? (_, accountId) => _AdhkarRouteScope(
              key: ValueKey(accountId),
              accountId: accountId,
            )
          : null,
      qiyamSession: qiyamAvailable
          ? (getIt.isRegistered<QiyamPreviewSession>()
                ? getIt<QiyamPreviewSession>()
                : getIt<CloudSessionPort>())
          : null,
      qiyamBuilder: qiyamAvailable
          ? (_, accountId) =>
                _QiyamRouteScope(key: ValueKey(accountId), accountId: accountId)
          : null,
      focusSession: focusAvailable
          ? (getIt.isRegistered<FocusPreviewSession>()
                ? getIt<FocusPreviewSession>()
                : getIt<CloudSessionPort>())
          : null,
      focusBuilder: focusAvailable
          ? (_, accountId) =>
                _FocusRouteScope(key: ValueKey(accountId), accountId: accountId)
          : null,
    );
    if (widget.openFocusOnLaunch) {
      _router.go(kFocusRoute);
    }
    if (getIt.isRegistered<LocalNotificationFocusAlerts>()) {
      _focusAlertTapSub = getIt<LocalNotificationFocusAlerts>().taps.listen(
        (_) => _router.go(kFocusRoute),
      );
    }
  }

  @override
  void didUpdateWidget(covariant _LocalizedFoundationApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) {
      _syncFocusAlertLocale();
    }
  }

  void _syncFocusAlertLocale() {
    final getIt = GetIt.instance;
    if (getIt.isRegistered<LocalizedFocusAlertTitles>()) {
      getIt<LocalizedFocusAlertTitles>().setLocale(widget.locale);
    }
  }

  @override
  void dispose() {
    unawaited(_focusFloatingCubit?.close());
    _focusFloatingCubit = null;
    unawaited(_focusAlertTapSub?.cancel());
    _focusAlertTapSub = null;
    _lifecycle?.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    locale: widget.locale,
    supportedLocales: FoundationLocalizations.supportedLocales,
    localizationsDelegates: FoundationLocalizations.localizationsDelegates,
    onGenerateTitle: (context) => FoundationLocalizations.of(context).appTitle,
    // One active theme with fixed colors: the app never follows the device's
    // light or dark appearance.
    theme: AppTheme.namaa,
    routerConfig: _router.router,
    builder: (context, child) => Theme(
      data: AppTheme.forWidth(
        Theme.of(context),
        MediaQuery.sizeOf(context).width,
      ),
      child: Builder(
        builder: (previewContext) => AppStatusBarInset(
          child: DevicePreview.appBuilder(
            previewContext,
            child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    ),
  );
}

class _FoundationShell extends StatelessWidget {
  const _FoundationShell();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<FoundationCubit, FoundationState>(
        builder: (context, state) => switch (state) {
          FoundationStartup() => const _StartupShell(),
          FoundationReady() =>
            GetIt.instance.isRegistered<TodayScopeResolver>()
                ? const _TodayRootScope()
                : const _ReadyShell(),
          FoundationRecoverableFailure(:final messageKey) => _SafeFailureShell(
            messageKey: messageKey,
            canRetry: state.canRetry,
          ),
          FoundationBlockingFailure(:final messageKey) => _SafeFailureShell(
            messageKey: messageKey,
          ),
        },
      ),
    );
  }
}

class _ReadyShell extends StatelessWidget {
  const _ReadyShell();

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    key: kFoundationRootReadyKey,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(FoundationLocalizations.of(context).foundationReady),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: kFoundationTasksNavigationKey,
            onPressed: () => GoRouter.of(context).go(kTasksRoute),
            icon: const Icon(Icons.task_alt),
            label: Text(FoundationLocalizations.of(context).tasksTitle),
          ),
          if (GetIt.instance.isRegistered<HabitsCubit>()) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: kFoundationHabitsNavigationKey,
              onPressed: () => GoRouter.of(context).go(kHabitsRoute),
              icon: const Icon(Icons.repeat),
              label: Text(FoundationLocalizations.of(context).habitsTitle),
            ),
          ],
          if (GetIt.instance.isRegistered<MapLibraryCubit>()) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              key: kFoundationMindMapsNavigationKey,
              onPressed: () => GoRouter.of(context).go(kMindMapsRoute),
              icon: const Icon(Icons.hub_outlined),
              label: Text(FoundationLocalizations.of(context).mindMapsTitle),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Resolves the Today identity before creating any account-owned stream.
/// Session changes clear the old view immediately, and stale async lookups
/// cannot rebind a previous owner after a newer event.
class _TodayRootScope extends StatefulWidget {
  const _TodayRootScope();

  @override
  State<_TodayRootScope> createState() => _TodayRootScopeState();
}

class _TodayRootScopeState extends State<_TodayRootScope> {
  late final TodayScopeResolver _resolver =
      GetIt.instance<TodayScopeResolver>();
  StreamSubscription<CloudSessionSnapshot>? _sessionSubscription;
  TodayScope? _scope;
  bool _unavailable = false;
  int _revision = 0;
  TodayCubit? _boundCubit;

  @override
  void initState() {
    super.initState();
    if (!GetIt.instance.isRegistered<HabitsPreviewSession>()) {
      _sessionSubscription = GetIt.instance<CloudSessionPort>()
          .observeSession()
          .listen(
            _onSession,
            onError: (_, _) {
              _clear();
              if (mounted) setState(() => _unavailable = true);
            },
            onDone: () {
              _clear();
              if (mounted) setState(() => _unavailable = true);
            },
          );
    }
    unawaited(_resolveInitial());
  }

  Future<void> _resolveInitial() async {
    final revision = ++_revision;
    TodayScope? scope;
    try {
      scope = await _resolver.resolveInitial().timeout(
        const Duration(seconds: 10),
      );
    } catch (_) {
      scope = null;
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _scope = scope;
      _unavailable = scope == null;
    });
  }

  void _clear() {
    _revision++;
    _resolver.invalidate();
    _boundCubit?.suspend();
    _boundCubit = null;
    if (mounted) {
      setState(() {
        _scope = null;
        _unavailable = false;
      });
    }
  }

  void _onSession(CloudSessionSnapshot snapshot) {
    _clear();
    final revision = _revision;
    unawaited(() async {
      TodayScope? scope;
      try {
        scope = await _resolver
            .resolveSnapshot(snapshot)
            .timeout(const Duration(seconds: 10));
      } catch (_) {
        scope = null;
      }
      if (!mounted || revision != _revision) return;
      setState(() {
        _scope = scope;
        _unavailable = scope == null;
      });
    }());
  }

  @override
  void dispose() {
    _revision++;
    _resolver.invalidate();
    _boundCubit?.suspend();
    _boundCubit = null;
    unawaited(_sessionSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope;
    if (scope == null) {
      return SizedBox.expand(
        key: kFoundationRootReadyKey,
        child: Center(
          child: _unavailable
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      FoundationLocalizations.of(
                        context,
                      ).todaySourceUnavailable,
                    ),
                    TextButton(
                      onPressed: () => unawaited(_resolveInitial()),
                      child: Text(FoundationLocalizations.of(context).retry),
                    ),
                  ],
                )
              : Text(FoundationLocalizations.of(context).todayLoading),
        ),
      );
    }
    return KeyedSubtree(
      key: ValueKey('${scope.scopeKey}:${scope.generation}'),
      child: _TodayBoundView(
        scope: scope,
        onBound: (cubit) => _boundCubit = cubit,
        onUnbound: (cubit) {
          if (identical(_boundCubit, cubit)) _boundCubit = null;
        },
      ),
    );
  }
}

class _TodayBoundView extends StatefulWidget {
  const _TodayBoundView({
    required this.scope,
    required this.onBound,
    required this.onUnbound,
  });
  final TodayScope scope;
  final void Function(TodayCubit) onBound;
  final void Function(TodayCubit) onUnbound;

  @override
  State<_TodayBoundView> createState() => _TodayBoundViewState();
}

class _TodayBoundViewState extends State<_TodayBoundView> {
  late final TodayCubit _cubit = GetIt.instance<TodayCubit>(
    param1: widget.scope,
  );

  @override
  void initState() {
    super.initState();
    widget.onBound(_cubit);
  }

  @override
  void dispose() {
    widget.onUnbound(_cubit);
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    key: kFoundationRootReadyKey,
    child: TodayScreen(
      cubit: _cubit,
      stringsResolver: resolveTodayStrings,
      // Sections are tabs: switching replaces the page instead of
      // stacking it, so no back arrow appears.
      onTasks: () => GoRouter.of(context).go(kTasksRoute),
      onTaskMatrix: () => GoRouter.of(context).go(kMatrixRoute),
      onTaskOverdue: () => GoRouter.of(
        context,
      ).go(kTasksRoute, extra: OwnerEntryIntent.taskOverdue),
      onHabits: () => GoRouter.of(context).go(kHabitsRoute),
      onPrayer: () => GoRouter.of(context).go(kPrayerRoute),
      onAdhkar: GetIt.instance.isRegistered<AdhkarCubit>()
          ? () => GoRouter.of(context).go(kAdhkarRoute)
          : null,
      onQiyam: GetIt.instance.isRegistered<QiyamCubit>()
          ? () => GoRouter.of(context).go(kQiyamRoute)
          : null,
      onPreferences: () => showAppPreferencesSheet(
        context,
        introStore: _introStore(),
        sounds: _completionSounds(),
      ),
      onNewTask: () =>
          GoRouter.of(context).go(kTasksRoute, extra: OwnerEntryIntent.newTask),
      onNewHabit: () => GoRouter.of(
        context,
      ).go(kHabitsRoute, extra: OwnerEntryIntent.newHabit),
      onOpenPreview: (feature) => GoRouter.of(context).go(switch (feature) {
        DashboardPreviewFeature.prayer => kPrayerRoute,
        DashboardPreviewFeature.quran => kQuranRoute,
        DashboardPreviewFeature.qiyam => kQiyamRoute,
        DashboardPreviewFeature.adhkar => kAdhkarRoute,
        DashboardPreviewFeature.finance => kBalanceRoute,
        DashboardPreviewFeature.counters => kCountersRoute,
      }),
    ),
  );
}

/// The live Adhkar/Qiyam values behind the Track hub's tile subtitles. Each
/// call resolves the two owners the Adhkar and Qiyam screens use (the real
/// account, or each domain's own closed preview owner) and watches the
/// Today port, so the hub shows exactly what those screens show. Null when
/// the port is not registered.
Stream<TodayAdhkarQiyamReference> Function()? _trackAdhkarQiyam() {
  final getIt = GetIt.instance;
  if (!getIt.isRegistered<TodayAdhkarQiyamPort>() ||
      !getIt.isRegistered<CloudSessionPort>()) {
    return null;
  }
  return () async* {
    final CloudSessionPort adhkarSession =
        getIt.isRegistered<AdhkarPreviewSession>()
        ? getIt<AdhkarPreviewSession>()
        : getIt<CloudSessionPort>();
    final CloudSessionPort qiyamSession =
        getIt.isRegistered<QiyamPreviewSession>()
        ? getIt<QiyamPreviewSession>()
        : getIt<CloudSessionPort>();
    final adhkarOwner =
        (await adhkarSession.obtainSyncContext()).valueOrNull?.accountId;
    final qiyamOwner =
        (await qiyamSession.obtainSyncContext()).valueOrNull?.accountId;
    if (adhkarOwner == null || qiyamOwner == null) return;
    yield* getIt<TodayAdhkarQiyamPort>().watch(
      adhkarOwner,
      qiyamOwnerId: qiyamOwner,
    );
  };
}

/// Owns the overview Cubit for one authenticated visit of «نظرة عامة». The
/// Habits preview keeps its own trial owner, so the habits owner is resolved
/// here, like the Habits route does.
class _OverviewRouteScope extends StatefulWidget {
  const _OverviewRouteScope({super.key, required this.accountId});

  final String accountId;

  @override
  State<_OverviewRouteScope> createState() => _OverviewRouteScopeState();
}

class _OverviewRouteScopeState extends State<_OverviewRouteScope> {
  late final OverviewCubit _cubit = GetIt.instance<OverviewCubit>();

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    return OverviewScreen(
      cubit: _cubit,
      scope: OverviewScope(
        taskOwnerId: widget.accountId,
        projectOwnerId: widget.accountId,
        habitOwnerId: GetIt.instance.isRegistered<HabitsPreviewSession>()
            ? kHabitsPreviewAccountId
            : widget.accountId,
        focusOwnerId: GetIt.instance.isRegistered<FocusPreviewSession>()
            ? kFocusPreviewAccountId
            : widget.accountId,
        xpOwnerId: widget.accountId,
      ),
      stringsResolver: resolveOverviewStrings,
      onOpenTasks: () => router.go(kTasksRoute),
      onOpenProject: (projectId) =>
          router.go(kTasksRoute, extra: OpenProjectRequest(projectId)),
      onOpenAllProjects: () =>
          router.go(kTasksRoute, extra: OwnerEntryIntent.tasksProjects),
      onOpenHabits: () => router.go(kHabitsRoute),
      onOpenFocus: () => router.go(kFocusRoute),
    );
  }
}

/// Owns the feature Cubit for one authenticated Tasks route visit. The Cubit
/// is created only after the router has resolved a non-secret account ID and
/// is closed when the route leaves the tree.
class _TasksRouteScope extends StatefulWidget {
  const _TasksRouteScope({required this.accountId});

  final String accountId;

  @override
  State<_TasksRouteScope> createState() => _TasksRouteScopeState();
}

class _TasksRouteScopeState extends State<_TasksRouteScope> {
  late final TasksCubit _cubit = GetIt.instance<TasksCubit>();

  /// The «مشاريع» half of the tab, with its own cubit for this visit.
  late final AppTasksProjectsSide? _projectsSide =
      GetIt.instance.isRegistered<ProjectRepository>()
      ? AppTasksProjectsSide(
          repository: GetIt.instance<ProjectRepository>(),
          commands: GetIt.instance<ProjectCommands>(),
          newListCubit: () => GetIt.instance<ProjectsCubit>(),
          newPageCubit: () => GetIt.instance<ProjectPageCubit>(),
          openMap: GetIt.instance.isRegistered<ProjectMapConverter>()
              ? openProjectMap
              : null,
          liveMapOf: GetIt.instance.isRegistered<ProjectMapLinks>()
              ? liveMapOfProject
              : null,
          deleteMap: GetIt.instance.isRegistered<MapCommands>()
              ? deleteProjectMap
              : null,
          afterWrite: GetIt.instance.isRegistered<ProjectSyncService>()
              ? () => unawaited(
                  GetIt.instance<ProjectSyncService>().synchronize(),
                )
              : null,
        )
      : null;

  @override
  void dispose() {
    unawaited(_cubit.close());
    unawaited(_projectsSide?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entryIntent = OwnerEntryIntentScope.maybeOf(context);
    final projectRequest = OwnerEntryIntentScope.projectRequestOf(context);
    if (projectRequest != null) {
      _projectsSide?.restoreScroll(
        projectRequest.projectId,
        projectRequest.scroll,
      );
    }
    final getIt = GetIt.instance;
    return TasksScreen(
      cubit: _cubit,
      accountId: widget.accountId,
      stringsResolver: resolveTasksStrings,
      session: GetIt.instance<CloudSessionPort>(),
      entryIntent: entryIntent,
      openProject: projectRequest,
      onOpenProjectRoute: (projectId) => GoRouter.of(
        context,
      ).go(kTasksRoute, extra: OpenProjectRequest(projectId)),
      view: entryIntent == OwnerEntryIntent.taskMatrix
          ? TasksView.matrix
          : TasksView.list,
      focusSessionsFor: taskFocusSessionsFor,
      focusDefaults: taskFocusDefaults,
      // What a task has had in focus: Tasks does not know Focus, so the app
      // maps the Focus history to plain numbers.
      focusStats: getIt.isRegistered<FocusSessionRepository>()
          ? (accountId) => getIt<FocusSessionRepository>()
                .watchTaskFocusStats(accountId)
                .map(
                  (all) => {
                    for (final entry in all.entries)
                      entry.key: TaskFocusStats(
                        sessions: entry.value.sessions,
                        minutes: entry.value.minutes,
                        lastSessionAt: entry.value.lastCompletedAtUtc,
                      ),
                  },
                )
          : null,
      projectsSide: _projectsSide,
      sideStore: LocalTasksSideStore(getIt<LocalStorePort>()),
      sound: getIt.isRegistered<CompletionSoundService>()
          ? AppTasksSoundControl(getIt<CompletionSoundService>()..prepare())
          : null,
    );
  }
}

/// Creates an account-scoped controller only after the router resolves the
/// active Habits owner. A route visit owns and closes its controller.
class _HabitsRouteScope extends StatefulWidget {
  const _HabitsRouteScope({super.key, required this.accountId});
  final String accountId;
  @override
  State<_HabitsRouteScope> createState() => _HabitsRouteScopeState();
}

class _HabitsRouteScopeState extends State<_HabitsRouteScope> {
  late final HabitsCubit _cubit = GetIt.instance<HabitsCubit>();
  late final HabitSoundControl? _sound =
      GetIt.instance.isRegistered<HabitSoundService>()
      ? AppHabitsSoundControl(GetIt.instance<HabitSoundService>()..prepare())
      : null;

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HabitsScreen(
    cubit: _cubit,
    accountId: widget.accountId,
    stringsResolver: resolveHabitsStrings,
    session: GetIt.instance.isRegistered<HabitsPreviewSession>()
        ? GetIt.instance<HabitsPreviewSession>()
        : GetIt.instance<CloudSessionPort>(),
    entryIntent: OwnerEntryIntentScope.maybeOf(context),
    sound: _sound,
  );
}

/// A route visit owns one map controller and cannot retain another owner.
class _MindMapsRouteScope extends StatefulWidget {
  const _MindMapsRouteScope({super.key, required this.accountId});
  final String accountId;
  @override
  State<_MindMapsRouteScope> createState() => _MindMapsRouteScopeState();
}

class _MindMapsRouteScopeState extends State<_MindMapsRouteScope> {
  late final MapLibraryCubit _cubit = GetIt.instance<MapLibraryCubit>();
  late final AppMindMapSound? _sound =
      GetIt.instance.isRegistered<CompletionSoundPort>() &&
          GetIt.instance.isRegistered<CompletionSoundPreferencePort>()
      ? AppMindMapSound(
          sound: GetIt.instance<CompletionSoundPort>(),
          preference: GetIt.instance<CompletionSoundPreferencePort>(),
        )
      : null;

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MapLibraryScreen(
    cubit: _cubit,
    ownerId: widget.accountId,
    stringsResolver: resolveMindMapsStrings,
    openLatest: OwnerEntryIntentScope.mapRequestOf(context),
    sound: _sound,
    project: GetIt.instance.isRegistered<MapProjectPort>()
        ? GetIt.instance<MapProjectPort>()
        : null,
    taskDetails: GetIt.instance.isRegistered<TasksCubit>()
        ? (ownerId, taskId, onEdit) =>
              MapTaskDetails(accountId: ownerId, taskId: taskId, onEdit: onEdit)
        : null,
    onOpenTask: GetIt.instance.isRegistered<TasksCubit>()
        ? (context, ownerId, taskId) =>
              unawaited(openMapTaskSheet(context, ownerId, taskId))
        : null,
    onOpenProject: (projectId) => GoRouter.of(
      context,
    ).go(kTasksRoute, extra: OpenProjectRequest(projectId)),
    onReturnToProject: (projectId, scroll) => GoRouter.of(
      context,
    ).go(kTasksRoute, extra: OpenProjectRequest(projectId, scroll: scroll)),
  );
}

class _PrayerRouteScope extends StatefulWidget {
  const _PrayerRouteScope({super.key, required this.accountId});
  final String accountId;

  @override
  State<_PrayerRouteScope> createState() => _PrayerRouteScopeState();
}

class _PrayerRouteScopeState extends State<_PrayerRouteScope> {
  late final PrayerCubit _cubit = GetIt.instance<PrayerCubit>(
    param1: widget.accountId,
  );
  // One Drift watch per route scope; rebuilding must not resubscribe.
  late final Stream<List<PrayerConflictEvidence>> _conflicts =
      GetIt.instance<PrayerConflictReader>().watchConflicts(widget.accountId);

  @override
  void initState() {
    super.initState();
    if (GetIt.instance.isRegistered<PrayerSyncService>()) {
      unawaited(GetIt.instance<PrayerSyncService>().synchronize());
    }
    // Domain-scoped Adhkar/Qiyam sync starts separately: a failure there
    // never blocks Prayer or the global status.
    if (GetIt.instance.isRegistered<AdhkarSyncService>()) {
      unawaited(GetIt.instance<AdhkarSyncService>().synchronize());
    }
    if (GetIt.instance.isRegistered<QiyamSyncService>()) {
      unawaited(GetIt.instance<QiyamSyncService>().synchronize());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrayerScreen(
    ownerId: widget.accountId,
    cubit: _cubit,
    commands: GetIt.instance<PrayerPreferencesCommands>(),
    location: GetIt.instance<PrayerDeviceLocationPort>(),
    conflicts: _conflicts,
  );
}

class _AdhkarRouteScope extends StatefulWidget {
  const _AdhkarRouteScope({super.key, required this.accountId});
  final String accountId;

  @override
  State<_AdhkarRouteScope> createState() => _AdhkarRouteScopeState();
}

/// One route visit owns the Adhkar and My Adhkar Cubits for one owner and
/// closes them on leave. The Adhkar domain's own sync starts here too; a
/// failure there never blocks the screen, which counts locally first.
class _AdhkarRouteScopeState extends State<_AdhkarRouteScope> {
  late final AdhkarCubit _cubit = GetIt.instance<AdhkarCubit>(
    param1: widget.accountId,
  );
  late final MyAdhkarCubit _myAdhkarCubit = GetIt.instance<MyAdhkarCubit>(
    param1: widget.accountId,
  );
  // One Drift watch per route scope; rebuilding must not resubscribe.
  late final Stream<List<AdhkarConflictEvidence>> _countConflicts =
      GetIt.instance<AdhkarConflictReader>().watchConflicts(widget.accountId);
  late final Stream<List<MyAdhkarConflictEvidence>> _myAdhkarConflicts =
      GetIt.instance<DriftMyAdhkarRepository>().watchConflicts(
        widget.accountId,
      );

  // The conflicts source caches its catalog lookup per instance, so one
  // instance is kept per language instead of one per build.
  AdhkarConflictsSource? _conflicts;
  String? _conflictsLocale;

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.load());
    if (GetIt.instance.isRegistered<AdhkarSyncService>()) {
      unawaited(GetIt.instance<AdhkarSyncService>().synchronize());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    unawaited(_myAdhkarCubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = FoundationLocalizations.of(context).localeName;
    if (_conflictsLocale != locale) {
      _conflictsLocale = locale;
      _conflicts = AdhkarConflictsSource(
        conflicts: _countConflicts,
        myAdhkarConflicts: _myAdhkarConflicts,
        catalog: GetIt.instance<AdhkarCatalogPort>(),
        ownerId: widget.accountId,
        locale: locale,
      );
    }
    return MultiBlocProvider(
      providers: [
        BlocProvider<AdhkarCubit>.value(value: _cubit),
        BlocProvider<MyAdhkarCubit>.value(value: _myAdhkarCubit),
      ],
      // The shell wraps the Adhkar page only; the reader opens full screen
      // above it (contracts/adhkar-qiyam-ui.md).
      child: AdhkarScreen(
        conflicts: _conflicts,
        onOpenPrayerSetup: () => GoRouter.of(context).go(kPrayerRoute),
      ),
    );
  }
}

class _QiyamRouteScope extends StatefulWidget {
  const _QiyamRouteScope({super.key, required this.accountId});
  final String accountId;

  @override
  State<_QiyamRouteScope> createState() => _QiyamRouteScopeState();
}

/// One route visit owns the Qiyam Cubit for one owner and closes it on leave
/// (a note still waiting for its autosave is saved first). The Qiyam
/// domain's own sync starts here too; a failure there never blocks the
/// screen, which records locally first.
class _QiyamRouteScopeState extends State<_QiyamRouteScope> {
  late final QiyamCubit _cubit = GetIt.instance<QiyamCubit>(
    param1: widget.accountId,
  );
  // One Drift watch per route scope; rebuilding must not resubscribe.
  late final Stream<List<QiyamConflictEvidence>> _conflicts =
      GetIt.instance<QiyamConflictReader>().watchConflicts(widget.accountId);

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.load());
    if (GetIt.instance.isRegistered<QiyamSyncService>()) {
      unawaited(GetIt.instance<QiyamSyncService>().synchronize());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider<QiyamCubit>.value(
    value: _cubit,
    child: QiyamScreen(
      conflicts: _conflicts,
      onOpenPrayerSetup: () => GoRouter.of(context).go(kPrayerRoute),
    ),
  );
}

class _FocusRouteScope extends StatefulWidget {
  const _FocusRouteScope({super.key, required this.accountId});
  final String accountId;

  @override
  State<_FocusRouteScope> createState() => _FocusRouteScopeState();
}

/// One route visit owns the Focus Cubit for one owner and closes it on leave.
/// Closing the Cubit leaves the app-scoped [FocusTimerService] running.
class _FocusRouteScopeState extends State<_FocusRouteScope> {
  late final FocusCubit _cubit = GetIt.instance<FocusCubit>(
    param1: widget.accountId,
  );

  @override
  void initState() {
    super.initState();
    // Building the service starts its sign-in and reconnect passes; a Focus
    // sync failure never blocks the page, which reads the local store.
    if (GetIt.instance.isRegistered<FocusSyncService>()) {
      unawaited(GetIt.instance<FocusSyncService>().synchronizeOnVisit());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FocusScreen(cubit: _cubit, stringsResolver: resolveFocusStrings);
}

class _StartupShell extends StatelessWidget {
  const _StartupShell();

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    key: kFoundationRootStartupKey,
    child: AppStatusView.loading(
      message: FoundationLocalizations.of(context).todayLoading,
    ),
  );
}

/// The safe failure outcome: localized message key only, retry when the
/// failure is recoverable, never infrastructure error text.
class _SafeFailureShell extends StatelessWidget {
  const _SafeFailureShell({required this.messageKey, this.canRetry = false});

  final String messageKey;
  final bool canRetry;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    key: kFoundationRootFailureKey,
    child: AppStatusView.error(
      title: _localizedFoundationMessage(context, messageKey),
      actionLabel: canRetry ? FoundationLocalizations.of(context).retry : null,
      onAction: canRetry
          ? () => context.read<FoundationCubit>().bootstrap()
          : null,
    ),
  );
}

String _localizedFoundationMessage(BuildContext context, String messageKey) {
  final l10n = FoundationLocalizations.of(context);
  return switch (messageKey) {
    kMessageKeyBootstrapRecoverable => l10n.foundationBootstrapRecoverable,
    kMessageKeyBootstrapBlocking => l10n.foundationBootstrapBlocking,
    kMessageKeyLocaleRecoverable => l10n.foundationLocaleRecoverable,
    _ => l10n.foundationGenericFailure,
  };
}

/// The user's total points for the frame's side bar: every award the XP
/// owner holds, counted once. Null when the XP port is not registered.
Stream<int> Function()? _watchPoints() {
  final getIt = GetIt.instance;
  if (!getIt.isRegistered<TodayScopeResolver>() ||
      !getIt.isRegistered<TodayXpPort>()) {
    return null;
  }
  return () async* {
    final scope = await getIt<TodayScopeResolver>().resolveInitial();
    if (scope == null) return;
    final owner = scope.xpOwnerId;
    yield* getIt<TodayXpPort>().watchAwards(owner).map((awards) {
      final seen = <String>{};
      var total = 0;
      for (final award in awards) {
        if (award.ownerId == owner && seen.add(award.uniqueKey)) {
          total += award.amount;
        }
      }
      return total;
    });
  };
}

/// The intro store of this build, or null where there is no local store (no
/// intro shows then).
IntroStorePort? _introStore() => GetIt.instance.isRegistered<IntroStorePort>()
    ? GetIt.instance<IntroStorePort>()
    : null;

/// The completion sounds of this build, whose switch is in «التفضيلات».
CompletionSoundService? _completionSounds() =>
    GetIt.instance.isRegistered<CompletionSoundService>()
    ? GetIt.instance<CompletionSoundService>()
    : null;

/// Keeps the side bar's collapsed state on this device only.
final class _LocalSideBarStore implements AppFrameSideBarStore {
  _LocalSideBarStore(this._store);

  static const String _key = 'frame.side_bar_collapsed';
  final LocalStorePort _store;

  @override
  Future<bool> readCollapsed() async =>
      (await _store.readPreference(_key)).valueOrNull == 'true';

  @override
  Future<void> saveCollapsed(bool collapsed) =>
      _store.savePreference(_key, '$collapsed');
}
