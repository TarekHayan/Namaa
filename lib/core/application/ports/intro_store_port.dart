/// Where the app remembers which intros the user asked not to see again.
///
/// An intro is a world's welcome or a tab's card (see the app frame's intro
/// content). Each one has its own id and its own flag. The flags live on this
/// device only: they are not part of any account and are never synced.
library;

abstract interface class IntroStorePort {
  /// Whether the user asked not to see the intro [id] again.
  Future<bool> isDismissed(String id);

  /// Remembers that the intros [ids] must not show again.
  Future<void> dismiss(Iterable<String> ids);

  /// Forgets every flag: all intros show again.
  Future<void> reset();
}
