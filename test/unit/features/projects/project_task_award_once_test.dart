import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/data/local/task_completion_unit_of_work.dart';
import 'package:namma_project/features/focus/data/tasks_focus_actions_adapter.dart';
import 'package:namma_project/features/tasks/application/task_commands.dart';
import 'package:namma_project/features/tasks/application/task_completion_service.dart';
import 'package:namma_project/features/tasks/application/task_repository.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/today/data/tasks_today_adapter.dart';
import 'package:namma_project/features/today/domain/today_calendar.dart';
import 'package:namma_project/features/xp/data/drift_award_ledger.dart';
import 'package:namma_project/features/xp/domain/task_completion_award.dart';

import '../../../support/foundation_test_support.dart';
import '../../../support/placement_names_fake.dart';
import '../../../support/tasks_test_support.dart';
import '../../../support/tasks_widget_harness.dart' show FixedSession;

/// 011 T043 (FR-020): a project task earns its points once in its lifetime,
/// whichever place it is ticked from and however often it is reopened.
void main() {
  late TemporaryDatabasePath temp;
  late FoundationDatabase database;
  late DriftTaskRepository tasks;
  late DriftAwardLedger awards;
  late TaskCompletionService service;
  late TasksTodayAdapter home;
  late TasksFocusActionsAdapter focus;

  const owner = kTasksTestAccountA;
  const taskId = 'project-task-1';
  final day = DateTime(2026, 10, 8);
  var minute = 0;
  DateTime tick() =>
      DateTime.utc(2026, 10, 8, 9).add(Duration(minutes: ++minute));

  setUp(() async {
    minute = 0;
    temp = TemporaryDatabasePath();
    database = await FoundationDatabase.openEncrypted(
      path: temp.allocate(),
      key: List<int>.generate(32, (index) => 0x31 + index),
    );
    tasks = DriftTaskRepository(
      database: database,
      codec: const TaskPayloadCodec(),
    );
    awards = DriftAwardLedger(database);
    const session = FixedSession(owner);
    final ids = TasksTestIds();
    service = TaskCompletionService(
      repository: tasks,
      unitOfWork: DriftTaskCompletionUnitOfWork(
        database: database,
        tasks: tasks,
        awardLedger: awards,
      ),
      session: session,
      nowUtc: tick,
      currentLocalDate: () => day,
      nextOperationId: ids.nextOperationId,
    );
    home = TasksTodayAdapter(
      tasks,
      completionService: service,
      projectNames: FakePlacementNames(projects: {'p1': 'Alpha'}),
    );
    focus = TasksFocusActionsAdapter(
      commands: TaskCommands(repository: tasks, session: session),
      completionService: service,
    );
    final created = Task.create(
      id: taskId,
      accountId: owner,
      title: 'Draw logo',
      scheduledDate: day,
      createdAt: DateTime.utc(2026, 10),
      placement: placementIn('p1'),
    );
    final saved = await tasks.commitTask(
      TaskWriteRequest(
        task: created,
        operationId: 'create-op',
        kind: ChangeKind.create,
        queuedAt: created.updatedAt,
      ),
    );
    expect(saved.failureOrNull, isNull);
  });

  tearDown(() async {
    await database.close();
    temp.dispose();
  });

  Future<int> pointsOfTask() async {
    final all = await awards.watchAwards(owner).first;
    return all
        .where((a) => a.source == kTaskDoneAwardSource && a.sourceId == taskId)
        .fold<int>(0, (sum, a) => sum + a.amount);
  }

  Future<void> homeSet(bool completed) async {
    final result = await home.setCompleted(
      ownerId: owner,
      taskId: taskId,
      expectedLocalDate: TodayLocalDate.fromCivil(day),
      completed: completed,
    );
    expect(result.failureOrNull, isNull);
  }

  test('ten finish and reopen cycles from Home, the project and Focus award '
      'the points once', () async {
    for (var cycle = 0; cycle < 10; cycle++) {
      switch (cycle % 3) {
        case 0: // Home ticks and un-ticks.
          await homeSet(true);
          await homeSet(false);
        case 1: // The project page uses the same completion service.
          expect(
            (await service.completeTask(
              taskId,
              expectedAccountId: owner,
            )).failureOrNull,
            isNull,
          );
          expect(
            (await service.reopenTask(
              taskId,
              expectedAccountId: owner,
            )).failureOrNull,
            isNull,
          );
        default: // «المهمة خلصت؟» answered yes in Focus, reopened on Home.
          expect(
            (await focus.completeTask(owner, taskId)).failureOrNull,
            isNull,
          );
          await homeSet(false);
      }
      expect(await pointsOfTask(), kTaskCompletionXp, reason: 'cycle $cycle');
    }
    final stored = await tasks.readTask(accountId: owner, taskId: taskId);
    expect(stored.valueOrNull?.isCompleted, isFalse);
  });
}
