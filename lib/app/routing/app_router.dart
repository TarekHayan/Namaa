/// Foundation root-route registry and authenticated feature boundaries.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/core/domain/results/app_result.dart';

import '../error_reports.dart';
import '../frame/app_frame.dart';
import '../frame/app_frame_destinations.dart';
import '../frame/app_frame_pages.dart';
import '../frame/app_frame_transitions.dart';
import '../theme/app_icons.dart';
import '../theme/app_world.dart';
import 'app_routes.dart';
import 'owner_entry_intent.dart';

export 'app_routes.dart';

/// Key used by tests and diagnostics to identify handled route failures.
/// A trial build of the «إنجاز» world alone:
/// `--dart-define=NAMAA_ACHIEVE_ONLY=true`. The app opens on «إنجاز», and the
/// other worlds show a «قريبًا» page.
const bool kAchieveOnly = bool.fromEnvironment('NAMAA_ACHIEVE_ONLY');

const Key kFoundationUnknownRouteKey = Key('foundation_unknown_route');

/// Keys used to verify that account data is never opened before a session is
/// resolved.
const Key kOverviewRouteLoadingKey = Key('overview_route_loading');
const Key kOverviewRouteSignedOutKey = Key('overview_route_signed_out');
const Key kTasksRouteLoadingKey = Key('tasks_route_loading');
const Key kTasksRouteSignedOutKey = Key('tasks_route_signed_out');
const Key kHabitsRouteLoadingKey = Key('habits_route_loading');
const Key kHabitsRouteSignedOutKey = Key('habits_route_signed_out');
const Key kMindMapsRouteLoadingKey = Key('mind_maps_route_loading');
const Key kMindMapsRouteSignedOutKey = Key('mind_maps_route_signed_out');
const Key kPrayerRouteLoadingKey = Key('prayer_route_loading');
const Key kPrayerRouteSignedOutKey = Key('prayer_route_signed_out');
const Key kAdhkarRouteLoadingKey = Key('adhkar_route_loading');
const Key kAdhkarRouteSignedOutKey = Key('adhkar_route_signed_out');
const Key kQiyamRouteLoadingKey = Key('qiyam_route_loading');
const Key kQiyamRouteSignedOutKey = Key('qiyam_route_signed_out');
const Key kFocusRouteLoadingKey = Key('focus_route_loading');
const Key kFocusRouteSignedOutKey = Key('focus_route_signed_out');

typedef AuthenticatedOverviewBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedTasksBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedHabitsBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedMindMapsBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedPrayerBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedAdhkarBuilder =
    Widget Function(BuildContext context, String accountId);
typedef AuthenticatedQiyamBuilder =
    Widget Function(BuildContext context, String accountId);

typedef AuthenticatedFocusBuilder =
    Widget Function(BuildContext context, String accountId);

