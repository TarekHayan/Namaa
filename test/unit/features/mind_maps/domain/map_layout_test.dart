import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/application/map_repository.dart';
import 'package:namma_project/features/mind_maps/domain/map_connection.dart';
import 'package:namma_project/features/mind_maps/domain/map_layout.dart';
import 'package:namma_project/features/mind_maps/domain/map_level_look.dart';
import 'package:namma_project/features/mind_maps/domain/map_node_sizing.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

void main() {
  final at = DateTime.utc(2026, 10, 19);
  MapGraph graph({bool sideLink = true}) => MapGraph(
    map: MindMap(
      ownerId: 'owner',
      id: 'map',
      title: 'Map',
      centralNodeId: 'center',
      revisionId: 'v',
      createdAt: at,
      updatedAt: at,
    ),
    nodes: [
      for (final id in ['center', 'a', 'b', 'child', 'detached'])
        MindMapNode(
          ownerId: 'owner',
          mapId: 'map',
          id: id,
          kind: id == 'center'
              ? MindMapNodeKind.central
              : MindMapNodeKind.branch,
          title: id,
          x: id.length.toDouble(),
          y: -id.length.toDouble(),
          revisionId: 'v',
          createdAt: at,
          updatedAt: at,
        ),
    ],
    parentSlots: [
      for (final (child, parent) in [
        ('a', 'center'),
        ('b', 'center'),
        ('child', 'a'),
      ])
        ParentSlot(
          ownerId: 'owner',
          mapId: 'map',
          childNodeId: child,
          parentNodeId: parent,
          revisionId: 'v',
          updatedAt: at,
        ),
    ],
    sideLinks: sideLink
        ? [
            SideLink(
              ownerId: 'owner',
              mapId: 'map',
              firstNodeId: 'detached',
              secondNodeId: 'child',
              revisionId: 'v',
              updatedAt: at,
            ),
          ]
        : [],
  );

  test('all layouts retain every node and side links never move nodes', () {
    for (final layout in MapLayout.values) {
      final withSide = MapLayoutEngine.place(
        graph(),
        layout: layout,
        spacing: 120,
      );
      final withoutSide = MapLayoutEngine.place(
        graph(sideLink: false),
        layout: layout,
        spacing: 120,
      );
      expect(
        withSide.keys,
        containsAll(['center', 'a', 'b', 'child', 'detached']),
      );
      expect(withSide, withoutSide);
      expect(
        MapLayoutEngine.place(graph(), layout: layout, spacing: 120),
        withSide,
      );
    }
  });

  test('freeform uses saved coordinates and detached node is its own root', () {
    final source = graph();
    final free = MapLayoutEngine.place(
      source,
      layout: MapLayout.freeform,
      spacing: 120,
    );
    for (final node in source.nodes) {
      expect(free[node.id], MapPoint(node.x, node.y));
    }
    final horizontal = MapLayoutEngine.place(
      source,
      layout: MapLayout.horizontal,
      spacing: 120,
    );
    expect(horizontal['child']!.x, greaterThan(horizontal['a']!.x));
    expect(horizontal['detached']!.x, closeTo(164 / 2, 1e-6));
  });

  test('RTL reverses horizontal depth without changing graph identity', () {
    final ltr = MapLayoutEngine.place(
      graph(),
      layout: MapLayout.horizontal,
      spacing: 120,
    );
    final rtl = MapLayoutEngine.place(
      graph(),
      layout: MapLayout.horizontal,
      spacing: 120,
      rtl: true,
    );
    expect(rtl.keys, ltr.keys);
    for (final id in ltr.keys) {
      expect(rtl[id]!.x, -ltr[id]!.x);
      expect(rtl[id]!.y, ltr[id]!.y);
    }
  });
  test('siblings are placed in creation order, then by id', () {
    MindMapNode make(String id, DateTime created) => MindMapNode(
      ownerId: 'owner',
      mapId: 'map',
      id: id,
      kind: id == 'center' ? MindMapNodeKind.central : MindMapNodeKind.branch,
      title: id,
      x: 0,
      y: 0,
      revisionId: 'v',
      createdAt: created,
      updatedAt: created,
    );
    // «z» was created first, then «a», then «m» and «n» at the same time.
    final nodes = [
      make('center', at),
      make('z', at.add(const Duration(minutes: 1))),
      make('a', at.add(const Duration(minutes: 2))),
      make('n', at.add(const Duration(minutes: 3))),
      make('m', at.add(const Duration(minutes: 3))),
    ];
    final g = MapGraph(
      map: MindMap(
        ownerId: 'owner',
        id: 'map',
        title: 'Map',
        centralNodeId: 'center',
        revisionId: 'v',
        createdAt: at,
        updatedAt: at,
      ),
      nodes: nodes,
      parentSlots: [
        for (final id in ['z', 'a', 'n', 'm'])
          ParentSlot(
            ownerId: 'owner',
            mapId: 'map',
            childNodeId: id,
            parentNodeId: 'center',
            revisionId: 'v',
            updatedAt: at,
          ),
      ],
      sideLinks: const [],
    );
    final points = MapLayoutEngine.place(
      g,
      layout: MapLayout.tree,
      spacing: 120,
    );
    final order = ['z', 'a', 'm', 'n'];
    for (var i = 0; i + 1 < order.length; i++) {
      expect(
        points[order[i]]!.x,
        lessThan(points[order[i + 1]]!.x),
        reason: '${order[i]} before ${order[i + 1]}',
      );
    }
  });

  _arrangementRules();
}

