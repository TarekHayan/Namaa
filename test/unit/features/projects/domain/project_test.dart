import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

final _t0 = DateTime.utc(2026, 12, 1, 8);
final _t1 = DateTime.utc(2026, 12, 2, 8);

Project _project({
  String id = 'p1',
  String name = 'Plan',
  DateTime? startDate,
  DateTime? deadline,
  int? offset,
  DateTime? updatedAt,
  DateTime? deletedAt,
  DateTime? createdAt,
}) => Project.create(
  id: id,
  accountId: 'a',
  name: name,
  createdAt: createdAt ?? _t0,
  startDate: startDate,
  deadline: deadline,
  deadlineUtcOffsetMinutes: offset,
  updatedAt: updatedAt,
  deletedAt: deletedAt,
);

ProjectItem _item({
  String id = 'i1',
  ProjectItemKind kind = ProjectItemKind.branch,
  String title = 'Branch',
  String? parent,
  double sortKey = 1,
  DateTime? startDate,
  DateTime? deadline,
  int? offset,
}) => ProjectItem.create(
  id: id,
  accountId: 'a',
  projectId: 'p1',
  kind: kind,
  title: title,
  sortKey: sortKey,
  createdAt: _t0,
  parentBranchId: parent,
  startDate: startDate,
  deadline: deadline,
  deadlineUtcOffsetMinutes: offset,
);

void main() {
  group('Project', () {
    test('trims the name and keeps optional fields null', () {
      final p = _project(name: '  Plan  ');
      expect(p.name, 'Plan');
      expect(p.description, isNull);
      expect(p.startDate, isNull);
      expect(p.updatedAt, _t0);
      expect(p.isDeleted, isFalse);
    });

    test('rejects blank ids and name', () {
      expect(() => _project(id: ' '), throwsArgumentError);
      expect(() => _project(name: '  '), throwsArgumentError);
      expect(
        () => Project.create(id: 'p', accountId: '', name: 'x', createdAt: _t0),
        throwsArgumentError,
      );
    });

    test('requires UTC times and ordered versions', () {
      expect(
        () => _project(createdAt: DateTime(2026, 12)),
        throwsArgumentError,
      );
      expect(
        () => _project(updatedAt: _t0.subtract(const Duration(hours: 1))),
        throwsArgumentError,
      );
    });

    test('start is a day; deadline before the start day is rejected', () {
      final p = _project(
        startDate: DateTime(2026, 12, 10, 15),
        deadline: DateTime.utc(2026, 12, 20, 12),
        offset: 120,
      );
      expect(p.startDate, DateTime(2026, 12, 10));
      expect(
        () => _project(
          startDate: DateTime(2026, 12, 10),
          deadline: DateTime.utc(2026, 12, 9, 12),
          offset: 0,
        ),
        throwsArgumentError,
      );
    });

    test('the offset decides which day the deadline falls on', () {
      // 22:30 UTC on the 9th is already the 10th at +120.
      final p = _project(
        startDate: DateTime(2026, 12, 10),
        deadline: DateTime.utc(2026, 12, 9, 22, 30),
        offset: 120,
      );
      expect(p.deadline, DateTime.utc(2026, 12, 9, 22, 30));
      expect(
        () => _project(
          startDate: DateTime(2026, 12, 10),
          deadline: DateTime.utc(2026, 12, 9, 22, 30),
          offset: 0,
        ),
        throwsArgumentError,
      );
    });

    test('an offset needs a deadline', () {
      expect(() => _project(offset: 60), throwsArgumentError);
    });

    test('markDeleted sets deletedAt equal to updatedAt', () {
      final d = _project().markDeleted(_t1);
      expect(d.deletedAt, _t1);
      expect(d.updatedAt, _t1);
      expect(d.isDeleted, isTrue);
      expect(() => _project().markDeleted(DateTime(2026)), throwsArgumentError);
    });

    test('deletedAt must equal updatedAt', () {
      expect(
        () => _project(
          updatedAt: _t1,
          deletedAt: _t0.add(const Duration(days: 5)),
        ),
        throwsArgumentError,
      );
    });

    test('copyWith keeps, changes and clears values', () {
      final p = _project(deadline: DateTime.utc(2026, 12, 20), offset: 0);
      final changed = p.copyWith(
        name: 'New',
        description: 'd',
        deadline: null,
        deadlineUtcOffsetMinutes: null,
        updatedAt: _t1,
      );
      expect(changed.name, 'New');
      expect(changed.description, 'd');
      expect(changed.deadline, isNull);
      expect(changed.updatedAt, _t1);
      expect(p.copyWith(), p);
      expect(p.copyWith(name: 'x'), isNot(p));
      expect(p.copyWith().hashCode, p.hashCode);
    });
  });

  group('ProjectItem', () {
    test('a branch keeps its dates and trims the title', () {
      final b = _item(
        title: ' Design ',
        startDate: DateTime(2026, 12, 1, 9),
        deadline: DateTime.utc(2026, 12, 5),
        offset: 0,
      );
      expect(b.title, 'Design');
      expect(b.startDate, DateTime(2026, 12));
      expect(b.isBranch, isTrue);
    });

    test('rejects blank fields, self parent and non-finite key', () {
      expect(() => _item(title: ' '), throwsArgumentError);
      expect(() => _item(id: ''), throwsArgumentError);
      expect(() => _item(id: 'x', parent: 'x'), throwsArgumentError);
      expect(() => _item(parent: ' '), throwsArgumentError);
      expect(() => _item(sortKey: double.nan), throwsArgumentError);
      expect(() => _item(sortKey: double.infinity), throwsArgumentError);
    });

    test('a note has no dates', () {
      final note = _item(kind: ProjectItemKind.note, title: 'Remember');
      expect(note.isNote, isTrue);
      expect(
        () => _item(kind: ProjectItemKind.note, startDate: DateTime(2026, 12)),
        throwsArgumentError,
      );
      expect(
        () =>
            _item(kind: ProjectItemKind.note, deadline: DateTime.utc(2026, 12)),
        throwsArgumentError,
      );
    });

    test('deadline before the start is rejected', () {
      expect(
        () => _item(
          startDate: DateTime(2026, 12, 10),
          deadline: DateTime.utc(2026, 12),
          offset: 0,
        ),
        throwsArgumentError,
      );
    });

    test('kind and projectId are kept by copyWith; delete rules', () {
      final b = _item();
      final moved = b.copyWith(parentBranchId: 'x', sortKey: 5, updatedAt: _t1);
      expect(moved.kind, ProjectItemKind.branch);
      expect(moved.projectId, 'p1');
      expect(moved.parentBranchId, 'x');
      expect(moved.copyWith(parentBranchId: null).parentBranchId, isNull);
      expect(() => b.copyWith(parentBranchId: 'i1'), throwsArgumentError);
      final d = b.markDeleted(_t1);
      expect(d.deletedAt, d.updatedAt);
      expect(b.copyWith(), b);
      expect(b.copyWith().hashCode, b.hashCode);
    });
  });
}
