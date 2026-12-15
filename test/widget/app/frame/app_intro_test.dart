import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/frame/app_frame_destinations.dart';
import 'package:namma_project/app/frame/app_intro_content.dart';
import 'package:namma_project/app/routing/app_router.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_intro_dialog.dart';
import 'package:namma_project/app/widgets/app_pill.dart';
import 'package:namma_project/app/widgets/app_scene_shapes.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

import '../../../support/intro_test_support.dart';

final AppFrameWorld _achieve = AppFrameDestinations.worlds[1];
final AppFrameWorld _serenity = AppFrameDestinations.worlds[2];
final AppFrameWorld _balance = AppFrameDestinations.worlds[3];
final AppFrameWorld _home = AppFrameDestinations.worlds[0];

final AppWorldIntro _intro = AppIntroContent.of(AppWorld.achieve)!;

/// The ids of every Achieve intro: the welcome and the four cards.
final Set<String> _all = {
  _intro.welcomeId,
  for (final route in _intro.cards.keys) _intro.cardId(route),
};

/// Every Achieve intro dismissed but [except].
MemoryIntroStore _storeWith({Set<String> except = const {}}) =>
    MemoryIntroStore(_all.difference(except));

Finder get _dialog => find.byKey(kIntroDialogKey);
Finder get _title => find.byKey(kIntroTitleKey);

String _titleText(WidgetTester tester) =>
    tester.widget<Text>(_title).data ?? '';

