import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';

import '../../../../support/focus_plan_harness.dart';

void main() {
  test('the side defaults to tasks and is kept under tasks.side.v1', () async {
    final prefs = PlanPrefs();
    final real = LocalTasksSideStore(prefs);
    expect(await real.read(), TasksSide.tasks);

    await real.save(TasksSide.projects);
    expect(prefs.saved, {'tasks.side.v1': 'projects'});
    expect(await real.read(), TasksSide.projects);

    await real.save(TasksSide.tasks);
    expect(prefs.saved, {'tasks.side.v1': 'tasks'});
    expect(await real.read(), TasksSide.tasks);
  });

  test('an unknown stored value falls back to tasks', () async {
    final prefs = PlanPrefs()..saved['tasks.side.v1'] = 'whatever';
    expect(await LocalTasksSideStore(prefs).read(), TasksSide.tasks);
  });
}
