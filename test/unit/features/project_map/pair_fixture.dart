import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map_node.dart';

import '../../../support/project_map_support.dart';
import '../../../support/tasks_test_support.dart';

const owner = kTasksTestAccountA;

/// A linked pair: project "Launch" with branch `b1` (holding task `t1` and
/// note `n1`), a top task `t2`, converted to a map.
final class Pair {
  Pair(this.env);

  final PairTestEnv env;
  late String projectId;
  late String mapId;
  late String b1;
  late String t1;
  late String t2;
  late String n1;

  static Future<Pair> make(PairTestEnv env, {bool linked = true}) async {
    final pair = Pair(env);
    final c = env.projectCommands;
    final project = (await c.create(name: 'Launch')).valueOrNull!;
    pair.projectId = project.id;
    env.tick();
    pair.b1 = (await c.addBranch(
      projectId: project.id,
      title: 'Design',
    )).valueOrNull!.id;
    env.tick();
    pair.t1 = (await c.addTask(
      projectId: project.id,
      branchId: pair.b1,
      title: 'Logo',
    )).valueOrNull!.id;
    env.tick();
    pair.n1 = (await c.addNote(
      projectId: project.id,
      parentBranchId: pair.b1,
      text: 'Ask Sara',
    )).valueOrNull!.id;
    env.tick();
    pair.t2 = (await c.addTask(
      projectId: project.id,
      title: 'Budget',
    )).valueOrNull!.id;
    env.tick();
    if (linked) {
      final made = await env.converter.mapFromProject(project.id, rtl: true);
      expect(made.failureOrNull, isNull);
      pair.mapId = made.valueOrNull!;
      env.tick();
    }
    return pair;
  }

  Future<MindMapNode> node(String id) async => (await env.nodeOf(mapId, id))!;
}
