import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_empty_state.dart';
import 'package:namma_project/app/widgets/app_icon_badge.dart';
import 'package:namma_project/app/widgets/app_world_scene.dart';

void main() {
  Widget wrap(Widget child, {TextDirection direction = TextDirection.rtl}) {
    return MaterialApp(
      theme: AppTheme.namaa,
      home: AppWorldTheme(
        world: AppWorld.achieve,
        child: Directionality(
          textDirection: direction,
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );
  }

  group('AppEmptyState', () {
    testWidgets(
      'renders default badge, title, body, and action in RTL and LTR',
      (tester) async {
        for (final direction in const [TextDirection.rtl, TextDirection.ltr]) {
          var tapped = false;
          await tester.pumpWidget(
            wrap(
              AppEmptyState(
                icon: AppIcons.tasks,
                title: 'Empty title',
                body: 'Empty body',
                action: AppButton(
                  label: 'Start',
                  onPressed: () => tapped = true,
                ),
              ),
              direction: direction,
            ),
          );

          expect(find.byType(AppIconBadge), findsOneWidget);
          expect(find.text('Empty title'), findsOneWidget);
          expect(find.text('Empty body'), findsOneWidget);
          await tester.tap(find.text('Start'));
          expect(tapped, isTrue);
        }
      },
    );

    testWidgets(
      'supports custom padding, spacing, bodyMaxWidth, and scales illustration on narrow width',
      (tester) async {
        for (final direction in const [TextDirection.rtl, TextDirection.ltr]) {
          await tester.pumpWidget(
            wrap(
              SizedBox(
                width: 220,
                child: AppEmptyState(
                  icon: AppIcons.focusTimer,
                  padding: EdgeInsets.zero,
                  spacing: AppSpacing.s3,
                  bodyMaxWidth: AppSizes.focusEmptyBodyMaxWidth,
                  illustration: const AppWorldScene(
                    moment: AppSceneMoment.empty,
                  ),
                  body: 'The focus sessions you finish will show up here.',
                  action: AppButton(
                    label: 'Start a focus session',
                    onPressed: () {},
                    look: AppButtonLook.refined,
                  ),
                ),
              ),
              direction: direction,
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(AppWorldScene), findsOneWidget);
          final sceneRect = tester.getRect(find.byType(AppWorldScene));
          final bodyRect = tester.getRect(
            find.text('The focus sessions you finish will show up here.'),
          );
          expect(bodyRect.top - sceneRect.bottom, closeTo(12.0, 0.5));
        }

        // At wide width, scene keeps 240x160 and body stays <= 320 px wide.
        await tester.pumpWidget(
          wrap(
            SizedBox(
              width: 500,
              child: AppEmptyState(
                icon: AppIcons.focusTimer,
                padding: EdgeInsets.zero,
                spacing: AppSpacing.s3,
                bodyMaxWidth: AppSizes.focusEmptyBodyMaxWidth,
                illustration: const AppWorldScene(moment: AppSceneMoment.empty),
                body:
                    'A long enough sentence that would exceed 320 pixels wide unless the body constraint limits it.',
                action: AppButton(
                  label: 'Start a focus session',
                  onPressed: () {},
                  look: AppButtonLook.refined,
                ),
              ),
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(AppWorldScene)),
          const Size(240, 160),
        );
        expect(
          tester
              .getSize(
                find.text(
                  'A long enough sentence that would exceed 320 pixels wide unless the body constraint limits it.',
                ),
              )
              .width,
          lessThanOrEqualTo(320),
        );
      },
    );
  });
}
