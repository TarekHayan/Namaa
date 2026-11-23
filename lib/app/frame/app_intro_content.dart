/// What each world says in its intros, in one table: the welcome shown when
/// a world is entered and the card shown when one of its tabs is opened.
///
/// A world with no entry here shows nothing. Adding a world's intros means
/// adding one [AppWorldIntro] to [AppIntroContent.worlds] (and drawing its
/// character in `AppCharacterDrawing`); the host and the pop-up do not
/// change.
library;

import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import '../routing/app_routes.dart';
import '../theme/app_icons.dart';
import '../theme/app_world.dart';
import '../widgets/app_character.dart';
import '../widgets/app_intro_dialog.dart';
import 'app_frame_destinations.dart';

/// One world's intros.
@immutable
final class AppWorldIntro {
  const AppWorldIntro({
    required this.world,
    required this.badge,
    required this.welcome,
    required this.cards,
  });

  final AppWorld world;

  /// The character's name badge («بُرعُم · مرشدك في «إنجاز»»).
  final String Function(FoundationLocalizations) badge;

  /// The pages of the welcome shown when the world is entered.
  final List<AppIntroPage> Function(
    FoundationLocalizations l,
    AppFrameWorld frame,
  )
  welcome;

  /// The card of each tab that has one, by the tab's route. A tab that is
  /// not here (the overview, a tab not built yet) shows nothing.
  final Map<String, AppIntroPage Function(FoundationLocalizations l)> cards;

  /// The id of the welcome's «لا تعرض هذا مرة أخرى» flag.
  String get welcomeId => '${world.name}.welcome';

  /// The id of the flag of the card of the tab at [route].
  String cardId(String route) => '${world.name}.${route.substring(1)}';
}

abstract final class AppIntroContent {
  /// The worlds that have intros.
  static final List<AppWorldIntro> worlds = [_achieve];

  /// The intros of [world]; null when it has none.
  static AppWorldIntro? of(AppWorld world) {
    for (final intro in worlds) {
      if (intro.world == world) return intro;
    }
    return null;
  }

  /// The words of the controls of [intro].
  static AppIntroLabels labels(
    FoundationLocalizations l,
    AppWorldIntro intro,
  ) => AppIntroLabels(
    badge: intro.badge(l),
    close: l.introClose,
    skip: l.introSkip,
    next: l.introNext,
    prev: l.introPrev,
    start: l.introStart,
    gotIt: l.introGotIt,
    never: l.introNever,
    stepText: l.introStepText,
    stepLabel: l.introStepLabel,
  );

  static AppIntroPage _card(
    String title,
    String lead,
    List<(IconData, String)> points,
  ) => AppIntroPage(
    title: title,
    line: lead,
    points: [
      for (final point in points) AppIntroPoint(icon: point.$1, text: point.$2),
    ],
  );

  static final AppWorldIntro _achieve = AppWorldIntro(
    world: AppWorld.achieve,
    badge: (l) => l.introGuideBadgeAchieve,
    welcome: (l, frame) {
      // What each tab of the world is, in a sentence. A tab not built yet
      // shows «قريبًا» instead.
      final lines = <String, String Function(FoundationLocalizations)>{
        kAchieveRoute: (l) => l.introAchieveLineOverview,
        kTasksRoute: (l) => l.introAchieveLineTasks,
        kMatrixRoute: (l) => l.introAchieveLineMatrix,
        kHabitsRoute: (l) => l.introAchieveLineHabits,
        kMindMapsRoute: (l) => l.introAchieveLineMaps,
      };
      return [
        AppIntroPage(
          title: l.introAchieveWelcome1Title,
          line: l.introAchieveWelcome1Line,
          pose: AppCharacterPose.welcome,
        ),
        AppIntroPage(
          title: l.introAchieveWelcome2Title,
          line: l.introAchieveWelcome2Line,
          rows: [
            for (final tab in frame.tabs)
              AppIntroRow(
                icon: tab.icon,
                title: tab.sideBarLabel(l),
                subtitle: tab.soon ? null : lines[tab.route]?.call(l),
                soonLabel: tab.soon ? l.introSoon : null,
              ),
          ],
        ),
        AppIntroPage(
          title: l.introAchieveWelcome3Title,
          line: l.introAchieveWelcome3Line,
          pose: AppCharacterPose.think,
          tipLabel: l.introPromiseLabel,
          tip: l.introAchieveWelcome3Promise,
        ),
      ];
    },
    cards: {
      kTasksRoute: (l) => _card(l.tabTasks, l.introTasksLead, [
        (AppIcons.add, l.introTasksPoint1),
        (AppIcons.list, l.introTasksPoint2),
        (AppIcons.sparkle, l.introTasksPoint3),
      ]),
      kMatrixRoute: (l) => _card(l.tabMatrix, l.introMatrixLead, [
        (AppIcons.matrix, l.introMatrixPoint1),
        (AppIcons.dragHandle, l.introMatrixPoint2),
        (AppIcons.add, l.introMatrixPoint3),
      ]),
      kHabitsRoute: (l) => _card(l.tabHabits, l.introHabitsLead, [
        (AppIcons.calendar, l.introHabitsPoint1),
        (AppIcons.check, l.introHabitsPoint2),
        (AppIcons.streak, l.introHabitsPoint3),
      ]),
      kMindMapsRoute: (l) => _card(l.mindMapsTitle, l.introMapsLead, [
        (AppIcons.mindMaps, l.introMapsPoint1),
        (AppIcons.add, l.introMapsPoint2),
        (AppIcons.link, l.introMapsPoint3),
      ]),
    },
  );
}
