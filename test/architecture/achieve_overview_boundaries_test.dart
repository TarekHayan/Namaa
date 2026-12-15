import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The «إنجاز» overview reads Tasks, Habits and Mind Maps only through its
/// own ports. Its data adapters are the only files that import another
/// feature, and only that feature's application and domain layers; its screen
/// reuses the Habits row and strings, nothing else of another feature's UI.
final _directive = RegExp(
  r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);
final _directStorage = RegExp(
  r'\b(?:FoundationDatabase|taskRecords|habitRecords|habitDayRecords|xpAwards|'
  r'focusSessions|'
  r'DriftTaskRepository|DriftHabitRepository|DriftMapRepository|'
  r'DriftFocusSessionRepository|'
  r'DriftAwardLedger|TaskCompletionUnitOfWork|TaskCompletionCommit|'
  r'DriftFocusUnitOfWork|'
  r'SupabaseClient)\b',
);
final _awardWrite = RegExp(
  r'\b(?:TaskCompletionAward\s*\(|writeAward\s*\(|insertAward\s*\(|'
  r'commitAward\s*\(|insertOnce\s*\()',
);

/// The overview v2 presentation imports no other feature's UI or logic.
const _allowedPresentationReuse = <String>{};

String _normalize(String path) => path.replaceAll('\\', '/');

String? _projectTarget(String sourcePath, String target) {
  const packagePrefix = 'package:namma_project/';
  if (target.startsWith(packagePrefix)) {
    return 'lib/${target.substring(packagePrefix.length)}';
  }
  if (target.contains(':')) return null;
  final segments = _normalize(sourcePath).split('/')..removeLast();
  for (final part in target.split('/')) {
    if (part == '..') {
      if (segments.isNotEmpty) segments.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      segments.add(part);
    }
  }
  return segments.join('/');
}

List<String> _violations(String path, String source) {
  final issues = <String>[];
  final file = _normalize(path);
  final inData = file.startsWith('lib/features/achieve_overview/data/');
  final inPresentation = file.startsWith(
    'lib/features/achieve_overview/presentation/',
  );
  for (final match in _directive.allMatches(source)) {
    final import = match.group(1)!;
    final target = _projectTarget(path, import);
    if (target == null) continue;
    if (target.startsWith('lib/core/data/') ||
        target.startsWith('lib/core/platform/')) {
      issues.add('$file imports storage/platform implementation: $import');
    }
    final other = RegExp(
      r'^lib/features/(tasks|habits|xp|mind_maps|focus)/([^/]+)/',
    ).firstMatch(target);
    if (other == null) continue;
    final layer = other[2]!;
    final allowed = inData
        ? (layer == 'application' || layer == 'domain')
        : inPresentation && _allowedPresentationReuse.contains(target);
    if (!allowed) issues.add('$file bypasses the overview ports: $import');
  }
  if (_directStorage.hasMatch(source)) {
    issues.add('$file accesses owner storage directly');
  }
  if (_awardWrite.hasMatch(source)) {
    issues.add('$file writes an award instead of using the Tasks path');
  }
  return issues;
}

void main() {
  test('negative controls reject bypasses of the overview ports', () {
    expect(
      _violations(
        'lib/features/achieve_overview/application/shortcut.dart',
        "import 'package:namma_project/features/tasks/domain/task.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/presentation/shortcut.dart',
        "import '../../tasks/presentation/tasks_cubit.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        "import '../../habits/data/drift_habit_repository.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        "import '../../../core/data/local/foundation_database.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        'final rows = database.taskRecords;',
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        'await ledger.insertOnce(award);',
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/application/shortcut.dart',
        "import 'package:namma_project/features/focus/domain/focus_mode.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/presentation/shortcut.dart',
        "import '../../focus/presentation/focus_cubit.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        "import '../../focus/data/drift_focus_session_repository.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/shortcut.dart',
        'final rows = database.focusSessions;',
      ),
      isNotEmpty,
    );
  });

  test('adapters may read only the application and domain of an owner', () {
    expect(
      _violations(
        'lib/features/achieve_overview/data/tasks_overview_adapter.dart',
        "import 'package:namma_project/features/tasks/application/task_repository.dart';",
      ),
      isEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/data/focus_overview_adapter.dart',
        "import 'package:namma_project/features/focus/application/focus_session_repository.dart';\n"
            "import 'package:namma_project/features/focus/domain/focus_mode.dart';",
      ),
      isEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/presentation/widgets/overview_cards.dart',
        "import 'package:namma_project/features/habits/presentation/widgets/habit_row.dart';",
      ),
      isNotEmpty,
    );
    expect(
      _violations(
        'lib/features/achieve_overview/presentation/widgets/overview_cards.dart',
        "import 'package:namma_project/features/habits/presentation/widgets/habit_sheet.dart';",
      ),
      isNotEmpty,
    );
  });

  test('every overview file honors the boundaries', () {
    final violations = <String>[];
    for (final file in Directory(
      'lib/features/achieve_overview',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      violations.addAll(
        _violations(_normalize(file.path), file.readAsStringSync()),
      );
    }
    expect(violations, isEmpty);
  });

  test('composition wires the ports to their adapters', () {
    final composition = File(
      'lib/app/composition/configure_dependencies.dart',
    ).readAsStringSync();
    expect(composition, contains('registerLazySingleton<OverviewTasksPort>'));
    expect(
      composition,
      contains('registerLazySingleton<OverviewProjectsPort>'),
    );
    expect(composition, contains('registerLazySingleton<OverviewHabitsPort>'));
    expect(composition, contains('registerLazySingleton<OverviewFocusPort>'));
    expect(composition, contains('registerLazySingleton<OverviewXpPort>'));
    expect(composition, contains('TasksOverviewAdapter('));
    expect(composition, contains('ProjectsOverviewAdapter('));
    expect(composition, contains('HabitsOverviewAdapter('));
    expect(composition, contains('FocusOverviewAdapter('));
    expect(composition, contains('XpOverviewAdapter('));
  });
}
