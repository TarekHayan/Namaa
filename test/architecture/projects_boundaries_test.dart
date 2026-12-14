import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

String _normalized(File file) => file.path.replaceAll('\\', '/');

/// The `lib/...` path an import points to, or null for a non-project import.
String? _projectTarget(String sourcePath, String target) {
  const prefix = 'package:namma_project/';
  if (target.startsWith(prefix)) {
    return 'lib/${target.substring(prefix.length)}';
  }
  if (target.contains(':')) return null;
  return _normalized(File.fromUri(File(sourcePath).parent.uri.resolve(target)));
}

/// The feature folder and layer of a `lib/features/<feature>/<layer>/...` path.
({String feature, String layer})? _featureOf(String path) {
  final match = RegExp(r'^lib/features/([^/]+)/([^/]+)/').firstMatch(path);
  if (match == null) return null;
  return (feature: match.group(1)!, layer: match.group(2)!);
}

List<String> _violations(String path, String source) {
  final issues = <String>[];
  for (final match in _directive.allMatches(source)) {
    final raw = match.group(1)!;
    final target = _projectTarget(path, raw);
    if (target == null) continue;
    final other = _featureOf(target);
    if (other == null || other.feature == 'projects') continue;
    final tasksApi =
        other.feature == 'tasks' &&
        (other.layer == 'domain' || other.layer == 'application');
    if (!tasksApi) {
      issues.add('$path imports another feature beyond Tasks API: $raw');
    }
  }
  return issues;
}

void main() {
  test('scanner accepts Tasks domain and application only', () {
    const path = 'lib/features/projects/domain/example.dart';
    expect(
      _violations(path, '''
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/application/task_ports.dart';
import 'package:namma_project/features/projects/data/x.dart';
import 'package:flutter/material.dart';
'''),
      isEmpty,
    );
    expect(
      _violations(path, '''
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/tasks/presentation/tasks_screen.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import '../../focus/domain/focus_session.dart';
'''),
      hasLength(4),
    );
  });

  test(
    'Projects imports no other feature but Tasks domain and application',
    () {
      final root = Directory('lib/features/projects');
      if (!root.existsSync()) return;
      final violations = <String>[];
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        violations.addAll(
          _violations(_normalized(file), file.readAsStringSync()),
        );
      }
      expect(violations, isEmpty);
    },
  );
}