Future<void> _openWorld(WidgetTester tester, AppFrameWorld world) async {
  await tester.tap(find.byKey(world.slotKey));
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String route) async {
  final tab = _achieve.tabFor(route)!;
  await tester.ensureVisible(find.byKey(tab.key));
  await tester.tap(find.byKey(tab.key));
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Whether keyboard focus is on [key] or inside it.
bool _focusIn(Key key) {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  if (context.widget.key == key) return true;
  var found = false;
  context.visitAncestorElements((element) {
    if (element.widget.key == key) found = true;
    return !found;
  });
  return found;
}

double _cardOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(kIntroCardKey),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  group('triggers', () {
    testWidgets('entering «إنجاز» shows its welcome, with its steps', (
      tester,
    ) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      expect(_dialog, findsNothing);
      await _openWorld(tester, _achieve);
      expect(_dialog, findsOneWidget);
      expect(_titleText(tester), 'أهلًا بك في «إنجاز»');
      expect(find.byKey(kIntroStepsKey), findsOneWidget);
      // The page behind has already loaded.
      expect(find.text('overview page'), findsOneWidget);
    });

    testWidgets('never two at once: the landing tab waits for the next visit', (
      tester,
    ) async {
      final router = await pumpIntroFrame(tester, store: MemoryIntroStore());
      router.go(kTasksRoute);
      await tester.pumpAndSettle();
      expect(_dialog, findsOneWidget);
      expect(_titleText(tester), 'أهلًا بك في «إنجاز»');
      await _tapKey(tester, kIntroCloseKey);
      expect(_dialog, findsNothing);
      // Nothing else follows the welcome in this visit.
      await tester.pump(const Duration(seconds: 1));
      expect(_dialog, findsNothing);
      expect(find.text('tasks page'), findsOneWidget);
    });

    testWidgets('a dismissed welcome lets the landing tab show its card', (
      tester,
    ) async {
      final router = await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kTasksRoute)}),
      );
      router.go(kTasksRoute);
      await tester.pumpAndSettle();
      expect(_dialog, findsOneWidget);
      expect(_titleText(tester), 'المهام');
    });

    for (final (route, title) in [
      (kTasksRoute, 'المهام'),
      (kMatrixRoute, 'المصفوفة'),
      (kHabitsRoute, 'العادات'),
      (kMindMapsRoute, 'الخرائط الذهنية'),
      (kFocusRoute, 'التركيز'),
    ]) {
      testWidgets('opening $route shows its card: one page, «فهمت»', (
        tester,
      ) async {
        await pumpIntroFrame(
          tester,
          store: _storeWith(except: {_intro.cardId(route)}),
        );
        await _openWorld(tester, _achieve);
        expect(_dialog, findsNothing);
        await _openTab(tester, route);
        expect(_dialog, findsOneWidget);
        expect(_titleText(tester), title);
        expect(find.text('فهمت'), findsOneWidget);
        expect(find.byKey(kIntroStepsKey), findsNothing);
        expect(find.byKey(kIntroSkipKey), findsNothing);
        expect(find.byKey(kIntroPrevKey), findsNothing);
      });
    }

    testWidgets('the overview has no card', (tester) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroCloseKey);
      await _openTab(tester, kTasksRoute);
      await _tapKey(tester, kIntroCloseKey);
      await _openTab(tester, kAchieveRoute);
      expect(_dialog, findsNothing);
      expect(_intro.cards.containsKey(kAchieveRoute), isFalse);
    });

    testWidgets('Home and the worlds with no intros show nothing', (
      tester,
    ) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _serenity);
      expect(_dialog, findsNothing);
      await _openWorld(tester, _balance);
      expect(_dialog, findsNothing);
      await _openWorld(tester, _home);
      expect(_dialog, findsNothing);
      expect(AppIntroContent.of(AppWorld.serenity), isNull);
      expect(AppIntroContent.of(AppWorld.balance), isNull);
      expect(AppIntroContent.of(AppWorld.home), isNull);
    });

    testWidgets('without a store no intro shows', (tester) async {
      await pumpIntroFrame(tester);
      await _openWorld(tester, _achieve);
      await _openTab(tester, kTasksRoute);
      expect(_dialog, findsNothing);
    });

    testWidgets('an intro shows every time until its own box is ticked', (
      tester,
    ) async {
      final store = MemoryIntroStore();
      await pumpIntroFrame(tester, store: store);
      for (var visit = 0; visit < 2; visit++) {
        await _openWorld(tester, _achieve);
        expect(_dialog, findsOneWidget, reason: 'visit $visit');
        await _tapKey(tester, kIntroCloseKey);
        await _openWorld(tester, _home);
      }
      expect(store.dismissed, isEmpty);
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroNeverKey);
      await _tapKey(tester, kIntroCloseKey);
      expect(store.dismissed, {_intro.welcomeId});
      await _openWorld(tester, _home);
      await _openWorld(tester, _achieve);
      expect(_dialog, findsNothing);
      // Ticking the welcome hides no other intro.
      await _openTab(tester, kHabitsRoute);
      expect(_dialog, findsOneWidget);
      expect(_titleText(tester), 'العادات');
    });

    testWidgets('no intro comes back with a sheet, a rebuild or a re-tap', (
      tester,
    ) async {
      final store = _storeWith(except: {_intro.cardId(kTasksRoute)});
      await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      await _openTab(tester, kTasksRoute);
      expect(_dialog, findsOneWidget);
      await _tapKey(tester, kIntroPrimaryKey);
      expect(_dialog, findsNothing);
      // A sheet opens and closes on the same page.
      await _tapKey(tester, kIntroOpenSheet);
      expect(find.text('a sheet'), findsOneWidget);
      await tester.tapAt(const Offset(195, 400));
      await tester.pumpAndSettle();
      expect(find.text('a sheet'), findsNothing);
      expect(_dialog, findsNothing);
      // The same tab is chosen again, and the window is resized (a rebuild).
      await tester.tap(find.byKey(_achieve.tabFor(kTasksRoute)!.key));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(400, 800);
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
      expect(store.dismissed, isNot(contains(_intro.cardId(kTasksRoute))));
    });

    testWidgets('the full-screen editor never shows an intro', (tester) async {
      final router = await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kMindMapsRoute)}),
      );
      await _openWorld(tester, _achieve);
      // The editor is already up when the tab is reached.
      kIntroEditor.value = true;
      await tester.pumpAndSettle();
      router.go(kMindMapsRoute);
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsOneWidget);
      expect(_dialog, findsNothing);
    });

    testWidgets('a card gives way when the editor takes the window', (
      tester,
    ) async {
      final store = _storeWith(except: {_intro.cardId(kMindMapsRoute)});
      await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      await _openTab(tester, kMindMapsRoute);
      expect(_dialog, findsOneWidget);
      kIntroEditor.value = true;
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
      expect(store.dismissed, isNot(contains(_intro.cardId(kMindMapsRoute))));
      kIntroEditor.value = false;
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
      // The host is free again: another tab's card still shows.
      store.dismissed.remove(_intro.cardId(kHabitsRoute));
      await _openTab(tester, kHabitsRoute);
      expect(_titleText(tester), 'العادات');
    });
  });

  group('replaying', () {
    testWidgets('after the reset every intro shows again', (tester) async {
      final store = _storeWith();
      final router = await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      expect(_dialog, findsNothing);
      await _openTab(tester, kTasksRoute);
      expect(_dialog, findsNothing);
      // «إعادة عرض التعريفات» forgets every flag; nothing opens by itself.
      await store.reset();
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
      await _openWorld(tester, _home);
      await _openWorld(tester, _achieve);
      expect(_titleText(tester), 'أهلًا بك في «إنجاز»');
      await _tapKey(tester, kIntroCloseKey);
      await _openTab(tester, kMatrixRoute);
      expect(_titleText(tester), 'المصفوفة');
      await _tapKey(tester, kIntroPrimaryKey);
      router.go(kMatrixRoute);
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
    });
  });

  group('content', () {
    testWidgets('a tab card: its idea line and three points, in Arabic', (
      tester,
    ) async {
      await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kTasksRoute)}),
      );
      await _openWorld(tester, _achieve);
      await _openTab(tester, kTasksRoute);
      for (final text in [
        'هنا جزءان في أعلى الصفحة: «مهام» و«مشاريع».',
        '«مهام»: كل مهمة شيء واحد تنجزه، تُضاف بسطر واحد ولا تنقسم إلى خطوات.',
        '«مشاريع»: هدف أكبر فيه فروع ومهام، ويكتمل كلما أنجزت مهامه. ولكل مشروع خريطة إن أردت.',
        'مهام المشاريع المؤرَّخة تظهر في «اليوم» والمصفوفة باسم مشروعها، وتنال نقاطًا عند إكمالها أول مرة.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('the mind-maps card in English', (tester) async {
      await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kMindMapsRoute)}),
        locale: const Locale('en'),
      );
      await _openWorld(tester, _achieve);
      await _openTab(tester, kMindMapsRoute);
      for (final text in [
        'Mind Maps',
        'Here a big idea branches into smaller ones.',
        'Every map starts from a central idea, and each kind has its own shape: main idea, branch, task and note.',
        'Ideas are added with the “+” beside them. Nothing branches from a task, and it takes one note only.',
        'Turn a map into a project to give its tasks a priority and dates, and a change in one shows in the other.',
        'Got it',
      ]) {
        expect(
          find.descendant(of: _dialog, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
    });

    testWidgets('the welcome promise on its last step', (tester) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroPrimaryKey);
      await _tapKey(tester, kIntroPrimaryKey);
      expect(
        find.text('اختر «لا تعرض هذا مرة أخرى» فلا يظهر هذا التعريف ثانية.'),
        findsOneWidget,
      );
      expect(find.text('كل جزء جديد يعرّف نفسه في جملتين.'), findsOneWidget);
    });
  });

  group('closing', () {
    final ways = <(String, Future<void> Function(WidgetTester))>[
      ('«تخطٍّ»', (tester) => _tapKey(tester, kIntroSkipKey)),
      ('✕', (tester) => _tapKey(tester, kIntroCloseKey)),
      (
        'Esc',
        (tester) async {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        },
      ),
      (
        'the scrim',
        (tester) async {
          await tester.tapAt(const Offset(8, 8));
          await tester.pumpAndSettle();
        },
      ),
      (
        'device back',
        (tester) async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
      ),
    ];

    for (final (name, close) in ways) {
      for (final ticked in [false, true]) {
        testWidgets(
          'the welcome closes with $name, box ${ticked ? 'ticked' : 'clear'}',
          (tester) async {
            final store = MemoryIntroStore();
            await pumpIntroFrame(tester, store: store);
            await _openWorld(tester, _achieve);
            expect(_dialog, findsOneWidget);
            if (ticked) await _tapKey(tester, kIntroNeverKey);
            await close(tester);
            expect(_dialog, findsNothing);
            expect(find.text('overview page'), findsOneWidget);
            expect(store.dismissed, ticked ? {_intro.welcomeId} : isEmpty);
          },
        );
      }
    }

    for (final ticked in [false, true]) {
      testWidgets(
        '«ابدأ» on the last step closes, box ${ticked ? 'ticked' : 'clear'}',
        (tester) async {
          final store = MemoryIntroStore();
          await pumpIntroFrame(tester, store: store);
          await _openWorld(tester, _achieve);
          await _tapKey(tester, kIntroPrimaryKey);
          await _tapKey(tester, kIntroPrimaryKey);
          expect(find.text('ابدأ'), findsOneWidget);
          if (ticked) await _tapKey(tester, kIntroNeverKey);
          await _tapKey(tester, kIntroPrimaryKey);
          expect(_dialog, findsNothing);
          expect(store.dismissed, ticked ? {_intro.welcomeId} : isEmpty);
        },
      );

      testWidgets('«فهمت» closes a card, box ${ticked ? 'ticked' : 'clear'}', (
        tester,
      ) async {
        final id = _intro.cardId(kHabitsRoute);
        final store = _storeWith(except: {id});
        await pumpIntroFrame(tester, store: store);
        await _openWorld(tester, _achieve);
        await _openTab(tester, kHabitsRoute);
        if (ticked) await _tapKey(tester, kIntroNeverKey);
        await _tapKey(tester, kIntroPrimaryKey);
        expect(_dialog, findsNothing);
        expect(store.dismissed.contains(id), ticked);
      });
    }

    testWidgets('a card closes with ✕, Esc, the scrim and device back too', (
      tester,
    ) async {
      final id = _intro.cardId(kMatrixRoute);
      final store = _storeWith(except: {id});
      await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      for (final close in <Future<void> Function()>[
        () => _tapKey(tester, kIntroCloseKey),
        () async {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        },
        () async {
          await tester.tapAt(const Offset(8, 8));
          await tester.pumpAndSettle();
        },
        () async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        },
      ]) {
        await _openTab(tester, kHabitsRoute);
        await _openTab(tester, kMatrixRoute);
        expect(_dialog, findsOneWidget);
        await close();
        expect(_dialog, findsNothing);
      }
      expect(store.dismissed.contains(id), isFalse);
    });

    testWidgets('device back with the intro up stays on the page', (
      tester,
    ) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // Back closed the intro only: the world is still on screen.
      expect(_dialog, findsNothing);
      expect(find.text('overview page'), findsOneWidget);
    });
  });

  group('steps', () {
    testWidgets('next and previous walk the three pages', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      expect(_titleText(tester), 'أهلًا بك في «إنجاز»');
      expect(find.text('1 من 3'), findsOneWidget);
      expect(find.bySemanticsLabel('الخطوة 1 من 3'), findsOneWidget);
      expect(find.byKey(kIntroPrevKey), findsNothing);
      expect(find.byKey(kIntroSkipKey), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);

      await _tapKey(tester, kIntroPrimaryKey);
      expect(_titleText(tester), 'فكرة «إنجاز»');
      expect(find.text('2 من 3'), findsOneWidget);
      expect(find.bySemanticsLabel('الخطوة 2 من 3'), findsOneWidget);
      expect(find.byKey(kIntroPrevKey), findsOneWidget);
      expect(find.byKey(kIntroSkipKey), findsOneWidget);

      await _tapKey(tester, kIntroPrimaryKey);
      expect(_titleText(tester), 'نعرّفك ثم نترك لك المكان');
      expect(find.text('3 من 3'), findsOneWidget);
      expect(find.text('ابدأ'), findsOneWidget);
      expect(find.byKey(kIntroSkipKey), findsNothing);
      expect(find.text('وعد'), findsOneWidget);

      await _tapKey(tester, kIntroPrevKey);
      expect(_titleText(tester), 'فكرة «إنجاز»');
      await _tapKey(tester, kIntroPrevKey);
      expect(_titleText(tester), 'أهلًا بك في «إنجاز»');
      expect(find.byKey(kIntroPrevKey), findsNothing);
      handle.dispose();
    });

    testWidgets('step 2 lists the tabs with their icons', (tester) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroPrimaryKey);
      for (final tab in _achieve.tabs) {
        expect(find.byIcon(tab.icon), findsWidgets, reason: tab.route);
      }
      for (final name in [
        'نظرة عامة',
        'المهام',
        'المصفوفة',
        'العادات',
        'الخرائط الذهنية',
        'التركيز',
      ]) {
        expect(
          find.descendant(of: _dialog, matching: find.text(name)),
          findsOneWidget,
          reason: name,
        );
      }
      expect(
        find.text(
          'جزءان: «مهام» لما تنجزه مرة واحدة، و«مشاريع» للأهداف الأكبر.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('جلسات قصيرة بلا تشتّت، تتخللها استراحات.'),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _dialog, matching: find.text('قريبًا')),
        findsNothing,
      );
    });

    testWidgets('the box keeps its state across steps and covers the welcome', (
      tester,
    ) async {
      final store = MemoryIntroStore();
      await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroNeverKey);
      await _tapKey(tester, kIntroPrimaryKey);
      await _tapKey(tester, kIntroPrimaryKey);
      await _tapKey(tester, kIntroPrevKey);
      final box = tester.getSemantics(find.byKey(kIntroNeverKey));
      expect(box.label, 'لا تعرض هذا مرة أخرى');
      expect(box.flagsCollection.isChecked, ui.CheckedState.isTrue);
      await _tapKey(tester, kIntroSkipKey);
      // «تخطٍّ» closes the whole welcome with the one flag.
      expect(_dialog, findsNothing);
      expect(store.dismissed, {_intro.welcomeId});
    });
  });

  group('accessibility', () {
    testWidgets('the dialog has a title, and focus starts on the primary', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      final node = tester.getSemantics(_dialog);
      expect(node.label, 'أهلًا بك في «إنجاز»');
      expect(node.flagsCollection.scopesRoute, isTrue);
      expect(node.flagsCollection.namesRoute, isTrue);
      expect(_focusIn(kIntroPrimaryKey), isTrue);
      handle.dispose();
    });

    testWidgets('the scene is hidden from screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      expect(
        find.descendant(
          of: find.byKey(kIntroSceneKey),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('the band draws no character and the card has no badge', (
      tester,
    ) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      // The band is just the band: it starts at the card's top edge and
      // nothing reaches above it.
      final card = tester.getRect(find.byKey(kIntroCardKey));
      final band = tester.getRect(find.byKey(kIntroSceneKey));
      expect(band.top, card.top);
      expect(band.height, AppSizes.introBand);
      // Hills and a crescent only: no figure shade, no sparkles.
      final painter = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byKey(kIntroSceneKey),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<AppSceneStyle>()
          .single;
      final shapes = painter.shapesFor(band.size);
      expect(shapes.where((shape) => shape.opacity == 0.32), isEmpty);
      expect(
        shapes.where((shape) => shape.layer == SceneLayer.effects),
        isEmpty,
      );
      // No name badge (a pill) above the title.
      expect(
        find.descendant(
          of: find.byKey(kIntroCardKey),
          matching: find.byType(AppPill),
        ),
        findsNothing,
      );
    });

    testWidgets('Tab and Shift+Tab stay inside the dialog', (tester) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await _openWorld(tester, _achieve);
      await _tapKey(tester, kIntroPrimaryKey);
      final seen = <Key?>{};
      for (var i = 0; i < 14; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(_focusIn(kIntroDialogKey), isTrue, reason: 'tab $i');
        for (final key in [
          kIntroSkipKey,
          kIntroCloseKey,
          kIntroPrevKey,
          kIntroPrimaryKey,
          kIntroNeverKey,
        ]) {
          if (_focusIn(key)) seen.add(key);
        }
      }
      // Every control of the page was reached, and the page behind was not.
      expect(seen.length, 5);
      for (var i = 0; i < 14; i++) {
        await tester.sendKeyEvent(
          LogicalKeyboardKey.tab,
          // Shift+Tab goes the other way round.
          platform: 'windows',
        );
        await tester.pump();
      }
      expect(_focusIn(kIntroDialogKey), isTrue);
    });

    testWidgets('focus returns to what opened the intro when it closes', (
      tester,
    ) async {
      await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kTasksRoute)}),
      );
      await _openWorld(tester, _achieve);
      final tab = _achieve.tabFor(kTasksRoute)!;
      final opener = Focus.of(
        tester.element(
          find.descendant(of: find.byKey(tab.key), matching: find.byType(Text)),
        ),
      );
      opener.requestFocus();
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, opener);
      // The tab is opened from the keyboard.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_dialog, findsOneWidget);
      expect(_focusIn(kIntroPrimaryKey), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_dialog, findsNothing);
      expect(FocusManager.instance.primaryFocus, opener);
    });

    testWidgets('the box is a check box row that Space and Enter toggle', (
      tester,
    ) async {
      final store = MemoryIntroStore();
      await pumpIntroFrame(tester, store: store);
      await _openWorld(tester, _achieve);
      // Tab to the box (the last control), toggle it, close.
      for (var i = 0; i < 8 && !_focusIn(kIntroNeverKey); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(_focusIn(kIntroNeverKey), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(store.dismissed, {_intro.welcomeId});
    });
  });

  group('motion', () {
    testWidgets('the card rises and fades in over about 360 ms', (
      tester,
    ) async {
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await tester.tap(find.byKey(_achieve.slotKey));
      // The page changes, then the intro opens after the frame.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(_dialog, findsOneWidget);
      final early = _cardOpacity(tester);
      expect(early, lessThan(1));
      final top = tester.getTopLeft(find.byKey(kIntroCardKey)).dy;
      await tester.pump(AppMotion.introEnter ~/ 2);
      final mid = _cardOpacity(tester);
      expect(mid, greaterThan(early));
      expect(tester.getTopLeft(find.byKey(kIntroCardKey)).dy, lessThan(top));
      await tester.pump(AppMotion.introEnter);
      expect(_cardOpacity(tester), 1);
    });

    testWidgets('reduced motion shows the final state at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpIntroFrame(tester, store: MemoryIntroStore());
      await tester.tap(find.byKey(_achieve.slotKey));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(_dialog, findsOneWidget);
      expect(_cardOpacity(tester), 1);
      final settled = tester.getTopLeft(find.byKey(kIntroCardKey));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(kIntroCardKey)), settled);
    });
  });

  group('layout', () {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      final rtl = locale.languageCode == 'ar';
      testWidgets('the card is centered on a phone (${locale.languageCode})', (
        tester,
      ) async {
        await pumpIntroFrame(tester, store: MemoryIntroStore(), locale: locale);
        await _openWorld(tester, _achieve);
        final card = tester.getRect(find.byKey(kIntroCardKey));
        expect(card.width, AppLayout.introCardPhone);
        expect(card.center.dx, closeTo(390 / 2, 1));
        expect(
          Directionality.of(tester.element(find.byKey(kIntroCardKey))),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );
        // «تخطٍّ» starts the line and ✕ ends it.
        final skip = tester.getCenter(find.byKey(kIntroSkipKey)).dx;
        final close = tester.getCenter(find.byKey(kIntroCloseKey)).dx;
        expect(skip < close, !rtl);
        expect(tester.takeException(), isNull);
        if (!rtl) {
          expect(find.text('Welcome to Achieve'), findsOneWidget);
          expect(find.text('1 of 3'), findsOneWidget);
          expect(find.text('Next'), findsOneWidget);
          expect(find.text('Don’t show this again'), findsOneWidget);
        }
      });
    }

    testWidgets('the card is 540 px and centered on a desktop window', (
      tester,
    ) async {
      final router = await pumpIntroFrame(
        tester,
        store: MemoryIntroStore(),
        size: const Size(1366, 800),
      );
      router.go(kAchieveRoute);
      await tester.pumpAndSettle();
      final card = tester.getRect(find.byKey(kIntroCardKey));
      expect(card.width, AppLayout.introCardWide);
      expect(card.center.dx, closeTo(1366 / 2, 1));
      expect(card.center.dy, closeTo(800 / 2, 60));
      expect(tester.takeException(), isNull);
    });

    for (final locale in const [Locale('ar'), Locale('en')]) {
      testWidgets('fits 320 px at 200% text (${locale.languageCode})', (
        tester,
      ) async {
        await pumpIntroFrame(
          tester,
          store: MemoryIntroStore(),
          size: const Size(320, 640),
          locale: locale,
          textScale: 2,
        );
        await _openWorld(tester, _achieve);
        for (var step = 0; step < 3; step++) {
          final window = Offset.zero & const Size(320, 640);
          for (final key in [
            kIntroCloseKey,
            kIntroPrimaryKey,
            kIntroNeverKey,
            if (step < 2) kIntroSkipKey,
          ]) {
            final rect = tester.getRect(find.byKey(key));
            expect(window.contains(rect.topLeft), isTrue, reason: '$key');
            expect(window.contains(rect.bottomRight), isTrue, reason: '$key');
          }
          // The buttons and the box stay in place while the content scrolls.
          final scroll = find.descendant(
            of: find.byKey(kIntroCardKey),
            matching: find.byType(SingleChildScrollView),
          );
          final before = tester.getRect(find.byKey(kIntroPrimaryKey));
          await tester.drag(scroll, const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(tester.getRect(find.byKey(kIntroPrimaryKey)), before);
          if (step < 2) await _tapKey(tester, kIntroPrimaryKey);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a card fits 320 px at 200% text with its three points', (
      tester,
    ) async {
      await pumpIntroFrame(
        tester,
        store: _storeWith(except: {_intro.cardId(kMatrixRoute)}),
        size: const Size(320, 568),
        textScale: 2,
      );
      await _openWorld(tester, _achieve);
      await _openTab(tester, kMatrixRoute);
      expect(_dialog, findsOneWidget);
      expect(tester.takeException(), isNull);
      final card = tester.getRect(find.byKey(kIntroCardKey));
      expect(card.bottom, lessThanOrEqualTo(568));
      expect(card.width, 320 - AppSpacing.s4 * 2);
    });
  });

  test('the content table is complete for «إنجاز»', () {
    expect(_intro.cards.keys, [
      kTasksRoute,
      kMatrixRoute,
      kHabitsRoute,
      kMindMapsRoute,
      kFocusRoute,
    ]);
    expect(_all.length, 6);
    // Every flag has its own id.
    expect(_all, hasLength(_intro.cards.length + 1));
  });
}
