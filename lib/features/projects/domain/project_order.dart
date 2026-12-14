/// Sort-key helpers (research R5): a move writes one key, the midpoint of the
/// neighbours; siblings are renumbered only when the gap gets too small.
abstract final class ProjectOrder {
  /// The smallest gap between neighbours that is still split by a midpoint.
  static const double minGap = 1e-6;

  /// The distance between keys at the ends and after a renumbering.
  static const double step = 1000;

  /// The key for a row placed between [before] and [after] (either may be
  /// null at an end). When the gap is under [minGap], `key` is null and the
  /// siblings must be renumbered.
  static ({double? key, bool needsRenumber}) between(
    double? before,
    double? after,
  ) {
    for (final value in <double?>[before, after]) {
      if (value != null && !value.isFinite) {
        throw ArgumentError.value(value, 'neighbour', 'must be finite');
      }
    }
    if (before == null && after == null) {
      return (key: step, needsRenumber: false);
    }
    if (after == null) return (key: before! + step, needsRenumber: false);
    if (before == null) return (key: after - step, needsRenumber: false);
    if (after - before < minGap) return (key: null, needsRenumber: true);
    return (key: before + (after - before) / 2, needsRenumber: false);
  }

  /// Evenly spaced keys for [count] siblings: `step, 2*step, ...`.
  static List<double> renumbered(int count) {
    if (count < 0) throw ArgumentError.value(count, 'count', 'is negative');
    return List<double>.generate(count, (i) => step * (i + 1));
  }

  /// Where to put one row at [index] among siblings whose keys, in order, are
  /// [siblingKeys] (the moved row is not among them). [index] is 0 to length.
  static OrderPlacement place(List<double> siblingKeys, int index) {
    if (index < 0 || index > siblingKeys.length) {
      throw RangeError.range(index, 0, siblingKeys.length, 'index');
    }
    final result = between(
      index == 0 ? null : siblingKeys[index - 1],
      index == siblingKeys.length ? null : siblingKeys[index],
    );
    if (!result.needsRenumber) {
      return OrderPlacement._(key: result.key!, siblingKeys: null);
    }
    final all = renumbered(siblingKeys.length + 1);
    final siblings = <double>[...all]..removeAt(index);
    return OrderPlacement._(key: all[index], siblingKeys: siblings);
  }
}

/// The outcome of [ProjectOrder.place].
final class OrderPlacement {
  const OrderPlacement._({required this.key, required this.siblingKeys});

  /// The key of the moved row.
  final double key;

  /// New keys for the existing siblings, in their order, when they had to be
  /// renumbered; null when only the moved row changes.
  final List<double>? siblingKeys;

  bool get needsRenumber => siblingKeys != null;
}