// ---- Phase 7d arrangement rules (T112) -------------------------------------

final _at = DateTime.utc(2026, 12, 8);

/// 1 central idea, 6 main ideas with 3-8 children, a few deeper ideas and one
/// detached idea. Titles have different lengths so the sizes differ.
MapGraph _referenceMap({bool sideLink = false}) {
  final parents = <String, String>{};
  final titles = <String, String>{'center': 'Project'};
  for (var m = 1; m <= 6; m++) {
    parents['m$m'] = 'center';
    titles['m$m'] = 'Main idea number $m${'x' * (m * 3)}';
    for (var c = 1; c <= m + 2; c++) {
      parents['m${m}_$c'] = 'm$m';
      titles['m${m}_$c'] = 'Child ${'w' * (c * 2)}';
    }
  }
  for (final id in ['m2_1_a', 'm2_1_b']) {
    parents[id] = 'm2_1';
    titles[id] = 'Deep $id long title here';
  }
  for (final id in ['m4_2_a', 'm4_2_b', 'm4_2_c']) {
    parents[id] = 'm4_2';
    titles[id] = 'Deep $id';
  }
  parents['m4_2_a_x'] = 'm4_2_a';
  titles['m4_2_a_x'] = 'Deepest';
  titles['det'] = 'Detached idea';
  return _graph(titles, parents, sideLink: sideLink);
}

MapGraph _graph(
  Map<String, String> titles,
  Map<String, String> parents, {
  bool sideLink = false,
}) => MapGraph(
  map: MindMap(
    ownerId: 'owner',
    id: 'map',
    title: 'Map',
    centralNodeId: 'center',
    revisionId: 'v',
    createdAt: _at,
    updatedAt: _at,
  ),
  nodes: [
    for (final entry in titles.entries)
      MindMapNode(
        ownerId: 'owner',
        mapId: 'map',
        id: entry.key,
        kind: entry.key == 'center'
            ? MindMapNodeKind.central
            : MindMapNodeKind.branch,
        title: entry.value,
        x: 3,
        y: 4,
        revisionId: 'v',
        createdAt: _at,
        updatedAt: _at,
      ),
  ],
  parentSlots: [
    for (final entry in parents.entries)
      ParentSlot(
        ownerId: 'owner',
        mapId: 'map',
        childNodeId: entry.key,
        parentNodeId: entry.value,
        revisionId: 'v',
        updatedAt: _at,
      ),
  ],
  sideLinks: sideLink
      ? [
          SideLink(
            ownerId: 'owner',
            mapId: 'map',
            firstNodeId: 'm1_1',
            secondNodeId: 'm6_8',
            revisionId: 'v',
            updatedAt: _at,
          ),
        ]
      : const [],
);

class _Box {
  _Box(this.id, this.cx, this.cy, this.w, this.h);
  final String id;
  final double cx;
  final double cy;
  final double w;
  final double h;
  double get left => cx - w / 2;
  double get right => cx + w / 2;
  double get top => cy - h / 2;
  double get bottom => cy + h / 2;
}

