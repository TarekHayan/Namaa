import 'package:intl/intl.dart';

import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'map_icons.dart';
import 'mind_maps_strings.dart';

/// The translated names of the map's values, in one place.
extension MapLabels on MindMapsStrings {
  String layoutName(MapLayout layout) => switch (layout) {
    MapLayout.radial => layoutRadial,
    MapLayout.tree => layoutTree,
    MapLayout.horizontal => layoutHorizontal,
    MapLayout.vertical => layoutVertical,
    MapLayout.freeform => layoutFreeform,
  };

  String kindName(MindMapNodeKind kind) => switch (kind) {
    MindMapNodeKind.central => kindCentral,
    MindMapNodeKind.mainIdea => kindMainIdea,
    MindMapNodeKind.branch => kindBranch,
    MindMapNodeKind.task => kindTask,
    MindMapNodeKind.note => kindNote,
  };

  /// A status; [linked] ideas say «مفتوحة» where the others say «لم تبدأ».
  String statusName(MindMapNodeStatus status, {bool linked = false}) =>
      switch (status) {
        MindMapNodeStatus.notStarted => linked ? statusOpen : statusNotStarted,
        MindMapNodeStatus.inProgress => statusInProgress,
        MindMapNodeStatus.completed => statusCompleted,
      };

  String priorityName(MindMapNodePriority priority) => switch (priority) {
    MindMapNodePriority.low => priorityLow,
    MindMapNodePriority.medium => priorityMedium,
    MindMapNodePriority.high => priorityHigh,
  };

  String shapeName(MapNodeShape shape) => switch (shape) {
    MapNodeShape.rectangle => shapeRectangle,
    MapNodeShape.square => shapeSquare,
    MapNodeShape.circle || MapNodeShape.ellipse => shapeCircle,
    MapNodeShape.pill => shapePill,
    MapNodeShape.glass => shapeGlass,
    MapNodeShape.roundedRectangle ||
    MapNodeShape.diamond ||
    MapNodeShape.hexagon => shapeRounded,
  };

  String lineShapeName(MapLineStyle style) => switch (style) {
    MapLineStyle.curved => lineShapeCurved,
    MapLineStyle.straight => lineShapeStraight,
    MapLineStyle.elbow => lineShapeElbow,
  };

  String sizeName(MapSize size) => switch (size) {
    MapSize.small => sizeSmall,
    MapSize.medium => sizeMedium,
    MapSize.large => sizeLarge,
  };

  String lineName(MapLinePattern pattern) => switch (pattern) {
    MapLinePattern.solid => lineSolid,
    MapLinePattern.dashed => lineDashed,
    MapLinePattern.dotted => lineDotted,
  };

  String backgroundName(MapCanvasPattern pattern) => switch (pattern) {
    MapCanvasPattern.theme => backgroundBasic,
    MapCanvasPattern.grid => backgroundGrid,
    MapCanvasPattern.dots => backgroundDots,
    MapCanvasPattern.dark => backgroundDark,
    MapCanvasPattern.plain => backgroundPlain,
  };

  /// The name of the swatch at [index] (0 to 9).
  String colorName(int index) => switch (index) {
    0 => colorSea,
    1 => colorPlum,
    2 => colorSand,
    3 => colorClay,
    4 => colorGreen,
    5 => colorSlate,
    6 => colorRose,
    7 => colorMoss,
    8 => colorIndigo,
    _ => colorUmber,
  };

  /// The name of a stored icon id, [iconNone] for no icon.
  String iconName(String id) => switch (canonicalMapIcon(id)) {
    'target' => iconTarget,
    'flag' => iconFlag,
    'sparkle' => iconSparkle,
    'list' => iconList,
    'calendar' => iconCalendar,
    'clock' => iconClock,
    'home' => iconHome,
    'text' => iconText,
    'tag' => iconTag,
    'sun' => iconSun,
    'moon' => iconMoon,
    'globe' => iconGlobe,
    'user' => iconUser,
    'pencil' => iconPencil,
    'check' => iconCheck,
    'maps' => iconMaps,
    _ => iconNone,
  };

  /// «عُدّلت اليوم 22:10», «عُدّلت أمس» or «عُدّلت 12 نوفمبر» for a map
  /// edited at [updated], read at [now] (both converted to local time).
  String editedLabel(DateTime updated, DateTime now, String localeName) {
    final at = updated.toLocal();
    final today = now.toLocal();
    final day = DateTime(at.year, at.month, at.day);
    final current = DateTime(today.year, today.month, today.day);
    final days = current.difference(day).inDays;
    if (days <= 0) {
      return editedToday(DateFormat.Hm(localeName).format(at));
    }
    if (days == 1) return editedYesterday;
    return editedOn(DateFormat.MMMd(localeName).format(at));
  }
}
