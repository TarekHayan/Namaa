import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/features/focus/application/focus_alert_port.dart';
import 'package:namma_project/features/focus/domain/focus_lengths.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/presentation/focus_strings.dart';

/// Mutable holder implementing [FocusAlertTitles] for the app's active locale.
///
/// The root app updates it whenever `LocaleCubit` changes language so
/// [FocusTimerService] receives the current localized title at scheduling time
/// without depending on Flutter's `BuildContext`.
final class LocalizedFocusAlertTitles implements FocusAlertTitles {
  LocalizedFocusAlertTitles({Locale initialLocale = const Locale('en')})
    : _l10n = _lookupSupported(initialLocale);

  FoundationLocalizations _l10n;

  static FoundationLocalizations _lookupSupported(Locale locale) {
    final normalized = FoundationLocalizations.delegate.isSupported(locale)
        ? Locale(locale.languageCode)
        : const Locale('en');
    return lookupFoundationLocalizations(normalized);
  }

  /// Updates the active localizations to match [locale].
  void setLocale(Locale locale) {
    _l10n = _lookupSupported(locale);
  }

  @override
  String titleFor(FocusMode mode) => switch (mode) {
    FocusMode.focus => _l10n.focusNotifyFocusEnded,
    FocusMode.shortBreak || FocusMode.longBreak => _l10n.focusNotifyBreakEnded,
  };
}

FocusStrings resolveFocusStrings(BuildContext context) =>
    FocusStringsAdapter(FoundationLocalizations.of(context));

/// Adapts [FoundationLocalizations] to [FocusStrings].
final class FocusStringsAdapter implements FocusStrings {
  const FocusStringsAdapter(this._l10n);

  final FoundationLocalizations _l10n;

  String _modeCode(FocusMode mode) => switch (mode) {
    FocusMode.focus => 'focus',
    FocusMode.shortBreak => 'shortBreak',
    FocusMode.longBreak => 'longBreak',
  };

  @override
  String modeName(FocusMode mode) => switch (mode) {
    FocusMode.focus => _l10n.focusModeFocus,
    FocusMode.shortBreak => _l10n.focusModeShortBreak,
    FocusMode.longBreak => _l10n.focusModeLongBreak,
  };

  @override
  String get modeGroupLabel => _l10n.focusModeGroupLabel;

  @override
  String get timerLabel => _l10n.focusTimerLabel;

  @override
  String get start => _l10n.focusStart;

  @override
  String get pause => _l10n.focusPause;

  @override
  String get resume => _l10n.focusResume;

  @override
  String get reset => _l10n.focusReset;

  @override
  String get skip => _l10n.focusSkip;

  @override
  String get minusMinute => _l10n.focusMinusMinute;

  @override
  String get plusMinute => _l10n.focusPlusMinute;

  @override
  String get minuteShort => _l10n.focusMinuteShort;

  @override
  String get pausedMark => _l10n.focusPausedMark;

  @override
  String get chimeOn => _l10n.focusChimeOn;

  @override
  String get chimeOff => _l10n.focusChimeOff;

  @override
  String chimeLabel({required bool muted}) =>
      muted ? _l10n.focusChimeOffLabel : _l10n.focusChimeOnLabel;

  @override
  String get presetLabel => _l10n.focusPresetLabel;

  @override
  String presetName(FocusPreset preset) => switch (preset) {
    FocusPreset.p25x5 => _l10n.focusPreset25,
    FocusPreset.p50x10 => _l10n.focusPreset50,
    FocusPreset.custom => _l10n.focusPresetCustom,
  };

  @override
  String get settingsLabel => _l10n.focusSettingsLabel;

  @override
  String get taskLabel => _l10n.focusTaskLabel;

  @override
  String get noTask => _l10n.focusNoTask;

  @override
  String get noOpenTasks => _l10n.focusNoOpenTasks;

  @override
  String get noOpenTasksHint => _l10n.focusNoOpenTasksHint;

  @override
  String get taskPickerTitle => _l10n.focusTaskPickerTitle;

  @override
  String sessionOf(int current, int total) =>
      _l10n.focusSessionOf(current, total);

  @override
  String sessionsAllDone(int total) => _l10n.focusSessionsAllDone(total);

  @override
  String get close => _l10n.focusClose;

  @override
  String get taskToday => _l10n.focusTaskToday;

  @override
  String get taskTomorrow => _l10n.focusTaskTomorrow;

  @override
  String get taskDoFirst => _l10n.quadrantDo;

  @override
  String formatTaskDay(DateTime day) =>
      DateFormat(_l10n.tasksDayPattern, _l10n.localeName).format(day);

  @override
  String formatTaskTime(DateTime time) =>
      DateFormat.Hm(_l10n.localeName).format(time);

  @override
  String get loading => _l10n.focusLoading;

  @override
  String get loadError => _l10n.focusLoadError;

  @override
  String get retry => _l10n.focusRetry;

  @override
  String get saveFailed => _l10n.focusSaveFailed;

  @override
  String completed(int xp) => _l10n.focusCompleted(xp);

  @override
  String get completedCapped => _l10n.focusCompletedCapped;

  @override
  String get breakFinished => _l10n.focusBreakFinished;

  @override
  String remainingSemantics(int wholeMinutes) => wholeMinutes <= 0
      ? _l10n.focusSemanticsUnderMinute
      : _l10n.focusSemanticsRemaining(wholeMinutes);

  String _inlineRemaining(int wholeMinutes) => wholeMinutes <= 0
      ? _l10n.focusRemainingUnderMinuteInline
      : _l10n.focusSemanticsRemaining(wholeMinutes);

