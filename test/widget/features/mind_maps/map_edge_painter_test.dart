import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/map_level_look.dart';
import 'package:namma_project/features/mind_maps/domain/map_node_sizing.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_edge_painter.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_edge_routes.dart';
import 'package:namma_project/features/mind_maps/presentation/canvas/map_scene.dart';

final _at = DateTime.utc(2026, 12, 8);

/// A center, four main ideas with children of different lengths, one deeper
/// idea and a side link, laid out by the real engine.
MapGraph _map(
  MapLayout layout,
  MapLineStyle style, {
  bool rtl = false,
  Map<String, MindMapNodeKind> kinds = const {},
  MapConnectionAppearance link = const MapConnectionAppearance(),
}) {
  final parents = <String, String>{};
  final titles = <String, String>{'center': 'Project'};
  for (var m = 1; m <= 4; m++) {
    parents['m$m'] = 'center';
    titles['m$m'] = 'Main idea number $m${'x' * (m * 4)}';
    for (var c = 1; c <= m + 1; c++) {
      parents['m${m}_$c'] = 'm$m';
      titles['m${m}_$c'] = 'Child ${'w' * (c * 3)}';
    }
  }
  parents['m2_1_a'] = 'm2_1';
  titles['m2_1_a'] = 'Deep idea with a longer title';
  final settings = MindMapSettings(layout: layout, lineStyle: style);
  MindMapNode raw(String id, double x, double y) => MindMapNode(
    ownerId: 'o',
    mapId: 'm',
    id: id,
    kind: id == 'center'
        ? MindMapNodeKind.central
        : kinds[id] ?? MindMapNodeKind.branch,
    title: titles[id]!,
    x: x,
    y: y,
    revisionId: 'v',
    createdAt: _at,
    updatedAt: _at,
  );
  final base = MapGraph(
    map: MindMap(
      ownerId: 'o',
      id: 'm',
      title: 'M',
      centralNodeId: 'center',
      revisionId: 'v',
      createdAt: _at,
      updatedAt: _at,
      settings: settings,
    ),
    nodes: [for (final id in titles.keys) raw(id, 0, 0)],
    parentSlots: [
      for (final e in parents.entries)
        ParentSlot(
          ownerId: 'o',
          mapId: 'm',
          childNodeId: e.key,
          parentNodeId: e.value,
          appearance: link,
          revisionId: 'v',
          updatedAt: _at,
        ),
    ],
    sideLinks: [
      SideLink(
        ownerId: 'o',
        mapId: 'm',
        firstNodeId: 'm1_1',
        secondNodeId: 'm4_2',
        revisionId: 'v',
        updatedAt: _at,
      ),
    ],
  );
  final points = MapLayoutEngine.place(
    base,
    layout: layout,
    spacing: 120,
    rtl: rtl,
  );
  return MapGraph(
    map: base.map,
    nodes: [
      for (final n in base.nodes)
        raw(n.id, points[n.id]?.x ?? 0, points[n.id]?.y ?? 0),
    ],
    parentSlots: base.parentSlots,
    sideLinks: base.sideLinks,
  );
}

MapScene _scene(MapGraph graph) {
  final levels = MapLevelLook.levelsOf(graph);
  return MapScene(graph, {
    for (final n in graph.nodes)
      n.id: () {
        final box = MapNodeSizing.estimate(n, levels[n.id]!);
        return Size(box.width, box.height);
      }(),
  });
}

MapEdgeRouter _router(MapGraph graph, MapScene scene, {bool rtl = false}) =>
    MapEdgeRouter(
      graph: graph,
      scene: scene,
      layout: graph.map.settings.layout,
      style: graph.map.settings.lineStyle,
      rtl: rtl,
    );

MindMapNode _node(MapGraph g, String id) =>
    g.nodes.firstWhere((n) => n.id == id);

/// Whether the polyline [corners] passes through the inside of [box].
bool _crosses(List<Offset> corners, Rect box) {
  final inner = box.deflate(0.5);
  for (var i = 0; i + 1 < corners.length; i++) {
    for (var s = 0; s <= 400; s++) {
      final t = s / 400;
      final p = Offset.lerp(corners[i], corners[i + 1], t)!;
      if (inner.contains(p)) return true;
    }
  }
  return false;
}

class _Stroke {
  _Stroke(this.path, this.paint);
  final Path path;
  final Paint paint;
}

class _Recorder implements Canvas {
  final strokes = <_Stroke>[];

