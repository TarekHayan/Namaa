import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'focus_remote_models.dart';

/// The Supabase boundary for one completed Focus session
/// (contracts/focus-sync.md): calls the typed RPC `apply_focus_session_v1`
/// without sending an owner or XP amount, and reads the owner's row via RLS.
abstract interface class SupabaseFocusGateway {
  String? get currentAccountId;

  Future<FocusSession?> fetchSession({
    required String expectedAccountId,
    required String sessionId,
  });

  Future<FocusDispatchReceipt> applySession({
    required String expectedAccountId,
    required FocusSession session,
    required String operationId,
  });
}

final class SupabaseFocusGatewayImpl implements SupabaseFocusGateway {
  SupabaseFocusGatewayImpl(this._client);

  final SupabaseClient _client;

  @override
  String? get currentAccountId => _client.auth.currentUser?.id;

  @override
  Future<FocusSession?> fetchSession({
    required String expectedAccountId,
    required String sessionId,
  }) async {
    _requireOwner(expectedAccountId);
    final response = await _client
        .from('focus_sessions')
        .select()
        .eq('owner', expectedAccountId)
        .eq('session_id', sessionId)
        .maybeSingle();
    _requireOwner(expectedAccountId);
    if (response == null) return null;
    final parsed = FocusRemoteModels.session(
      Map<String, dynamic>.from(response),
      expectedAccountId,
    );
    if (parsed.sessionId != sessionId) {
      throw const FormatException('Focus session_id mismatch');
    }
    return parsed;
  }

  @override
  Future<FocusDispatchReceipt> applySession({
    required String expectedAccountId,
    required FocusSession session,
    required String operationId,
  }) async {
    _requireOwner(expectedAccountId);
    if (session.accountId != expectedAccountId) {
      throw const FormatException('Focus outbound owner mismatch');
    }
    final response = await _client.rpc<dynamic>(
      'apply_focus_session_v1',
      params: FocusRemoteModels.applyParams(
        session: session,
        operationId: operationId,
      ),
    );
    _requireOwner(expectedAccountId);
    if (response is! Map) {
      throw const FormatException('Focus RPC returned no receipt');
    }
    return FocusRemoteModels.receipt(
      Map<String, dynamic>.from(response),
      accountId: expectedAccountId,
      operationId: operationId,
      sessionId: session.sessionId,
    );
  }

  void _requireOwner(String expected) {
    if (currentAccountId != expected) {
      throw StateError('Authenticated account changed during Focus sync');
    }
  }
}
