import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

import '../../../support/shared_widget_harness.dart';

AppColors _colors(Brightness brightness) =>
    brightness == Brightness.dark ? AppColors.dark : AppColors.light;

void main() {
  group('AppDashedBorder', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('paints dashes over its child without resizing it ($name)', (
        tester,
      ) async {
        final color = _colors(brightness).primary;
        await pumpShared(
          tester,
          Align(
            alignment: AlignmentDirectional.topStart,
            child: AppDashedBorder(
              color: color,
              child: const SizedBox(width: 120, height: 60),
            ),
          ),
          brightness: brightness,
          direction: direction,
        );

        expect(
          tester.getSize(find.byType(AppDashedBorder)),
          const Size(120, 60),
        );
        final paint = tester.renderObject(
          find
              .descendant(
                of: find.byType(AppDashedBorder),
                matching: find.byType(CustomPaint),
              )
              .first,
        );
        // Many short strokes, all in the given color and width.
        expect(
          paint,
          paints
            ..path(color: color, strokeWidth: AppSizes.dashedOutline)
            ..path(color: color, strokeWidth: AppSizes.dashedOutline)
            ..path(color: color, strokeWidth: AppSizes.dashedOutline),
        );
      });
    }

    testWidgets('never takes a tap away from its child', (tester) async {
      var taps = 0;
      await pumpShared(
        tester,
        AppDashedBorder(
          color: Colors.black,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox(width: 120, height: 60),
          ),
        ),
      );
      await tester.tap(find.byType(GestureDetector));
      expect(taps, 1);
    });
  });

  group('AppDragGap', () {
    testWidgets('is a dashed box of the height it holds, inset inside', (
      tester,
    ) async {
      await pumpShared(
        tester,
        const AppDragGap(height: 80, inset: 8, color: Colors.black),
      );
      expect(tester.getSize(find.byType(AppDragGap)).height, 80);
      expect(tester.getSize(find.byType(AppDashedBorder)), const Size(384, 64));
    });
  });

  group('drop targets', () {
    for (final (name, brightness, direction) in kSharedMatrix) {
      testWidgets('AppCard shows the soft fill and dashed outline ($name)', (
        tester,
      ) async {
        final colors = _colors(brightness);
        await pumpShared(
          tester,
          const AppCard(
            elevated: true,
            dropTarget: true,
            child: SizedBox(width: 100, height: 60),
          ),
          brightness: brightness,
          direction: direction,
        );

        expect(find.byType(AppDashedBorder), findsOneWidget);
        final card = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(AppCard),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = card.decoration! as BoxDecoration;
        expect(decoration.color, colors.accentSoft);
        expect(decoration.boxShadow, isNull);

        await pumpShared(
          tester,
          const AppCard(child: SizedBox(width: 100, height: 60)),
          brightness: brightness,
          direction: direction,
        );
        expect(find.byType(AppDashedBorder), findsNothing);
      });

      testWidgets('AppChipButton shows the soft fill and dashes ($name)', (
        tester,
      ) async {
        final colors = _colors(brightness);
        await pumpShared(
          tester,
          const Align(
            alignment: AlignmentDirectional.topStart,
            child: AppChipButton(
              label: 'Plan',
              selected: false,
              dropTarget: true,
              leading: Icon(Icons.circle, key: Key('mark')),
              onTap: null,
            ),
          ),
          brightness: brightness,
          direction: direction,
        );

        expect(find.byType(AppDashedBorder), findsOneWidget);
        final pill = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(AppDashedBorder),
                matching: find.byType(Container),
              )
              .first,
        );
        expect((pill.decoration! as BoxDecoration).color, colors.accentSoft);
        // The leading mark comes before the label, in reading order.
        final mark = tester.getCenter(find.byKey(const Key('mark'))).dx;
        final label = tester.getCenter(find.text('Plan')).dx;
        expect(mark < label, direction == TextDirection.ltr);
        // Same height as a quiet chip: nothing jumps while dragging.
        expect(tester.getSize(find.byType(AppChipButton)).height, 48);
      });
    }
  });
}
