import 'package:namma_project/core/domain/results/app_result.dart';

/// Counts produced by one complete Focus inbound synchronization pass.
final class FocusInboundSummary {
  const FocusInboundSummary({
    required this.importedSessions,
    required this.importedAwards,
    this.integrityWarnings = 0,
  });

  final int importedSessions;
  final int importedAwards;
  final int integrityWarnings;
}

/// Downloads and settles one complete owner-scoped Focus snapshot.
abstract interface class FocusInboundSyncPort {
  Future<AppResult<FocusInboundSummary>> receive({
    required String accountId,
    required bool Function() isCurrentScope,
  });
}
