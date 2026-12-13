import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

String? _target(String source, String reference) {
  const package = 'package:namma_project/';
  if (reference.startsWith(package)) {
    return 'lib/${reference.substring(package.length)}';
  }
  if (reference.contains(':')) return null;
  return File.fromUri(
    File(source).parent.uri.resolve(reference),
  ).path.replaceAll('\\', '/');
}

bool _inFocus(String path) => path.contains('lib/features/focus/');

List<String> _violations(String path, String source) {
  final violations = <String>[];
  final pure =
      path.contains('lib/features/focus/domain/') ||
      path.contains('lib/features/focus/application/');
  for (final match in _import.allMatches(source)) {
    final reference = match.group(1)!;
    final target = _target(path, reference) ?? reference;
    if (pure &&
        (target.startsWith('package:flutter/') ||
            target.startsWith('package:drift/') ||
            target.startsWith('package:supabase_') ||
            target.startsWith('package:uuid/') ||
            target.startsWith('package:flutter_local_notifications/') ||
            target.startsWith('package:audioplayers/') ||
            target.startsWith('package:wakelock_plus/') ||
            target.startsWith('package:window_manager/'))) {
      violations.add('$path imports infrastructure: $reference');
    }
    if (_inFocus(path) &&
        (target.contains('lib/features/tasks/data/') ||
            target.contains('lib/features/tasks/presentation/'))) {
      violations.add('$path reaches into Tasks internals: $reference');
    }
    if (_inFocus(path) && target.contains('lib/features/prayer/')) {
      violations.add('$path imports Prayer: $reference');
    }
    if (path.contains('lib/features/') &&
        !_inFocus(path) &&
        (target.contains('lib/features/focus/data/') ||
            target.contains('lib/features/focus/presentation/'))) {
      violations.add('$path bypasses Focus application: $reference');
    }
  }
  return violations;
}

void main() {
  test('scanner rejects each Focus boundary violation', () {
    const focus = 'lib/features/focus';
    for (final bad in [
      'package:flutter/material.dart',
      'package:drift/drift.dart',
      'package:supabase_flutter/supabase_flutter.dart',
      'package:uuid/uuid.dart',
      'package:flutter_local_notifications/flutter_local_notifications.dart',
      'package:audioplayers/audioplayers.dart',
      'package:wakelock_plus/wakelock_plus.dart',
      'package:window_manager/window_manager.dart',
    ]) {
      for (final layer in ['domain', 'application']) {
        expect(
          _violations('$focus/$layer/example.dart', "import '$bad';"),
          isNotEmpty,
          reason: '$layer must reject $bad',
        );
      }
    }
    expect(
      _violations(
        '$focus/data/example.dart',
        "import 'package:flutter/material.dart';",
      ),
      isEmpty,
    );
    for (final layer in ['data', 'presentation']) {
      expect(
        _violations(
          '$focus/application/example.dart',
          "import 'package:namma_project/features/tasks/$layer/x.dart';",
        ),
        isNotEmpty,
      );
    }
    expect(
      _violations(
        '$focus/data/tasks_focus_adapter.dart',
        "import 'package:namma_project/features/tasks/application/task_repository.dart';",
      ),
      isEmpty,
    );
    for (final layer in ['data', 'presentation']) {
      expect(
        _violations(
          'lib/features/achieve_overview/data/example.dart',
          "import 'package:namma_project/features/focus/$layer/x.dart';",
        ),
        isNotEmpty,
      );
    }
    expect(
      _violations(
        'lib/features/achieve_overview/data/example.dart',
        "import 'package:namma_project/features/focus/application/x.dart';",
      ),
      isEmpty,
    );
    expect(
      _violations(
        'lib/app/example.dart',
        "import 'package:namma_project/features/focus/data/x.dart';",
      ),
      isEmpty,
    );
    expect(
      _violations(
        '$focus/domain/example.dart',
        "import 'package:namma_project/features/prayer/domain/x.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        '$focus/presentation/example.dart',
        "import '../../prayer/application/x.dart';",
      ),
      isNotEmpty,
    );
  });

  test('Focus keeps its architecture boundaries', () {
    final violations = <String>[];
    for (final file in Directory(
      'lib/features',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      violations.addAll(
        _violations(file.path.replaceAll('\\', '/'), file.readAsStringSync()),
      );
    }
    expect(violations, isEmpty);
  });
}
