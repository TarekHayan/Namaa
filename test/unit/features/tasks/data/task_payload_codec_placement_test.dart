import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

void main() {
  const codec = TaskPayloadCodec();
  final createdAt = DateTime.utc(2026, 12, 14, 9);

  Task standalone() => Task.create(
    id: 't1',
    accountId: 'a1',
    title: 'Task',
    scheduledDate: DateTime(2026, 12, 14),
    createdAt: createdAt,
  );

  Map<String, dynamic> json(Task task) =>
      jsonDecode(codec.encode(task)) as Map<String, dynamic>;

  test('a payload with no placement has none of the new fields', () {
    final map = json(standalone());
    expect(map.containsKey('projectId'), isFalse);
    expect(map.containsKey('branchId'), isFalse);
    expect(map.containsKey('sortKey'), isFalse);
    expect(codec.decode(codec.encode(standalone())), standalone());
  });

  test('an old payload decodes as standalone', () {
    final map = json(standalone());
    expect(codec.decode(jsonEncode(map)).placement, isNull);
  });

  test('a placed dated task round trips', () {
    final task = Task.create(
      id: 't2',
      accountId: 'a1',
      title: 'Task',
      scheduledDate: DateTime(2026, 12, 15),
      placement: const TaskPlacement(
        projectId: 'p1',
        branchId: 'b1',
        sortKey: 2.25,
      ),
      createdAt: createdAt,
    );
    expect(codec.decode(codec.encode(task)), task);
  });

  test('a placed undated task round trips, with and without a branch', () {
    for (final branch in <String?>['b1', null]) {
      final task = Task.create(
        id: 't3',
        accountId: 'a1',
        title: 'Task',
        scheduledDate: null,
        placement: TaskPlacement(projectId: 'p1', branchId: branch, sortKey: 4),
        createdAt: createdAt,
      );
      final map = json(task);
      expect(map['scheduledDate'], isNull);
      expect(map.containsKey('branchId'), branch != null);
      expect(codec.decode(codec.encode(task)), task);
    }
  });

  test('is strict about the placement fields', () {
    final base = json(standalone());
    void rejects(Map<String, dynamic> extra) => expect(
      () => codec.decode(jsonEncode({...base, ...extra})),
      throwsFormatException,
    );
    rejects({'projectId': 'p1'});
    rejects({'sortKey': 1});
    rejects({'branchId': 'b1'});
    rejects({'projectId': 'p1', 'sortKey': 'x'});
    rejects({'projectId': ' ', 'sortKey': 1});
  });

  test('an undated payload without a placement is rejected', () {
    final map = json(standalone())..['scheduledDate'] = null;
    expect(() => codec.decode(jsonEncode(map)), throwsFormatException);
  });
}
