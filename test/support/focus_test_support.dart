/// Shared test doubles for Focus tests.
library;

import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';

/// Read-only [FocusTasksPort] double returning no open tasks and no task details.
final class EmptyFocusTasksPort implements FocusTasksPort {
  const EmptyFocusTasksPort();

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      Stream<List<FocusTaskOption>>.value(const []);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(
    String owner,
    String taskId,
  ) async => const AppResult.success(null);
}
