/// Puts a subtree inside one world.
library;

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'app_world.dart';

/// Tints everything below it for [world]: `AppColors.of(context)`, the
/// Material themes (buttons, progress, switches) and every shared `App*`
/// widget take the world's accent, with no widget naming a color.
///
/// Wrap a world's pages once, at the shell; never inside a feature widget.
class AppWorldTheme extends StatelessWidget {
  const AppWorldTheme({super.key, required this.world, required this.child});

  final AppWorld world;
  final Widget child;

  /// The world of the nearest [AppWorldTheme] (Home outside any world).
  static AppWorld of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AppWorldScope>()?.world ??
      AppWorld.home;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    return _AppWorldScope(
      world: world,
      child: Theme(data: AppTheme.forWorld(base, world), child: child),
    );
  }
}

class _AppWorldScope extends InheritedWidget {
  const _AppWorldScope({required this.world, required super.child});

  final AppWorld world;

  @override
  bool updateShouldNotify(_AppWorldScope oldWidget) => world != oldWidget.world;
}