  @override
  void drawPath(Path path, Paint paint) => strokes.add(_Stroke(path, paint));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

List<_Stroke> _paint(MapGraph graph, {bool rtl = false}) {
  final scene = _scene(graph);
  final canvas = _Recorder();
  MapEdgePainter(
    graph: graph,
    scene: scene,
    colors: AppColors.home,
    rtl: rtl,
  ).paint(canvas, scene.size);
  return canvas.strokes;
}

void main() {
  const layouts = [
    MapLayout.tree,
    MapLayout.horizontal,
    MapLayout.vertical,
    MapLayout.radial,
  ];

  for (final rtl in [false, true]) {
    final dir = rtl ? 'RTL' : 'LTR';
    for (final layout in layouts) {
      group('${layout.name} $dir', () {
        for (final style in [MapLineStyle.straight, MapLineStyle.elbow]) {
          test('${style.name} lines run between their two ideas and cross no '
              'other idea', () {
            final graph = _map(layout, style, rtl: rtl);
            final scene = _scene(graph);
            final router = _router(graph, scene, rtl: rtl);
            for (final slot in graph.parentSlots) {
              final from = _node(graph, slot.parentNodeId);
              final to = _node(graph, slot.childNodeId);
              final points = router.parentLine(from, to).points!;
              expect(points.length, greaterThanOrEqualTo(2));
              for (final other in graph.nodes) {
                if (other.id == from.id || other.id == to.id) continue;
                expect(
                  _crosses(points, scene.rectOf(other)),
                  isFalse,
                  reason: '${from.id}>${to.id} crosses ${other.id}',
                );
              }
              // It ends on the child's edge (horizontal arrangements enter the
              // side, the tree the top, the vertical one the start edge).
              final end = points.last;
              final box = scene.rectOf(to).inflate(1);
              expect(box.contains(end), isTrue, reason: '${to.id} end $end');
            }
          });
        }

        test('elbow lines turn only at right angles', () {
          final graph = _map(layout, MapLineStyle.elbow, rtl: rtl);
          final scene = _scene(graph);
          final router = _router(graph, scene, rtl: rtl);
          for (final slot in graph.parentSlots) {
            final points = router
                .parentLine(
                  _node(graph, slot.parentNodeId),
                  _node(graph, slot.childNodeId),
                )
                .points!;
            for (var i = 0; i + 1 < points.length; i++) {
              final d = points[i + 1] - points[i];
              final axis = layout == MapLayout.radial
                  ? true
                  : d.dx.abs() < 0.001 || d.dy.abs() < 0.001;
              expect(axis, isTrue, reason: '${slot.childNodeId} $d');
            }
          }
        });

        test('children of one parent share the trunk of an elbow line', () {
          final graph = _map(layout, MapLineStyle.elbow, rtl: rtl);
          final scene = _scene(graph);
          final router = _router(graph, scene, rtl: rtl);
          final from = _node(graph, 'm4');
          final routes = [
            for (final slot in graph.parentSlots)
              if (slot.parentNodeId == 'm4')
                router.parentLine(from, _node(graph, slot.childNodeId)).points!,
          ];
          expect(routes.length, greaterThan(1));
          if (layout == MapLayout.radial) return;
          // The first segment and the turn that follows it line up for every
          // sibling: tree and horizontal share the gap line, the vertical
          // arrangement shares the column.
          final key = layout == MapLayout.tree
              ? (List<Offset> r) => r[1].dy
              : layout == MapLayout.horizontal
              ? (List<Offset> r) => r[1].dx
              : (List<Offset> r) => r[0].dx;
          final first = key(routes.first);
          for (final r in routes) {
            expect(key(r), closeTo(first, 0.001));
          }
        });
      });
    }
  }

  test('the curved style keeps one smooth path from parent to child', () {
    for (final layout in layouts) {
      final graph = _map(layout, MapLineStyle.curved);
      final scene = _scene(graph);
      final router = _router(graph, scene);
      final route = router.parentLine(
        _node(graph, 'center'),
        _node(graph, 'm1'),
      );
      expect(route.points, isNull);
      final metric = route.path.computeMetrics().single;
      final start = metric.getTangentForOffset(0)!.position;
      final end = metric.getTangentForOffset(metric.length)!.position;
      expect(
        scene.rectOf(_node(graph, 'center')).inflate(1).contains(start),
        isTrue,
      );
      expect(scene.rectOf(_node(graph, 'm1')).inflate(1).contains(end), isTrue);
    }
  });

  test('RTL mirrors the horizontal and the vertical arrangement', () {
    for (final layout in [MapLayout.horizontal, MapLayout.vertical]) {
      final ltr = _map(layout, MapLineStyle.elbow);
      final rtl = _map(layout, MapLineStyle.elbow, rtl: true);
      final a = _router(
        ltr,
        _scene(ltr),
      ).parentLine(_node(ltr, 'center'), _node(ltr, 'm1')).points!;
      final b = _router(
        rtl,
        _scene(rtl),
        rtl: true,
      ).parentLine(_node(rtl, 'center'), _node(rtl, 'm1')).points!;
      final sceneA = _scene(ltr);
      final sceneB = _scene(rtl);
      final sideA = (a.first.dx - sceneA.center(_node(ltr, 'center')).dx).sign;
      final sideB = (b.first.dx - sceneB.center(_node(rtl, 'center')).dx).sign;
      expect(sideA, -sideB, reason: layout.name);
    }
  });

  test('the line style changes the shape, never the color, width or '
      'pattern', () {
    List<(Color, double, bool)> look(MapLineStyle style) => [
      for (final s in _paint(_map(MapLayout.tree, style)).where(
        (s) => (s.paint.strokeWidth - AppMapSizes.sideLineWidth).abs() > 0.01,
      ))
        (s.paint.color, s.paint.strokeWidth, false),
    ];
    final curved = look(MapLineStyle.curved);
    expect(look(MapLineStyle.straight), curved);
    expect(look(MapLineStyle.elbow), curved);
  });

  test('side links stay dashed, thinner and muted under every style', () {
    for (final style in MapLineStyle.values) {
      final graph = _map(MapLayout.tree, style);
      final scene = _scene(graph);
      final router = _router(graph, scene);
      final side = router.sideLine(_node(graph, 'm1_1'), _node(graph, 'm4_2'));
      final parent = router
          .parentLine(_node(graph, 'center'), _node(graph, 'm1'))
          .path;
      // A side link bows; it is not the parent line's polyline.
      expect(side.computeMetrics().single.length, greaterThan(0));
      expect(side.getBounds(), isNot(parent.getBounds()));
      final strokes = _paint(graph);
      final sideStrokes = strokes.where(
        (s) => (s.paint.strokeWidth - AppMapSizes.sideLineWidth).abs() < 0.01,
      );
      // Dashed: many short pieces rather than one path per link.
      expect(sideStrokes.length, greaterThan(3), reason: style.name);
    }
  });

  group('a line takes its style from the idea it leads to', () {
    // The parent strokes only: not the side links (thinner).
    List<_Stroke> parentStrokes(MapGraph graph) => [
      for (final stroke in _paint(graph))
        if ((stroke.paint.strokeWidth - AppMapSizes.sideLineWidth).abs() > 0.01)
          stroke,
    ];

    double length(_Stroke stroke) =>
        stroke.path.computeMetrics().fold(0.0, (sum, m) => sum + m.length);

    int piecesOf(List<_Stroke> strokes, double dash) =>
        strokes.where((stroke) => (length(stroke) - dash).abs() < 0.2).length;

    test('main ideas, branches and tasks are solid; a note has no line', () {
      final solid = parentStrokes(_map(MapLayout.tree, MapLineStyle.straight));
      expect(piecesOf(solid, AppMapSizes.dashedLine), 0);
      expect(piecesOf(solid, AppMapSizes.dottedLine), 0);
      final mainIdeas = parentStrokes(
        _map(
          MapLayout.tree,
          MapLineStyle.straight,
          kinds: {
            'm1': MindMapNodeKind.mainIdea,
            'm2': MindMapNodeKind.mainIdea,
          },
        ),
      );
      expect(mainIdeas.length, solid.length, reason: 'still one path each');

      final task = parentStrokes(
        _map(
          MapLayout.tree,
          MapLineStyle.straight,
          kinds: {'m1_1': MindMapNodeKind.task},
        ),
      );
      expect(task.length, solid.length, reason: 'task lines are solid');
      expect(piecesOf(task, AppMapSizes.dashedLine), 0);
      expect(piecesOf(task, AppMapSizes.dottedLine), 0);

      // A note is a card beside its parent: no line leads to it at all.
      final note = parentStrokes(
        _map(
          MapLayout.tree,
          MapLineStyle.straight,
          kinds: {'m1_1': MindMapNodeKind.note},
        ),
      );
      expect(note.length, solid.length - 1, reason: 'its line is gone');
      expect(piecesOf(note, AppMapSizes.dottedLine), 0);
      expect(piecesOf(note, AppMapSizes.dashedLine), 0);
    });

    test('the pattern and width saved on a link are ignored', () {
      const stored = MapConnectionAppearance(
        width: 4,
        pattern: MapLinePattern.dotted,
      );
      final strokes = parentStrokes(
        _map(MapLayout.tree, MapLineStyle.straight, link: stored),
      );
      expect(piecesOf(strokes, AppMapSizes.dottedLine), 0);
      expect(strokes, isNotEmpty);
    });

    test('line widths follow the level and ignore saved link width', () {
      for (final link in const [
        MapConnectionAppearance(),
        MapConnectionAppearance(width: 4),
        MapConnectionAppearance(width: 1.5),
      ]) {
        final strokes = parentStrokes(
          _map(
            MapLayout.tree,
            MapLineStyle.curved,
            link: link,
            kinds: {'m1_1': MindMapNodeKind.task, 'm1_2': MindMapNodeKind.note},
          ),
        );
        final widths = strokes.map((s) => s.paint.strokeWidth).toSet().toList();
        expect(
          widths,
          unorderedEquals([
            closeTo(AppMapSizes.lineWidthLevel1, 1e-5),
            closeTo(AppMapSizes.lineWidthLevel2, 1e-5),
            closeTo(AppMapSizes.lineWidthLevel3, 1e-5),
          ]),
        );
      }
    });
  });
}
