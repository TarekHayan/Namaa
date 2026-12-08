import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';

/// Keeps the dismissed intros in the local preferences table, as one value:
/// the dismissed ids, separated by commas. There is no schema change and
/// nothing is synced.
///
/// The set is read once and then kept in memory, so a check is instant and a
/// write never loses another one. A failed read counts as nothing dismissed
/// (an intro shows once more, which is harmless); a failed write keeps the
/// choice for this run only.
final class LocalIntroStore implements IntroStorePort {
  LocalIntroStore(this._store);

  /// The preference key of the dismissed ids.
  static const String preferenceKey = 'intros.dismissed';

  final LocalStorePort _store;
  Set<String>? _dismissed;
  Future<void> _writes = Future<void>.value();

  Future<Set<String>> _load() async {
    final cached = _dismissed;
    if (cached != null) return cached;
    final read = await _store.readPreference(preferenceKey);
    final value = read.valueOrNull ?? '';
    // Another call may have filled the set while this one waited.
    return _dismissed ??= {
      for (final id in value.split(','))
        if (id.isNotEmpty) id,
    };
  }

  Future<void> _save(Set<String> ids) {
    final value = (ids.toList()..sort()).join(',');
    return _writes = _writes.then(
      (_) => _store.savePreference(preferenceKey, value),
    );
  }

  @override
  Future<bool> isDismissed(String id) async => (await _load()).contains(id);

  @override
  Future<void> dismiss(Iterable<String> ids) async {
    final dismissed = await _load();
    final before = dismissed.length;
    dismissed.addAll(ids);
    if (dismissed.length != before) await _save(dismissed);
  }

  @override
  Future<void> reset() async {
    final dismissed = await _load();
    dismissed.clear();
    await _save(dismissed);
  }
}
