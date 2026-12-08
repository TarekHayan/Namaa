import 'package:namma_project/app/composition/tasks_preview_adapters.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/focus/application/focus_tasks_port.dart';

/// Non-release Focus trial owner, separate from real accounts and other
/// preview identities so its completions and outbox rows stay local.
const String kFocusPreviewAccountId = '00000000-0000-4000-8000-00000000000f';

/// Debug-only Focus session emitting the local preview owner immediately.
final class FocusPreviewSession implements CloudSessionPort {
  const FocusPreviewSession();

  @override
  Future<AppResult<void>> initialize() async => const AppResult.success(null);

  @override
  Stream<CloudSessionSnapshot> observeSession() => Stream.value(
    const CloudSessionSnapshot(
      status: CloudSessionStatus.signedIn,
      accountId: kFocusPreviewAccountId,
    ),
  );

  @override
  Future<AppResult<CloudSyncContext>> obtainSyncContext() async =>
      const AppResult.success(
        CloudSyncContext(accountId: kFocusPreviewAccountId),
      );
}

/// Reads the Tasks preview owner's open tasks for [kFocusPreviewAccountId],
/// since Focus and Tasks use separate local preview partitions.
final class FocusPreviewTasks implements FocusTasksPort {
  const FocusPreviewTasks(this._tasks);

  final FocusTasksPort _tasks;

  @override
  Stream<List<FocusTaskOption>> watchOpenTasks(String owner) =>
      owner == kFocusPreviewAccountId
      ? _tasks.watchOpenTasks(kTasksPreviewAccountId)
      : Stream<List<FocusTaskOption>>.value(const []);

  @override
  Future<AppResult<FocusTaskOption?>> readTask(String owner, String taskId) =>
      owner == kFocusPreviewAccountId
      ? _tasks.readTask(kTasksPreviewAccountId, taskId)
      : Future<AppResult<FocusTaskOption?>>.value(
          const AppResult.success(null),
        );
}
