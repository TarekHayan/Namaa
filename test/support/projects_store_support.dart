/// A real encrypted database with the Tasks and Projects stores on top, a
/// controllable account and clock, for the Projects store and command tests.
library;

import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/projects/application/project_commands.dart';
import 'package:namma_project/features/projects/data/drift_project_repository.dart';
import 'package:namma_project/features/tasks/application/task_command_support.dart';
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/data/task_payload_codec.dart';

import 'foundation_test_support.dart';
import 'tasks_test_support.dart';

final class ProjectsTestSession implements CloudSessionPort {
  ProjectsTestSession(this.accountId);

  String? accountId;

  /// Called after every `obtainSyncContext`; may change [accountId].
  void Function(int call)? afterObtain;
  int calls = 0;

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async {
    final current = accountId;
    calls += 1;
    final result = current == null
        ? AppResult<CloudSyncContext>.failure(
            taskCommandFailure(
              messageKey: 'tasks.auth.sign_in_required',
              occurredAt: DateTime.utc(2026, 12),
            ),
          )
        : AppResult<CloudSyncContext>.success(
            CloudSyncContext(accountId: current),
          );
    afterObtain?.call(calls);
    return result;
  }

  @override
  Stream<CloudSessionSnapshot> observeSession() =>
      Stream<CloudSessionSnapshot>.value(
        CloudSessionSnapshot(
          status: accountId == null
              ? CloudSessionStatus.signedOut
              : CloudSessionStatus.signedIn,
          accountId: accountId,
        ),
      );
}

final class ProjectsTestEnv {
  ProjectsTestEnv._(this.path, this.database, this.beforeOutbox);

  final TemporaryDatabasePath path;
  final FoundationDatabase database;
  final OutboxFailureHook beforeOutbox;
  final TasksTestClock clock = TasksTestClock();
  final TasksTestIds ids = TasksTestIds();
  final ProjectsTestSession session = ProjectsTestSession(kTasksTestAccountA);
  late final DriftTaskRepository tasks = DriftTaskRepository(
    database: database,
    codec: const TaskPayloadCodec(),
  );
  late final DriftProjectRepository projects = DriftProjectRepository(
    database: database,
    tasks: tasks,
    beforeOutboxWrite: beforeOutbox.call,
  );
  late final ProjectCommands commands = ProjectCommands(
    repository: projects,
    session: session,
    nowUtc: clock.utcNow,
    nextId: ids.nextTaskId,
    nextOperationId: ids.nextOperationId,
  );

  /// Makes the next project or item outbox write throw (rollback tests).
  void failOutboxWrites({int after = 0}) {
    beforeOutbox.failAfter = after;
  }

  static Future<ProjectsTestEnv> open() async {
    final path = TemporaryDatabasePath();
    final database = await FoundationDatabase.openEncrypted(
      path: path.allocate(),
      key: List<int>.generate(32, (index) => 0x40 + index),
    );
    return ProjectsTestEnv._(path, database, OutboxFailureHook());
  }

  Future<void> close() async {
    await database.close();
    path.dispose();
  }

  Future<int> pendingCount() async =>
      (await database.rawScalar('SELECT count(*) FROM pending_changes')) as int;
}

final class OutboxFailureHook {
  int? failAfter;

  /// Throws an [ArgumentError] (a broken domain rule) on every outbox write.
  bool throwArgument = false;

  Future<void> call() async {
    if (throwArgument) throw ArgumentError.value('x', 'title', 'broken rule');
    final left = failAfter;
    if (left == null) return;
    if (left == 0) throw StateError('outbox write failed');
    failAfter = left - 1;
  }
}
