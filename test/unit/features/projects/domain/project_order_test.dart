import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/domain/project_order.dart';

void main() {
  test('first row, and the ends', () {
    expect(ProjectOrder.between(null, null).key, ProjectOrder.step);
    expect(ProjectOrder.between(5, null).key, 5 + ProjectOrder.step);
    expect(ProjectOrder.between(null, 5).key, 5 - ProjectOrder.step);
  });

  test('between two neighbours is the midpoint', () {
    final r = ProjectOrder.between(1, 3);
    expect(r.key, 2);
    expect(r.needsRenumber, isFalse);
  });

  test('a gap under 1e-6 asks for a renumbering', () {
    final r = ProjectOrder.between(1, 1 + 5e-7);
    expect(r.needsRenumber, isTrue);
    expect(r.key, isNull);
    expect(ProjectOrder.between(2, 2).needsRenumber, isTrue);
    expect(ProjectOrder.between(1, 1 + 2e-6).needsRenumber, isFalse);
  });

  test('non-finite neighbours are rejected', () {
    expect(() => ProjectOrder.between(double.nan, 1), throwsArgumentError);
  });

  test('place gives one key when there is room', () {
    final p = ProjectOrder.place([10, 20, 30], 1);
    expect(p.key, 15);
    expect(p.needsRenumber, isFalse);
    expect(p.siblingKeys, isNull);
    expect(ProjectOrder.place([10, 20], 0).key, 10 - ProjectOrder.step);
    expect(ProjectOrder.place([10, 20], 2).key, 20 + ProjectOrder.step);
    expect(ProjectOrder.place(<double>[], 0).key, ProjectOrder.step);
  });

  test('place renumbers when the gap is too small', () {
    final p = ProjectOrder.place([1, 1 + 1e-7, 9], 1);
    expect(p.needsRenumber, isTrue);
    // four slots: the moved row takes index 1, siblings the others.
    expect(p.key, 2000);
    expect(p.siblingKeys, [1000, 3000, 4000]);
  });

  test('place rejects an index outside 0..length', () {
    expect(() => ProjectOrder.place([1], 2), throwsRangeError);
    expect(() => ProjectOrder.place([1], -1), throwsRangeError);
  });

  test('renumbered is evenly spaced', () {
    expect(ProjectOrder.renumbered(3), [1000, 2000, 3000]);
    expect(ProjectOrder.renumbered(0), isEmpty);
  });
}
