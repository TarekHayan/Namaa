/// A fixed navigation request with no owner identity or business payload.
enum OwnerEntryIntent {
  newTask,
  taskMatrix,
  taskOverdue,
  tasksProjects,
  newHabit,
}

/// A request to open a map in the editor. Without [mapId] it is the owner's
/// most recently edited map (the overview's «آخر خريطة»): the library opens
/// the first map it lists, the same one the overview showed. With [mapId] it
/// is that map (a map just made from a Task, «تحويل لخريطة ذهنية»). Every tap
/// makes a new request, so a repeat is told apart from the one already
/// handled.
///
/// [fromProjectId] is set when the map was opened from a project's page: the
/// editor's back (the button, Esc and device back) then returns to that
/// project, at [fromScroll] (011, T052).
final class OpenLatestMapRequest {
  OpenLatestMapRequest({this.mapId, this.fromProjectId, this.fromScroll = 0});

  final String? mapId;
  final String? fromProjectId;
  final double fromScroll;
}

/// A request for the Tasks tab to show one project's page: a project opened
/// from its linked map, or the project a map editor returns to. [scroll] is
/// where the page was scrolled to when it was left. Every use makes a new
/// request, so a repeat is told apart from the one already handled.
final class OpenProjectRequest {
  OpenProjectRequest(this.projectId, {this.scroll = 0});

  final String projectId;
  final double scroll;
}