/// Owns the app's routes: Home, then one branch per world. Each branch keeps
/// its pages alive while another world is on screen, so a world opens again
/// on the tab and scroll position the user left. Every page sits inside the
/// app frame.
class FoundationAppRouter {
  FoundationAppRouter({
    required WidgetBuilder rootBuilder,
    AppFrameServices frame = const AppFrameServices(),
    CloudSessionPort? overviewSession,
    AuthenticatedOverviewBuilder? overviewBuilder,
    CloudSessionPort? cloudSession,
    AuthenticatedTasksBuilder? tasksBuilder,
    CloudSessionPort? habitsSession,
    AuthenticatedHabitsBuilder? habitsBuilder,
    CloudSessionPort? mindMapsSession,
    AuthenticatedMindMapsBuilder? mindMapsBuilder,
    CloudSessionPort? prayerSession,
    AuthenticatedPrayerBuilder? prayerBuilder,
    CloudSessionPort? adhkarSession,
    AuthenticatedAdhkarBuilder? adhkarBuilder,
    CloudSessionPort? qiyamSession,
    AuthenticatedQiyamBuilder? qiyamBuilder,
    CloudSessionPort? focusSession,
    AuthenticatedFocusBuilder? focusBuilder,
  }) {
    Widget gate(
      CloudSessionPort? session,
      AuthenticatedTasksBuilder? builder,
      _GateKind kind, {
      OwnerEntryIntent? intent,
      OpenLatestMapRequest? mapRequest,
      OpenProjectRequest? projectRequest,
    }) => session == null || builder == null
        ? const _UnavailablePage()
        : _TasksRouteGate(
            cloudSession: session,
            tasksBuilder: builder,
            kind: kind,
            intent: intent,
            mapRequest: mapRequest,
            projectRequest: projectRequest,
          );

    Widget soon(
      BuildContext context,
      String Function(FoundationLocalizations) world,
      String Function(FoundationLocalizations) title,
      String Function(FoundationLocalizations) body,
    ) {
      final copy = FoundationLocalizations.of(context);
      return AppWorldSoonPage(
        worldName: world(copy),
        title: title(copy),
        body: body(copy),
      );
    }

    // In an «إنجاز» trial build the other worlds are closed.
    Widget closed(
      BuildContext context,
      String Function(FoundationLocalizations) world,
      Widget Function() open,
    ) => kAchieveOnly
        ? soon(context, world, (l) => l.soonTrialTitle, (l) => l.soonTrialBody)
        : open();

    router = GoRouter(
      observers: _reportSteps(),
      initialLocation: kAchieveOnly ? kAchieveRoute : kFoundationRootRoute,
      errorBuilder: (context, state) =>
          _FrameHost(frame: frame, location: null, child: const _NotFound()),
      routes: [
        StatefulShellRoute(
          builder: (context, state, shell) => _FrameHost(
            frame: frame,
            location: state.uri.path,
            shell: shell,
            branchKeys: _branchKeys,
            child: shell,
          ),
          navigatorContainerBuilder: (context, shell, children) =>
              AppWorldSwitcher(
                currentIndex: shell.currentIndex,
                worlds: [
                  for (final world in AppFrameDestinations.worlds) world.world,
                ],
                children: [
                  for (var i = 0; i < children.length; i++)
                    KeyedSubtree(key: _branchKeys[i], child: children[i]),
                ],
              ),
          branches: [
            StatefulShellBranch(
              observers: _reportSteps(),
              routes: [
                GoRoute(
                  path: kFoundationRootRoute,
                  name: 'foundation-root',
                  builder: (context, _) => closed(
                    context,
                    (l) => l.worldHome,
                    () => rootBuilder(context),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              observers: _reportSteps(),
              routes: [
                _tab(
                  AppWorld.achieve,
                  kAchieveRoute,
                  (context, _) => gate(
                    overviewSession,
                    overviewBuilder,
                    _GateKind.overview,
                  ),
                  name: 'achieve',
                ),
                _tab(
                  AppWorld.achieve,
                  kTasksRoute,
                  (context, state) => gate(
                    cloudSession,
                    tasksBuilder,
                    _GateKind.tasks,
                    intent: switch (state.extra) {
                      OwnerEntryIntent.newTask ||
                      OwnerEntryIntent.taskOverdue ||
                      OwnerEntryIntent.tasksProjects =>
                        state.extra as OwnerEntryIntent,
                      _ => null,
                    },
                    projectRequest: state.extra is OpenProjectRequest
                        ? state.extra as OpenProjectRequest
                        : null,
                  ),
                  name: 'tasks',
                ),
                _tab(
                  AppWorld.achieve,
                  kMatrixRoute,
                  (context, _) => gate(
                    cloudSession,
                    tasksBuilder,
                    _GateKind.tasks,
                    intent: OwnerEntryIntent.taskMatrix,
                  ),
                  name: 'matrix',
                ),
                _tab(
                  AppWorld.achieve,
                  kHabitsRoute,
                  (context, state) => gate(
                    habitsSession,
                    habitsBuilder,
                    _GateKind.habits,
                    intent: state.extra == OwnerEntryIntent.newHabit
                        ? OwnerEntryIntent.newHabit
                        : null,
                  ),
                  name: 'habits',
                ),
                _tab(
                  AppWorld.achieve,
                  kMindMapsRoute,
                  (context, state) => gate(
                    mindMapsSession,
                    mindMapsBuilder,
                    _GateKind.mindMaps,
                    mapRequest: state.extra is OpenLatestMapRequest
                        ? state.extra as OpenLatestMapRequest
                        : null,
                  ),
                  name: 'mind-maps',
                ),
                _tab(
                  AppWorld.achieve,
                  kFocusRoute,
                  (_, _) => gate(focusSession, focusBuilder, _GateKind.focus),
                  name: 'focus',
                ),
              ],
            ),
            StatefulShellBranch(
              observers: _reportSteps(),
              routes: [
                _tab(
                  AppWorld.serenity,
                  kSerenityRoute,
                  (context, _) => closed(
                    context,
                    (l) => l.worldSerenity,
                    () =>
                        frame.serenityOverview?.call(context) ??
                        const _UnavailablePage(),
                  ),
                ),
                _tab(
                  AppWorld.serenity,
                  kPrayerRoute,
                  (context, _) => closed(
                    context,
                    (l) => l.worldSerenity,
                    () => gate(prayerSession, prayerBuilder, _GateKind.prayer),
                  ),
                  name: 'prayer',
                ),
                _tab(
                  AppWorld.serenity,
                  kAdhkarRoute,
                  (context, _) => closed(
                    context,
                    (l) => l.worldSerenity,
                    () => gate(adhkarSession, adhkarBuilder, _GateKind.adhkar),
                  ),
                  name: 'adhkar',
                ),
                _tab(
                  AppWorld.serenity,
                  kQiyamRoute,
                  (context, _) => closed(
                    context,
                    (l) => l.worldSerenity,
                    () => gate(qiyamSession, qiyamBuilder, _GateKind.qiyam),
                  ),
                  name: 'qiyam',
                ),
                _tab(
                  AppWorld.serenity,
                  kQuranRoute,
                  (context, _) => soon(
                    context,
                    (l) => l.worldSerenity,
                    (l) => l.soonQuranTitle,
                    (l) => l.soonQuranBody,
                  ),
                ),
                _tab(
                  AppWorld.serenity,
                  kCountersRoute,
                  (context, _) => soon(
                    context,
                    (l) => l.worldSerenity,
                    (l) => l.soonCountersTitle,
                    (l) => l.soonCountersBody,
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              observers: _reportSteps(),
              routes: [
                _tab(
                  AppWorld.balance,
                  kBalanceRoute,
                  (context, _) => soon(
                    context,
                    (l) => l.worldBalance,
                    (l) => l.soonBalanceTitle,
                    (l) => l.soonBalanceBody,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  /// One per world, to find the active world's page when it scrolls to top.
  final List<GlobalKey> _branchKeys = [
    for (final _ in AppFrameDestinations.worlds) GlobalKey(),
  ];

  late final GoRouter router;

  void go(String location) => router.go(location);

  void dispose() => router.dispose();

  /// With error reports on, each navigator notes which page was opened, so
  /// a report shows the steps before it (page names only).
  static List<NavigatorObserver> _reportSteps() => [
    if (kSentryDsn.isNotEmpty)
      SentryNavigatorObserver(enableAutoTransactions: false),
  ];

  static GoRoute _tab(
    AppWorld world,
    String path,
    Widget Function(BuildContext, GoRouterState) builder, {
    String? name,
  }) => GoRoute(
    path: path,
    name: name,
    pageBuilder: (context, state) => AppTabPage<void>(
      key: state.pageKey,
      name: path,
      world: world,
      child: builder(context, state),
    ),
  );
}

/// What the frame needs from the rest of the app.
@immutable
final class AppFrameServices {
  const AppFrameServices({
    this.onPreferences,
    this.sideBarStore,
    this.watchPoints,
    this.serenityOverview,
    this.introStore,
    this.focusOverlay,
    this.pageHost,
  });

  final void Function(BuildContext context)? onPreferences;

  /// Where the side bar keeps its collapsed state; in memory when null.
  final AppFrameSideBarStore? sideBarStore;

  /// The user's total points, for the side bar.
  final Stream<int> Function()? watchPoints;

  /// The «نظرة عامة» page of سكينة.
  final WidgetBuilder? serenityOverview;

  /// Where the dismissed intros are remembered. Without it no intro shows
  /// (a build with no local store has nowhere to keep «لا تعرض هذا مرة أخرى»).
  final IntroStorePort? introStore;

  /// Optional floating overlay placed in [_PageArea] outside the Focus page.
  final WidgetBuilder? focusOverlay;

  /// Wraps the frame's content on every page (the app-wide «المهمة خلصت؟»
  /// question of Focus).
  final Widget Function(BuildContext context, Widget child)? pageHost;
}

class _MemorySideBarStore implements AppFrameSideBarStore {
  bool _collapsed = false;

  @override
  Future<bool> readCollapsed() async => _collapsed;

  @override
  Future<void> saveCollapsed(bool collapsed) async => _collapsed = collapsed;
}

/// Puts the app frame around the pages and connects it to the router.
class _FrameHost extends StatefulWidget {
  const _FrameHost({
    required this.frame,
    required this.location,
    required this.child,
    this.shell,
    this.branchKeys = const [],
  });

  final AppFrameServices frame;

  /// The page's path; null on a path that is no page (Home is then active).
  final String? location;
  final StatefulNavigationShell? shell;
  final List<GlobalKey> branchKeys;
  final Widget child;

  @override
  State<_FrameHost> createState() => _FrameHostState();
}

class _FrameHostState extends State<_FrameHost> {
  late final AppFrameSideBarStore _store =
      widget.frame.sideBarStore ?? _MemorySideBarStore();
  late final Stream<int>? _points = widget.frame.watchPoints?.call();

  void _world(AppFrameWorld world) {
    final shell = widget.shell;
    if (shell != null) {
      shell.goBranch(AppFrameDestinations.worlds.indexOf(world));
    } else {
      GoRouter.of(context).go(world.root);
    }
  }

  void _reselect() {
    final shell = widget.shell;
    if (shell == null) return;
    final branch = widget.branchKeys[shell.currentIndex].currentContext;
    if (branch != null) AppFrameScroll.toTop(branch);
  }

  @override
  Widget build(BuildContext context) {
    Widget frame(int? points) => AppFrame(
      location: widget.location ?? kFoundationRootRoute,
      onWorld: _world,
      onTab: (tab) => GoRouter.of(context).go(tab.route),
      onReselect: _reselect,
      onPreferences: () => widget.frame.onPreferences?.call(context),
      sideBarStore: _store,
      introStore: widget.frame.introStore,
      focusOverlay: widget.frame.focusOverlay,
      pageHost: widget.frame.pageHost,
      points: points,
      child: widget.child,
    );
    final points = _points;
    if (points == null) return frame(null);
    return StreamBuilder<int>(
      stream: points,
      builder: (context, snapshot) => frame(snapshot.data),
    );
  }
}

/// A route whose feature is not available in this build.
class _UnavailablePage extends StatelessWidget {
  const _UnavailablePage();

  @override
  Widget build(BuildContext context) => AppFrameMessage(
    key: kFoundationUnknownRouteKey,
    title: FoundationLocalizations.of(context).foundationRouteUnavailable,
  );
}

/// A path that is no page.
class _NotFound extends StatelessWidget {
  const _NotFound();

  @override
  Widget build(BuildContext context) {
    final copy = FoundationLocalizations.of(context);
    return AppFrameMessage(
      key: kFoundationUnknownRouteKey,
      icon: AppIcons.notFound,
      title: copy.frameNotFoundTitle,
      body: copy.frameNotFoundBody,
      actionLabel: copy.frameBackHome,
      onAction: () => GoRouter.of(context).go(kFoundationRootRoute),
    );
  }
}

/// Which section a route gate opens: its keys and signed-out message.
enum _GateKind {
  overview,
  tasks,
  habits,
  mindMaps,
  focus,
  prayer,
  adhkar,
  qiyam,
}

/// Resolves the non-secret account identity before creating the Tasks graph.
/// A signed-out session stays at a localized boundary and cannot resolve an
/// account-scoped repository stream.
class _TasksRouteGate extends StatefulWidget {
  const _TasksRouteGate({
    required this.cloudSession,
    required this.tasksBuilder,
    required this.kind,
    this.intent,
    this.mapRequest,
    this.projectRequest,
  });

  final CloudSessionPort cloudSession;
  final AuthenticatedTasksBuilder tasksBuilder;
  final _GateKind kind;
  final OwnerEntryIntent? intent;
  final OpenLatestMapRequest? mapRequest;
  final OpenProjectRequest? projectRequest;

  @override
  State<_TasksRouteGate> createState() => _TasksRouteGateState();
}

class _TasksRouteGateState extends State<_TasksRouteGate> {
  StreamSubscription<CloudSessionSnapshot>? _subscription;
  CloudSessionStatus _status = CloudSessionStatus.unknown;
  String? _accountId;
  int _sessionRevision = 0;
  bool _lookupFailed = false;

  @override
  void initState() {
    super.initState();
    _subscription = widget.cloudSession.observeSession().listen(
      _applySnapshot,
      onError: (_, _) => _applySignedOut(),
    );
    unawaited(_resolveInitialSession());
  }

  Future<void> _resolveInitialSession() async {
    final revision = _sessionRevision;
    AppResult<CloudSyncContext> result;
    try {
      result = await widget.cloudSession.obtainSyncContext().timeout(
        const Duration(seconds: 10),
      );
    } catch (_) {
      if (!mounted || revision != _sessionRevision) return;
      setState(() {
        _lookupFailed = true;
        _accountId = null;
      });
      return;
    }
    if (!mounted || revision != _sessionRevision) {
      return;
    }
    final accountId = result.valueOrNull?.accountId;
    if (accountId == null || accountId.isEmpty) {
      _applySignedOut();
      return;
    }
    setState(() {
      _lookupFailed = false;
      _status = CloudSessionStatus.signedIn;
      _accountId = accountId;
    });
  }

  void _applySnapshot(CloudSessionSnapshot snapshot) {
    if (!mounted) {
      return;
    }
    _sessionRevision++;
    _lookupFailed = false;
    final accountId = snapshot.accountId;
    if (snapshot.status != CloudSessionStatus.signedIn ||
        accountId == null ||
        accountId.isEmpty) {
      if (snapshot.status == CloudSessionStatus.unknown) {
        setState(() {
          _status = CloudSessionStatus.unknown;
          _accountId = null;
        });
        // An initial unknown event can invalidate the first session lookup.
        // Resolve again so a signed-out user does not remain on the spinner.
        unawaited(_resolveInitialSession());
      } else {
        _applySignedOut();
      }
      return;
    }
    setState(() {
      _status = CloudSessionStatus.signedIn;
      _accountId = accountId;
    });
  }

  void _applySignedOut() {
    if (!mounted) {
      return;
    }
    setState(() {
      _lookupFailed = false;
      _status = CloudSessionStatus.signedOut;
      _accountId = null;
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accountId = _accountId;
    final copy = FoundationLocalizations.of(context);
    if (_lookupFailed) {
      return AppFrameMessage(
        title: copy.foundationRouteUnavailable,
        actionLabel: copy.retry,
        onAction: () => unawaited(_resolveInitialSession()),
      );
    }
    if (_status == CloudSessionStatus.signedIn && accountId != null) {
      return OwnerEntryIntentScope(
        intent: widget.intent,
        mapRequest: widget.mapRequest,
        projectRequest: widget.projectRequest,
        child: widget.tasksBuilder(context, accountId),
      );
    }
    if (_status == CloudSessionStatus.signedOut) {
      return AppFrameMessage(
        key: switch (widget.kind) {
          _GateKind.overview => kOverviewRouteSignedOutKey,
          _GateKind.tasks => kTasksRouteSignedOutKey,
          _GateKind.habits => kHabitsRouteSignedOutKey,
          _GateKind.mindMaps => kMindMapsRouteSignedOutKey,
          _GateKind.focus => kFocusRouteSignedOutKey,
          _GateKind.prayer => kPrayerRouteSignedOutKey,
          _GateKind.adhkar => kAdhkarRouteSignedOutKey,
          _GateKind.qiyam => kQiyamRouteSignedOutKey,
        },
        title: switch (widget.kind) {
          _GateKind.overview => copy.tasksSignInRequired,
          _GateKind.tasks => copy.tasksSignInRequired,
          _GateKind.habits => copy.habitsSignInRequired,
          _GateKind.mindMaps => copy.mindMapsSignInRequired,
          _GateKind.focus => copy.tasksSignInRequired,
          _GateKind.prayer => copy.prayerSignInRequired,
          _GateKind.adhkar => copy.adhkarSignInRequired,
          _GateKind.qiyam => copy.qiyamSignInRequired,
        },
      );
    }
    return AppFrameChecking(
      key: switch (widget.kind) {
        _GateKind.overview => kOverviewRouteLoadingKey,
        _GateKind.tasks => kTasksRouteLoadingKey,
        _GateKind.habits => kHabitsRouteLoadingKey,
        _GateKind.mindMaps => kMindMapsRouteLoadingKey,
        _GateKind.focus => kFocusRouteLoadingKey,
        _GateKind.prayer => kPrayerRouteLoadingKey,
        _GateKind.adhkar => kAdhkarRouteLoadingKey,
        _GateKind.qiyam => kQiyamRouteLoadingKey,
      },
      label: copy.frameChecking,
    );
  }
}
