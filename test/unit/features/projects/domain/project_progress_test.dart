import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_progress.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import 'project_test_support.dart';

ProjectProgress _progress(
  List<ProjectItem> items,
  List<Task> tasks, {
  Project? project,
}) => ProjectProgress.of(
  ProjectTree.build(
    project: project ?? makeProject(),
    items: items,
    tasks: tasks,
  ),
);

void main() {
  group('branch finished (FR-005)', () {
    test('empty branch is not finished', () {
      final p = _progress([branch('b')], []);
      expect(p.isBranchEmpty('b'), isTrue);
      expect(p.isBranchFinished('b'), isFalse);
    });

    test('a note alone does not make it non-empty', () {
      final p = _progress([branch('b'), note('n', parent: 'b')], []);
      expect(p.isBranchEmpty('b'), isTrue);
      expect(p.isBranchFinished('b'), isFalse);
    });

    test('all tasks finished means finished', () {
      final p = _progress(
        [branch('b')],
        [
          task('t1', parent: 'b', done: true),
          task('t2', parent: 'b', done: true),
        ],
      );
      expect(p.isBranchFinished('b'), isTrue);
      expect(p.isBranchEmpty('b'), isFalse);
      expect(p.branchProgress('b').done, 2);
    });

    test('one open task keeps it unfinished', () {
      final p = _progress(
        [branch('b')],
        [task('t1', parent: 'b', done: true), task('t2', parent: 'b')],
      );
      expect(p.isBranchFinished('b'), isFalse);
      expect(p.branchProgress('b').fraction, 0.5);
    });

    test('tasks at any depth count', () {
      final p = _progress(
        [branch('a'), branch('b', parent: 'a')],
        [task('t', parent: 'b', done: true)],
      );
      expect(p.isBranchFinished('b'), isTrue);
      expect(p.isBranchFinished('a'), isTrue);
    });

    test('an empty branch below keeps every branch above unfinished', () {
      final p = _progress(
        [branch('a'), branch('b', parent: 'a'), branch('c', parent: 'b')],
        [task('t', parent: 'a', done: true)],
      );
      expect(p.isBranchEmpty('c'), isTrue);
      expect(p.isBranchFinished('c'), isFalse);
      expect(p.isBranchFinished('b'), isFalse);
      expect(p.isBranchFinished('a'), isFalse);
    });

    test('branch holding only a finished branch is finished', () {
      final p = _progress(
        [branch('a'), branch('b', parent: 'a')],
        [task('t', parent: 'b', done: true)],
      );
      expect(p.isBranchEmpty('a'), isFalse);
      expect(p.isBranchFinished('a'), isTrue);
    });

    test('unknown id is not finished', () {
      expect(_progress([], []).isBranchFinished('x'), isFalse);
    });
  });

  group('project finished and progress (FR-006, FR-008)', () {
    test('no task: not finished, zero progress', () {
      final p = _progress([branch('b'), note('n')], []);
      expect(p.isProjectFinished, isFalse);
      expect(p.progress.total, 0);
      expect(p.progress.fraction, 0);
    });

    test('direct tasks only', () {
      final done = _progress([], [task('t', done: true)]);
      expect(done.isProjectFinished, isTrue);
      final open = _progress([], [task('t', done: true), task('u')]);
      expect(open.isProjectFinished, isFalse);
      expect(open.progress.done, 1);
      expect(open.progress.total, 2);
    });

    test('an empty branch keeps the project unfinished', () {
      final p = _progress([branch('b')], [task('t', done: true)]);
      expect(p.isProjectFinished, isFalse);
    });

    test('branches and direct tasks all finished', () {
      final p = _progress(
        [branch('b'), note('n')],
        [task('t', done: true), task('u', parent: 'b', done: true)],
      );
      expect(p.isProjectFinished, isTrue);
      expect(p.progress.done, 2);
    });

    test('an unfinished branch keeps the project unfinished', () {
      final p = _progress(
        [branch('b')],
        [task('t', done: true), task('u', parent: 'b')],
      );
      expect(p.isProjectFinished, isFalse);
      expect(p.progress.done, 1);
      expect(p.progress.total, 2);
    });

    test('only branches with tasks, all finished', () {
      final p = _progress([branch('b')], [task('u', parent: 'b', done: true)]);
      expect(p.isProjectFinished, isTrue);
    });

    test('deleted tasks and tasks of other projects do not count', () {
      final p = _progress([], [
        task('t', done: true),
        task('d').markDeleted(DateTime.utc(2026, 12, 9)),
        task('o', projectId: 'p2'),
      ]);
      expect(p.progress.total, 1);
      expect(p.isProjectFinished, isTrue);
    });

    test('a cycle does not break the counts', () {
      final p = _progress(
        [branch('a', parent: 'b'), branch('b', parent: 'a')],
        [task('t', parent: 'b', done: true)],
      );
      expect(p.progress.total, 1);
      expect(p.isProjectFinished, isTrue);
    });
  });

  group('date hint (FR-009)', () {
    final deadline = DateTime.utc(2026, 12, 20, 10);

    test('no project deadline means no hint', () {
      final p = _progress([], [task('t', day: DateTime(2030))]);
      expect(p.hasDateHint, isFalse);
    });

    test('dates after the deadline day are hinted, others are not', () {
      final project = makeProject(deadline: deadline, offset: 0);
      final p = _progress(
        [
          branch('late', start: DateTime(2026, 12, 21)),
          branch('lateEnd', deadline: DateTime.utc(2026, 12, 22), offset: 0),
          branch('ok', start: DateTime(2026, 12, 20)),
        ],
        [
          task('t1', day: DateTime(2026, 12, 25)),
          task('t2', day: DateTime(2026, 12, 19)),
          task('t3', deadline: DateTime.utc(2026, 12, 21, 1), offset: 0),
          task('t4'),
        ],
        project: project,
      );
      expect(p.dateHintIds, {'late', 'lateEnd', 't1', 't3'});
      expect(p.hasDateHintFor('t2'), isFalse);
      expect(p.hasDateHint, isTrue);
    });

    test('the offset decides the day of the deadline', () {
      // 23:00 UTC on the 20th is the 21st at +120, so the day 21 is not after.
      final project = makeProject(
        deadline: DateTime.utc(2026, 12, 20, 23),
        offset: 120,
      );
      final p = _progress([], [
        task('t', day: DateTime(2026, 12, 21)),
      ], project: project);
      expect(p.hasDateHint, isFalse);
    });

    test('a hint is not an error and does not touch progress', () {
      final project = makeProject(deadline: deadline, offset: 0);
      final p = _progress([], [
        task('t', day: DateTime(2027), done: true),
      ], project: project);
      expect(p.hasDateHint, isTrue);
      expect(p.isProjectFinished, isTrue);
    });
  });

  test('500 items are fast', () {
    final items = <ProjectItem>[
      for (var i = 0; i < 250; i++)
        branch(
          'b${i.toString().padLeft(3, '0')}',
          parent: i == 0 ? null : 'b${(i ~/ 2).toString().padLeft(3, '0')}',
        ),
    ];
    final tasks = <Task>[
      for (var i = 0; i < 250; i++)
        task('t$i', parent: 'b${i.toString().padLeft(3, '0')}', done: true),
    ];
    final watch = Stopwatch()..start();
    final p = _progress(items, tasks);
    watch.stop();
    expect(p.isProjectFinished, isTrue);
    expect(p.progress.total, 250);
    expect(watch.elapsedMilliseconds, lessThan(100));
  });
}
