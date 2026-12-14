import 'package:namma_project/core/domain/results/app_result.dart';
import 'package:namma_project/features/mind_maps/domain/map_graph.dart';

/// Every stored record of one map, deleted ones included (the ordinary
/// [MapRepository] reads only what is live). The pair bridge needs the
/// deleted ones to bring a deleted idea back as a newer version and to
/// tell a gap from a deletion (011 research R7, R8).
abstract interface class MapStoredReaderPort {
  /// The map, its ideas, parent slots and side links, live or deleted; null
  /// when the map was never stored.
  Future<AppResult<MapGraph?>> readStoredGraph({
    required String ownerId,
    required String mapId,
  });
}