class _Placed {
  _Placed(this.graph, this.layout, this.rtl)
    : points = MapLayoutEngine.place(
        graph,
        layout: layout,
        spacing: 120,
        rtl: rtl,
      ) {
    final levels = MapLevelLook.levelsOf(graph);
    for (final node in graph.nodes) {
      final size = MapNodeSizing.estimate(node, levels[node.id]!);
      final p = points[node.id]!;
      boxes[node.id] = _Box(node.id, p.x, p.y, size.width, size.height);
    }
    for (final slot in graph.parentSlots) {
      parent[slot.childNodeId] = slot.parentNodeId;
      (kids[slot.parentNodeId] ??= []).add(slot.childNodeId);
    }
    for (final list in kids.values) {
      list.sort();
    }
  }

  final MapGraph graph;
  final MapLayout layout;
  final bool rtl;
  final Map<String, MapPoint> points;
  final boxes = <String, _Box>{};
  final parent = <String, String>{};
  final kids = <String, List<String>>{};

  _Box box(String id) => boxes[id]!;

  /// Mirrors a value back to the left-to-right frame.
  double ltrX(double x) => rtl ? -x : x;

  List<String> subtree(String id) => [
    id,
    for (final c in kids[id] ?? const <String>[]) ...subtree(c),
  ];

  /// The ideas of the arrangement without the detached one.
  List<String> get tree => subtree('center');

  (double, double) span(Iterable<String> ids) => (
    ids.map((i) => box(i).left).reduce(math.min),
    ids.map((i) => box(i).right).reduce(math.max),
  );

  (double, double) vspan(Iterable<String> ids) => (
    ids.map((i) => box(i).top).reduce(math.min),
    ids.map((i) => box(i).bottom).reduce(math.max),
  );

  int depth(String id) {
    var d = 0;
    for (var c = id; parent.containsKey(c); c = parent[c]!) {
      d++;
    }
    return d;
  }
}

bool _overlap(_Box a, _Box b, double margin) =>
    a.left - margin < b.right &&
    b.left - margin < a.right &&
    a.top - margin < b.bottom &&
    b.top - margin < a.bottom;

bool _segmentHits(double ax, double ay, double bx, double by, _Box box) {
  for (var i = 0; i <= 400; i++) {
    final t = i / 400;
    final x = ax + (bx - ax) * t;
    final y = ay + (by - ay) * t;
    if (x > box.left + 0.5 &&
        x < box.right - 0.5 &&
        y > box.top + 0.5 &&
        y < box.bottom - 0.5) {
      return true;
    }
  }
  return false;
}

