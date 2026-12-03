import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/focus_strings_adapter.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';

void main() {
  test('defaults to English notification titles for focus and breaks', () {
    final titles = LocalizedFocusAlertTitles();

    expect(titles.titleFor(FocusMode.focus), 'Focus session finished');
    expect(titles.titleFor(FocusMode.shortBreak), 'Break finished');
    expect(titles.titleFor(FocusMode.longBreak), 'Break finished');
  });

  test('switches to Arabic and regional locales and falls back safely', () {
    final titles = LocalizedFocusAlertTitles(initialLocale: const Locale('ar'));

    expect(titles.titleFor(FocusMode.focus), 'انتهت جلسة التركيز');
    expect(titles.titleFor(FocusMode.shortBreak), 'انتهت الاستراحة');
    expect(titles.titleFor(FocusMode.longBreak), 'انتهت الاستراحة');

    titles.setLocale(const Locale('en', 'US'));
    expect(titles.titleFor(FocusMode.focus), 'Focus session finished');
    expect(titles.titleFor(FocusMode.shortBreak), 'Break finished');

    titles.setLocale(const Locale('ar', 'EG'));
    expect(titles.titleFor(FocusMode.focus), 'انتهت جلسة التركيز');
    expect(titles.titleFor(FocusMode.longBreak), 'انتهت الاستراحة');

    titles.setLocale(const Locale('fr'));
    expect(titles.titleFor(FocusMode.focus), 'Focus session finished');
    expect(titles.titleFor(FocusMode.shortBreak), 'Break finished');
  });
}
