/// A fixed navigation request with no owner identity or business payload.
enum OwnerEntryIntent { newTask, taskMatrix, taskOverdue, newHabit }

/// A request to open a map in the editor. Without [mapId] it is the owner's
/// most recently edited map (the overview's «آخر خريطة»): the library opens
/// the first map it lists, the same one the overview showed. With [mapId] it
/// is that map (a map just made from a Task, «تحويل لخريطة ذهنية»). Every tap
/// makes a new request, so a repeat is told apart from the one already
/// handled.
final class OpenLatestMapRequest {
  OpenLatestMapRequest({this.mapId});

  final String? mapId;
}
