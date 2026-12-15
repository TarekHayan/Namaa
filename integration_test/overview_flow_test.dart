import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:namma_project/app/routing/app_routes.dart';
import 'package:namma_project/features/achieve_overview/presentation/overview_screen.dart';
import 'package:namma_project/features/achieve_overview/presentation/widgets/overview_cards.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';

import '../test/support/projects_app_harness.dart';

/// The «إنجاز» overview on the real app and a real encrypted database: an
/// empty account is welcomed; today's tasks then show what is left, and a
/// task finished elsewhere updates the overview without a restart; a restart
/// keeps it.
///
/// Run locally on Windows:
/// `flutter test integration_test/overview_flow_test.dart -d windows`.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('empty, then two tasks today, one finished; a restart keeps '
      'the overview', (tester) async {
    final h = ProjectsAppHarness(language: 'en');
    await h.open(tester);
    await h.goTab(tester, kAchieveRoute);
    await h.pumpUntil(tester, find.byKey(kOverviewScreenKey), 'overview');
    await h.pumpUntil(
      tester,
      find.textContaining('Once you add your first task or habit'),
      'the welcome brief',
    );

    final ids = (await tester.runAsync(() async {
      final commands = GetIt.instance<TaskCommands>();
      final first = await commands.createTask(
        const CreateTaskInput(title: 'Write the report'),
      );
      final second = await commands.createTask(
        const CreateTaskInput(title: 'Call the bank'),
      );
      return [first.valueOrNull!.id, second.valueOrNull!.id];
    }))!;
    await h.pumpUntil(
      tester,
      find.textContaining('You have 2 tasks to do today'),
      'two open tasks',
    );
    expect(find.byKey(kOverviewBriefCardKey), findsOneWidget);
    expect(find.text('Write the report'), findsWidgets);

    final done = await tester.runAsync(
      () => GetIt.instance<TaskCompletionService>().completeTask(ids.first),
    );
    expect(done!.failureOrNull, isNull);
    await h.pumpUntil(
      tester,
      find.textContaining('You have 1 task to do today'),
      'one open task after finishing one',
    );

    await h.restart(tester);
    await h.goTab(tester, kAchieveRoute);
    await h.pumpUntil(
      tester,
      find.textContaining('You have 1 task to do today'),
      'the same overview after a restart',
    );
  });
}
