import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_coordinator.dart';
import 'package:namma_project/features/focus/application/focus_task_plan_state_port.dart';
import 'package:namma_project/features/focus/presentation/focus_strings.dart';

const Key kFocusTaskDonePanelKey = Key('focus_task_done_panel');
const Key kFocusTaskDoneYesKey = Key('focus_task_done_yes');
const Key kFocusTaskDoneNoKey = Key('focus_task_done_no');

/// Asks «المهمة خلصت؟» on whatever page is open once the last focus session
/// of a planned task ended (010, 2026-12-13). It wraps the page area of the
/// app frame and reads the question from [FocusTaskPlanCoordinator], which
/// keeps it (also across a restart) until it is answered.
///
/// The dialog opens only while the app is in the foreground and no other
/// route (a dialog, a sheet, another page) is on top; it opens as soon as that
/// stops being true. «أيوه» completes the task through Tasks, «لسه» clears the
/// question and leaves the task open.
class FocusTaskDoneHost extends StatefulWidget {
  const FocusTaskDoneHost({
    super.key,
    required this.coordinator,
    required this.stringsResolver,
    required this.child,
    this.onUserCompleted,
  });

  final FocusTaskPlanCoordinator coordinator;
  final FocusStringsResolver stringsResolver;
  final Widget child;

  /// Runs after the person answered «أيوه» and the task was completed (its
  /// completion sound, 011). Never runs for «لسه» or a failed completion.
  final void Function(String taskId)? onUserCompleted;

  @override
  State<FocusTaskDoneHost> createState() => _FocusTaskDoneHostState();
}

class _FocusTaskDoneHostState extends State<FocusTaskDoneHost>
    with WidgetsBindingObserver {
  StreamSubscription<FocusPendingDone?>? _sub;
  AppLifecycleState? _lifecycle;
  bool _asking = false;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    _listen();
    _schedule();
  }

  @override
  void didUpdateWidget(FocusTaskDoneHost old) {
    super.didUpdateWidget(old);
    if (!identical(old.coordinator, widget.coordinator)) {
      unawaited(_sub?.cancel());
      _listen();
      _schedule();
    }
  }

  void _listen() {
    _sub = widget.coordinator.pendingDoneChanges.listen((_) => _schedule());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    if (state == AppLifecycleState.resumed) _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The page route's «current» flag is a dependency: it turns true again
    // when a dialog or sheet above it closes.
    ModalRoute.of(context);
    _schedule();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub?.cancel());
    super.dispose();
  }

  void _schedule() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) unawaited(_maybeAsk());
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  bool get _foreground =>
      _lifecycle == null || _lifecycle == AppLifecycleState.resumed;

  Future<void> _maybeAsk() async {
    final pending = widget.coordinator.pendingDone;
    if (_asking || pending == null || !_foreground) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _asking = true;
    final strings = widget.stringsResolver(context);
    final toast = AppToast.of(context);
    try {
      final done = await showAppConfirmDialog(
        context: context,
        title: strings.taskDoneTitle,
        body: strings.taskDoneBody(pending.title),
        cancelLabel: strings.taskDoneNo,
        confirmLabel: strings.taskDoneYes,
        destructive: false,
        panelKey: kFocusTaskDonePanelKey,
        confirmKey: kFocusTaskDoneYesKey,
        cancelKey: kFocusTaskDoneNoKey,
      );
      if (done == true) {
        final completed = await widget.coordinator.completeTask(
          pending.owner,
          pending.taskId,
        );
        if (completed) widget.onUserCompleted?.call(pending.taskId);
        // A failed completion is announced; the task can still be finished
        // from Tasks.
        toast.show(
          completed ? strings.taskDoneCompleted : strings.taskDoneFailed,
          icon: completed ? AppIcons.check : AppIcons.alert,
        );
        if (!completed) await widget.coordinator.dismissPendingDone();
      } else {
        await widget.coordinator.dismissPendingDone();
      }
    } finally {
      _asking = false;
    }
    if (mounted) _schedule();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
