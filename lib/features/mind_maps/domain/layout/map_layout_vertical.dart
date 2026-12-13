import 'map_layout_core.dart';

/// Vertical: an indented outline below the central idea.
abstract final class MapVerticalLayout {
  static const double _verticalIndent = 44;
  static const double _verticalRowGap = 10;
  static const double _verticalMainGap = 18;
  static const double _verticalCentralGap = 26;

  static Map<String, MapPoint> place(MapLayoutForest f) {
    final root = f.mainRoot;
    final placed = <String, MapPoint>{root: const MapPoint(0, 0)};
    var cursor = f.h(root) / 2;
    void row(String id, int depth, double gap) {
      final top = cursor + gap;
      placed[id] = MapPoint(
        depth * _verticalIndent * f.k + f.w(id) / 2,
        top + f.h(id) / 2,
      );
      cursor = top + f.h(id);
      for (final child in f.kids[id]!) {
        row(child, depth + 1, _verticalRowGap * f.k);
      }
    }

    var firstMain = true;
    for (final child in f.kids[root]!) {
      final gap = firstMain ? _verticalCentralGap : _verticalMainGap;
      firstMain = false;
      row(child, 1, gap * f.k);
    }
    var firstDetached = true;
    for (final detachedRoot in f.detached) {
      row(
        detachedRoot,
        0,
        (firstDetached
                ? MapLayoutCore.detachedGap
                : MapLayoutCore.detachedStackGap) *
            f.k,
      );
      firstDetached = false;
    }
    return placed;
  }
}
