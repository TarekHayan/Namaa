import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';
import 'package:namma_project/features/projects/domain/project_item.dart';
import 'package:namma_project/features/projects/domain/project_tree.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import '../domain/project_test_support.dart';

final class _Sound implements CompletionSoundPort {
  final List<CompletionSound> played = [];
  Object? error;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> play(CompletionSound sound) async {
    if (error != null) throw error!;
    played.add(sound);
  }
}

final class _Preference implements CompletionSoundPreferencePort {
  bool enabled = true;
  Object? error;

  @override
  Future<bool> isEnabled() async {
    if (error != null) throw error!;
    return enabled;
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    if (error != null) throw error!;
    this.enabled = enabled;
  }
}

ProjectTree _tree(List<ProjectItem> items, List<Task> tasks) =>
    ProjectTree.build(project: makeProject(), items: items, tasks: tasks);

void main() {
  late _Sound sound;
  late _Preference preference;

  CompletionSoundService service(ProjectTree? Function(String id) trees) =>
      CompletionSoundService(
        sound: sound,
        preference: preference,
        treeOfTask: (id) async => trees(id),
      );

  setUp(() {
    sound = _Sound();
    preference = _Preference();
  });

  test('a standalone task plays the task sound', () async {
    await service((_) => null).onUserFinished('t');
    expect(sound.played, [CompletionSound.task]);
  });

  test('a task under an unfinished branch plays the task sound', () async {
    final tree = _tree(
      [branch('b')],
      [task('t1', parent: 'b', done: true), task('t2', parent: 'b')],
    );
    await service((_) => tree).onUserFinished('t1');
    expect(sound.played, [CompletionSound.task]);
  });

  test('finishing the last task of a branch plays the branch sound', () async {
    final tree = _tree(
      [branch('b'), branch('c')],
      [
        task('t1', parent: 'b', done: true),
        task('t2', parent: 'b', done: true),
        task('t3', parent: 'c'),
      ],
    );
    await service((_) => tree).onUserFinished('t2');
    expect(sound.played, [CompletionSound.branch]);
  });

  test('a nested branch finished inside an open one plays branch', () async {
    final tree = _tree(
      [branch('outer'), branch('inner', parent: 'outer')],
      [task('t1', parent: 'inner', done: true), task('t2', parent: 'outer')],
    );
    await service((_) => tree).onUserFinished('t1');
    expect(sound.played, [CompletionSound.branch]);
  });

  test('finishing the last open task of the project plays project', () async {
    final tree = _tree(
      [branch('b')],
      [task('t1', parent: 'b', done: true), task('t2', done: true)],
    );
    // Both the branch and the project finish: only the project sounds.
    await service((_) => tree).onUserFinished('t1');
    expect(sound.played, [CompletionSound.project]);
  });

  test('a project with no branch plays project on its last task', () async {
    final tree = _tree([], [task('t1', done: true)]);
    await service((_) => tree).onUserFinished('t1');
    expect(sound.played, [CompletionSound.project]);
  });

  test('a task unknown to its tree falls back to the task sound', () async {
    final tree = _tree([], [task('t1', done: true)]);
    await service((_) => tree).onUserFinished('other');
    expect(sound.played, [CompletionSound.task]);
  });

  test('plays nothing when the sounds are off', () async {
    preference.enabled = false;
    await service((_) => null).onUserFinished('t');
    expect(sound.played, isEmpty);
  });

  test('adapter failure never throws', () async {
    sound.error = StateError('no audio');
    await service((_) => null).onUserFinished('t');
    expect(sound.played, isEmpty);
  });

  test('a failing tree lookup falls back to the task sound', () async {
    final s = CompletionSoundService(
      sound: sound,
      preference: preference,
      treeOfTask: (_) async => throw StateError('db'),
    );
    await s.onUserFinished('t');
    expect(sound.played, [CompletionSound.task]);
  });

  test('a failing preference read counts as on; writes never throw', () async {
    preference.error = StateError('db');
    final s = service((_) => null);
    await s.onUserFinished('t');
    expect(sound.played, [CompletionSound.task]);
    await s.setEnabled(enabled: false);
  });

  test('setEnabled switches the sound off and on', () async {
    final s = service((_) => null);
    await s.setEnabled(enabled: false);
    await s.onUserFinished('t');
    expect(sound.played, isEmpty);
    await s.setEnabled(enabled: true);
    await s.onUserFinished('t');
    expect(sound.played, [CompletionSound.task]);
  });
}
