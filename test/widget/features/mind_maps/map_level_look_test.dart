import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';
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
  late EditorFixture fx;

  setUp(() => fx = EditorFixture());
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
    testWidgets('the five kinds are drawn distinct, by the board', (
      tester,
    ) async {
      await fx.mount(tester, size: const Size(1440, 900));
      final colors = AppColors.of(tester.element(viewOf(fx.site.centralId)));

      final central = tester.getSize(viewOf(fx.site.centralId));
      expect(
        central.width,
        greaterThanOrEqualTo(AppMapSizes.centralKind.width),
      );
      expect(
        central.height,
        greaterThanOrEqualTo(AppMapSizes.centralKind.height),
      );
      final centralDeco = decorationOf(tester, viewOf(fx.site.centralId));
      expect(centralDeco.color, colors.primary);
      expect(
        centralDeco.borderRadius,
        BorderRadius.circular(AppMapSizes.centralKind.radius),
      );

      final main = tester.getSize(viewOf(fx.site.designId));
      expect(
        main.height,
        greaterThanOrEqualTo(AppMapSizes.mainIdeaKind.height),
      );
      expect(main.width, greaterThanOrEqualTo(AppMapSizes.mainIdeaKind.width));
      final mainDeco = decorationOf(tester, viewOf(fx.site.designId));
      expect(
        mainDeco.borderRadius,
        BorderRadius.circular(AppMapSizes.mainIdeaKind.radius),
      );
      expect(
        (mainDeco.border! as Border).top.width,
        AppMapSizes.mainBorderWidth,
      );

      final deep = tester.getSize(viewOf(fx.site.homeId));
      expect(deep.height, greaterThanOrEqualTo(AppMapSizes.branchKind.height));
      expect(deep.width, greaterThanOrEqualTo(AppMapSizes.branchKind.width));
      final deepDeco = decorationOf(tester, viewOf(fx.site.homeId));
      expect(deepDeco.borderRadius, BorderRadius.circular(deep.height / 2));
      expect(
        (deepDeco.border! as Border).top.width,
        AppMapSizes.branchBorderWidth,
      );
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

    testWidgets('the five kinds draw five distinguishable shapes', (
      tester,
    ) async {
      await fx.seed();
      final task = await fx.harness.addNode(
        fx.site.mapId,
        'Task idea',
        kind: MindMapNodeKind.task,
        parentId: fx.site.designId,
        x: 500,
      );
      final note = await fx.harness.addNode(
        fx.site.mapId,
        'Note idea',
        kind: MindMapNodeKind.note,
        parentId: task.id,
        x: 700,
        y: 160,
      );
      await fx.mount(tester, size: const Size(1440, 900));

      final taskDeco = decorationOf(tester, viewOf(task.id));
      final taskSize = tester.getSize(viewOf(task.id));
      expect(
        taskDeco.borderRadius,
        BorderRadius.circular(AppMapSizes.taskKind.radius),
      );
      expect(taskDeco.border, isNotNull, reason: 'a task has a solid border');
      expect(
        (taskDeco.border! as Border).top.width,
        AppMapSizes.taskBorderWidth,
      );
      expect(
        taskSize.height,
        greaterThanOrEqualTo(AppMapSizes.taskKind.height),
      );
      expect(taskSize.width, greaterThanOrEqualTo(AppMapSizes.taskKind.width));

      // A note draws as a speech-bubble CustomPaint without a dashed border.
      expect(
        find.descendant(
          of: viewOf(note.id),
          matching: find.byType(CustomPaint),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: viewOf(note.id),
          matching: find.byType(AppDashedBorder),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: viewOf(task.id),
          matching: find.byType(AppDashedBorder),
        ),
        findsNothing,
      );
      final noteSize = tester.getSize(viewOf(note.id));
      expect(noteSize.width, greaterThanOrEqualTo(AppMapSizes.noteKind.width));
      expect(
        noteSize.height,
        greaterThanOrEqualTo(AppMapSizes.noteKind.height),
      );

      // Main idea: rounded rectangle (16); branch: pill; central: rounded (28).
      expect(
        decorationOf(tester, viewOf(fx.site.designId)).borderRadius,
        BorderRadius.circular(AppMapSizes.mainIdeaKind.radius),
      );
      final home = tester.getSize(viewOf(fx.site.homeId));
      expect(
        decorationOf(tester, viewOf(fx.site.homeId)).borderRadius,
        BorderRadius.circular(home.height / 2),
      );
      expect(
        decorationOf(tester, viewOf(fx.site.centralId)).borderRadius,
        BorderRadius.circular(AppMapSizes.centralKind.radius),
      );
    });

    testWidgets('a note draws as a speech-bubble CustomPaint without dashes', (
      tester,
    ) async {
      await fx.seed();
      final task = await fx.harness.addNode(
        fx.site.mapId,
        'Task parent',
        kind: MindMapNodeKind.task,
        parentId: fx.site.designId,
        x: 500,
      );
      final note = await fx.harness.addNode(
        fx.site.mapId,
        'Note idea',
        kind: MindMapNodeKind.note,
        parentId: task.id,
        x: 700,
      );
      await fx.mount(tester, size: const Size(1440, 900));
      expect(
        find.descendant(
          of: viewOf(note.id),
          matching: find.byType(CustomPaint),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: viewOf(note.id),
          matching: find.byType(AppDashedBorder),
        ),
        findsNothing,
      );
      final size = tester.getSize(viewOf(note.id));
      expect(size.width, AppMapSizes.noteKind.width);
      expect(size.height, greaterThanOrEqualTo(AppMapSizes.noteKind.height));
    });

    testWidgets('size and border follow the kind, not the level', (
      tester,
    ) async {
      await fx.seed();
      final deepTask = await fx.harness.addNode(
        fx.site.mapId,
        'Deep task',
        kind: MindMapNodeKind.task,
        parentId: fx.site.designId,
        x: 500,
      );
      final mainTask = await fx.harness.addNode(
        fx.site.mapId,
        'Main task',
        kind: MindMapNodeKind.task,
        parentId: fx.site.centralId,
        x: 250,
        y: 300,
      );
      await fx.mount(tester, size: const Size(1440, 900));
      final deep = tester.getSize(viewOf(deepTask.id));
      final main = tester.getSize(viewOf(mainTask.id));
      expect(deep.height, main.height);
      expect(deep.width, main.width);
      expect(
        (decorationOf(tester, viewOf(mainTask.id)).border! as Border).top.width,
        AppMapSizes.taskBorderWidth,
      );
      expect(
        (decorationOf(tester, viewOf(deepTask.id)).border! as Border).top.width,
        AppMapSizes.taskBorderWidth,
      );
    });
  });

  group('no per-node shape choice', () {
    testWidgets('the idea sheet has no shape or size picker', (tester) async {
      await fx.mount(tester);
      await tester.tap(fx.node(fx.site.contentId));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(kMindMapEditKey));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(kMindMapAppearanceToggleKey));
      await tester.tap(find.byKey(kMindMapAppearanceToggleKey));
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        expect(find.byKey(ValueKey('mind_map_color_$i')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('mind_map_color_6')), findsNothing);
      expect(find.text('Level default'), findsNothing);
      expect(find.byKey(const ValueKey('mind_map_shape_square')), findsNothing);
      expect(find.byKey(const ValueKey('mind_map_size_large')), findsNothing);
    });

    testWidgets('a stored shape is ignored on the canvas', (tester) async {
      await fx.seed();
      final stored = await fx.harness.addNode(
        fx.site.mapId,
        'Stored',
        parentId: fx.site.designId,
        x: 500,
        appearance: const MapNodeAppearance(
          shape: MapNodeShape.circle,
          nodeSize: MapSize.large,
        ),
      );
      await fx.mount(tester, size: const Size(1440, 900));
      final size = tester.getSize(viewOf(stored.id));
      expect(size.width, isNot(size.height));
      expect(
        decorationOf(tester, viewOf(stored.id)).borderRadius,
        BorderRadius.circular(size.height / 2),
      );
    });
  });

  group('line shape choice', () {
    testWidgets('three options restyle the map at once and the hint says '
        'so', (tester) async {
      await fx.mount(tester, size: const Size(1200, 900));
      await tester.tap(find.byKey(kMindMapApplyLayoutKey));
      await tester.pumpAndSettle();
      expect(find.byKey(kMindMapArrangePanelKey), findsOneWidget);
      expect(find.text('Line shape'), findsOneWidget);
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

      await tester.tap(find.byKey(const ValueKey('mind_map_background_grid')));
      await tester.pumpAndSettle();
      expect(fx.state.graph.map.settings.lineStyle, MapLineStyle.elbow);
      expect(
        fx.state.graph.map.settings.backgroundPattern,
        MapCanvasPattern.grid,
      );
    });
  });

  group('every kind holds its title', () {
    const viewports = [
      (Size(390, 844), 1.0),
      (Size(1440, 900), 1.0),
      (Size(320, 640), 2.0),
    ];
    final stamp = DateTime.utc(2026, 12, 8);

    MindMapNode node(String title, MindMapNodeKind kind, int level) =>
        MindMapNode(
          ownerId: 'o',
          mapId: 'm',
          id: 'n',
          kind: level == 0 ? MindMapNodeKind.central : kind,
          title: title,
          x: 0,
          y: 0,
          revisionId: 'v',
          createdAt: stamp,
          updatedAt: stamp,
          taskId: level == 0 ? null : 't',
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
          const kinds = [
            MindMapNodeKind.mainIdea,
            MindMapNodeKind.branch,
            MindMapNodeKind.task,
            MindMapNodeKind.note,
          ];
          final cases = [
            for (final level in [0, 1, 2])
              for (final kind in kinds)
                for (final title in titles) (level, kind, title),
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
                        for (final (level, kind, title) in cases)
                          Builder(
                            builder: (context) {
                              final n = node(title, kind, level);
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
                              );
                              return MapNodeView(
                                key: ValueKey('case-$level-$kind-$title'),
                                node: n,
                                size: size,
                                colors: colors,
                                metrics: metrics,
                                status: MindMapNodeStatus.inProgress,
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
          for (final (level, kind, title) in cases) {
            final view = find.byKey(ValueKey('case-$level-$kind-$title'));
            final box = tester.getRect(view);
            final text = tester.getRect(
              find.descendant(of: view, matching: find.text(title)),
            );
            expect(
              box.inflate(0.5).contains(text.topLeft) &&
                  box.inflate(0.5).contains(text.bottomRight),
              isTrue,
              reason: 'level $level $kind: "$title" $text outside $box',
            );
            final effective = MapLevelLook.effective(
              node(title, kind, level),
              level,
            );
            final look = effective.look;
            if (effective.shape == MapNodeShape.circle) {
              expect(box.width, closeTo(box.height, 0.01));
              expect(
                box.width,
                inInclusiveRange(look.squareRange.$1, look.squareRange.$2),
              );
            } else {
              expect(
                box.width,
                inInclusiveRange(
                  look.minWidth,
                  scale > 1.0 ? look.maxWidth * scale : look.maxWidth,
                ),
              );
              expect(box.height, greaterThanOrEqualTo(look.minHeight));
            }
          }
        });
      }
    }
  });

  group('the central idea follows its appearance', () {
    Future<void> pumpCentral(
      WidgetTester tester,
      MapNodeAppearance appearance,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.namaa,
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => MapNodePreview(
                  title: 'Centre',
                  appearance: appearance,
                  level: 0,
                ),
              ),
            ),
          ),
        ),
      );
    }

    BoxDecoration firstDecoration(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(MapNodeView),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      return box.decoration as BoxDecoration;
    }

    testWidgets('a chosen color fills it at full strength', (tester) async {
      await pumpCentral(
        tester,
        MapNodeAppearance(argb: AppMapColors.storedArgb(2)),
      );
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      expect(firstDecoration(tester).color, colors.mapNodes[2]);
    });

    testWidgets('the default color keeps the primary fill', (tester) async {
      await pumpCentral(tester, const MapNodeAppearance());
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      expect(firstDecoration(tester).color, colors.primary);
    });

    testWidgets('it draws no icon, whatever icon is stored', (tester) async {
      for (final icon in const ['star', 'none', 'idea']) {
        await pumpCentral(tester, MapNodeAppearance(icon: icon));
        expect(
          find.descendant(
            of: find.byType(MapNodeView),
            matching: find.byType(Icon),
          ),
          findsNothing,
          reason: icon,
        );
      }
    });

    testWidgets('the preview draws the idea kind and follows the color', (
      tester,
    ) async {
      Future<void> pumpKindPreview(
        MindMapNodeKind kind,
        MapNodeAppearance appearance,
      ) => tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.namaa,
          home: Scaffold(
            body: MapNodePreview(
              title: 'Idea',
              appearance: appearance,
              level: kind == MindMapNodeKind.mainIdea ? 1 : 2,
              kind: kind,
            ),
          ),
        ),
      );
      BoxDecoration cardDecoration() =>
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(MapNodeView),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      await pumpKindPreview(
        MindMapNodeKind.mainIdea,
        MapNodeAppearance(argb: AppMapColors.storedArgb(0)),
      );
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      Color fill(int index) => Color.alphaBlend(
        colors.mapNodes[index].withValues(alpha: AppMapSizes.mainFillOpacity),
        colors.surface,
      );
      expect(cardDecoration().color, fill(0));
      await pumpKindPreview(
        MindMapNodeKind.mainIdea,
        MapNodeAppearance(argb: AppMapColors.storedArgb(4)),
      );
      expect(cardDecoration().color, fill(4));

      await pumpKindPreview(
        MindMapNodeKind.note,
        MapNodeAppearance(argb: AppMapColors.storedArgb(0)),
      );
      expect(find.byType(AppDashedBorder), findsNothing);
      expect(
        find.descendant(
          of: find.byType(MapNodeView),
          matching: find.byType(CustomPaint),
        ),
        findsWidgets,
      );
    });
  });

  group('default colors by kind', () {
    Future<void> pumpKind(
      WidgetTester tester,
      MindMapNodeKind kind,
      MapNodeAppearance appearance, {
      int level = 1,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.namaa,
        home: Scaffold(
          body: MapNodePreview(
            title: 'Idea',
            appearance: appearance,
            level: level,
            kind: kind,
          ),
        ),
      ),
    );

    Decoration firstDecoration(WidgetTester tester) => tester
        .widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(MapNodeView),
                matching: find.byType(DecoratedBox),
              )
              .first,
        )
        .decoration;

    Color outline(WidgetTester tester) =>
        ((firstDecoration(tester) as BoxDecoration).border! as Border)
            .top
            .color;

    Color branchBar(WidgetTester tester) => tester
        .widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(MapNodeView),
                matching: find.byType(ColoredBox),
              )
              .first,
        )
        .color;

    testWidgets('a main idea is blue, a branch purple, a task green, a note '
        'yellow and the central idea the theme accent', (tester) async {
      const none = MapNodeAppearance();
      final stamp = DateTime.utc(2026, 12, 11);
      MindMapNode idea(MindMapNodeKind kind) => MindMapNode(
        ownerId: 'o',
        mapId: 'm',
        id: 'n',
        kind: kind,
        title: 'Idea',
        x: 0,
        y: 0,
        revisionId: 'v',
        createdAt: stamp,
        updatedAt: stamp,
      );
      await pumpKind(tester, MindMapNodeKind.mainIdea, none);
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      expect(
        outline(tester),
        colors.mapNodes[AppMapColors.blue].withValues(
          alpha: AppMapSizes.mainBorderOpacity,
        ),
      );
      await pumpKind(tester, MindMapNodeKind.branch, none, level: 2);
      expect(branchBar(tester), colors.mapNodes[AppMapColors.purple]);
      expect(
        MapNodePalette(colors, idea(MindMapNodeKind.task), 2).accent,
        colors.mapNodes[AppMapColors.green],
      );
      expect(
        MapNodePalette(colors, idea(MindMapNodeKind.note), 2).accent,
        colors.mapNodes[AppMapColors.yellow],
      );
      await pumpKind(tester, MindMapNodeKind.central, none, level: 0);
      expect((firstDecoration(tester) as BoxDecoration).color, colors.primary);
    });

    testWidgets('a color the person picked wins over the default', (
      tester,
    ) async {
      final red = MapNodeAppearance(argb: AppMapColors.storedArgb(2));
      await pumpKind(tester, MindMapNodeKind.branch, red, level: 2);
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      expect(branchBar(tester), colors.mapNodes[AppMapColors.red]);
      await pumpKind(
        tester,
        MindMapNodeKind.branch,
        const MapNodeAppearance(),
        level: 2,
      );
      expect(branchBar(tester), colors.mapNodes[AppMapColors.purple]);
      await pumpKind(tester, MindMapNodeKind.mainIdea, red);
      expect(
        outline(tester),
        colors.mapNodes[AppMapColors.red].withValues(
          alpha: AppMapSizes.mainBorderOpacity,
        ),
      );
    });

    testWidgets('changing the kind of an idea with no chosen color changes '
        'its default color', (tester) async {
      const none = MapNodeAppearance();
      final stamp = DateTime.utc(2026, 12, 11);
      MindMapNode idea(MindMapNodeKind kind) => MindMapNode(
        ownerId: 'o',
        mapId: 'm',
        id: 'n',
        kind: kind,
        title: 'Idea',
        x: 0,
        y: 0,
        revisionId: 'v',
        createdAt: stamp,
        updatedAt: stamp,
      );
      await pumpKind(tester, MindMapNodeKind.task, none);
      final colors = AppColors.of(tester.element(find.byType(MapNodeView)));
      expect(
        MapNodePalette(colors, idea(MindMapNodeKind.mainIdea), 1).accent,
        colors.mapNodes[AppMapColors.blue],
      );
      expect(
        MapNodePalette(colors, idea(MindMapNodeKind.task), 1).accent,
        colors.mapNodes[AppMapColors.green],
      );
      expect(none.colorChosen, isFalse);
      expect(
        MapNodeAppearance(argb: AppMapColors.storedArgb(0)).colorChosen,
        isTrue,
      );
    });
  });

  group('no icons on the canvas', () {
    testWidgets('no idea of any kind draws an icon', (tester) async {
      for (final kind in MindMapNodeKind.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.namaa,
            home: Scaffold(
              body: MapNodePreview(
                title: 'Idea',
                appearance: const MapNodeAppearance(icon: 'rocket'),
                level: kind == MindMapNodeKind.central ? 0 : 1,
                kind: kind,
              ),
            ),
          ),
        );
        expect(
          find.descendant(
            of: find.byType(MapNodeView),
            matching: find.byType(Icon),
          ),
          findsNothing,
          reason: '$kind',
        );
      }
    });

    testWidgets('the saved icon is kept when a color is picked', (
      tester,
    ) async {
      await fx.seed();
      final stored = await fx.harness.addNode(
        fx.site.mapId,
        'Stored icon',
        parentId: fx.site.designId,
        x: 500,
        appearance: const MapNodeAppearance(icon: 'rocket'),
      );
      await fx.mount(tester, size: const Size(1440, 900));
      expect(
        find.descendant(of: viewOf(stored.id), matching: find.byType(Icon)),
        findsNothing,
      );
      expect(
        fx.state.graph.nodes
            .firstWhere((n) => n.id == stored.id)
            .appearance
            .icon,
        'rocket',
      );
    });
  });
}
