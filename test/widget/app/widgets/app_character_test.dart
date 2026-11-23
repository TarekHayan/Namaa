import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_character.dart';
import 'package:namma_project/app/widgets/app_character_drawing.dart';
import 'package:namma_project/app/widgets/app_checkbox_row.dart';
import 'package:namma_project/app/widgets/app_scene_shapes.dart';
import 'package:namma_project/app/widgets/app_step_indicator.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

import '../../../support/shared_widget_harness.dart';

AppSceneStyle _painter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(AppWorldScene),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((paint) => paint.painter)
    .whereType<AppSceneStyle>()
    .first;

/// The two leaves of Bud's sprout, which it wears in every pose and at every
/// size: its signature.
List<String> _leaves(double x, double y, double s, {required bool sitting}) {
  final by = y + (sitting ? 6 * s : 0);
  return [
    ScenePaths.leaf(x, by - 47.5 * s, 1, 4.6 * s),
    ScenePaths.leaf(x, by - 50 * s, -1, 4 * s),
  ];
}

List<SceneShape> _bud(AppColors colors, AppCharacterPose pose) {
  final out = <SceneShape>[];
  AppCharacterDrawing.bud(
    out,
    SceneInk(colors),
    x: 98,
    y: 138,
    s: 0.9,
    pose: pose,
  );
  return out;
}

