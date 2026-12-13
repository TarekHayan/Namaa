import 'package:flutter/widgets.dart';

import '../domain/focus_lengths.dart';
import '../domain/focus_mode.dart';

/// Resolves [FocusStrings] from the active localization bundle.
typedef FocusStringsResolver = FocusStrings Function(BuildContext context);

/// User-facing strings required by the Focus presentation layer so the feature
/// stays decoupled from generated localization classes.
abstract interface class FocusStrings {
  String modeName(FocusMode mode);
  String get modeGroupLabel;

  String get timerLabel;
  String get start;
  String get pause;
  String get resume;
  String get reset;
  String get skip;
  String get minusMinute;
  String get plusMinute;
  String get minuteShort;
  String get pausedMark;

  String get chimeOn;
  String get chimeOff;
  String chimeLabel({required bool muted});

  String get presetLabel;
  String presetName(FocusPreset preset);
  String get settingsLabel;

  String get taskLabel;
  String get noTask;
  String get noOpenTasks;
  String get noOpenTasksHint;
  String get taskPickerTitle;

  /// «جلسة X من N»: the next session of a task's estimate.
  String sessionOf(int current, int total);

  /// «اكتملت الجلسات N من N»: every session of the estimate is done.
  String sessionsAllDone(int total);
  String get close;
  String get taskToday;
  String get taskTomorrow;
  String get taskDoFirst;
  String formatTaskDay(DateTime day);
  String formatTaskTime(DateTime time);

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
  String announceModeChanged(FocusMode mode, int minutes);

  String get statsLabel;
  String get statsSessions;
  String get statsMinutes;
  String get statsXp;
  String get historyTitle;
  String sessionMinutes(int minutes);
  String xpAwarded(int xp);
  String get historyYesterday;
  String formatHistoryDay(DateTime day, {required bool includeYear});
  String formatHistoryTime(DateTime time);
  String get loadingMore;
  String get emptyTitle;
  String get emptyStart;
  String get historyErrorTitle;
  String get historyErrorBody;
  String get floatingTimer;
  String get floatingTimerHint;
  String floatingSemantics(FocusMode mode, String time, {required bool paused});

  String get fullscreenEnter;
  String get fullscreenExit;
  String get fullscreenEscHint;
  String fullscreenSemantics(FocusMode mode, int wholeMinutes);

  String get customTitle;
  String get customLead;
  String get customUnit;
  String get customRangeError;
  String get customStopNote;
  String get customSave;
  String get customCancel;
  String customMinus(FocusMode mode);
  String customPlus(FocusMode mode);
  String customFieldSemantics(FocusMode mode, int minutes);

  /// A task's own focus setup (010, 2026-12-13).
  String get planTitle;
  String get planLead;
  String get planEvery;
  String planFocusRangeError(int max);
  String get planEveryRangeError;
  String get planEveryMinus;
  String get planEveryPlus;
  String planEverySemantics(int count);
  String get planEdit;
  String get planSetup;
  String planSummary(int focus, int shortBreak, int longBreak, int every);
  String get planSaveFailed;

  /// «المهمة خلصت؟» after the last focus session of a planned task.
  String get taskDoneTitle;
  String taskDoneBody(String title);
  String get taskDoneYes;
  String get taskDoneNo;
  String get taskDoneCompleted;
  String get taskDoneFailed;
}
