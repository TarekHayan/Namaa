/// Owner-qualified map identity and defaults. Values are immutable and local-first.
library;

enum MapLayout { radial, tree, horizontal, vertical, freeform }

enum MapCanvasPattern { theme, grid, dots, dark, plain }

enum MapLinePattern { solid, dashed, dotted }

// The last three values retain already persisted Phase 2 payloads.
enum MapNodeShape {
  rectangle,
  roundedRectangle,
  circle,
  pill,
  glass,
  ellipse,
  diamond,
  hexagon,
  // Added in Phase 7d; appended so persisted names stay valid.
  square,
}

/// How a map draws its parent lines (a map-wide choice).
enum MapLineStyle { curved, straight, elbow }

enum MapSize { small, medium, large }

void requireMapIdentity(String value, String field) {
  if (value.trim().isEmpty) throw ArgumentError.value(value, field);
}

void requireMapUtc(DateTime value, String field) {
  if (!value.isUtc) throw ArgumentError.value(value, field, 'must be UTC');
}

String requireMapTitle(String value, String field) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) throw ArgumentError.value(value, field);
  return trimmed;
}

/// A color is a saved ARGB value; visual redesign may change defaults later.
final class MapNodeAppearance {
  const MapNodeAppearance({
    this.argb = notChosenArgb,
    this.icon = 'idea',
    this.shape,
    this.nodeSize = MapSize.medium,
    this.textSize = MapSize.medium,
  });

  /// The saved color that stands for "no color chosen": the idea draws the
  /// default color of its kind. A color the person picks is saved as its own
  /// value and always wins.
  static const int notChosenArgb = 0xff10b981;

  final int argb;

  /// Kept as saved so sync and old data stay as they are; the canvas and the
  /// sheets no longer show an idea icon.
  final String icon;

  /// Whether the person picked a color for this idea.
  bool get colorChosen => argb != notChosenArgb;

  /// Null means the node follows the shape and size of its level.
  final MapNodeShape? shape;
  final MapSize nodeSize;
  final MapSize textSize;

  void validate() {
    if (argb < 0 || argb > 0xffffffff) {
      throw ArgumentError.value(argb, 'argb');
    }
    requireMapIdentity(icon, 'icon');
  }
}

final class MapConnectionAppearance {
  const MapConnectionAppearance({
    this.argb = 0xff10b981,
    this.width = 2,
    this.pattern = MapLinePattern.solid,
  });

  final int argb;
  final double width;
  final MapLinePattern pattern;

  void validate() {
    if (argb < 0 || argb > 0xffffffff) {
      throw ArgumentError.value(argb, 'argb');
    }
    if (!width.isFinite || width <= 0 || width > 24) {
      throw ArgumentError.value(width, 'width');
    }
  }
}

final class MindMapSettings {
  const MindMapSettings({
    this.layout = MapLayout.radial,
    this.backgroundArgb = 0xffffffff,
    this.backgroundPattern = MapCanvasPattern.theme,
    this.defaultNode = const MapNodeAppearance(),
    this.defaultConnection = const MapConnectionAppearance(),
    this.spacing = 120,
    this.lineStyle = MapLineStyle.curved,
    this.autoArrange = true,
    this.stepsLinked = false,
  });

  final MapLayout layout;
  final int backgroundArgb;
  final MapCanvasPattern backgroundPattern;
  final MapNodeAppearance defaultNode;
  final MapConnectionAppearance defaultConnection;
  final double spacing;
  final MapLineStyle lineStyle;

  /// Whether adding or deleting an idea (or changing its parent) arranges the
  /// map again in its current layout. A map with no saved value has it on.
  final bool autoArrange;

  /// Whether the map and its Task share one tree of steps (010, 2026-12-13):
  /// every idea under the central idea stands for a step of the Task, and
  /// adding, renaming, ticking or deleting on either side shows on the other.
  /// Set when a map is made from a Task or turned into one.
  final bool stepsLinked;

  void validate() {
    if (backgroundArgb < 0 || backgroundArgb > 0xffffffff) {
      throw ArgumentError.value(backgroundArgb, 'backgroundArgb');
    }
    if (!spacing.isFinite || spacing < 20 || spacing > 1000) {
      throw ArgumentError.value(spacing, 'spacing');
    }
    defaultNode.validate();
    defaultConnection.validate();
  }
}

final class MindMap {
  MindMap({
    required this.ownerId,
    required this.id,
    required String title,
    required this.centralNodeId,
    required this.revisionId,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.settings = const MindMapSettings(),
    this.deletedAt,
  }) : title = requireMapTitle(title, 'title') {
    requireMapIdentity(ownerId, 'ownerId');
    requireMapIdentity(id, 'id');
    requireMapIdentity(centralNodeId, 'centralNodeId');
    requireMapIdentity(revisionId, 'revisionId');
    requireMapUtc(createdAt, 'createdAt');
    requireMapUtc(updatedAt, 'updatedAt');
    if (updatedAt.isBefore(createdAt)) {
      throw ArgumentError.value(updatedAt, 'updatedAt');
    }
    if (deletedAt != null) {
      requireMapUtc(deletedAt!, 'deletedAt');
      if (deletedAt != updatedAt) {
        throw ArgumentError.value(deletedAt, 'deletedAt', 'must match version');
      }
    }
    settings.validate();
  }

  final String ownerId;
  final String id;
  final String title;
  final String? description;
  final String centralNodeId;
  final MindMapSettings settings;
  final String revisionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;
}