  @override
  String countdownSemantics(FocusMode mode, int wholeMinutes) =>
      _l10n.focusSemanticsCountdown(
        modeName(mode),
        remainingSemantics(wholeMinutes),
      );

  @override
  String announceStarted(FocusMode mode, int minutes) =>
      _l10n.focusAnnounceStarted(_modeCode(mode), minutes);

  @override
  String announcePaused(int wholeMinutes) =>
      _l10n.focusAnnouncePaused(_inlineRemaining(wholeMinutes));

  @override
  String announceResumed(int wholeMinutes) =>
      _l10n.focusAnnounceResumed(_inlineRemaining(wholeMinutes));

  @override
  String announceModeChanged(FocusMode mode, int minutes) =>
      _l10n.focusAnnounceModeChanged(_modeCode(mode), minutes);

  @override
  String get statsLabel => _l10n.focusStatsLabel;

  @override
  String get statsSessions => _l10n.focusStatsSessions;

  @override
  String get statsMinutes => _l10n.focusStatsMinutes;

  @override
  String get statsXp => _l10n.focusStatsXp;

  @override
  String get historyTitle => _l10n.focusHistoryTitle;

  @override
  String sessionMinutes(int minutes) => _l10n.focusMinutes(minutes);

  @override
  String xpAwarded(int xp) => _l10n.focusXpAwarded(xp);

  @override
  String get historyYesterday => _l10n.focusHistoryYesterday;

  @override
  String formatHistoryDay(DateTime day, {required bool includeYear}) =>
      DateFormat(
        includeYear
            ? _l10n.focusHistoryDayYearPattern
            : _l10n.focusHistoryDayPattern,
        _l10n.localeName,
      ).format(day);

  @override
  String formatHistoryTime(DateTime time) =>
      DateFormat.Hm(_l10n.localeName).format(time);

  @override
  String get loadingMore => _l10n.focusLoadingMore;

  @override
  String get emptyTitle => _l10n.focusEmptyTitle;

  @override
  String get emptyStart => _l10n.focusEmptyStart;

  @override
  String get historyErrorTitle => _l10n.focusHistoryErrorTitle;

  @override
  String get historyErrorBody => _l10n.focusHistoryErrorBody;

  @override
  String get floatingTimer => _l10n.focusFloatingTimer;

  @override
  String get floatingTimerHint => _l10n.focusFloatingTimerHint;

  @override
  String floatingSemantics(
    FocusMode mode,
    String time, {
    required bool paused,
  }) => paused
      ? _l10n.focusFloatingSemanticsPaused(modeName(mode), time)
      : _l10n.focusFloatingSemantics(modeName(mode), time);

  @override
  String get fullscreenEnter => _l10n.focusFullscreenEnter;

  @override
  String get fullscreenExit => _l10n.focusFullscreenExit;

  @override
  String get fullscreenEscHint => _l10n.focusFullscreenEscHint;

  @override
  String fullscreenSemantics(FocusMode mode, int wholeMinutes) =>
      _l10n.focusFullscreenSemantics(
        modeName(mode),
        _l10n.focusMinutes(wholeMinutes),
      );

  @override
  String get customTitle => _l10n.focusCustomTitle;

  @override
  String get customLead => _l10n.focusCustomLead;

  @override
  String get customUnit => _l10n.focusCustomUnit;

  @override
  String get customRangeError => _l10n.focusCustomRangeError;

  @override
  String get customStopNote => _l10n.focusCustomStopNote;

  @override
  String get customSave => _l10n.focusCustomSave;

  @override
  String get customCancel => _l10n.focusCustomCancel;

  @override
  String customMinus(FocusMode mode) => _l10n.focusCustomMinus(modeName(mode));

  @override
  String customPlus(FocusMode mode) => _l10n.focusCustomPlus(modeName(mode));

  @override
  String customFieldSemantics(FocusMode mode, int minutes) =>
      _l10n.focusCustomFieldSemantics(modeName(mode), minutes);

  @override
  String get planTitle => _l10n.focusPlanTitle;

  @override
  String get planLead => _l10n.focusPlanLead;

  @override
  String get planEvery => _l10n.focusPlanEvery;

  @override
  String planFocusRangeError(int max) => _l10n.focusPlanFocusRangeError(max);

  @override
  String get planEveryRangeError => _l10n.focusPlanEveryRangeError;

  @override
  String get planEveryMinus => _l10n.focusPlanEveryMinus;

  @override
  String get planEveryPlus => _l10n.focusPlanEveryPlus;

  @override
  String planEverySemantics(int count) => _l10n.focusPlanEverySemantics(count);

  @override
  String get planEdit => _l10n.focusPlanEdit;

  @override
  String get planSetup => _l10n.focusPlanSetup;

  @override
  String planSummary(int focus, int shortBreak, int longBreak, int every) =>
      _l10n.focusPlanSummary(focus, shortBreak, longBreak, every);

  @override
  String get planSaveFailed => _l10n.focusPlanSaveFailed;

  @override
  String get taskDoneTitle => _l10n.focusTaskDoneTitle;

  @override
  String taskDoneBody(String title) => _l10n.focusTaskDoneBody(title);

  @override
  String get taskDoneYes => _l10n.focusTaskDoneYes;

  @override
  String get taskDoneNo => _l10n.focusTaskDoneNo;

  @override
  String get taskDoneCompleted => _l10n.focusTaskDoneCompleted;

  @override
  String get taskDoneFailed => _l10n.focusTaskDoneFailed;
}
