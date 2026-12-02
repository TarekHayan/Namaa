import 'package:flutter/widgets.dart';

import '../domain/focus_mode.dart';

/// Resolves [FocusStrings] from the active localization bundle.
typedef FocusStringsResolver = FocusStrings Function(BuildContext context);

/// User-facing strings required by the Focus presentation layer so the feature
/// stays decoupled from generated localization classes.
abstract interface class FocusStrings {
  String modeName(FocusMode mode);

  String get timerLabel;
  String get start;
  String get pause;
  String get resume;
  String get pausedMark;

  String get chimeOn;
  String get chimeOff;
  String chimeLabel({required bool muted});

  String get loading;
  String get loadError;
  String get retry;
  String get saveFailed;

  String completed(int xp);
  String get completedCapped;
  String get breakFinished;

  String remainingSemantics(int wholeMinutes);
  String countdownSemantics(FocusMode mode, int wholeMinutes);

  String announceStarted(FocusMode mode, int minutes);
  String announcePaused(int wholeMinutes);
  String announceResumed(int wholeMinutes);
}
