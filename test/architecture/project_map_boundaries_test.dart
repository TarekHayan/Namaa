import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

String _normalized(File file) => file.path.replaceAll('\\', '/');

String? _projectTarget(String sourcePath, String target) {
  const prefix = 'package:namma_project/';
  if (target.startsWith(prefix)) {
    return 'lib/${target.substring(prefix.length)}';
  }
  if (target.contains(':')) return null;
  return _normalized(File.fromUri(File(sourcePath).parent.uri.resolve(target)));
}

({String feature, String layer})? _featureOf(String path) {
  final match = RegExp(r'^lib/features/([^/]+)/([^/]+)/').firstMatch(path);
  if (match == null) return null;
  return (feature: match.group(1)!, layer: match.group(2)!);
}

const _bridged = <String>{'tasks', 'projects', 'mind_maps'};

/// `project_map` may use the domain and application of the three features it
/// joins, and nothing else from other features.
List<String> _bridgeViolations(String path, String source) {
  final issues = <String>[];
  for (final match in _directive.allMatches(source)) {
    final raw = match.group(1)!;
    final target = _projectTarget(path, raw);
    if (target == null) continue;
    final other = _featureOf(target);
    if (other == null || other.feature == 'project_map') continue;
    final allowed =
        _bridged.contains(other.feature) &&
        (other.layer == 'domain' || other.layer == 'application');
    if (!allowed) issues.add('$path imports $raw');
  }
  return issues;
}

/// No file of these features may import `project_map`.
List<String> _reverseViolations(String path, String source) {
  final issues = <String>[];
  for (final match in _directive.allMatches(source)) {
    final raw = match.group(1)!;
    final target = _projectTarget(path, raw);
    if (target != null && target.startsWith('lib/features/project_map/')) {
      issues.add('$path imports $raw');
    }
  }
  return issues;
}

void main() {
  test('scanner limits the bridge to domain and application', () {
    const path = 'lib/features/project_map/data/example.dart';
    expect(
      _bridgeViolations(path, '''
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/projects/application/x.dart';
import 'package:namma_project/features/mind_maps/domain/mind_map.dart';
import 'package:namma_project/core/data/local/foundation_database.dart';
'''),
      isEmpty,
    );
    expect(
      _bridgeViolations(path, '''
import 'package:namma_project/features/tasks/data/drift_task_repository.dart';
import 'package:namma_project/features/projects/presentation/p.dart';
import 'package:namma_project/features/mind_maps/data/m.dart';
import 'package:namma_project/features/focus/domain/focus_session.dart';
import 'package:namma_project/features/today/application/t.dart';
'''),
      hasLength(5),
    );
  });

  test('scanner finds imports of project_map', () {
    expect(
      _reverseViolations(
        'lib/features/tasks/domain/x.dart',
        "import 'package:namma_project/features/project_map/data/b.dart';",
      ),
      hasLength(1),
    );
    expect(
      _reverseViolations(
        'lib/features/tasks/domain/x.dart',
        "import '../../project_map/application/b.dart';",
      ),
      hasLength(1),
    );
  });

  test(
    'project_map uses only domain and application of its three features',
    () {
      final root = Directory('lib/features/project_map');
      if (!root.existsSync()) return;
      final violations = <String>[];
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        violations.addAll(
          _bridgeViolations(_normalized(file), file.readAsStringSync()),
        );
      }
      expect(violations, isEmpty);
    },
  );

  test('tasks, mind_maps, today and focus never import project_map', () {
    final violations = <String>[];
    for (final feature in <String>['tasks', 'mind_maps', 'today', 'focus']) {
      final root = Directory('lib/features/$feature');
      if (!root.existsSync()) continue;
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        violations.addAll(
          _reverseViolations(_normalized(file), file.readAsStringSync()),
        );
      }
    }
    expect(violations, isEmpty);
  });
}
