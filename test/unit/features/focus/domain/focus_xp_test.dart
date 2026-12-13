import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/domain/focus_xp.dart';

/// T009: the XP amount and the daily cap. The amount vectors are the ones
/// supabase/tests/focus_xp_integrity_test.sql checks on the server.
void main() {
  final fixture =
      jsonDecode(File('test/fixtures/focus/xp_vectors.json').readAsStringSync())
          as Map<String, dynamic>;
  final amounts = (fixture['amounts'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  test('the fixture holds the approved amounts', () {
    expect(
      {for (final row in amounts) row['minutes'] as int: row['xp'] as int},
      {1: 5, 2: 5, 25: 15, 50: 30, 51: 31, 180: 108},
    );
  });

  for (final row in amounts) {
    test('${row['minutes']} minutes earn ${row['xp']} XP', () {
      expect(focusSessionXp(row['minutes'] as int), row['xp']);
    });
  }

  test('the daily cap is 120', () {
    expect(kFocusDailyXpCap, 120);
    expect(fixture['dailyCap'], kFocusDailyXpCap);
  });

  test('eight 25-minute sessions earn 120 and the ninth earns 0', () {
    var used = 0;
    for (var session = 1; session <= 8; session++) {
      final xp = cappedFocusXp(25, used);
      expect(xp, 15, reason: 'session $session');
      used += xp;
    }
    expect(used, 120);
    expect(cappedFocusXp(25, used), 0);
  });

  test('a session that crosses the cap earns only what is left', () {
    expect(cappedFocusXp(50, 100), 20);
    expect(cappedFocusXp(50, 119), 1);
  });

  test('a day already above the cap earns 0, never a negative amount', () {
    expect(cappedFocusXp(25, 121), 0);
    expect(cappedFocusXp(180, 500), 0);
  });
}
