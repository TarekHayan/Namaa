import 'package:namma_project/features/focus/data/focus_remote_models.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/xp/domain/xp_award.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One complete owner-scoped Focus snapshot (completed sessions and their
/// `focus_done` XP awards).
final class FocusRemoteSnapshot {
  const FocusRemoteSnapshot({required this.sessions, required this.awards});

  final List<FocusSession> sessions;
  final List<XpAward> awards;
}

abstract interface class FocusRemoteReader {
  Future<FocusRemoteSnapshot> readAll(String accountId);
}

/// One keyset page of raw Focus rows per call: ordered by the table's key,
/// strictly after [after] (or from the start when null), at most [limit] rows,
/// only the owner's.
abstract interface class FocusPageSource {
  String? get currentAccountId;

  /// `focus_sessions` ordered by `session_id`.
  Future<List<Map<String, dynamic>>> sessionPage({
    required String accountId,
    required int limit,
    String? after,
  });

  /// `xp_awards` where `source = 'focus_done'`, ordered by `source_id`.
  Future<List<Map<String, dynamic>>> awardPage({
    required String accountId,
    required int limit,
    String? after,
  });
}

/// Supabase implementation of [FocusPageSource] using owner-scoped keyset
/// queries over RLS-protected tables.
final class SupabaseFocusPageSource implements FocusPageSource {
  SupabaseFocusPageSource(this._client);

  final SupabaseClient _client;

  @override
  String? get currentAccountId => _client.auth.currentUser?.id;

  @override
  Future<List<Map<String, dynamic>>> sessionPage({
    required String accountId,
    required int limit,
    String? after,
  }) async {
    var query = _client.from('focus_sessions').select().eq('owner', accountId);
    if (after != null) {
      query = query.gt('session_id', after);
    }
    final rows = await query.order('session_id', ascending: true).limit(limit);
    return _maps(rows);
  }

  @override
  Future<List<Map<String, dynamic>>> awardPage({
    required String accountId,
    required int limit,
    String? after,
  }) async {
    var query = _client
        .from('xp_awards')
        .select()
        .eq('owner', accountId)
        .eq('source', kFocusDoneAwardSource);
    if (after != null) {
      query = query.gt('source_id', after);
    }
    final rows = await query.order('source_id', ascending: true).limit(limit);
    return _maps(rows);
  }

  static List<Map<String, dynamic>> _maps(List<dynamic> rows) => [
    for (final row in rows) Map<String, dynamic>.from(row as Map),
  ];
}

/// Reads all Focus sessions and `focus_done` awards for an owner using bounded
/// keyset pages. Every pass restarts from the start of the range; a failed,
/// oversized, non-advancing, foreign-owner, or over-limit pass fails cleanly.
final class SupabaseFocusReader implements FocusRemoteReader {
  SupabaseFocusReader(
    SupabaseClient client, {
    int pageSize = kDefaultPageSize,
    int maxPagesPerPass = kDefaultMaxPagesPerPass,
  }) : this.fromSource(
         SupabaseFocusPageSource(client),
         pageSize: pageSize,
         maxPagesPerPass: maxPagesPerPass,
       );

  SupabaseFocusReader.fromSource(
    this._source, {
    this.pageSize = kDefaultPageSize,
    this.maxPagesPerPass = kDefaultMaxPagesPerPass,
  }) {
    if (pageSize < 1 || pageSize > 1000) {
      throw ArgumentError.value(pageSize, 'pageSize');
    }
    if (maxPagesPerPass < 1) {
      throw ArgumentError.value(maxPagesPerPass, 'maxPagesPerPass');
    }
  }

  static const int kDefaultPageSize = 100;
  static const int kDefaultMaxPagesPerPass = 1000;

  final FocusPageSource _source;
  final int pageSize;
  final int maxPagesPerPass;

  @override
  Future<FocusRemoteSnapshot> readAll(String accountId) async {
    _requireOwner(accountId);
    final sessions = await _scan<FocusSession>(
      accountId: accountId,
      keyField: 'session_id',
      fetch: (after) => _source.sessionPage(
        accountId: accountId,
        limit: pageSize,
        after: after,
      ),
      parse: (row) => FocusRemoteModels.session(row, accountId),
    );
    final awards = await _scan<XpAward>(
      accountId: accountId,
      keyField: 'source_id',
      fetch: (after) => _source.awardPage(
        accountId: accountId,
        limit: pageSize,
        after: after,
      ),
      parse: (row) => FocusRemoteModels.award(row, accountId),
    );
    return FocusRemoteSnapshot(
      sessions: List.unmodifiable(sessions),
      awards: List.unmodifiable(awards),
    );
  }

  Future<List<T>> _scan<T>({
    required String accountId,
    required String keyField,
    required Future<List<Map<String, dynamic>>> Function(String? after) fetch,
    required T Function(Map<String, dynamic> row) parse,
  }) async {
    final result = <T>[];
    String? after;
    var pages = 0;
    while (true) {
      if (pages >= maxPagesPerPass) {
        throw StateError('Focus inbound pass exceeded $maxPagesPerPass pages');
      }
      pages++;
      final rows = await fetch(after);
      _requireOwner(accountId);
      if (rows.length > pageSize) {
        throw StateError('Focus page is larger than requested');
      }
      var previous = after;
      for (final row in rows) {
        if (row['owner'] != accountId) {
          throw const FormatException('Foreign Focus row');
        }
        final key = row[keyField];
        if (key is! String ||
            (previous != null && key.compareTo(previous) <= 0)) {
          throw const FormatException('Focus page cursor did not advance');
        }
        previous = key;
        result.add(parse(row));
      }
      if (rows.length < pageSize) {
        return result;
      }
      after = previous;
    }
  }

  void _requireOwner(String expected) {
    if (_source.currentAccountId != expected) {
      throw StateError('Authenticated account changed during Focus read');
    }
  }
}
