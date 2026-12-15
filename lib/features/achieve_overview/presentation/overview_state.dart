library;

import 'package:flutter/foundation.dart';
import 'package:namma_project/core/domain/failures/app_failure.dart';

import '../domain/overview_models.dart';

/// The owners the overview reads. In a real account all five are the
/// account; in debug preview Habits and Focus keep their own trial owners.
@immutable
final class OverviewScope {
  const OverviewScope({
    required this.taskOwnerId,
    required this.projectOwnerId,
    required this.habitOwnerId,
    required this.focusOwnerId,
    required this.xpOwnerId,
  });

  /// One owner for every source (a real account).
  const OverviewScope.account(String accountId)
    : taskOwnerId = accountId,
      projectOwnerId = accountId,
      habitOwnerId = accountId,
      focusOwnerId = accountId,
      xpOwnerId = accountId;

  final String taskOwnerId;
  final String projectOwnerId;
  final String habitOwnerId;
  final String focusOwnerId;
  final String xpOwnerId;

  @override
  bool operator ==(Object other) =>
      other is OverviewScope &&
      other.taskOwnerId == taskOwnerId &&
      other.projectOwnerId == projectOwnerId &&
      other.habitOwnerId == habitOwnerId &&
      other.focusOwnerId == focusOwnerId &&
      other.xpOwnerId == xpOwnerId;

  @override
  int get hashCode => Object.hash(
    taskOwnerId,
    projectOwnerId,
    habitOwnerId,
    focusOwnerId,
    xpOwnerId,
  );
}

sealed class OverviewState {
  const OverviewState();
}

/// Waiting for the first values of every source.
final class OverviewLoading extends OverviewState {
  const OverviewLoading();
}

/// A source failed to load; the page offers a retry.
final class OverviewFailure extends OverviewState {
  const OverviewFailure(this.failure);

  final AppFailure failure;
}

/// The computed read-only overview snapshot for the current local day.
final class OverviewReady extends OverviewState {
  const OverviewReady(this.snapshot);

  final OverviewSnapshot snapshot;
}
