import 'package:flutter/widgets.dart';

/// Hides the app frame's navigation (bars, world header and tabs) while it
/// is in the tree, as the Adhkar reader does, and shows it again when it
/// leaves. Outside a frame it does nothing.
class AppFullScreen extends StatefulWidget {
  const AppFullScreen({super.key, required this.child});

  final Widget child;

  @override
  State<AppFullScreen> createState() => _AppFullScreenState();
}

class _AppFullScreenState extends State<AppFullScreen> {
  ValueNotifier<int>? _requests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requests = AppFullScreenScope._of(context);
    if (!identical(requests, _requests)) {
      _release();
      _requests = requests;
      if (requests != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && identical(_requests, requests)) requests.value++;
        });
      }
    }
  }

  void _release() {
    final requests = _requests;
    if (requests == null) return;
    _requests = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The frame may have gone (and disposed its counter) in the meantime.
      if (requests is AppFullScreenRequests && requests.isDisposed) return;
      if (requests.value > 0) requests.value--;
    });
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The counter of [AppFullScreen]s that the app frame owns; it knows when the
/// frame has disposed it, so a release that arrives afterwards is dropped.
final class AppFullScreenRequests extends ValueNotifier<int> {
  AppFullScreenRequests() : super(0);

  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Owned by the app frame: counts the [AppFullScreen]s below it.
class AppFullScreenScope extends InheritedWidget {
  const AppFullScreenScope({
    super.key,
    required this.requests,
    required super.child,
  });

  final ValueNotifier<int> requests;

  static ValueNotifier<int>? _of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppFullScreenScope>()?.requests;

  @override
  bool updateShouldNotify(AppFullScreenScope oldWidget) =>
      requests != oldWidget.requests;
}