void _arrangementRules() {
  const layouts = [
    MapLayout.tree,
    MapLayout.horizontal,
    MapLayout.vertical,
    MapLayout.radial,
  ];
  for (final layout in layouts) {
    for (final rtl in [false, true]) {
      final label = '${layout.name} ${rtl ? 'RTL' : 'LTR'}';
      group('reference map, $label', () {
        late _Placed p;
        setUp(() => p = _Placed(_referenceMap(), layout, rtl));

        test('no two ideas overlap (margin 8)', () {
          final ids = p.boxes.keys.toList();
          for (var i = 0; i < ids.length; i++) {
            for (var j = i + 1; j < ids.length; j++) {
              expect(
                _overlap(p.box(ids[i]), p.box(ids[j]), 8),
                isFalse,
                reason: '${ids[i]} overlaps ${ids[j]}',
              );
            }
          }
        });

        test('no parent line passes through another idea', () {
          for (final entry in p.parent.entries) {
            final a = p.box(entry.value);
            final b = p.box(entry.key);
            for (final other in p.boxes.values) {
              if (other.id == a.id || other.id == b.id) continue;
              var hit = false;
              if (layout == MapLayout.radial) {
                hit = _segmentHits(a.cx, a.cy, b.cx, b.cy, other);
              } else {
                // Tree, vertical and horizontal lines leave the parent, run
                // through the gap between the two rows (or columns) and enter
                // the child.
                final ids = p.tree;
                final here = ids.where((i) => p.depth(i) == p.depth(a.id));
                final next = ids.where((i) => p.depth(i) == p.depth(b.id));
                if (layout == MapLayout.tree) {
                  final from = p.vspan(here).$2;
                  final to = p.vspan(next).$1;
                  final mid = (from + to) / 2;
                  hit =
                      _segmentHits(a.cx, a.bottom, a.cx, mid, other) ||
                      _segmentHits(a.cx, mid, b.cx, mid, other) ||
                      _segmentHits(b.cx, mid, b.cx, b.top, other);
                } else if (layout == MapLayout.vertical) {
                  final down = b.cy > a.cy;
                  final sameSide = ids.where(
                    (i) => p.box(i).cy.sign == b.cy.sign,
                  );
                  final hereSide = here.where(
                    (i) => i == 'center' || sameSide.contains(i),
                  );
                  final nextSide = next.where(sameSide.contains);
                  final from = down
                      ? p.vspan(hereSide).$2
                      : p.vspan(hereSide).$1;
                  final to = down ? p.vspan(nextSide).$1 : p.vspan(nextSide).$2;
                  final mid = (from + to) / 2;
                  final startY = down ? a.bottom : a.top;
                  final endY = down ? b.top : b.bottom;
                  hit =
                      _segmentHits(a.cx, startY, a.cx, mid, other) ||
                      _segmentHits(a.cx, mid, b.cx, mid, other) ||
                      _segmentHits(b.cx, mid, b.cx, endY, other);
                } else {
                  final outward = b.cx > a.cx;
                  final sameSide = ids.where(
                    (i) => p.box(i).cx.sign == b.cx.sign,
                  );
                  final hereSide = here.where(
                    (i) => i == 'center' || sameSide.contains(i),
                  );
                  final nextSide = next.where(sameSide.contains);
                  final from = outward
                      ? p.span(hereSide).$2
                      : p.span(hereSide).$1;
                  final to = outward
                      ? p.span(nextSide).$1
                      : p.span(nextSide).$2;
                  final mid = (from + to) / 2;
                  final startX = outward ? a.right : a.left;
                  final endX = outward ? b.left : b.right;
                  hit =
                      _segmentHits(startX, a.cy, mid, a.cy, other) ||
                      _segmentHits(mid, a.cy, mid, b.cy, other) ||
                      _segmentHits(mid, b.cy, endX, b.cy, other);
                }
              }
              expect(
                hit,
                isFalse,
                reason: 'line ${entry.value}>${entry.key} crosses ${other.id}',
              );
            }
          }
        });

        test('the detached idea is apart and below the arrangement', () {
          final treeBottom = p.vspan(p.tree).$2;
          expect(p.box('det').top, closeTo(treeBottom + 90, 1e-6));
        });

        switch (layout) {
          case MapLayout.tree:
            test(
              'rows 70 then 58 apart, parents centered, branches 26 apart',
              () {
                final byDepth = <int, List<String>>{};
                for (final id in p.tree) {
                  (byDepth[p.depth(id)] ??= []).add(id);
                }
                for (var d = 0; d < byDepth.length - 1; d++) {
                  final (_, above) = p.vspan(byDepth[d]!);
                  final (below, _) = p.vspan(byDepth[d + 1]!);
                  expect(
                    below - above,
                    closeTo(d == 0 ? 70 : 58, 1e-6),
                    reason: 'row $d',
                  );
                }
                for (final entry in p.kids.entries) {
                  final first = p.box(entry.value.first).cx;
                  final last = p.box(entry.value.last).cx;
                  expect(
                    p.box(entry.key).cx,
                    closeTo((first + last) / 2, 1e-6),
                    reason: entry.key,
                  );
                  // Children go from the right in Arabic, from the left in
                  // English.
                  expect(
                    rtl ? first >= last : first <= last,
                    isTrue,
                    reason: entry.key,
                  );
                }
                final mains = p.kids['center']!;
                for (var i = 0; i + 1 < mains.length; i++) {
                  final a = p.span(p.subtree(mains[i]));
                  final b = p.span(p.subtree(mains[i + 1]));
                  final gap = rtl ? a.$1 - b.$2 : b.$1 - a.$2;
                  expect(gap, closeTo(26, 1e-6), reason: mains[i]);
                }
                // Siblings are 12 apart inside a branch (subtree edge to edge).
                final sib = p.kids['m3']!;
                for (var i = 0; i + 1 < sib.length; i++) {
                  final a = p.span(p.subtree(sib[i]));
                  final b = p.span(p.subtree(sib[i + 1]));
                  final gap = rtl ? a.$1 - b.$2 : b.$1 - a.$2;
                  expect(gap, closeTo(12, 1e-6), reason: sib[i]);
                }
              },
            );
            test('the detached idea sits at the last end', () {
              final (lo, hi) = p.span(p.tree);
              if (rtl) {
                expect(p.box('det').left, closeTo(lo, 1e-6));
              } else {
                expect(p.box('det').right, closeTo(hi, 1e-6));
              }
            });
          case MapLayout.horizontal:
            test('balanced sides, first group on the left in Arabic', () {
              int weight(String id) => p.subtree(id).length;
              final mains = p.kids['center']!;
              var right = 0;
              var left = 0;
              final onRight = <String>[];
              final onLeft = <String>[];
              for (final id in mains) {
                if (p.box(id).cx > 0) {
                  right += weight(id);
                  onRight.add(id);
                } else {
                  left += weight(id);
                  onLeft.add(id);
                }
              }
              final heaviest = mains.map(weight).reduce(math.max);
              expect((right - left).abs(), lessThanOrEqualTo(heaviest));
              final firstGroup = rtl ? onLeft : onRight;
              expect(firstGroup, contains(mains.first));
              expect((rtl ? onRight : onLeft), isNot(contains(mains.first)));
              // Every descendant stays on its main idea's side.
              for (final id in p.tree) {
                if (id == 'center') continue;
                var top = id;
                while (p.parent[top] != 'center') {
                  top = p.parent[top]!;
                }
                expect(
                  p.box(id).cx.sign,
                  p.box(top).cx.sign,
                  reason: '$id with $top',
                );
              }
            });
            test('first level 70 away, columns 58 apart, rows 12 and 26', () {
              final central = p.box('center');
              for (final side in [1.0, -1.0]) {
                final ids = [
                  for (final id in p.tree)
                    if (id != 'center' && p.box(id).cx.sign == side) id,
                ];
                if (ids.isEmpty) continue;
                // Distance from the central idea's edge to the first column.
                final near = ids
                    .where((id) => p.depth(id) == 1)
                    .map(
                      (id) => side > 0
                          ? p.box(id).left - central.right
                          : central.left - p.box(id).right,
                    )
                    .reduce(math.min);
                expect(near, closeTo(70, 1e-6));
                final maxDepth = ids.map(p.depth).reduce(math.max);
                for (var d = 1; d < maxDepth; d++) {
                  final here = ids.where((id) => p.depth(id) == d);
                  final next = ids.where((id) => p.depth(id) == d + 1);
                  final gap = side > 0
                      ? next.map((id) => p.box(id).left).reduce(math.min) -
                            here.map((id) => p.box(id).right).reduce(math.max)
                      : here.map((id) => p.box(id).left).reduce(math.min) -
                            next.map((id) => p.box(id).right).reduce(math.max);
                  expect(gap, closeTo(58, 1e-6), reason: 'column $d');
                }
              }
              // Vertical gaps between the leaves of one branch and between
              // main branches (subtree edge to edge).
              final onSide = [
                for (final id in p.kids['center']!)
                  if (p.box(id).cx.sign ==
                      p.box(p.kids['center']!.first).cx.sign)
                    id,
              ];
              for (var i = 0; i + 1 < onSide.length; i++) {
                final a = p.vspan(p.subtree(onSide[i]));
                final b = p.vspan(p.subtree(onSide[i + 1]));
                expect(b.$1 - a.$2, closeTo(26, 1e-6), reason: onSide[i]);
              }
              final sib = p.kids['m3']!;
              for (var i = 0; i + 1 < sib.length; i++) {
                final a = p.vspan(p.subtree(sib[i]));
                final b = p.vspan(p.subtree(sib[i + 1]));
                expect(b.$1 - a.$2, closeTo(12, 1e-6), reason: sib[i]);
              }
            });
          case MapLayout.vertical:
            test(
              'balanced above and below: 70 from center, rows 58, gaps 12 and 26',
              () {
                final central = p.box('center');
                for (final side in [1.0, -1.0]) {
                  final ids = [
                    for (final id in p.tree)
                      if (id != 'center' && p.box(id).cy.sign == side) id,
                  ];
                  if (ids.isEmpty) continue;
                  final near = ids
                      .where((id) => p.depth(id) == 1)
                      .map(
                        (id) => side > 0
                            ? p.box(id).top - central.bottom
                            : central.top - p.box(id).bottom,
                      )
                      .reduce(math.min);
                  expect(near, closeTo(70, 1e-6));
                  final maxDepth = ids.map(p.depth).reduce(math.max);
                  for (var d = 1; d < maxDepth; d++) {
                    final here = ids.where((id) => p.depth(id) == d);
                    final next = ids.where((id) => p.depth(id) == d + 1);
                    final gap = side > 0
                        ? next.map((id) => p.box(id).top).reduce(math.min) -
                              here
                                  .map((id) => p.box(id).bottom)
                                  .reduce(math.max)
                        : here.map((id) => p.box(id).top).reduce(math.min) -
                              next
                                  .map((id) => p.box(id).bottom)
                                  .reduce(math.max);
                    expect(gap, closeTo(58, 1e-6), reason: 'row $d');
                  }
                }
                final mains = p.kids['center']!;
                expect(p.box(mains.first).cy, greaterThan(0));
                for (final entry in p.kids.entries) {
                  if (entry.key == 'center') continue;
                  final first = p.box(entry.value.first).cx;
                  final last = p.box(entry.value.last).cx;
                  expect(
                    p.box(entry.key).cx,
                    closeTo((first + last) / 2, 1e-6),
                    reason: entry.key,
                  );
                }
                final onSide = [
                  for (final id in mains)
                    if (p.box(id).cy.sign == p.box(mains.first).cy.sign) id,
                ];
                for (var i = 0; i + 1 < onSide.length; i++) {
                  final a = p.span(p.subtree(onSide[i]));
                  final b = p.span(p.subtree(onSide[i + 1]));
                  final gap = rtl ? a.$1 - b.$2 : b.$1 - a.$2;
                  expect(gap, closeTo(26, 1e-6), reason: onSide[i]);
                }
                final sib = p.kids['m3']!;
                for (var i = 0; i + 1 < sib.length; i++) {
                  final a = p.span(p.subtree(sib[i]));
                  final b = p.span(p.subtree(sib[i + 1]));
                  final gap = rtl ? a.$1 - b.$2 : b.$1 - a.$2;
                  expect(gap, closeTo(12, 1e-6), reason: sib[i]);
                }
              },
            );
          default:
            test('sectors: descendants stay inside with a 4% margin', () {
              final mains = p.kids['center']!;
              double leaves(String id) {
                final k = p.kids[id] ?? const <String>[];
                return k.isEmpty
                    ? 1
                    : k.fold<double>(0, (s, c) => s + leaves(c));
              }

              final weights = [for (final m in mains) math.max(1.5, leaves(m))];
              final total = weights.reduce((a, b) => a + b);
              double angleOf(String id) {
                final b = p.box(id);
                // The horizontal axis is 1.25 times longer.
                final a = math.atan2(b.cy, p.ltrX(b.cx) / 1.25);
                return a;
              }

              var start = -math.pi / 2;
              for (var i = 0; i < mains.length; i++) {
                final sweep = 2 * math.pi * weights[i] / total;
                double norm(double a) {
                  var r = a - start;
                  while (r < -1e-9) {
                    r += 2 * math.pi;
                  }
                  while (r >= 2 * math.pi - 1e-9) {
                    r -= 2 * math.pi;
                  }
                  return r;
                }

                expect(norm(angleOf(mains[i])), closeTo(sweep / 2, 1e-6));
                for (final id in p.subtree(mains[i]).skip(1)) {
                  final r = norm(angleOf(id));
                  expect(r, greaterThanOrEqualTo(sweep * 0.04 - 1e-6));
                  expect(r, lessThanOrEqualTo(sweep * 0.96 + 1e-6));
                }
                start += sweep;
              }
              // Deeper levels sit farther from the center.
              for (final entry in p.parent.entries) {
                if (entry.key == 'det' || entry.value == 'center') continue;
                double dist(String id) => math.sqrt(
                  math.pow(p.box(id).cx / 1.25, 2) + math.pow(p.box(id).cy, 2),
                );
                expect(dist(entry.key), greaterThan(dist(entry.value)));
              }
            });
        }

        test('side links never change the placement', () {
          final withSide = _Placed(_referenceMap(sideLink: true), layout, rtl);
          expect(withSide.points, p.points);
        });

        test('every idea has a position and the result is stable', () {
          expect(p.points.length, p.graph.nodes.length);
          expect(_Placed(_referenceMap(), layout, rtl).points, p.points);
        });
      });
    }
  }

  test('Arabic mirrors every arrangement of the English one', () {
    for (final layout in layouts) {
      final ltr = _Placed(_referenceMap(), layout, false).points;
      final rtl = _Placed(_referenceMap(), layout, true).points;
      for (final id in ltr.keys) {
        expect(rtl[id]!.x, closeTo(-ltr[id]!.x, 1e-9), reason: '$layout $id');
        expect(rtl[id]!.y, closeTo(ltr[id]!.y, 1e-9));
      }
    }
  });

  test('a map with only the central idea sits at the origin', () {
    for (final layout in layouts) {
      final points = MapLayoutEngine.place(
        _graph({'center': 'Only'}, const {}),
        layout: layout,
        spacing: 120,
      );
      expect(points, {'center': const MapPoint(0, 0)});
    }
  });

  test('a branch with many children gets more room than one with few', () {
    final titles = {
      'center': 'C',
      'a': 'A',
      'b': 'B',
      for (var i = 0; i < 10; i++) 'a$i': 'x$i',
    };
    final parents = {
      'a': 'center',
      'b': 'center',
      for (var i = 0; i < 10; i++) 'a$i': 'a',
    };
    final p = _Placed(_graph(titles, parents), MapLayout.tree, false);
    final wide = p.span(p.subtree('a'));
    final narrow = p.span(p.subtree('b'));
    expect(wide.$2 - wide.$1, greaterThan((narrow.$2 - narrow.$1) * 3));
  });

  test('very wide levels still never overlap', () {
    final titles = {
      'center': 'C',
      for (var i = 0; i < 40; i++)
        'n${i.toString().padLeft(2, '0')}': 'Idea $i',
    };
    final parents = {
      for (var i = 0; i < 40; i++) 'n${i.toString().padLeft(2, '0')}': 'center',
    };
    for (final layout in layouts) {
      final p = _Placed(_graph(titles, parents), layout, false);
      final ids = p.boxes.keys.toList();
      for (var i = 0; i < ids.length; i++) {
        for (var j = i + 1; j < ids.length; j++) {
          expect(
            _overlap(p.box(ids[i]), p.box(ids[j]), 8),
            isFalse,
            reason: '$layout ${ids[i]} ${ids[j]}',
          );
        }
      }
    }
  });

  test('freeform keeps the saved positions of the reference map', () {
    final g = _referenceMap();
    final points = MapLayoutEngine.place(
      g,
      layout: MapLayout.freeform,
      spacing: 120,
    );
    for (final node in g.nodes) {
      expect(points[node.id], MapPoint(node.x, node.y));
    }
  });

  test('a custom size function feeds the layout', () {
    final g = _referenceMap();
    final points = MapLayoutEngine.place(
      g,
      layout: MapLayout.tree,
      spacing: 120,
      sizeOf: (node, level) => const MapNodeBox(300, 100),
    );
    final a = points['m1']!;
    final b = points['m2']!;
    expect((b.x - a.x).abs(), greaterThanOrEqualTo(300));
  });

  test('radial gives up growing after a few attempts and stays bounded', () {
    final crowded = MapGraph(
      map: MindMap(
        ownerId: 'owner',
        id: 'map',
        title: 'Map',
        centralNodeId: 'center',
        revisionId: 'v',
        createdAt: _at,
        updatedAt: _at,
      ),
      nodes: [
        for (final id in ['center', for (var i = 0; i < 60; i++) 'n$i'])
          MindMapNode(
            ownerId: 'owner',
            mapId: 'map',
            id: id,
            kind: id == 'center'
                ? MindMapNodeKind.central
                : MindMapNodeKind.branch,
            title: id,
            x: 0,
            y: 0,
            revisionId: 'v',
            createdAt: _at,
            updatedAt: _at,
          ),
      ],
      parentSlots: [
        for (var i = 0; i < 60; i++)
          ParentSlot(
            ownerId: 'owner',
            mapId: 'map',
            childNodeId: 'n$i',
            parentNodeId: 'center',
            revisionId: 'v',
            updatedAt: _at,
          ),
      ],
      sideLinks: const [],
    );
    final points = MapLayoutEngine.place(
      crowded,
      layout: MapLayout.radial,
      spacing: 120,
      sizeOf: (node, level) => const MapNodeBox(400, 300),
    );
    expect(points, hasLength(61));
    final far = points.values.map((p) => math.max(p.x.abs(), p.y.abs()));
    expect(far.reduce(math.max), lessThan(8000));
  });
}