void main() {
  final colors = AppColors.forWorld(AppWorld.achieve);

  group('AppCharacter (Bud)', () {
    testWidgets('paints every pose, in both directions, from 24 to 420 px', (
      tester,
    ) async {
      for (final pose in AppCharacterPose.values) {
        for (final (name, direction) in kSharedMatrix) {
          for (final size in [24.0, 32.0, 48.0, 72.0, 120.0, 190.0, 420.0]) {
            await pumpShared(
              tester,
              AppWorldTheme(
                world: AppWorld.achieve,
                child: Center(
                  child: AppCharacter(pose: pose, size: size),
                ),
              ),
              direction: direction,
              size: const Size(500, 500),
            );
            expect(tester.takeException(), isNull, reason: '$pose $name $size');
            expect(tester.getSize(find.byType(AppCharacter)), Size(size, size));
          }
        }
      }
    });

    testWidgets('mirrors in right-to-left, takes no pointers, is decorative', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpShared(
        tester,
        const AppCharacter(pose: AppCharacterPose.welcome, size: 120),
        direction: TextDirection.rtl,
      );
      expect(_painter(tester).mirror, isTrue);
      expect(
        find.descendant(
          of: find.byType(AppCharacter),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byType(AppCharacter),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      await pumpShared(
        tester,
        const AppCharacter(pose: AppCharacterPose.welcome, size: 120),
      );
      expect(_painter(tester).mirror, isFalse);
      handle.dispose();
    });

    testWidgets('has seven poses that differ, with the same sprout in each', (
      tester,
    ) async {
      expect(AppCharacterPose.values, hasLength(7));
      final drawings = <AppCharacterPose, List<String>>{};
      for (final pose in AppCharacterPose.values) {
        await pumpShared(
          tester,
          AppCharacter(pose: pose, size: 120),
          direction: TextDirection.rtl,
        );
        final shapes = _painter(tester).shapesFor(const Size(120, 120));
        final data = shapes.map((shape) => shape.data).toList();
        drawings[pose] = data;
        for (final leaf in _leaves(
          56,
          104,
          1.05,
          sitting: pose == AppCharacterPose.rest,
        )) {
          expect(data, contains(leaf), reason: '$pose keeps its leaves');
        }
      }
      final seen = <String>{};
      for (final entry in drawings.entries) {
        expect(
          seen.add(entry.value.join('|')),
          isTrue,
          reason: '${entry.key} differs from the others',
        );
      }
    });

    testWidgets('takes the colors of its world, never one of its own', (
      tester,
    ) async {
      final serenity = AppColors.forWorld(AppWorld.serenity);
      expect(serenity.primary, isNot(colors.primary));
      for (final (world, tokens) in [
        (AppWorld.achieve, colors),
        (AppWorld.serenity, serenity),
      ]) {
        await pumpShared(
          tester,
          AppCharacter(
            pose: AppCharacterPose.celebrate,
            size: 120,
            world: world,
          ),
        );
        final shapes = _painter(tester).shapesFor(const Size(120, 120));
        // The body is filled with the world's accent.
        expect(
          shapes.where((shape) => shape.fill == tokens.primary),
          isNotEmpty,
          reason: '$world',
        );
      }
    });

    testWidgets('stays recognizable at 24 px: the same shapes as at 420 px', (
      tester,
    ) async {
      final lists = <List<String>>[];
      for (final size in [24.0, 420.0]) {
        await pumpShared(
          tester,
          AppCharacter(pose: AppCharacterPose.welcome, size: size),
          size: const Size(500, 500),
        );
        lists.add(
          _painter(
            tester,
          ).shapesFor(Size(size, size)).map((shape) => shape.data).toList(),
        );
      }
      // One drawing, scaled: nothing is dropped at a small size.
      expect(lists[0], lists[1]);
    });
  });

  group('Bud in the scenes', () {
    Future<List<SceneShape>> shapes(
      WidgetTester tester,
      AppSceneMoment moment, {
      Size size = const Size(240, 160),
      AppCharacterPose pose = AppCharacterPose.welcome,
    }) async {
      await pumpShared(
        tester,
        AppWorldTheme(
          world: AppWorld.achieve,
          child: SizedBox.fromSize(
            size: size,
            child: AppWorldScene(moment: moment, pose: pose),
          ),
        ),
      );
      return _painter(tester).shapesFor(size);
    }

    testWidgets('the empty scene shows Bud waiting beside an empty card', (
      tester,
    ) async {
      final scene = await shapes(tester, AppSceneMoment.empty);
      expect(scene.where((shape) => shape.opacity == 0.32), hasLength(1));
      final data = scene.map((shape) => shape.data).toList();
      for (final shape in _bud(colors, AppCharacterPose.wait)) {
        expect(data, contains(shape.data));
      }
      // The empty card is dashed; the old flat figure's flag is gone.
      final dashedCard = scene.where(
        (shape) => shape.dash != null && shape.fill == colors.surface,
      );
      expect(dashedCard, hasLength(1));
    });

    testWidgets('the all-done scene shows Bud celebrating', (tester) async {
      final scene = await shapes(tester, AppSceneMoment.done);
      final data = scene.map((shape) => shape.data).toList();
      // Bud stands on the top step at 0.62: its sprout is in the scene, and
      // both its arms are up.
      final sprout = scene.where(
        (shape) => shape.width > 0 && shape.data.contains('Q'),
      );
      expect(sprout, isNotEmpty);
      final arms = data.where(
        (path) => path.contains('q-5.6 -3.7') && path.contains('q5.6 -3.7'),
      );
      expect(arms, hasLength(1), reason: 'both arms up');
    });

    testWidgets('the overview cover keeps the flat scene with the flag', (
      tester,
    ) async {
      final cover = await shapes(
        tester,
        AppSceneMoment.cover,
        size: const Size(358, 224),
      );
      // No Bud: the shade of its body (the only 0.32 layer) is not drawn.
      expect(cover.where((shape) => shape.opacity == 0.32), isEmpty);
      // The flag pole of the figure is still there.
      expect(cover.where((shape) => shape.width == 1.8), isNotEmpty);
    });

    testWidgets('the intro band stands Bud in the pose it is given', (
      tester,
    ) async {
      const size = Size(356, AppSizes.introScene);
      for (final pose in [
        AppCharacterPose.welcome,
        AppCharacterPose.present,
        AppCharacterPose.think,
      ]) {
        final scene = (await shapes(
          tester,
          AppSceneMoment.intro,
          size: size,
          pose: pose,
        )).map((shape) => shape.data).toList();
        final ground = size.height - 12;
        for (final leaf in _leaves(
          size.width / 2,
          ground,
          1.95,
          sitting: false,
        )) {
          expect(scene, contains(leaf), reason: '$pose');
        }
      }
    });

    testWidgets('every moment of the scene paints at every size', (
      tester,
    ) async {
      for (final moment in AppSceneMoment.values) {
        for (final (name, direction) in kSharedMatrix) {
          await pumpShared(
            tester,
            SizedBox(
              width: 356,
              height: AppSizes.introScene,
              child: AppWorldScene(
                world: AppWorld.achieve,
                moment: moment,
                pose: AppCharacterPose.think,
                spark: true,
              ),
            ),
            direction: direction,
          );
          expect(tester.takeException(), isNull, reason: '$moment $name');
        }
      }
    });
  });

  group('AppStepIndicator', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('shows one dot a step, the current one longer ($name)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpShared(
          tester,
          const AppWorldTheme(
            world: AppWorld.achieve,
            child: AppStepIndicator(
              current: 2,
              count: 3,
              text: '2 of 3',
              semanticLabel: 'Step 2 of 3',
            ),
          ),
          direction: direction,
        );
        final dots = tester
            .widgetList<Container>(find.byType(Container))
            .where(
              (box) =>
                  box.constraints?.maxHeight == AppSizes.stepDot &&
                  box.decoration is BoxDecoration,
            )
            .toList();
        expect(dots, hasLength(3));
        expect(
          [for (final box in dots) box.constraints!.maxWidth],
          [AppSizes.stepDot, AppSizes.stepDotCurrent, AppSizes.stepDot],
        );
        expect(
          [
            for (final box in dots)
              (box.decoration! as BoxDecoration).color == colors.primary,
          ],
          [false, true, false],
        );
        expect(find.text('2 of 3'), findsOneWidget);
        expect(find.bySemanticsLabel('Step 2 of 3'), findsOneWidget);
        handle.dispose();
      });
    }
  });

  group('AppCheckboxRow', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('toggles as one row and says its state ($name)', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var value = false;
        await pumpShared(
          tester,
          AppWorldTheme(
            world: AppWorld.achieve,
            child: StatefulBuilder(
              builder: (context, setState) => AppCheckboxRow(
                label: 'Never again',
                value: value,
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          ),
          direction: direction,
        );
        ui.CheckedState checked() => tester
            .getSemantics(find.byType(AppCheckboxRow))
            .flagsCollection
            .isChecked;
        expect(checked(), ui.CheckedState.isFalse);
        expect(
          tester.getSize(find.byType(AppCheckboxRow)).height,
          greaterThanOrEqualTo(AppSizes.touchTarget),
        );
        await tester.tap(find.text('Never again'));
        await tester.pump();
        expect(value, isTrue);
        expect(checked(), ui.CheckedState.isTrue);
        await tester.tap(find.byType(AppCheckboxRow));
        await tester.pump();
        expect(value, isFalse);
        handle.dispose();
      });
    }
  });
}
