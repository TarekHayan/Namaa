import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_svg_path.dart';
import 'package:namma_project/app/widgets/app_world_atmosphere.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

import '../../../support/shared_widget_harness.dart';

AppAtmospherePainter _painterOf(WidgetTester tester) {
  final paints = tester
      .widgetList<CustomPaint>(
        find.descendant(
          of: find.byType(AppWorldAtmosphere),
          matching: find.byType(CustomPaint),
        ),
      )
      .map((paint) => paint.painter)
      .whereType<AppAtmospherePainter>();
  return paints.single;
}

void main() {
  group('AppWorldAtmosphere', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('draws in the world colors, hidden from screen readers '
          '($name)', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpShared(
          tester,
          const AppWorldTheme(
            world: AppWorld.achieve,
            child: SizedBox(
              width: 380,
              height: 300,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AppWorldAtmosphere(fade: 200, scene: true),
                  ),
                ],
              ),
            ),
          ),
          direction: direction,
        );
        final painter = _painterOf(tester);
        expect(painter.colors.world, AppWorld.achieve);
        expect(painter.fade, 200);
        expect(painter.glow, isTrue);
        expect(painter.mirror, direction == TextDirection.rtl);
        // Decorative: nothing of it reaches the semantics tree.
        final excluded = tester.widget<ExcludeSemantics>(
          find
              .descendant(
                of: find.byType(AppWorldAtmosphere),
                matching: find.byType(ExcludeSemantics),
              )
              .first,
        );
        expect(excluded.excluding, isTrue);
        expect(tester.takeException(), isNull);
        handle.dispose();
      });
    }

    testWidgets('never takes pointers', (tester) async {
      var taps = 0;
      await pumpShared(
        tester,
        SizedBox(
          width: 300,
          height: 200,
          child: Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox.expand(key: Key('under')),
              ),
              const Positioned.fill(
                child: AppWorldAtmosphere(fade: 150, scene: true),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('under')));
      expect(taps, 1);
    });

    testWidgets('the world can be named, and the pattern is drawn', (
      tester,
    ) async {
      await pumpShared(
        tester,
        const SizedBox(
          width: 400,
          height: 300,
          child: AppWorldAtmosphere(world: AppWorld.serenity, fade: 240),
        ),
      );
      final painter = _painterOf(tester);
      expect(painter.colors.world, AppWorld.serenity);
      expect(painter.atmosphereSymbols, hasLength(4));
      // A repaint is requested only when something it draws changes.
      expect(painter.shouldRepaint(painter), isFalse);
      expect(
        painter.shouldRepaint(
          AppAtmospherePainter(
            colors: AppColors.forWorld(AppWorld.balance),
            fade: 240,
            glow: true,
            mirror: false,
          ),
        ),
        isTrue,
      );
    });

    testWidgets('paints without errors for every world, size and direction', (
      tester,
    ) async {
      for (final world in AppWorld.values) {
        for (final width in [320.0, 600.0, 1000.0]) {
          for (final direction in TextDirection.values) {
            await pumpShared(
              tester,
              SizedBox(
                width: width,
                height: 360,
                child: AppWorldAtmosphere(world: world, fade: 260, scene: true),
              ),
              direction: direction,
              size: Size(width, 400),
            );
            expect(tester.takeException(), isNull, reason: '$world $width');
          }
        }
      }
    });
  });

  group('AppSvgPath', () {
    test('reads absolute and relative commands and implicit repeats', () {
      final path = AppSvgPath.parse('M10 10 L20 10 30 20 h-10 v5 z');
      final box = path.getBounds();
      expect(box.left, 10);
      expect(box.right, 30);
      expect(box.top, 10);
      expect(box.bottom, 25);
    });

    test('reads arcs the way SVG does (a half circle over a chord)', () {
      final path = AppSvgPath.parse('M0 10a10 10 0 0 1 20 0');
      final box = path.getBounds();
      expect(box.top, closeTo(0, 0.01));
      expect(box.left, closeTo(0, 0.01));
      expect(box.right, closeTo(20, 0.01));
    });

    test('reads curves and the smooth command, and caches by text', () {
      final path = AppSvgPath.parse(
        'M0 0C10 0 10 10 20 10S30 20 40 20Q50 20 60 0',
      );
      expect(path.getBounds().right, closeTo(60, 0.01));
      expect(
        identical(
          path,
          AppSvgPath.parse('M0 0C10 0 10 10 20 10S30 20 40 20Q50 20 60 0'),
        ),
        isTrue,
      );
    });
  });

  group('AppWorldScene', () {
    Widget scene(
      AppSceneMoment moment, {
      AppSceneMotion motion = AppSceneMotion.none,
      String? announcement,
      int done = 3,
    }) => SizedBox(
      width: 320,
      height: 200,
      child: AppWorldScene(
        world: AppWorld.achieve,
        moment: moment,
        done: done,
        motion: motion,
        announcement: announcement,
      ),
    );

    AppSceneStyle painterOf(WidgetTester tester) => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(AppWorldScene),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<AppSceneStyle>()
        .single;

    testWidgets('paints every moment of every world without errors', (
      tester,
    ) async {
      for (final world in AppWorld.values) {
        for (final moment in AppSceneMoment.values) {
          for (final direction in TextDirection.values) {
            await pumpShared(
              tester,
              SizedBox(
                width: 320,
                height: 200,
                child: AppWorldScene(world: world, moment: moment),
              ),
              direction: direction,
            );
            expect(
              tester.takeException(),
              isNull,
              reason: '$world $moment $direction',
            );
          }
        }
      }
    });

    testWidgets('is hidden from screen readers and mirrors in RTL', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpShared(
        tester,
        scene(AppSceneMoment.cover),
        direction: TextDirection.rtl,
      );
      expect(painterOf(tester).mirror, isTrue);
      expect(
        find.descendant(
          of: find.byType(AppWorldScene),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      await pumpShared(tester, scene(AppSceneMoment.cover));
      expect(painterOf(tester).mirror, isFalse);
      handle.dispose();
    });

    testWidgets('the flag follows how many steps are done', (tester) async {
      await pumpShared(tester, scene(AppSceneMoment.cover, done: 2));
      final low = painterOf(tester);
      expect(low.done, 2);
      await pumpShared(tester, scene(AppSceneMoment.cover, done: 6));
      expect(painterOf(tester).done, 6);
    });

    testWidgets('an entrance plays 0 / 160 / 420 ms and then rests', (
      tester,
    ) async {
      await pumpShared(
        tester,
        scene(AppSceneMoment.cover, motion: AppSceneMotion.entrance),
      );
      var frame = painterOf(tester).frame;
      expect(frame.steps, 0, reason: '0 ms: sky and hills only');
      expect(frame.figures, 0);
      await tester.pump(AppMotion.sceneStepsDelay);
      frame = painterOf(tester).frame;
      expect(frame.steps, 1, reason: '160 ms: the steps are in');
      expect(frame.figures, closeTo(0.4, 0.01));
      expect(frame.rise, closeTo(AppMotion.sceneStepsRise, 0.001));
      await tester.pump(AppMotion.sceneEntrance - AppMotion.sceneStepsDelay);
      frame = painterOf(tester).frame;
      expect(frame.figures, 1, reason: '420 ms: the flag and cards');
      expect(frame.effects, 1);
      expect(frame.rise, 0);
    });

    testWidgets('a celebration peaks at 300 ms and settles by 900 ms', (
      tester,
    ) async {
      await pumpShared(
        tester,
        scene(AppSceneMoment.done, motion: AppSceneMotion.celebration),
      );
      expect(painterOf(tester).frame.effects, 0);
      await tester.pump(AppMotion.celebrationPeak);
      var frame = painterOf(tester).frame;
      expect(frame.effects, closeTo(1, 0.01));
      expect(frame.sparkle, closeTo(1.25, 0.01));
      await tester.pump(AppMotion.celebration - AppMotion.celebrationPeak);
      frame = painterOf(tester).frame;
      expect(frame.effects, closeTo(0.35, 0.01));
      expect(frame.sparkle, closeTo(1, 0.01));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion shows the final state at once', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpShared(
        tester,
        scene(AppSceneMoment.cover, motion: AppSceneMotion.entrance),
      );
      var frame = painterOf(tester).frame;
      expect(frame.steps, 1);
      expect(frame.figures, 1);
      expect(frame.effects, 1);
      expect(frame.rise, 0);
      await pumpShared(
        tester,
        scene(AppSceneMoment.done, motion: AppSceneMotion.celebration),
      );
      frame = painterOf(tester).frame;
      expect(frame.effects, closeTo(0.35, 0.01));
      expect(frame.sparkle, 1);
      // Nothing is left animating.
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('reduced motion announces the celebration text once', (
      tester,
    ) async {
      final announced = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            if (message is Map && message['type'] == 'announce') {
              announced.add((message['data'] as Map)['message'] as String);
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpShared(
        tester,
        scene(
          AppSceneMoment.done,
          motion: AppSceneMotion.celebration,
          announcement: 'All done',
        ),
      );
      await tester.pump();
      expect(announced, ['All done']);
    });
  });
}
