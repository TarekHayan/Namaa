import 'package:intl/intl.dart';

import '../application/linked_map_rules.dart';
import '../domain/mind_map.dart';
import '../domain/mind_map_node.dart';
import 'mind_maps_strings.dart';

/// The translated names of the map's values, in one place.
extension MapLabels on MindMapsStrings {
  /// What happens to the ideas under [id] when it is deleted alone; [rules] on
  /// a map a project holds, where the tasks are the project's too.
  String deleteBelowBody(LinkedMapRules? rules, String id) => rules == null
      ? deleteIdeaBelowBody
      : deleteLinkedBody(rules.tasksBelow(id));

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

  String statusName(MindMapNodeStatus status) => switch (status) {
    MindMapNodeStatus.notStarted => statusNotStarted,
    MindMapNodeStatus.inProgress => statusInProgress,
    MindMapNodeStatus.completed => statusCompleted,
  };

  String priorityName(MindMapNodePriority priority) => switch (priority) {
    MindMapNodePriority.low => priorityLow,
    MindMapNodePriority.medium => priorityMedium,
    MindMapNodePriority.high => priorityHigh,
  };

  String lineShapeName(MapLineStyle style) => switch (style) {
    MapLineStyle.curved => lineShapeCurved,
    MapLineStyle.straight => lineShapeStraight,
    MapLineStyle.elbow => lineShapeElbow,
  };

  String backgroundName(MapCanvasPattern pattern) => switch (pattern) {
    MapCanvasPattern.theme => backgroundBasic,
    MapCanvasPattern.grid => backgroundGrid,
    MapCanvasPattern.dots => backgroundDots,
    MapCanvasPattern.dark => backgroundDark,
    MapCanvasPattern.plain => backgroundPlain,
  };

  /// The name of the swatch at [index] (0 to 5).
  String colorName(int index) => switch (index) {
    0 => colorBlue,
    1 => colorPurple,
    2 => colorRed,
    3 => colorOrange,
    4 => colorYellow,
    _ => colorGreen,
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
