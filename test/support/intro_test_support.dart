import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/frame/app_intro_content.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';

/// An intro store kept in memory, for tests of the intros and of anything
/// that has to see an intro show.
final class MemoryIntroStore implements IntroStorePort {
  MemoryIntroStore([Iterable<String> dismissed = const []])
    : dismissed = {...dismissed};

  final Set<String> dismissed;
  int resets = 0;

  @override
  Future<bool> isDismissed(String id) async => dismissed.contains(id);

  @override
  Future<void> dismiss(Iterable<String> ids) async => dismissed.addAll(ids);

  @override
  Future<void> reset() async {
    resets++;
    dismissed.clear();
  }
}

/// Every intro id in the content table: each world's welcome and each of its
/// tab cards.
Iterable<String> allIntroIds() => [
  for (final intro in AppIntroContent.worlds) ...[
    intro.welcomeId,
    for (final route in intro.cards.keys) intro.cardId(route),
  ],
];

/// Marks every intro as dismissed in [store], so a test that drives the real
/// app through the worlds is not stopped by an intro it is not about.
Future<void> dismissAllIntros(IntroStorePort store) =>
    store.dismiss(allIntroIds());

const Key kIntroHomePage = Key('intro_home_page');
const Key kIntroOpenSheet = Key('intro_open_sheet');

/// Whether the pages of the test frame show the full-screen editor (they ask
/// for the whole window, as the map editor does). Tests set it; reset it with
/// `kIntroEditor.value = false` in a tear-down.
final ValueNotifier<bool> kIntroEditor = ValueNotifier<bool>(false);

/// A page body that can ask for the full window and open a sheet, to prove
/// neither brings an intro back.
class IntroTestPage extends StatelessWidget {
  const IntroTestPage({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label),
      TextButton(
        key: kIntroOpenSheet,
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          builder: (_) => const SizedBox(height: 120, child: Text('a sheet')),
        ),
        child: const Text('open sheet'),
      ),
      ValueListenableBuilder<bool>(
        valueListenable: kIntroEditor,
        builder: (context, open, _) => open
            ? const AppFullScreen(child: Text('editor'))
            : const SizedBox(),
      ),
    ],
  );
}

/// The Achieve tab at [route] in the frame (Home and the others are plain).
AppFrameWorld get kAchieveFrame => AppFrameDestinations.worlds[1];

/// Pumps the app frame with [store] as its intro store (null: no intros) and
/// returns the router. Every Achieve tab is a plain test page.
Future<FoundationAppRouter> pumpIntroFrame(
  WidgetTester tester, {
  IntroStorePort? store,
  Size size = const Size(390, 844),
  Locale locale = const Locale('ar'),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  kIntroEditor.value = false;
  final router = FoundationAppRouter(
    overviewSession: const TasksPreviewSession(),
    overviewBuilder: (_, _) => const IntroTestPage(label: 'overview page'),
    cloudSession: const TasksPreviewSession(),
    tasksBuilder: (_, _) => const IntroTestPage(label: 'tasks page'),
    habitsSession: const TasksPreviewSession(),
    habitsBuilder: (_, _) => const IntroTestPage(label: 'habits page'),
    mindMapsSession: const TasksPreviewSession(),
    mindMapsBuilder: (_, _) => const IntroTestPage(label: 'maps page'),
    rootBuilder: (_) => const Scaffold(
      key: kIntroHomePage,
      body: IntroTestPage(label: 'home page'),
    ),
    frame: AppFrameServices(introStore: store),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: locale,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      theme: AppTheme.namaa,
      routerConfig: router.router,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
