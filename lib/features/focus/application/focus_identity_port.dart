/// New random Focus identities. Application owns the port; the data adapter
/// owns the uuid implementation.
abstract interface class FocusIdentityPort {
  /// The ID of a focus run, created when it starts from idle. It is also the
  /// `source_id` of the session's `focus_done` award.
  String newSessionId();

  /// The outbox operation ID of one completed session.
  String newOperationId();
}
