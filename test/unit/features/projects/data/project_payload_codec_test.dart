import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/data/project_payload_codec.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';

void main() {
  const codec = ProjectPayloadCodec();
  final created = DateTime.utc(2026, 12, 1, 8);
  final updated = DateTime.utc(2026, 12, 2, 9, 30, 15, 123, 456);

  final project = Project.create(
    id: 'p-1',
    accountId: 'owner-1',
    name: 'Launch',
    description: 'Ship it',
    startDate: DateTime(2026, 12, 20),
    deadline: DateTime.utc(2026, 12, 30, 10),
    deadlineUtcOffsetMinutes: 120,
    linkedMapId: 'map-1',
    createdAt: created,
    updatedAt: updated,
  );
  final branch = ProjectItem.create(
    id: 'b-1',
    accountId: 'owner-1',
    projectId: 'p-1',
    kind: ProjectItemKind.branch,
    parentBranchId: 'b-0',
    title: 'Design',
    startDate: DateTime(2026, 12, 21),
    deadline: DateTime.utc(2026, 12, 28, 10),
    deadlineUtcOffsetMinutes: -300,
    sortKey: 1500.25,
    createdAt: created,
    updatedAt: updated,
  );
  final note = ProjectItem.create(
    id: 'n-1',
    accountId: 'owner-1',
    projectId: 'p-1',
    kind: ProjectItemKind.note,
    title: 'Remember',
    sortKey: 1,
    createdAt: created,
    updatedAt: updated,
    deletedAt: updated,
  );

  Map<String, dynamic> decoded(String payload) =>
      jsonDecode(payload) as Map<String, dynamic>;

  test('a project round-trips with every field', () {
    final payload = codec.encodeProject(project);
    expect(codec.decodeProject(payload), project);
    expect(decoded(payload).keys.toSet(), {
      'id',
      'ownerId',
      'name',
      'description',
      'startDate',
      'deadline',
      'deadlineUtcOffsetMinutes',
      'linkedMapId',
      'createdAt',
      'updatedAt',
      'deletedAt',
    });
  });

  test('items round-trip, deleted ones included', () {
    expect(codec.decodeItem(codec.encodeItem(branch)), branch);
    expect(codec.decodeItem(codec.encodeItem(note)), note);
    expect(decoded(codec.encodeItem(branch)).keys.toSet(), {
      'id',
      'ownerId',
      'projectId',
      'kind',
      'parentBranchId',
      'title',
      'startDate',
      'deadline',
      'deadlineUtcOffsetMinutes',
      'sortKey',
      'createdAt',
      'updatedAt',
      'deletedAt',
    });
  });

  test('days, instants and the key use the wire shapes', () {
    final map = decoded(codec.encodeItem(branch));
    expect(map['startDate'], '2026-12-21');
    expect(map['deadline'], '2026-12-28T10:00:00.000Z');
    expect(map['updatedAt'], '2026-12-02T09:30:15.123456Z');
    expect(map['sortKey'], 1500.25);
    expect(map['kind'], 'branch');
    expect(decoded(codec.encodeItem(note))['deletedAt'], map['updatedAt']);
  });

  test('the base version never goes into a payload', () {
    expect(codec.encodeProject(project), isNot(contains('_syncBaseUpdatedAt')));
    expect(codec.encodeItem(branch), isNot(contains('_syncBaseUpdatedAt')));
    final withBase = decoded(codec.encodeProject(project))
      ..['_syncBaseUpdatedAt'] = '2026-12-01T00:00:00.000Z';
    expect(
      () => codec.decodeProject(jsonEncode(withBase)),
      throwsFormatException,
    );
  });

  group('strict decoding', () {
    Map<String, dynamic> itemMap() => decoded(codec.encodeItem(branch));
    Map<String, dynamic> projectMap() => decoded(codec.encodeProject(project));

    test('rejects a payload that is not an object', () {
      expect(() => codec.decodeProject('[]'), throwsFormatException);
      expect(() => codec.decodeItem('"x"'), throwsFormatException);
    });

    test('rejects missing and wrongly typed required fields', () {
      for (final key in ['id', 'ownerId', 'name', 'createdAt', 'updatedAt']) {
        final map = projectMap()..remove(key);
        expect(
          () => codec.decodeProject(jsonEncode(map)),
          throwsFormatException,
          reason: 'missing $key',
        );
      }
      expect(
        () => codec.decodeProject(jsonEncode(projectMap()..['name'] = 4)),
        throwsFormatException,
      );
      expect(
        () => codec.decodeItem(jsonEncode(itemMap()..['sortKey'] = '1')),
        throwsFormatException,
      );
      expect(
        () => codec.decodeItem(jsonEncode(itemMap()..['kind'] = 'task')),
        throwsFormatException,
      );
      expect(
        () => codec.decodeItem(jsonEncode(itemMap()..remove('projectId'))),
        throwsFormatException,
      );
      expect(
        () => codec.decodeProject(
          jsonEncode(projectMap()..['deadlineUtcOffsetMinutes'] = 1.5),
        ),
        throwsFormatException,
      );
    });

    test('rejects bad days and instants without a zone', () {
      for (final bad in ['2026-13-01', '2026-2-3', '2026-02-30', 'tomorrow']) {
        expect(
          () => codec.decodeProject(
            jsonEncode(projectMap()..['startDate'] = bad),
          ),
          throwsFormatException,
          reason: bad,
        );
      }
      expect(
        () => codec.decodeProject(
          jsonEncode(projectMap()..['updatedAt'] = '2026-12-02T09:30:15'),
        ),
        throwsFormatException,
      );
    });

    test('rejects what the domain rejects', () {
      expect(
        () => codec.decodeProject(jsonEncode(projectMap()..['name'] = '  ')),
        throwsFormatException,
      );
      expect(
        () =>
            codec.decodeItem(jsonEncode(itemMap()..['parentBranchId'] = 'b-1')),
        throwsFormatException,
        reason: 'an item is not its own parent',
      );
      expect(
        () => codec.decodeItem(
          jsonEncode(itemMap()..['deletedAt'] = '2026-12-05T00:00:00.000Z'),
        ),
        throwsFormatException,
        reason: 'deletedAt must equal updatedAt',
      );
    });
  });
}
