/// Puts a subtree inside one world.
library;

import 'package:flutter/material.dart';

import 'app_motion.dart';
import 'app_theme.dart';
import 'app_world.dart';

/// Gives everything below it the base and accent of [world]:
/// `AppColors.of(context)`, the Material themes (buttons, progress, switches)
/// and every shared `App*` widget take the world's tokens, with no widget
/// naming a color. Changing [world] glides the base over
/// [AppMotion.worldBase] (not with reduced motion).
///
/// Wrap a world's pages once, at the shell; never inside a feature widget.
class AppWorldTheme extends StatefulWidget {
  const AppWorldTheme({super.key, required this.world, required this.child});

  final AppWorld world;
  final Widget child;

  /// The world of the nearest [AppWorldTheme] (Home outside any world).
  static AppWorld of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AppWorldScope>()?.world ??
      AppWorld.home;

  @override
  State<AppWorldTheme> createState() => _AppWorldThemeState();
}

class _AppWorldThemeState extends State<AppWorldTheme> {
  ThemeData? _base;
  AppWorld? _world;
  double? _width;
  ThemeData? _data;

  /// The theme data is rebuilt only when the surrounding theme or the world
  /// changes, so a rebuild of the frame does not restart the glide.
  ThemeData _dataFor(ThemeData base, double width) {
    if (!identical(base, _base) || widget.world != _world || width != _width) {
      _base = base;
      _world = widget.world;
      _width = width;
      _data = AppTheme.forWorld(base, widget.world, width: width);
    }
    return _data!;
  }

  @override
  Widget build(BuildContext context) {
    final data = _dataFor(Theme.of(context), MediaQuery.sizeOf(context).width);
    return _AppWorldScope(
      world: widget.world,
      child: AnimatedTheme(
        data: data,
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : AppMotion.worldBase,
        child: widget.child,
      ),
    );
  }
}

class _AppWorldScope extends InheritedTheme {
  const _AppWorldScope({required this.world, required super.child});

  final AppWorld world;

  @override
  bool updateShouldNotify(_AppWorldScope oldWidget) => world != oldWidget.world;

  /// Dialogs and sheets opened from a world are built under the navigator, so
  /// they re-enter this scope and keep resolving the same world.
  @override
  Widget wrap(BuildContext context, Widget child) =>
      _AppWorldScope(world: world, child: child);
}
