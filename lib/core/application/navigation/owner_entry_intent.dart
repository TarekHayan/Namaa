/// A fixed navigation request with no owner identity or business payload.
enum OwnerEntryIntent { newTask, taskMatrix, taskOverdue, newHabit }

/// A request to open the owner's most recently edited map in the editor (the
/// overview's «آخر خريطة»). It names no map: the library opens the first map
/// it lists, the same one the overview showed. Every tap makes a new request,
/// so a repeat is told apart from the one already handled.
final class OpenLatestMapRequest {
  OpenLatestMapRequest();
}
