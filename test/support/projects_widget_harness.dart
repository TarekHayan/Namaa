/// Pumps the Projects list and page in the app's one theme, with real
/// strings, over the in-memory repository of `projects_ui_support.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/projects_strings_adapter.dart';
import 'package:namma_project/app/theme/app_theme.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/theme/app_world_theme.dart';
import 'package:namma_project/features/projects/domain/project.dart';
import 'package:namma_project/features/projects/presentation/project_page_cubit.dart';
import 'package:namma_project/features/projects/presentation/projects_cubit.dart';
import 'package:namma_project/features/projects/presentation/widgets/project_page.dart';
import 'package:namma_project/features/projects/presentation/widgets/projects_list_view.dart';
import 'package:namma_project/features/tasks/domain/task.dart';

import 'projects_ui_support.dart';

/// What a pumped page reported through its callbacks.
final class ProjectsWidgetLog {
  int backs = 0;
  final List<String> openedTasks = [];
  final List<String> openedProjects = [];
  final List<String> maps = [];
}

final DateTime kProjectsTestNow = DateTime(2026, 12, 14, 10);

Future<void> _mount(
  WidgetTester tester,
  Widget child, {
  required Size size,
  required Locale locale,
  required double textScale,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      theme: AppTheme.namaa,
      supportedLocales: FoundationLocalizations.supportedLocales,
      localizationsDelegates: FoundationLocalizations.localizationsDelegates,
      home: AppWorldTheme(
        world: AppWorld.achieve,
        child: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<ProjectsCubit> pumpProjectsList(
  WidgetTester tester,
  ProjectsUiEnv env, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('ar'),
  double textScale = 1,
  ProjectsWidgetLog? log,
}) async {
  final cubit = env.projectsCubit();
  addTearDown(cubit.close);
  await _mount(
    tester,
    ProjectsListView(
      cubit: cubit,
      accountId: kProjectsUiAccount,
      stringsResolver: resolveProjectsStrings,
      onOpenProject: (Project p) => log?.openedProjects.add(p.id),
      now: () => kProjectsTestNow,
    ),
    size: size,
    locale: locale,
    textScale: textScale,
  );
  return cubit;
}

Future<ProjectPageCubit> pumpProjectPage(
  WidgetTester tester,
  ProjectsUiEnv env,
  String projectId, {
  Size size = const Size(390, 844),
  Locale locale = const Locale('ar'),
  double textScale = 1,
  ProjectsWidgetLog? log,
  bool maps = true,
  String? linkedMapId,
}) async {
  final cubit = env.pageCubit();
  addTearDown(cubit.close);
  await _mount(
    tester,
    ProjectPage(
      cubit: cubit,
      accountId: kProjectsUiAccount,
      projectId: projectId,
      stringsResolver: resolveProjectsStrings,
      onBack: () => log?.backs++,
      onOpenTask: (Task t) => log?.openedTasks.add(t.id),
      onOpenMap: maps ? (Project p) => log?.maps.add('open:${p.id}') : null,
      onConvertToMap: maps
          ? (Project p) => log?.maps.add('convert:${p.id}')
          : null,
      liveMapOf: linkedMapId == null ? null : (Project _) async => linkedMapId,
      onDeleteMap: linkedMapId == null
          ? null
          : (String mapId) async {
              log?.maps.add('delete:$mapId');
              return true;
            },
      now: () => kProjectsTestNow,
    ),
    size: size,
    locale: locale,
    textScale: textScale,
  );
  return cubit;
}
