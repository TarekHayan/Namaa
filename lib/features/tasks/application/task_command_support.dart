import 'dart:math';

import 'package:namma_project/core/domain/failures/app_failure.dart';

/// Shared helpers of the Task command services.
typedef InstantProvider = DateTime Function();
typedef IdProvider = String Function();

DateTime systemUtcNow() => DateTime.now().toUtc();

String newUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  String byte(int index) => bytes[index].toRadixString(16).padLeft(2, '0');
  return '${byte(0)}${byte(1)}${byte(2)}${byte(3)}-'
      '${byte(4)}${byte(5)}-'
      '${byte(6)}${byte(7)}-'
      '${byte(8)}${byte(9)}-'
      '${byte(10)}${byte(11)}${byte(12)}${byte(13)}${byte(14)}${byte(15)}';
}

AppFailure taskSignInFailure(DateTime now) => taskCommandFailure(
  messageKey: 'tasks.auth.sign_in_required',
  occurredAt: now,
);

AppFailure taskNotFoundFailure(DateTime now) => taskCommandFailure(
  category: AppFailureCategory.notFound,
  messageKey: 'tasks.error.not_found',
  occurredAt: now,
);

/// The instant a change is stamped with: [requested], or one microsecond after
/// [currentVersion] when the clock has not moved past it, so a version always
/// advances.
DateTime advancedVersionInstant(DateTime requested, DateTime currentVersion) =>
    requested.isAfter(currentVersion)
    ? requested
    : currentVersion.add(const Duration(microseconds: 1));

/// Builds a non-recoverable, localized application failure without exposing
/// infrastructure detail. Public for deterministic session fakes and adapters.
AppFailure taskCommandFailure({
  required String messageKey,
  required DateTime occurredAt,
  AppFailureCategory category = AppFailureCategory.authorization,
  String? technicalCause,
}) => AppFailure.blocking(
  category: category,
  messageKey: messageKey,
  occurredAt: occurredAt,
  technicalCause: technicalCause,
);
