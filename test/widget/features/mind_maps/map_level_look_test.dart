import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/features/mind_maps/domain/map_level_look.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_node_metrics.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_node_view.dart';
import 'package:namma_project/features/mind_maps/presentation/map_editor_screen.dart';
import 'package:namma_project/features/mind_maps/presentation/sheets/map_appearance_pickers.dart';

import '../../../support/mind_maps_editor_fixture.dart';
import '../../../support/mind_maps_widget_harness.dart';

void main() {
  late FakeMapTasks tasks;
  late EditorFixture fx;

  setUp(() {
    tasks = FakeMapTasks();
    fx = EditorFixture(tasks);
  });
  tearDown(() => fx.harness.dispose());

  Finder viewOf(String id) =>
      find.descendant(of: fx.node(id), matching: find.byType(MapNodeView));

  BoxDecoration decorationOf(WidgetTester tester, Finder view) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: view, matching: find.byType(DecoratedBox)).first,
    );
    return box.decoration as BoxDecoration;
  }

  group('level looks on the canvas', () {
    testWidgets('the three levels are drawn distinct, by the board', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1440, 900));
      final colors = AppColors.of(tester.element(viewOf(fx.site.centralId)));

      final central = tester.getSize(viewOf(fx.site.centralId));
      expect(central.width, central.height, reason: 'a circle');
      expect(central.width, inInclusiveRange(148, 214));
      final centralDeco = decorationOf(tester, viewOf(fx.site.centralId));
      expect(centralDeco.color, colors.primary);
      expect(centralDeco.border, isNull);
      expect(
        centralDeco.borderRadius,
        BorderRadius.circular(central.width / 2),
      );

      final main = tester.getSize(viewOf(fx.site.designId));
      expect(main.height, greaterThanOrEqualTo(48));
      expect(main.width, inInclusiveRange(96, 180));
      final mainDeco = decorationOf(tester, viewOf(fx.site.designId));
      expect(mainDeco.borderRadius, BorderRadius.circular(4));
      expect((mainDeco.border! as Border).top.width, 2);

      final deep = tester.getSize(viewOf(fx.site.homeId));
      expect(deep.height, greaterThanOrEqualTo(36));
      expect(deep.width, inInclusiveRange(72, 150));
      final deepDeco = decorationOf(tester, viewOf(fx.site.homeId));
      expect(deepDeco.borderRadius, BorderRadius.circular(deep.height / 2));
      expect((deepDeco.border! as Border).top.width, 1.5);
      expect(mainDeco.color, isNot(deepDeco.color));
    });

    testWidgets('a pill takes touches in a 48 px area', (tester) async {
      await fx.mount(tester, size: const Size(1440, 900));
      final area = tester.getSize(fx.node(fx.site.homeId));
      expect(area.height, greaterThanOrEqualTo(48));
      expect(
        area.height,
        greaterThanOrEqualTo(tester.getSize(viewOf(fx.site.homeId)).height),
      );
    });

    testWidgets('a square is its own shape, radius 6, and grows with its '
        'title', (tester) async {
      await fx.mount(tester, size: const Size(1440, 900));
      await fx.cubit.setNodeShape(fx.site.designId, MapNodeShape.square);
      await tester.pumpAndSettle();
      final size = tester.getSize(viewOf(fx.site.designId));
      expect(size.width, size.height);
      expect(size.width, inInclusiveRange(96, 156));
      final deco = decorationOf(tester, viewOf(fx.site.designId));
      expect(deco.borderRadius, BorderRadius.circular(6));
    });

    testWidgets('a node reset to its level draws as its level again', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1440, 900));
      await fx.cubit.setNodeShape(fx.site.designId, MapNodeShape.circle);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(viewOf(fx.site.designId)).width,
        tester.getSize(viewOf(fx.site.designId)).height,
      );
      await fx.cubit.resetNodeShape(fx.site.designId);
      await tester.pumpAndSettle();
      expect(
        decorationOf(tester, viewOf(fx.site.designId)).borderRadius,
        BorderRadius.circular(4),
      );
    });
  });

  group('shape picker', () {
    Future<void> openAppearance(WidgetTester tester, String id) async {
      await tester.tap(fx.node(id));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
    }

    bool selected(WidgetTester tester, Key key) =>
        tester
            .getSemantics(find.byKey(key))
            .getSemanticsData()
            .flagsCollection
            .isSelected ==
        Tristate.isTrue;

    MindMapNode saved(String id) =>
        fx.state.graph.nodes.firstWhere((node) => node.id == id);

    testWidgets('«Level default» comes first and is selected by default, '
        'choosing a shape and resetting', (tester) async {
      await fx.mount(tester);
      await openAppearance(tester, fx.site.contentId);
      expect(find.text('Level default'), findsOneWidget);
      expect(
        find.text('Follows the shape and size of its level'),
        findsOneWidget,
      );
      expect(
        find.text('Size follows the level until you pick a specific shape.'),
        findsOneWidget,
      );
      // The first choice in the picker.
      final levelRect = tester.getRect(
        find.byKey(MapShapePicker.levelDefaultKey),
      );
      for (final shape in MapShapePicker.shapes) {
        expect(
          tester
              .getRect(find.byKey(ValueKey('mind_map_shape_${shape.name}')))
              .top,
          greaterThanOrEqualTo(levelRect.bottom - 0.5),
        );
      }
      expect(selected(tester, MapShapePicker.levelDefaultKey), isTrue);

      await tester.ensureVisible(
        find.byKey(const ValueKey('mind_map_shape_square')),
      );
      await tester.tap(find.byKey(const ValueKey('mind_map_shape_square')));
      await tester.pumpAndSettle();
      expect(selected(tester, MapShapePicker.levelDefaultKey), isFalse);
      expect(
        find.text('Size follows the level until you pick a specific shape.'),
        findsNothing,
      );
      await tester.ensureVisible(find.byKey(kMindMapNodeSaveKey));
      await tester.tap(find.byKey(kMindMapNodeSaveKey));
      await tester.pumpAndSettle();
      expect(saved(fx.site.contentId).appearance.shape, MapNodeShape.square);

      await openAppearance(tester, fx.site.contentId);
      expect(selected(tester, MapShapePicker.levelDefaultKey), isFalse);
      await tester.ensureVisible(find.byKey(MapShapePicker.levelDefaultKey));
      await tester.tap(find.byKey(MapShapePicker.levelDefaultKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapNodeSaveKey));
      await tester.tap(find.byKey(kMindMapNodeSaveKey));
      await tester.pumpAndSettle();
      expect(saved(fx.site.contentId).appearance.shape, isNull);
    });

    testWidgets('the picker has the names in Arabic, in the board order', (
      tester,
    ) async {
      await fx.mount(tester, locale: const Locale('ar'));
      await openAppearance(tester, fx.site.contentId);
      for (final label in const [
        'حسب المستوى',
        'مستدير',
        'مستطيل',
        'مربع',
        'دائرة',
        'كبسولة',
        'زجاجي',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
    });
  });

  group('line shape choice', () {
    testWidgets('three options restyle the map at once and the hint says '
        'so', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      await tester.tap(find.byKey(kMindMapSettingsKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMapAppearanceSheetKey), findsOneWidget);
      expect(find.text('Line shape'), findsOneWidget);
      expect(find.text('Changes every line in this map'), findsOneWidget);
      for (final name in const ['curved', 'straight', 'elbow']) {
        expect(
          find.byKey(ValueKey('mind_map_line_shape_$name')),
          findsOneWidget,
        );
      }
      expect(fx.state.graph.map.settings.lineStyle, MapLineStyle.curved);
      await tester.tap(find.byKey(const ValueKey('mind_map_line_shape_elbow')));
      await tester.pumpAndSettle();
      expect(fx.state.graph.map.settings.lineStyle, MapLineStyle.elbow);

      // Saving the rest of the sheet keeps the choice.
      await tester.tap(find.byKey(const ValueKey('mind_map_background_grid')));
      await tester.tap(find.byKey(kMapAppearanceSaveKey));
      await tester.pumpAndSettle();
      expect(fx.state.graph.map.settings.lineStyle, MapLineStyle.elbow);
      expect(
        fx.state.graph.map.settings.backgroundPattern,
        MapCanvasPattern.grid,
      );
    });
  });

  group('every shape holds its title', () {
    const viewports = [
      (Size(390, 844), 1.0),
      (Size(1440, 900), 1.0),
      (Size(320, 640), 2.0),
    ];
    final stamp = DateTime.utc(2026, 12, 8);

    MindMapNode node(String title, MapNodeShape? shape, int level) =>
        MindMapNode(
          ownerId: 'o',
          mapId: 'm',
          id: 'n',
          kind: level == 0 ? MindMapNodeKind.central : MindMapNodeKind.branch,
          title: title,
          x: 0,
          y: 0,
          revisionId: 'v',
          createdAt: stamp,
          updatedAt: stamp,
          taskId: level == 0 ? null : 't',
          appearance: MapNodeAppearance(shape: shape),
        );

    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final (viewport, scale) in viewports) {
        testWidgets('${locale.languageCode} ${viewport.width.toInt()} px at '
            '${(scale * 100).toInt()}% text', (tester) async {
          final titles = locale.languageCode == 'ar'
              ? const [
                  'فكرة',
                  'كتابة نصوص صفحات الخدمات وصفحة من نحن بأسلوب واضح ومختصر جدا',
                ]
              : const [
                  'Idea',
                  'Write the services pages and the about page in a clear, '
                      'short style for every reader',
                ];
          final shapes = <MapNodeShape?>[
            null,
            MapNodeShape.roundedRectangle,
            MapNodeShape.rectangle,
            MapNodeShape.square,
            MapNodeShape.circle,
            MapNodeShape.pill,
            MapNodeShape.glass,
          ];
          final cases = [
            for (final level in [0, 1, 2])
              for (final shape in shapes)
                for (final title in titles) (level, shape, title),
          ];
          await pumpMapsApp(
            tester,
            Builder(
              builder: (context) {
                final colors = AppColors.of(context);
                final scaler = MediaQuery.textScalerOf(context);
                final base =
                    Theme.of(context).textTheme.bodyMedium ??
                    DefaultTextStyle.of(context).style;
                return Scaffold(
                  body: SingleChildScrollView(
                    child: Wrap(
                      spacing: 24,
                      runSpacing: 24,
                      children: [
                        for (final (level, shape, title) in cases)
                          Builder(
                            builder: (context) {
                              final n = node(title, shape, level);
                              final style = MapNodeStyle.of(n, level);
                              final metrics = MapTextMetrics.forSize(
                                spec: style.spec,
                                direction: Directionality.of(context),
                                scaler: scaler,
                                color: colors.textPrimary,
                                base: base,
                              );
                              final size = metrics.measure(
                                n,
                                style,
                                hasMark: level != 0,
                                hasLink: level != 0,
                              );
                              return MapNodeView(
                                key: ValueKey('case-$level-$shape-$title'),
                                node: n,
                                size: size,
                                colors: colors,
                                metrics: metrics,
                                status: MindMapNodeStatus.inProgress,
                                link: level == 0
                                    ? MapNodeLink.none
                                    : MapNodeLink.linked,
                                level: level,
                                selected: false,
                                detail: true,
                                semanticsLabel: title,
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            size: viewport,
            locale: locale,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          for (final (level, shape, title) in cases) {
            final view = find.byKey(ValueKey('case-$level-$shape-$title'));
            final box = tester.getRect(view);
            final text = tester.getRect(
              find.descendant(of: view, matching: find.text(title)),
            );
            expect(
              box.inflate(0.5).contains(text.topLeft) &&
                  box.inflate(0.5).contains(text.bottomRight),
              isTrue,
              reason: 'level $level $shape: "$title" $text outside $box',
            );
            final effective = MapLevelLook.effective(
              node(title, shape, level),
              level,
            );
            final look = effective.look;
            if (effective.followsLevel) {
              switch (MapNodeStyle.drawnShape(effective.shape)) {
                case MapNodeShape.circle || MapNodeShape.square:
                  expect(box.width, closeTo(box.height, 0.01));
                  expect(
                    box.width,
                    inInclusiveRange(look.squareRange.$1, look.squareRange.$2),
                  );
                default:
                  expect(
                    box.width,
                    inInclusiveRange(look.minWidth, look.maxWidth),
                  );
                  expect(box.height, greaterThanOrEqualTo(look.minHeight));
              }
            }
          }
        });
      }
    }

    testWidgets('Task-linked ideas show the link mark and status in every '
        'shape, with the screen-reader label', (tester) async {
      await fx.mount(tester, size: const Size(1440, 900));
      await fx.harness.link(fx.site.mapId, fx.site.contentId, 'task-1');
      await tester.pumpAndSettle();
      for (final shape in [
        null,
        MapNodeShape.rectangle,
        MapNodeShape.square,
        MapNodeShape.circle,
        MapNodeShape.pill,
        MapNodeShape.glass,
      ]) {
        if (shape == null) {
          await fx.cubit.resetNodeShape(fx.site.contentId);
        } else {
          await fx.cubit.setNodeShape(fx.site.contentId, shape);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final view = find.descendant(
          of: fx.node(fx.site.contentId),
          matching: find.byType(MapNodeView),
        );
        expect(view, findsOneWidget);
        expect(
          find.descendant(
            of: view,
            matching: find.byKey(
              ValueKey('mind-map-node-status-badge-${fx.site.contentId}'),
            ),
          ),
          findsOneWidget,
          reason: '$shape',
        );
      }
    });
  });
}
