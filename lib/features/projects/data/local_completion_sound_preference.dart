import 'package:namma_project/core/application/ports/foundation_ports.dart';
import 'package:namma_project/features/projects/application/completion_sound_port.dart';

/// Keeps the sound switch in the local preferences table (`on` or `off`).
/// No schema change and nothing is synced. A missing or unreadable value
/// means on; a failed write keeps the choice for this run only.
final class LocalCompletionSoundPreference
    implements CompletionSoundPreferencePort {
  LocalCompletionSoundPreference(this._store);

  static const String preferenceKey = 'completion.sound.v1';

  final LocalStorePort _store;
  bool? _enabled;

  @override
  Future<bool> isEnabled() async {
    final cached = _enabled;
    if (cached != null) return cached;
    final read = await _store.readPreference(preferenceKey);
    return _enabled ??= read.valueOrNull != 'off';
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    _enabled = enabled;
    await _store.savePreference(preferenceKey, enabled ? 'on' : 'off');
  }
}
