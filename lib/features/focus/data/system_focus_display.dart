import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/features/focus/application/focus_display_port.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

/// What kind of device the Focus timer is running on, for the display seam.
enum FocusDisplayTarget { desktop, mobile, other }

/// The target of the current host process.
FocusDisplayTarget currentFocusDisplayTarget() =>
    switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux => FocusDisplayTarget.desktop,
      TargetPlatform.android || TargetPlatform.iOS => FocusDisplayTarget.mobile,
      TargetPlatform.fuchsia => FocusDisplayTarget.other,
    };

/// Narrow seam over `wakelock_plus`, `window_manager` and `SystemChrome` so
/// tests use a fake and never touch a platform channel.
abstract interface class FocusDisplayClient {
  Future<void> setWakelock({required bool enabled});

  Future<bool> isWindowFullscreen();

  Future<void> setWindowFullscreen({required bool enabled});

  Future<bool> isWindowMaximized();

  Future<void> unmaximizeWindow();

  Future<void> maximizeWindow();

  Future<void> setImmersive({required bool enabled});
}

/// Real [FocusDisplayClient]. `windowManager.ensureInitialized()` runs in
/// `main.dart` on desktop before this is used.
final class PluginFocusDisplayClient implements FocusDisplayClient {
  const PluginFocusDisplayClient();

  @override
  Future<void> setWakelock({required bool enabled}) =>
      WakelockPlus.toggle(enable: enabled);

  @override
  Future<bool> isWindowFullscreen() => windowManager.isFullScreen();

  @override
  Future<void> setWindowFullscreen({required bool enabled}) =>
      windowManager.setFullScreen(enabled);

  @override
  Future<bool> isWindowMaximized() => windowManager.isMaximized();

  @override
  Future<void> unmaximizeWindow() => windowManager.unmaximize();

  @override
  Future<void> maximizeWindow() => windowManager.maximize();

  @override
  Future<void> setImmersive({required bool enabled}) =>
      SystemChrome.setEnabledSystemUIMode(
        enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
}

/// [FocusDisplayPort] that changes nothing: automated tests, previews that
/// must not touch the real window, and platforms without support.
final class NoopFocusDisplay implements FocusDisplayPort {
  const NoopFocusDisplay();

  @override
  Future<void> enterFullscreen() async {}

  @override
  Future<void> exitFullscreen() async {}
}

/// Screen awake everywhere; the app window itself full screen on desktop;
/// immersive system bars on a phone. The app does not lock the orientation
/// anywhere, so a phone keeps following rotation and nothing is restored for
/// it. Every step is isolated: one that fails never blocks the others, and no
/// error escapes.
final class SystemFocusDisplay implements FocusDisplayPort {
  SystemFocusDisplay({
    FocusDisplayClient client = const PluginFocusDisplayClient(),
    FocusDisplayTarget? target,
  }) : _client = client,
       _target = target ?? currentFocusDisplayTarget();

  final FocusDisplayClient _client;
  final FocusDisplayTarget _target;

  bool _active = false;
  bool _leaveWindowFullscreen = false;
  bool _restoreMaximized = false;
  Future<void> _tail = Future<void>.value();

  /// Runs [op] after every earlier call, so a quick enter then exit never
  /// interleaves its platform calls.
  Future<void> _serial(Future<void> Function() op) {
    final next = _tail.then((_) => op());
    _tail = next.catchError((Object _) {});
    return next;
  }

  @override
  Future<void> enterFullscreen() => _serial(_enter);

  @override
  Future<void> exitFullscreen() => _serial(_exit);

  Future<void> _enter() async {
    if (_active) return;
    _active = true;
    await _guard(() => _client.setWakelock(enabled: true));
    switch (_target) {
      case FocusDisplayTarget.desktop:
        // A window that was already full screen stays so on exit.
        var already = false;
        await _guard(() async => already = await _client.isWindowFullscreen());
        _leaveWindowFullscreen = !already;
        if (!already) {
          // window_manager drops the title bar only for a window that is not
          // maximized, so a maximized one is restored first and maximized
          // again on exit.
          var maximized = false;
          await _guard(
            () async => maximized = await _client.isWindowMaximized(),
          );
          _restoreMaximized = maximized;
          if (maximized) {
            await _guard(_client.unmaximizeWindow);
          }
          await _guard(() => _client.setWindowFullscreen(enabled: true));
        }
      case FocusDisplayTarget.mobile:
        await _guard(() => _client.setImmersive(enabled: true));
      case FocusDisplayTarget.other:
        break;
    }
  }

  Future<void> _exit() async {
    if (!_active) return;
    _active = false;
    switch (_target) {
      case FocusDisplayTarget.desktop:
        if (_leaveWindowFullscreen) {
          await _guard(() => _client.setWindowFullscreen(enabled: false));
          if (_restoreMaximized) {
            await _guard(_client.maximizeWindow);
          }
        }
      case FocusDisplayTarget.mobile:
        await _guard(() => _client.setImmersive(enabled: false));
      case FocusDisplayTarget.other:
        break;
    }
    _leaveWindowFullscreen = false;
    _restoreMaximized = false;
    await _guard(() => _client.setWakelock(enabled: false));
  }

  Future<void> _guard(Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (error, stack) {
      debugPrint('Focus display step failed: $error\n$stack');
    }
  }
}
