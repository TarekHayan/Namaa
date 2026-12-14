import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 14, 9);
  final later = DateTime.utc(2026, 12, 14, 10);
  const place = TaskPlacement(projectId: 'p1', branchId: 'b1', sortKey: 1.5);

  Task build({DateTime? date, TaskPlacement? placement}) => Task.create(
    id: 't1',
    accountId: 'a1',
    title: 'Task',
    scheduledDate: date,
    placement: placement,
    createdAt: createdAt,
  );

  group('TaskPlacement', () {
    test('has value equality', () {
      expect(
        place,
        const TaskPlacement(projectId: 'p1', branchId: 'b1', sortKey: 1.5),
      );
      expect(
        place.hashCode,
        const TaskPlacement(
          projectId: 'p1',
          branchId: 'b1',
          sortKey: 1.5,
        ).hashCode,
      );
      expect(
        place == const TaskPlacement(projectId: 'p1', sortKey: 1.5),
        isFalse,
      );
    });

    test('rejects blank ids and non-finite keys', () {
      expect(
        () => const TaskPlacement(projectId: ' ', sortKey: 1).validate(),
        throwsArgumentError,
      );
      expect(
        () => const TaskPlacement(
          projectId: 'p',
          branchId: ' ',
          sortKey: 1,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () =>
            TaskPlacement(projectId: 'p', sortKey: double.infinity).validate(),
        throwsArgumentError,
      );
      expect(
        () => build(
          date: DateTime(2026, 12, 14),
          placement: TaskPlacement(projectId: 'p', sortKey: double.nan),
        ),
        throwsA(anything),
      );
    });
  });

  group('Task placement rules', () {
    test('a standalone task needs a date', () {
      expect(() => build(), throwsArgumentError);
      expect(build(date: DateTime(2026, 12, 14)).placement, isNull);
    });

    test('a placed task may have no date', () {
      final task = build(placement: place);
      expect(task.scheduledDate, isNull);
      expect(task.placement, place);
      expect(task.isProjectTask, isTrue);
    });

    test('an edit may change branch and sort key', () {
      final task = build(placement: place);
      final moved = task.copyWith(
        placement: place.moved(branchId: null, sortKey: 3),
        updatedAt: later,
      );
      expect(moved.placement!.branchId, isNull);
      expect(moved.placement!.sortKey, 3);
      expect(moved.placement!.projectId, 'p1');
    });

    test('an edit cannot add, remove or move to another project', () {
      final placed = build(placement: place);
      final standalone = build(date: DateTime(2026, 12, 14));
      expect(() => placed.copyWith(placement: null), throwsArgumentError);
      expect(() => standalone.copyWith(placement: place), throwsArgumentError);
      expect(
        () => placed.copyWith(
          placement: const TaskPlacement(projectId: 'p2', sortKey: 1),
        ),
        throwsArgumentError,
      );
    });

    test('clearing the date of a standalone task is rejected', () {
      expect(
        () => build(date: DateTime(2026, 12, 14)).copyWith(scheduledDate: null),
        throwsArgumentError,
      );
    });
  });
}
