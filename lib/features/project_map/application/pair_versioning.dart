import 'package:namma_project/features/project_map/application/pair_identity.dart';

/// How a write to the other side of a pair is stamped.
abstract interface class PairVersioning {
  /// The version time of a write that follows [source] (the version that
  /// caused it) over a record last written at [current] (null: a new record).
  DateTime updatedAt({required DateTime source, DateTime? current});

  /// A version id for a map record; [key] says which record and version.
  String revisionId(String key);

  /// The outbox operation id of one write.
  String operationId(String entityType, String id, DateTime updatedAt);
}

/// A mirrored write: the same `updatedAt` as the write that caused it, so both
/// sides show one moment, with fresh ids.
final class MirrorVersioning implements PairVersioning {
  MirrorVersioning(this._nextId);

  final String Function() _nextId;

  @override
  DateTime updatedAt({required DateTime source, DateTime? current}) =>
      current == null || source.isAfter(current)
      ? source
      : current.add(const Duration(microseconds: 1));

  @override
  String revisionId(String key) => _nextId();

  @override
  String operationId(String entityType, String id, DateTime updatedAt) =>
      _nextId();
}

/// A repair: every id and time is a function of the stored versions, so two
/// devices repairing the same gap write the same records (research R7).
final class RepairVersioning implements PairVersioning {
  const RepairVersioning();

  @override
  DateTime updatedAt({required DateTime source, DateTime? current}) {
    final base = current != null && current.isAfter(source) ? current : source;
    return base.add(const Duration(microseconds: 1));
  }

  @override
  String revisionId(String key) => repairRevision(key);

  @override
  String operationId(String entityType, String id, DateTime updatedAt) =>
      repairOperation(entityType, id, updatedAt);
}
