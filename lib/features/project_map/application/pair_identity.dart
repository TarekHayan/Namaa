import 'package:uuid/uuid.dart';

/// The fixed UUIDv5 namespace of the project/map pair (011 research R8),
/// chosen once. Every device computes the same ids from the same inputs, so
/// two devices converting one map offline meet as one record.
const String kProjectMapNamespace = '4c1d4c0e-6a3b-4b8e-9d57-0b7f2a9e5c11';

const Uuid _uuid = Uuid();

/// A v5 UUID of [name] under [kProjectMapNamespace].
String pairUuid(String name) => _uuid.v5(kProjectMapNamespace, name);

/// The project made from [mapId] on the [n]-th try (`n` starts at 0).
String projectIdForMap(String mapId, int n) => pairUuid('project/$mapId/$n');

/// The map made from [projectId] on the [n]-th try (`n` starts at 0).
String mapIdForProject(String projectId, int n) =>
    pairUuid('map/$projectId/$n');

/// The central idea of the map [mapId] made from a project.
String centralIdForMap(String mapId) => pairUuid('central/$mapId');

/// The version id of a repair of [oldRevision] (or of a new record [key]):
/// the same on every device.
String repairRevision(String oldRevisionOrKey) =>
    pairUuid('revision/$oldRevisionOrKey');

/// The operation id of a repair write: the same on every device for the same
/// record version.
String repairOperation(String entityType, String id, DateTime updatedAt) =>
    pairUuid('operation/$entityType/$id/${updatedAt.microsecondsSinceEpoch}');
