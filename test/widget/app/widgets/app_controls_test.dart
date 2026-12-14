import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_menu_design.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_action_tile.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_filter_chip.dart';
import 'package:namma_project/app/widgets/app_ink_surface.dart';
import 'package:namma_project/app/widgets/app_key_cap.dart';
import 'package:namma_project/app/widgets/app_menu_button.dart';
import 'package:namma_project/app/widgets/app_radio_row.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_surface_icon_button.dart';

import '../../../support/shared_widget_harness.dart';

void main() {
  group('AppSurfaceIconButton', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('square and raised round variants ($name)', (tester) async {
        final colors = AppColors.home;
        var taps = 0;
        await pumpShared(
          tester,
          Column(
            children: [
              AppSurfaceIconButton(
                key: const Key('square'),
                icon: Icons.close_rounded,
                label: 'Close',
                onTap: () => taps++,
              ),
              AppSurfaceIconButton(
                key: const Key('round'),
                icon: Icons.chevron_left,
                label: 'Previous',
                onTap: () => taps++,
                size: 56,
                iconSize: 24,
                circle: true,
                raised: true,
              ),
            ],
          ),
          direction: direction,
        );
        expect(
          tester.getSize(find.byKey(const Key('square'))),
          const Size(48, 48),
        );
        expect(
          tester.getSize(find.byKey(const Key('round'))),
          const Size(56, 56),
        );
        final materials = tester
            .widgetList<Material>(
              find.descendant(
                of: find.byType(AppSurfaceIconButton),
                matching: find.byType(Material),
              ),
            )
            .toList();
        expect(materials.first.color, colors.surfaceSecondary);
        expect(materials.last.color, colors.surface);
        expect(materials.last.shape, isA<CircleBorder>());
        final glow = tester
            .widgetList<Container>(
              find.descendant(
                of: find.byKey(const Key('round')),
                matching: find.byType(Container),
              ),
            )
            .first;
        expect(
          (glow.decoration! as BoxDecoration).boxShadow,
          colors.cardShadow,
        );
        await tester.tap(find.byKey(const Key('square')));
        await tester.tap(find.byKey(const Key('round')));
        expect(taps, 2);
      });
    }

    testWidgets('a null onTap dims it, exposes a disabled button label', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpShared(
        tester,
        const AppSurfaceIconButton(
          key: Key('off'),
          icon: Icons.restart_alt,
          label: 'Reset',
          onTap: null,
          disabledOpacity: 0.45,
        ),
      );
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byKey(const Key('off')),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, 0.45);
      final node = tester.getSemantics(find.bySemanticsLabel('Reset'));
      expect(node.label, 'Reset');
      expect(node.flagsCollection.isEnabled, ui.Tristate.isFalse);
      semantics.dispose();
    });

    for (final (name, direction) in kSharedMatrix) {
      testWidgets('supports a custom face widget and borderColor ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        var tapped = 0;
        await pumpShared(
          tester,
          AppSurfaceIconButton(
            key: const Key('face'),
            face: const Text('+1'),
            label: 'Add one',
            circle: true,
            size: 56,
            borderColor: colors.borderStrong,
            onTap: () => tapped++,
          ),
          direction: direction,
        );
        expect(find.text('+1'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('face'))),
          const Size(56, 56),
        );
        final material = tester.widget<Material>(
          find.descendant(
            of: find.byKey(const Key('face')),
            matching: find.byType(Material),
          ),
        );
        expect(
          (material.shape! as CircleBorder).side.color,
          colors.borderStrong,
        );
        await tester.tap(find.byKey(const Key('face')));
        expect(tapped, 1);
      });
    }
  });

  group('AppInkSurface', () {
    testWidgets('fill, outline, radius, min height and tap', (tester) async {
      var taps = 0;
      await pumpShared(
        tester,
        Column(
          children: [
            AppInkSurface(
              key: const Key('tile'),
              color: AppColors.home.surfaceSecondary,
              borderColor: AppColors.home.border,
              minHeight: 56,
              padding: const EdgeInsets.all(8),
              onTap: () => taps++,
              child: const Text('tile'),
            ),
            AppInkSurface(
              key: const Key('stadium'),
              stadium: true,
              onTap: () {},
              child: const Text('stadium'),
            ),
          ],
        ),
      );
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('tile')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.home.surfaceSecondary);
      expect(
        (material.shape! as RoundedRectangleBorder).borderRadius,
        AppRadii.lgAll,
      );
      expect(tester.getSize(find.byKey(const Key('tile'))).height, 56);
      final stadium = tester.widget<Material>(
        find
            .descendant(
              of: find.byKey(const Key('stadium')),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(stadium.color, AppColors.home.surface);
      expect(stadium.shape, isA<StadiumBorder>());
      await tester.tap(find.byKey(const Key('tile')));
      expect(taps, 1);
    });
  });

  group('AppSegmentedControl', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('selects a segment and reports taps ($name)', (tester) async {
        final colors = AppColors.home;
        var selected = 0;
        late StateSetter rebuild;
        await pumpShared(
          tester,
          StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return AppSegmentedControl(
                selectedIndex: selected,
                onChanged: (index) => setState(() => selected = index),
                segments: const [
                  AppSegment(key: Key('a'), label: 'Morning'),
                  AppSegment(key: Key('b'), label: 'Evening'),
                  AppSegment(key: Key('c'), label: 'Mine'),
                ],
              );
            },
          ),
          direction: direction,
        );
        Material segment(String key) => tester.widget<Material>(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(segment('a').color, colors.surface);
        expect(segment('b').color, Colors.transparent);
        expect(
          (segment('a').shape! as RoundedRectangleBorder).side.color,
          colors.primary,
        );
        await tester.tap(find.byKey(const Key('c')));
        await tester.pump();
        expect(selected, 2);
        expect(segment('c').color, colors.surface);
        expect(segment('a').color, Colors.transparent);
        // The three segments split the width evenly.
        expect(
          tester.getSize(find.byKey(const Key('a'))).width,
          tester.getSize(find.byKey(const Key('b'))).width,
        );
        rebuild(() {});
      });
    }

    testWidgets('exposes selected state and the label to semantics', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpShared(
        tester,
        AppSegmentedControl(
          selectedIndex: 1,
          onChanged: (_) {},
          segments: const [
            AppSegment(key: Key('a'), label: 'One'),
            AppSegment(key: Key('b'), label: 'Two'),
          ],
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Two'));
      expect(node.label, 'Two');
      expect(node.flagsCollection.isSelected, ui.Tristate.isTrue);
      semantics.dispose();
    });

    for (final (name, direction) in kSharedMatrix) {
      testWidgets('vertical layout, disabled state, and radioGroup ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        final semantics = tester.ensureSemantics();
        try {
          await pumpShared(
            tester,
            AppSegmentedControl(
              key: const Key('seg'),
              direction: Axis.vertical,
              semanticLabel: 'Mode',
              radioGroup: true,
              selectedIndex: 0,
              onChanged: null,
              segments: const [
                AppSegment(key: Key('a'), label: 'First'),
                AppSegment(key: Key('b'), label: 'Second'),
              ],
            ),
            direction: direction,
          );
          expect(
            tester.getTopLeft(find.byKey(const Key('b'))).dy,
            greaterThan(tester.getTopLeft(find.byKey(const Key('a'))).dy),
          );
          final textA = tester.widget<Text>(find.text('First'));
          expect(textA.style!.color, colors.textMuted);
          final groupNode = tester.getSemantics(find.byKey(const Key('seg')));
          expect(groupNode.label, 'Mode');
          expect(groupNode.role, ui.SemanticsRole.radioGroup);
          final segNode = tester.getSemantics(find.byKey(const Key('a')));
          expect(segNode.flagsCollection.isEnabled, ui.Tristate.isFalse);
          expect(segNode.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
        } finally {
          semantics.dispose();
        }
      });
    }

    for (final (name, direction) in kSharedMatrix) {
      testWidgets(
        'compact segments use 14 px weights 700/600, 1.3 height, accentText, and md corners ($name)',
        (tester) async {
          final colors = AppColors.home;
          await pumpShared(
            tester,
            AppSegmentedControl(
              compact: true,
              selectedIndex: 0,
              onChanged: (_) {},
              segments: const [
                AppSegment(key: Key('a'), label: 'Focus'),
                AppSegment(key: Key('b'), label: 'Short break'),
              ],
            ),
            direction: direction,
          );
          final selectedText = tester.widget<Text>(find.text('Focus'));
          final unselectedText = tester.widget<Text>(find.text('Short break'));
          expect(
            selectedText.style!.fontSize,
            AppTypography.fontSizeOf(AppTextRole.label),
          );
          expect(selectedText.style!.fontWeight, FontWeight.w700);
          expect(selectedText.style!.height, AppTypography.compactLineHeight);
          expect(selectedText.style!.color, colors.accentText);
          expect(
            unselectedText.style!.fontSize,
            AppTypography.fontSizeOf(AppTextRole.label),
          );
          expect(unselectedText.style!.fontWeight, FontWeight.w600);
          expect(unselectedText.style!.height, AppTypography.compactLineHeight);
          expect(unselectedText.style!.color, colors.textSecondary);
          final selectedMaterial = tester.widget<Material>(
            find
                .descendant(
                  of: find.byKey(const Key('a')),
                  matching: find.byType(Material),
                )
                .first,
          );
          expect(
            (selectedMaterial.shape! as RoundedRectangleBorder).borderRadius,
            AppRadii.mdAll,
          );
          final decorated = tester.widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byKey(const Key('a')),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          expect(
            (decorated.decoration as BoxDecoration).boxShadow,
            colors.cardShadow,
          );
        },
      );
    }
  });

  group('AppActionTile, AppBackLink and AppKeyCap', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('render and react ($name)', (tester) async {
        final colors = AppColors.home;
        var taps = 0;
        await pumpShared(
          tester,
          Column(
            children: [
              AppActionTile(
                key: const Key('tile'),
                icon: Icons.sync_alt_rounded,
                label: 'Sync differences',
                onTap: () => taps++,
              ),
              AppBackLink(
                key: const Key('back'),
                label: 'Back',
                onTap: () => taps++,
              ),
              const AppKeyCap(key: Key('cap'), label: 'Space'),
            ],
          ),
          direction: direction,
        );
        // The arrow points the way the text reads from: right in Arabic.
        final arrow = find.descendant(
          of: find.byKey(const Key('back')),
          matching: find.byType(Icon),
        );
        expect(
          tester.widget<Icon>(arrow).icon,
          direction == TextDirection.rtl ? AppIcons.backRtl : AppIcons.backLtr,
        );
        expect(tester.getSize(find.byKey(const Key('tile'))).height, 56);
        expect(
          tester.widget<Text>(find.text('Sync differences')).style!.color,
          colors.textPrimary,
        );
        expect(
          tester.widget<Text>(find.text('Back')).style!.color,
          colors.accentStrong,
        );
        expect(
          tester.getSize(find.byKey(const Key('back'))).height,
          greaterThanOrEqualTo(48),
        );
        final cap = tester.widget<Container>(
          find.descendant(
            of: find.byKey(const Key('cap')),
            matching: find.byType(Container),
          ),
        );
        expect(
          (cap.decoration! as BoxDecoration).color,
          colors.surfaceSecondary,
        );
        await tester.tap(find.byKey(const Key('tile')));
        await tester.tap(find.byKey(const Key('back')));
        expect(taps, 2);
      });
    }

    testWidgets('the key cap text always reads left to right', (tester) async {
      await pumpShared(
        tester,
        const AppKeyCap(key: Key('cap'), label: '←'),
        direction: TextDirection.rtl,
      );
      final directionality = tester.widget<Directionality>(
        find.descendant(
          of: find.byKey(const Key('cap')),
          matching: find.byType(Directionality),
        ),
      );
      expect(directionality.textDirection, TextDirection.ltr);
    });
  });

  group('AppFilterChip', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('selected and unselected states ($name)', (tester) async {
        final colors = AppColors.home;
        final changes = <bool>[];
        await pumpShared(
          tester,
          Row(
            children: [
              AppFilterChip(
                key: const Key('on'),
                label: 'Fajr',
                selected: true,
                onSelected: changes.add,
              ),
              AppFilterChip(
                key: const Key('off'),
                label: 'Ramadan',
                selected: false,
                onSelected: changes.add,
              ),
            ],
          ),
          direction: direction,
        );
        final on = tester.widget<FilterChip>(
          find.descendant(
            of: find.byKey(const Key('on')),
            matching: find.byType(FilterChip),
          ),
        );
        final off = tester.widget<FilterChip>(
          find.descendant(
            of: find.byKey(const Key('off')),
            matching: find.byType(FilterChip),
          ),
        );
        expect(on.selectedColor, colors.accentSoft);
        expect(on.side!.color, colors.primary);
        expect(off.backgroundColor, colors.surfaceSecondary);
        expect(off.side!.color, colors.border);
        await tester.tap(find.byKey(const Key('off')));
        expect(changes, [true]);
      });
    }

    testWidgets('user text keeps the direction the caller gives it', (
      tester,
    ) async {
      await pumpShared(
        tester,
        AppFilterChip(
          label: 'مجموعة',
          selected: false,
          onSelected: (_) {},
          textDirection: TextDirection.rtl,
        ),
      );
      expect(
        tester.widget<Text>(find.text('مجموعة')).textDirection,
        TextDirection.rtl,
      );
    });
  });

  group('AppMenuButton', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('opens the shared menu and reports the choice ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        final picked = <String>[];
        await pumpShared(
          tester,
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: AppMenuButton<String>(
              key: const Key('menu'),
              tooltip: 'More',
              onSelected: picked.add,
              entries: const [
                AppMenuEntry(
                  value: 'edit',
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                ),
                AppMenuEntry(
                  value: 'delete',
                  label: 'Delete',
                  icon: Icons.delete_outline,
                  destructive: true,
                ),
              ],
            ),
          ),
          direction: direction,
        );
        expect(
          tester.getSize(find.byKey(const Key('menu'))),
          const Size(48, 48),
        );
        await tester.tap(find.byKey(const Key('menu')));
        await tester.pumpAndSettle();
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('Edit')).style!.color,
          colors.textPrimary,
        );
        expect(
          tester.widget<Text>(find.text('Delete')).style!.color,
          colors.errorText,
        );
        final menu = tester.widget<Material>(
          find
              .ancestor(of: find.text('Edit'), matching: find.byType(Material))
              .first,
        );
        expect(menu.color, colors.surface);
        expect(
          (menu.shape! as RoundedRectangleBorder).borderRadius,
          AppMenuDesign.radius,
        );
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(picked, ['delete']);
      });
    }

    testWidgets('the tooltip is the accessibility label', (tester) async {
      await pumpShared(
        tester,
        AppMenuButton<int>(
          tooltip: 'More options',
          onSelected: (_) {},
          entries: const [
            AppMenuEntry(value: 1, label: 'One', icon: Icons.add),
          ],
        ),
      );
      expect(find.byTooltip('More options'), findsOneWidget);
    });
  });

  group('AppButtonTuning', () {
    testWidgets('refined tuning overrides fontSize and padding', (
      tester,
    ) async {
      await pumpShared(
        tester,
        AppButton(
          key: const Key('tuned'),
          label: 'Skip',
          variant: AppButtonVariant.text,
          size: AppButtonSize.small,
          look: AppButtonLook.refined,
          tuning: const AppButtonTuning(
            minHeight: AppSizes.touchTarget,
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.focusSecondaryButtonPaddingH,
            ),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          onPressed: () {},
        ),
      );
      final button = tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(const Key('tuned')),
          matching: find.byType(FilledButton),
        ),
      );
      final style = button.style!.textStyle!.resolve({});
      expect(style!.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(
        button.style!.padding!.resolve({}),
        const EdgeInsets.symmetric(
          horizontal: AppSizes.focusSecondaryButtonPaddingH,
        ),
      );
    });
  });

  group('AppRadioRow', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('selected, unselected, muted, meta, and semantics ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        var tapped = '';
        final semantics = tester.ensureSemantics();
        try {
          await pumpShared(
            tester,
            Column(
              children: [
                AppRadioRow(
                  key: const Key('muted_row'),
                  title: 'No task',
                  selected: false,
                  muted: true,
                  onTap: () => tapped = 'muted',
                ),
                AppRadioRow(
                  key: const Key('selected_row'),
                  title: 'Review Focus spec',
                  meta: '10:00 · Do first',
                  selected: true,
                  onTap: () => tapped = 'selected',
                ),
                AppRadioRow(
                  key: const Key('unselected_row'),
                  title: 'Call friend',
                  meta: 'Tomorrow',
                  selected: false,
                  onTap: () => tapped = 'unselected',
                ),
              ],
            ),
            direction: direction,
          );

          expect(
            tester.getSize(find.byKey(const Key('muted_row'))).height,
            greaterThanOrEqualTo(60),
          );
          expect(
            tester.getSize(find.byKey(const Key('selected_row'))).height,
            greaterThanOrEqualTo(60),
          );

          final selectedBox =
              tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: find.byKey(const Key('selected_row')),
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration;
          expect(selectedBox.color, colors.accentSoft);
          expect(selectedBox.borderRadius, BorderRadius.circular(14));

          final selectedTitle = tester.widget<Text>(
            find.text('Review Focus spec'),
          );
          expect(selectedTitle.style!.fontWeight, FontWeight.w700);
          expect(selectedTitle.style!.color, colors.textPrimary);
          expect(selectedTitle.maxLines, isNull);
          expect(selectedTitle.overflow, isNull);

          final selectedMeta = tester.widget<Text>(
            find.text('10:00 · Do first'),
          );
          expect(selectedMeta.style!.color, colors.textSecondary);
          expect(
            tester.getTopLeft(find.text('10:00 · Do first')).dy -
                tester.getBottomLeft(find.text('Review Focus spec')).dy,
            closeTo(2, 0.5),
          );

          final mutedTitle = tester.widget<Text>(find.text('No task'));
          expect(mutedTitle.style!.fontWeight, FontWeight.w500);
          expect(mutedTitle.style!.color, colors.textSecondary);

          final unselectedTitle = tester.widget<Text>(find.text('Call friend'));
          expect(unselectedTitle.style!.fontWeight, FontWeight.w500);
          expect(unselectedTitle.style!.color, colors.textPrimary);

          // Checkmark icon present only in selected row.
          expect(
            find.descendant(
              of: find.byKey(const Key('selected_row')),
              matching: find.byIcon(AppIcons.check),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: find.byKey(const Key('unselected_row')),
              matching: find.byIcon(AppIcons.check),
            ),
            findsNothing,
          );

          final selectedSem = tester.getSemantics(
            find.byKey(const Key('selected_row')),
          );
          expect(
            selectedSem.flagsCollection.isInMutuallyExclusiveGroup,
            isTrue,
          );
          expect(selectedSem.flagsCollection.isChecked, ui.CheckedState.isTrue);
          expect(selectedSem.label, contains('Review Focus spec'));
          expect(selectedSem.label, contains('10:00 · Do first'));

          final unselectedSem = tester.getSemantics(
            find.byKey(const Key('unselected_row')),
          );
          expect(
            unselectedSem.flagsCollection.isInMutuallyExclusiveGroup,
            isTrue,
          );
          expect(
            unselectedSem.flagsCollection.isChecked,
            ui.CheckedState.isFalse,
          );

          await tester.tap(find.byKey(const Key('unselected_row')));
          expect(tapped, 'unselected');

          // Keyboard focus ring.
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final focusedBox =
              tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: find.byKey(const Key('muted_row')),
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration;
          expect(focusedBox.boxShadow, colors.focusRing);
        } finally {
          semantics.dispose();
        }
      });
    }

    testWidgets('wraps long titles cleanly at 200% text on narrow widths', (
      tester,
    ) async {
      await pumpShared(
        tester,
        SizedBox(
          width: 296,
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: AppRadioRow(
              title:
                  'A very long task title that must wrap onto multiple lines cleanly without clipping',
              meta: 'Tomorrow · Do first',
              selected: true,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
