import 'package:namma_project/features/focus/application/focus_identity_port.dart';
import 'package:uuid/uuid.dart';

/// Random UUIDv4 identities, created on the device.
final class UuidFocusIdentity implements FocusIdentityPort {
  const UuidFocusIdentity();

  static const Uuid _uuid = Uuid();

  @override
  String newSessionId() => _uuid.v4();

  @override
  String newOperationId() => _uuid.v4();
}
