import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import 'project_test_support.dart';

void main() {
  final project = makeProject();

  ProjectTree tree(List<ProjectItem> items, [List<Task> tasks = const []]) =>
      ProjectTree.build(project: project, items: items, tasks: tasks);

  test('top level holds rows without a parent, in order', () {
    final t = tree(
      [branch('b2', key: 2), branch('b1'), note('n1', key: 3)],
      [task('t1', key: 0)],
    );
    expect(t.topBranches.map((b) => b.id), ['b1', 'b2']);
    expect(t.topTasks.map((x) => x.id), ['t1']);
    expect(t.topNotes.map((n) => n.id), ['n1']);
    expect(t.nodesIn(null).map((n) => n.id), ['t1', 'b1', 'b2', 'n1']);
    expect(t.nodesIn(null).map((n) => n.kind), [
      ProjectNodeKind.task,
      ProjectNodeKind.branch,
      ProjectNodeKind.branch,
      ProjectNodeKind.note,
    ]);
  });

  test('ties break on createdAt then id', () {
    final t = tree([
      branch('c', created: DateTime.utc(2026, 12, 2)),
      branch('b', created: DateTime.utc(2026, 12)),
      branch('a', created: DateTime.utc(2026, 12, 2)),
    ]);
    expect(t.topBranches.map((b) => b.id), ['b', 'a', 'c']);
  });

  test('children, lookups, ancestors and descendants', () {
    final t = tree(
      [
        branch('b1'),
        branch('b2', parent: 'b1', key: 2),
        branch('b3', parent: 'b2'),
        note('n1', parent: 'b2', key: 5),
      ],
      [
        task('t1', parent: 'b1'),
        task('t2', parent: 'b3'),
        task('t3', parent: 'b2', key: 3),
      ],
    );
    expect(t.branchesIn('b1').map((b) => b.id), ['b2']);
    expect(t.tasksIn('b1').map((x) => x.id), ['t1']);
    expect(t.notesIn('b2').map((n) => n.id), ['n1']);
    expect(t.itemById('n1')!.isNote, isTrue);
    expect(t.branchById('n1'), isNull);
    expect(t.branchById('b2'), isNotNull);
    expect(t.taskById('t2')!.id, 't2');
    expect(t.taskById('zzz'), isNull);
    expect(t.ancestorsOf('t2').map((b) => b.id), ['b3', 'b2', 'b1']);
    expect(t.ancestorsOf('b1'), isEmpty);
    expect(t.descendantsOf('b1').map((n) => n.id), [
      't1',
      'b2',
      'b3',
      't2',
      't3',
      'n1',
    ]);
    expect(t.tasksUnder('b2').map((x) => x.id), ['t2', 't3']);
    expect(t.descendantsOf('missing'), isEmpty);
    expect(t.isSameOrDescendant('b3', 'b1'), isTrue);
    expect(t.isSameOrDescendant('b1', 'b3'), isFalse);
    expect(t.isSameOrDescendant('b1', 'b1'), isTrue);
  });

  test('deleted records and other projects are ignored', () {
    final t = tree(
      [
        branch('b1'),
        branch('gone').markDeleted(DateTime.utc(2026, 12, 5)),
        branch('other', projectId: 'p2'),
      ],
      [
        task('t1', parent: 'b1'),
        task('t2').markDeleted(DateTime.utc(2026, 12, 5)),
        task('t3', projectId: 'p2'),
        standaloneTask('s1'),
      ],
    );
    expect(t.allBranches.map((b) => b.id), ['b1']);
    expect(t.allTasks.map((x) => x.id), ['t1']);
    expect(t.contains('gone'), isFalse);
    expect(t.contains('s1'), isFalse);
  });

  test('a missing or deleted parent shows at the top level', () {
    final t = tree(
      [
        branch('b1').markDeleted(DateTime.utc(2026, 12, 5)),
        branch('b2', parent: 'b1'),
        branch('b3', parent: 'nowhere', key: 2),
        branch('b4', parent: 'other-project-branch', key: 3),
      ],
      [task('t1', parent: 'b1'), task('t2', parent: 'n1', key: 2)],
    );
    expect(t.topBranches.map((b) => b.id), ['b2', 'b3', 'b4']);
    expect(t.topTasks.map((x) => x.id), ['t1', 't2']);
    expect(t.parentOf('b2'), isNull);
    expect(t.ancestorsOf('t1'), isEmpty);
  });

  test('a note cannot be a parent', () {
    final t = tree([note('n1'), branch('b1', parent: 'n1')]);
    expect(t.topBranches.map((b) => b.id), ['b1']);
  });

  test('a two-branch cycle puts the smallest id at the top', () {
    final t = tree(
      [branch('b', parent: 'a'), branch('a', parent: 'b')],
      [task('t', parent: 'b')],
    );
    expect(t.topBranches.map((x) => x.id), ['a']);
    expect(t.branchesIn('a').map((x) => x.id), ['b']);
    expect(t.ancestorsOf('t').map((x) => x.id), ['b', 'a']);
  });

  test('a longer cycle with a tail breaks once', () {
    // tail -> c -> a -> b -> c
    final t = tree([
      branch('tail', parent: 'c'),
      branch('c', parent: 'b'),
      branch('b', parent: 'a'),
      branch('a', parent: 'c'),
    ]);
    expect(t.topBranches.map((x) => x.id), ['a']);
    expect(t.descendantsOf('a').map((x) => x.id), ['b', 'c', 'tail']);
    expect(t.allBranches.length, 4);
  });

  test('500 items build quickly', () {
    final items = <ProjectItem>[
      for (var i = 0; i < 250; i++)
        branch(
          'b${i.toString().padLeft(3, '0')}',
          parent: i == 0 ? null : 'b${(i ~/ 2).toString().padLeft(3, '0')}',
          key: i.toDouble(),
        ),
    ];
    final tasks = <Task>[
      for (var i = 0; i < 250; i++)
        task('t$i', parent: 'b${(i % 250).toString().padLeft(3, '0')}'),
    ];
    final watch = Stopwatch()..start();
    final t = tree(items, tasks);
    final done = tasks.length; // keep tasks used
    expect(t.itemCount, 250 + done);
    expect(t.tasksUnder('b000').length, 250);
    expect(t.ancestorsOf('t249').length, greaterThan(0));
    watch.stop();
    expect(watch.elapsedMilliseconds, lessThan(100));
  });

  test('project is kept', () {
    expect(tree([]).project, isA<Project>());
  });
}
