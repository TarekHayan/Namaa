import 'package:namma_project/features/tasks/domain/task.dart';

/// What a new task starts with, in the quick-add field and in the task sheet
/// (owner decision, 2026-11-20): today, no time, «خطط له», «أخرى», 30 minutes.
abstract final class TaskDefaults {
  static const EisenhowerQuadrant quadrant =
      EisenhowerQuadrant.notUrgentImportant;
  static const TaskCategory category = TaskCategory.other;
  static const int durationMinutes = 30;
}
