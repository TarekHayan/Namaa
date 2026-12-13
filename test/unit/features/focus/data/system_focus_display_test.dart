import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/data/system_focus_display.dart';

final class _Client implements FocusDisplayClient {
  final List<String> calls = [];
  bool windowAlreadyFullscreen = false;
  bool windowMaximized = false;
  Set<String> failing = {};

  Future<void> _do(String name) async {
    calls.add(name);
    if (failing.contains(name)) throw StateError('$name failed');
  }

  @override
  Future<void> setWakelock({required bool enabled}) => _do('wakelock:$enabled');

  @override
  Future<bool> isWindowFullscreen() async {
    calls.add('isWindowFullscreen');
    return windowAlreadyFullscreen;
  }

  @override
  Future<void> setWindowFullscreen({required bool enabled}) =>
      _do('window:$enabled');

  @override
  Future<bool> isWindowMaximized() async {
    calls.add('isWindowMaximized');
    return windowMaximized;
  }

  @override
  Future<void> unmaximizeWindow() => _do('unmaximize');

  @override
  Future<void> maximizeWindow() => _do('maximize');

  @override
  Future<void> setImmersive({required bool enabled}) =>
      _do('immersive:$enabled');
}

void main() {
  group('desktop', () {
    test('enter keeps the screen awake and takes the window full screen; '
        'exit gives both back', () async {
      final client = _Client();
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.desktop,
      );
      await display.enterFullscreen();
      expect(client.calls, [
        'wakelock:true',
        'isWindowFullscreen',
        'isWindowMaximized',
        'window:true',
      ]);
      client.calls.clear();
      await display.exitFullscreen();
      expect(client.calls, ['window:false', 'wakelock:false']);
    });

    test('a maximized window is unmaximized before full screen and '
        'maximized again after', () async {
      final client = _Client()..windowMaximized = true;
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.desktop,
      );
      await display.enterFullscreen();
      expect(client.calls, [
        'wakelock:true',
        'isWindowFullscreen',
        'isWindowMaximized',
        'unmaximize',
        'window:true',
      ]);
      client.calls.clear();
      await display.exitFullscreen();
      expect(client.calls, ['window:false', 'maximize', 'wakelock:false']);
    });

    test('a window that was not maximized is never maximized', () async {
      final client = _Client();
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.desktop,
      );
      await display.enterFullscreen();
      await display.exitFullscreen();
      expect(client.calls, isNot(contains('unmaximize')));
      expect(client.calls, isNot(contains('maximize')));
    });

    test('a window that was already full screen stays so on exit', () async {
      final client = _Client()..windowAlreadyFullscreen = true;
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.desktop,
      );
      await display.enterFullscreen();
      await display.exitFullscreen();
      expect(client.calls, [
        'wakelock:true',
        'isWindowFullscreen',
        'wakelock:false',
      ]);
    });
  });

  group('mobile', () {
    test('enter hides the system bars, exit restores them; the window is '
        'never touched', () async {
      final client = _Client();
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.mobile,
      );
      await display.enterFullscreen();
      await display.exitFullscreen();
      expect(client.calls, [
        'wakelock:true',
        'immersive:true',
        'immersive:false',
        'wakelock:false',
      ]);
    });
  });

  test('another platform only keeps the screen awake', () async {
    final client = _Client();
    final display = SystemFocusDisplay(
      client: client,
      target: FocusDisplayTarget.other,
    );
    await display.enterFullscreen();
    await display.exitFullscreen();
    expect(client.calls, ['wakelock:true', 'wakelock:false']);
  });

  test(
    'enter and exit are idempotent, and exit without enter does nothing',
    () async {
      final client = _Client();
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.mobile,
      );
      await display.exitFullscreen();
      expect(client.calls, isEmpty);
      await display.enterFullscreen();
      await display.enterFullscreen();
      await display.exitFullscreen();
      await display.exitFullscreen();
      expect(client.calls, [
        'wakelock:true',
        'immersive:true',
        'immersive:false',
        'wakelock:false',
      ]);
    },
  );

  test('a failing step never throws and never blocks the others', () async {
    final client = _Client()
      ..failing = {'wakelock:true', 'window:true', 'window:false'};
    final display = SystemFocusDisplay(
      client: client,
      target: FocusDisplayTarget.desktop,
    );
    await display.enterFullscreen();
    await display.exitFullscreen();
    expect(client.calls, [
      'wakelock:true',
      'isWindowFullscreen',
      'isWindowMaximized',
      'window:true',
      'window:false',
      'wakelock:false',
    ]);
  });

  test(
    'a quick enter then exit never interleaves the platform calls',
    () async {
      final client = _Client();
      final display = SystemFocusDisplay(
        client: client,
        target: FocusDisplayTarget.mobile,
      );
      final enter = display.enterFullscreen();
      final exit = display.exitFullscreen();
      await Future.wait([enter, exit]);
      expect(client.calls, [
        'wakelock:true',
        'immersive:true',
        'immersive:false',
        'wakelock:false',
      ]);
    },
  );

  test('the no-op display does nothing', () async {
    const display = NoopFocusDisplay();
    await display.enterFullscreen();
    await display.exitFullscreen();
  });
}
