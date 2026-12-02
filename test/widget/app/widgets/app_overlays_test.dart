import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/app/widgets/app_toast.dart';

import '../../../support/shared_widget_harness.dart';

/// A page with one button that runs [open] under the page's own context.
Widget _opener(Future<void> Function(BuildContext context) open) => Builder(
  builder: (context) => TextButton(
    key: const Key('open'),
    onPressed: () => open(context),
    child: const Text('open'),
  ),
);

Widget _formSheet({String title = 'Create group', Widget? footer}) =>
    AppFormSheet(
      panelKey: const Key('panel'),
      title: title,
      fields: const [
        TextField(key: Key('field_a')),
        TextField(key: Key('field_b')),
      ],
      footer: footer ?? const Text('footer'),
    );

void main() {
  group('showAppAdaptiveSheet', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('a phone opens a bottom sheet with a drag handle ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        await pumpShared(
          tester,
          _opener(
            (context) =>
                showAppAdaptiveSheet<void>(context, (_) => _formSheet()),
          ),
          direction: direction,
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(AppSheetHandle), findsOneWidget);
        expect(find.text('Create group'), findsOneWidget);
        expect(find.text('footer'), findsOneWidget);
        final panel = tester.widget<Container>(
          find
              .descendant(
                of: find.byKey(const Key('panel')),
                matching: find.byType(Container),
              )
              .first,
        );
        final box = panel.decoration! as BoxDecoration;
        expect(box.color, colors.surface);
        expect(box.borderRadius, AppRadii.sheetTop);
        expect(box.boxShadow, colors.cardShadow);
        final barrier = tester.widget<ModalBarrier>(
          find.byType(ModalBarrier).last,
        );
        expect(barrier.color, colors.scrim);
      });

      testWidgets('a wide window opens a dialog with all corners rounded '
          '($name)', (tester) async {
        await pumpShared(
          tester,
          _opener(
            (context) =>
                showAppAdaptiveSheet<void>(context, (_) => _formSheet()),
          ),
          direction: direction,
          size: const Size(1100, 800),
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(AppSheetHandle), findsNothing);
        expect(
          tester.getSize(find.byKey(const Key('panel'))).width,
          lessThanOrEqualTo(520),
        );
        final panel = tester.widget<Container>(
          find
              .descendant(
                of: find.byKey(const Key('panel')),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (panel.decoration! as BoxDecoration).borderRadius,
          AppRadii.xlAll,
        );
      });
    }

    testWidgets('the sheet lifts above the keyboard and scrolls its fields', (
      tester,
    ) async {
      await pumpShared(
        tester,
        _opener(
          (context) => showAppAdaptiveSheet<void>(context, (_) => _formSheet()),
        ),
        size: const Size(400, 500),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getBottomLeft(find.byKey(const Key('panel'))).dy,
        lessThanOrEqualTo(300),
      );
    });
  });

  group('showAppBottomSheet and showAppDialog', () {
    testWidgets('use the scrim and a transparent route background', (
      tester,
    ) async {
      await pumpShared(
        tester,
        Column(
          children: [
            _opener(
              (context) => showAppBottomSheet<void>(
                context: context,
                builder: (_) => const AppSheetPanel(
                  key: Key('sheet'),
                  height: 200,
                  child: Text('sheet body'),
                ),
              ),
            ),
          ],
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(find.text('sheet body'), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('sheet'))).height, 200);
      final barrier = tester.widget<ModalBarrier>(
        find.byType(ModalBarrier).last,
      );
      expect(barrier.color, AppColors.home.scrim);
    });

    testWidgets('a dialog is capped at its max width', (tester) async {
      await pumpShared(
        tester,
        _opener(
          (context) => showAppDialog<void>(
            context: context,
            maxWidth: 300,
            builder: (_) => const AppCard(key: Key('card'), child: Text('hi')),
          ),
        ),
        size: const Size(1000, 800),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('card'))).width,
        lessThanOrEqualTo(300),
      );
    });
  });

  group('showAppConfirmDialog', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('confirm resolves true, cancel resolves false ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        bool? result;
        await pumpShared(
          tester,
          _opener((context) async {
            result = await showAppConfirmDialog(
              context: context,
              title: 'Reset this count?',
              body: 'It returns to zero.',
              cancelLabel: 'Cancel',
              confirmLabel: 'Reset',
              panelKey: const Key('panel'),
              cancelKey: const Key('cancel'),
              confirmKey: const Key('confirm'),
            );
          }),
          direction: direction,
        );
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        expect(find.text('Reset this count?'), findsOneWidget);
        expect(find.text('It returns to zero.'), findsOneWidget);
        final panel = tester.widget<Container>(
          find
              .descendant(
                of: find.byKey(const Key('panel')),
                matching: find.byType(Container),
              )
              .first,
        );
        expect(
          (panel.decoration! as BoxDecoration).boxShadow,
          colors.cardShadow,
        );
        final confirm = tester.widget<FilledButton>(
          find.descendant(
            of: find.byKey(const Key('confirm')),
            matching: find.byType(FilledButton),
          ),
        );
        expect(confirm.style!.backgroundColor!.resolve({}), colors.error);
        // Cancel comes first side by side, in the reading direction.
        final cancelX = tester.getTopLeft(find.byKey(const Key('cancel'))).dx;
        final confirmX = tester.getTopLeft(find.byKey(const Key('confirm'))).dx;
        expect(
          cancelX < confirmX,
          direction == TextDirection.ltr,
          reason: 'cancel leads the row',
        );
        await tester.tap(find.byKey(const Key('cancel')));
        await tester.pumpAndSettle();
        expect(result, isFalse);
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm')));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });
    }

    testWidgets('buttons stack, confirm first, on a narrow dialog', (
      tester,
    ) async {
      await pumpShared(
        tester,
        _opener(
          (context) => showAppConfirmDialog(
            context: context,
            title: 'Title',
            body: 'Body',
            cancelLabel: 'Cancel',
            confirmLabel: 'Reset',
            cancelKey: const Key('cancel'),
            confirmKey: const Key('confirm'),
          ),
        ),
        size: const Size(280, 600),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const Key('confirm'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('cancel'))).dy),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('AppButtonPair', () {
    testWidgets('side by side from the threshold, stacked below it', (
      tester,
    ) async {
      Widget pair(double width) => SizedBox(
        width: width,
        child: const AppButtonPair(
          minInlineWidth: 290,
          primary: SizedBox(key: Key('first'), height: 40),
          secondary: SizedBox(key: Key('second'), height: 40),
        ),
      );
      await pumpShared(
        tester,
        Align(alignment: Alignment.topLeft, child: pair(300)),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('first'))).dy,
        tester.getTopLeft(find.byKey(const Key('second'))).dy,
      );
      expect(tester.getSize(find.byKey(const Key('first'))).width, 145);
      await pumpShared(
        tester,
        Align(alignment: Alignment.topLeft, child: pair(280)),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('second'))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('first'))).dy),
      );
      expect(tester.getSize(find.byKey(const Key('first'))).width, 280);
    });
  });

  group('AppInlineConfirmation', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets('tinted card, texts and both actions ($name)', (
        tester,
      ) async {
        final colors = AppColors.home;
        var confirmed = 0;
        var cancelled = 0;
        await pumpShared(
          tester,
          AppInlineConfirmation(
            key: const Key('confirmation'),
            title: 'Delete this group?',
            subtitle: 'Ramadan',
            body: '2 entries will be removed.',
            confirmLabel: 'Delete',
            cancelLabel: 'Cancel',
            onConfirm: () => confirmed++,
            onCancel: () => cancelled++,
            confirmKey: const Key('confirm'),
            cancelKey: const Key('cancel'),
          ),
          direction: direction,
        );
        final box =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: find.byKey(const Key('confirmation')),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(box.color, colors.errorSoft);
        expect((box.border! as Border).top.color, colors.error);
        expect(find.text('Ramadan'), findsOneWidget);
        // Delete first, in the reading direction.
        final confirmX = tester.getTopLeft(find.byKey(const Key('confirm'))).dx;
        final cancelX = tester.getTopLeft(find.byKey(const Key('cancel'))).dx;
        expect(confirmX < cancelX, direction == TextDirection.ltr);
        await tester.tap(find.byKey(const Key('confirm')));
        await tester.tap(find.byKey(const Key('cancel')));
        expect(confirmed, 1);
        expect(cancelled, 1);
      });
    }

    testWidgets('the body is optional', (tester) async {
      await pumpShared(
        tester,
        AppInlineConfirmation(
          title: 'Delete this task?',
          subtitle: 'Pay the bill',
          confirmLabel: 'Delete',
          cancelLabel: 'Cancel',
          onConfirm: () {},
          onCancel: () {},
        ),
      );
      expect(find.text('Delete this task?'), findsOneWidget);
      expect(find.text('Pay the bill'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });

    testWidgets('busy disables both actions; the subtitle follows its text', (
      tester,
    ) async {
      await pumpShared(
        tester,
        AppInlineConfirmation(
          title: 'Delete?',
          subtitle: 'مجموعة',
          body: 'Body',
          confirmLabel: 'Delete',
          cancelLabel: 'Cancel',
          onConfirm: () {},
          onCancel: () {},
          busy: true,
          confirmKey: const Key('confirm'),
          cancelKey: const Key('cancel'),
        ),
      );
      expect(
        tester.widget<AppButton>(find.byKey(const Key('confirm'))).onPressed,
        isNull,
      );
      expect(
        tester.widget<AppButton>(find.byKey(const Key('cancel'))).onPressed,
        isNull,
      );
      expect(
        tester.widget<Text>(find.text('مجموعة')).textDirection,
        TextDirection.rtl,
      );
    });
  });

  group('AppToast', () {
    for (final (name, direction) in kSharedMatrix) {
      testWidgets(
        'shows a pill, replaces the previous one, then goes ($name)',
        (tester) async {
          final colors = AppColors.home;
          await pumpShared(
            tester,
            Builder(
              builder: (context) => TextButton(
                key: const Key('toast'),
                onPressed: () => AppToast.of(
                  context,
                ).show('Copied', key: const Key('toast_bar')),
                child: const Text('go'),
              ),
            ),
            direction: direction,
          );
          await tester.tap(find.byKey(const Key('toast')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('toast_bar')), findsOneWidget);
          expect(find.text('Copied'), findsOneWidget);
          final pill = tester.widget<Container>(
            find
                .descendant(
                  of: find.byKey(const Key('toast_bar')),
                  matching: find.byType(Container),
                )
                .first,
          );
          final box = pill.decoration! as BoxDecoration;
          expect(box.color, colors.textPrimary);
          expect(box.borderRadius, AppRadii.fullAll);
          expect(
            tester.widget<Icon>(find.byIcon(AppIcons.check)).color,
            colors.background,
          );
          await tester.tap(find.byKey(const Key('toast')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byKey(const Key('toast_bar')), findsOneWidget);
          // The entrance animation, then the two seconds, then the exit.
          await tester.pump(const Duration(seconds: 3));
          await tester.pump(const Duration(seconds: 3));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('toast_bar')), findsNothing);
        },
      );
    }

    for (final (name, direction) in kSharedMatrix) {
      testWidgets('an action runs once, dismisses and stays for its '
          'duration ($name)', (tester) async {
        var undone = 0;
        await pumpShared(
          tester,
          Builder(
            builder: (context) => TextButton(
              key: const Key('toast'),
              onPressed: () => AppToast.of(context).show(
                'Done',
                key: const Key('toast_bar'),
                icon: AppIcons.undo,
                actionLabel: 'Undo',
                actionKey: const Key('toast_action'),
                duration: const Duration(seconds: 5),
                onAction: () => undone++,
              ),
              child: const Text('go'),
            ),
          ),
          direction: direction,
        );
        await tester.tap(find.byKey(const Key('toast')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byIcon(AppIcons.undo), findsOneWidget);
        expect(find.byIcon(AppIcons.check), findsNothing);
        expect(
          tester.getSize(find.byKey(const Key('toast_action'))).height,
          greaterThanOrEqualTo(48),
        );
        // Still there after the plain two seconds.
        await tester.pump(const Duration(seconds: 3));
        expect(find.byKey(const Key('toast_bar')), findsOneWidget);

        await tester.tap(find.byKey(const Key('toast_action')));
        await tester.pumpAndSettle();
        expect(undone, 1);
        expect(find.byKey(const Key('toast_bar')), findsNothing);
      });
    }

    testWidgets('outside a Scaffold messenger it does nothing', (tester) async {
      late AppToast toast;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            toast = AppToast.of(context);
            return const SizedBox();
          },
        ),
      );
      toast.show('ignored');
      expect(tester.takeException(), isNull);
    });
  });

  group('AppSheetFrame optional footer, bodyPadding, and sizeToContent', () {
    testWidgets(
      'omits footer when null and sizes to content when sizeToContent is true',
      (tester) async {
        var closed = 0;
        await pumpShared(
          tester,
          SizedBox(
            width: 400,
            height: 700,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AppSheetPanel(
                key: const Key('content_panel'),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 600),
                  child: AppSheetFrame(
                    sheetKey: const Key('content_sheet'),
                    closeKey: const Key('content_close'),
                    title: 'Picker',
                    closeLabel: 'Close',
                    placement: AppSheetPlacement.bottomSheet,
                    onRequestClose: () => closed++,
                    canPop: true,
                    sizeToContent: true,
                    bodyPadding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    body: const SizedBox(
                      height: 120,
                      child: Text('short list'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final panelSize = tester.getSize(
          find.byKey(const Key('content_panel')),
        );
        expect(panelSize.height, lessThan(300));
        expect(find.text('short list'), findsOneWidget);
        await tester.tap(find.byKey(const Key('content_close')));
        expect(closed, 1);
      },
    );

    testWidgets(
      'default AppSheetFrame still fills available height and renders footer',
      (tester) async {
        await pumpShared(
          tester,
          SizedBox(
            width: 400,
            height: 500,
            child: AppSheetPanel(
              key: const Key('full_panel'),
              child: AppSheetFrame(
                title: 'Full',
                closeLabel: 'Close',
                placement: AppSheetPlacement.dialog,
                onRequestClose: () {},
                canPop: true,
                body: const SizedBox(height: 80, child: Text('body')),
                footer: const Text('footer'),
              ),
            ),
          ),
        );

        expect(tester.getSize(find.byKey(const Key('full_panel'))).height, 500);
        expect(find.text('footer'), findsOneWidget);
      },
    );
  });
}
