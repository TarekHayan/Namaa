import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/features/tasks/presentation/tasks_side.dart';

const Key kTasksSideTasksPaneKey = Key('tasks_side_tasks_pane');
const Key kTasksSideProjectsPaneKey = Key('tasks_side_projects_pane');

/// The two sides of the «المهام» tab, both alive: the one that is not shown
/// keeps its state and its scroll position. The projects side is built the
/// first time it is shown.
///
/// Switching: the old side fades out in [AppMotion.sideOut], then the new
/// one comes in over [AppMotion.sideIn] after [AppMotion.sideInDelay],
/// rising [AppMotion.sideRise] px from the end it sits on. With reduced
/// motion the new side only fades in over [AppMotion.sideReduced].
class TasksSideStack extends StatefulWidget {
  const TasksSideStack({
    super.key,
    required this.side,
    required this.tasks,
    required this.projects,
  });

  final TasksSide side;
  final Widget tasks;
  final WidgetBuilder projects;

  @override
  State<TasksSideStack> createState() => _TasksSideStackState();
}

class _TasksSideStackState extends State<TasksSideStack>
    with SingleTickerProviderStateMixin {
  static const Duration _total = Duration(milliseconds: 230);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: 1,
    duration: _total,
    animationBehavior: AnimationBehavior.preserve,
  );
  late TasksSide _from = widget.side;
  late bool _projectsBuilt = widget.side == TasksSide.projects;
  bool _reduced = false;

  @override
  void didUpdateWidget(TasksSideStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.side == oldWidget.side) return;
    _from = oldWidget.side;
    if (widget.side == TasksSide.projects) _projectsBuilt = true;
    _reduced = AppMotion.reduced(context);
    _controller.duration = _reduced ? AppMotion.sideReduced : _total;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final running = _controller.isAnimating;
        final elapsed =
            _controller.value * _controller.duration!.inMicroseconds;
        Widget slot(TasksSide which, Key key, Widget child) {
          final active = widget.side == which;
          final leaving = running && _from == which && !active;
          final visible = active || leaving;
          var opacity = 1.0;
          var dx = 0.0;
          if (running && active) {
            if (_reduced) {
              opacity = (elapsed / AppMotion.sideReduced.inMicroseconds).clamp(
                0.0,
                1.0,
              );
            } else {
              final p =
                  ((elapsed - AppMotion.sideInDelay.inMicroseconds) /
                          AppMotion.sideIn.inMicroseconds)
                      .clamp(0.0, 1.0);
              final eased = AppMotion.standard.transform(p);
              opacity = eased;
              // The projects side sits toward the end of the line.
              final toward =
                  (which == TasksSide.projects ? 1.0 : -1.0) *
                  (rtl ? -1.0 : 1.0);
              dx = toward * AppMotion.sideRise * (1 - eased);
            }
          } else if (leaving) {
            opacity = _reduced
                ? 0
                : 1 -
                      AppMotion.accelerate.transform(
                        (elapsed / AppMotion.sideOut.inMicroseconds).clamp(
                          0.0,
                          1.0,
                        ),
                      );
          }
          return Offstage(
            offstage: !visible,
            child: TickerMode(
              enabled: visible,
              child: IgnorePointer(
                ignoring: !active,
                child: Opacity(
                  key: key,
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  ),
                ),
              ),
            ),
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            slot(TasksSide.tasks, kTasksSideTasksPaneKey, widget.tasks),
            if (_projectsBuilt)
              slot(
                TasksSide.projects,
                kTasksSideProjectsPaneKey,
                widget.projects(context),
              ),
          ],
        );
      },
    );
  }
}
