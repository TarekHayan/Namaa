import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// The place of a desktop side panel next to its page. While [open] it shows
/// the panel [builder] makes; the panel slides in from the end edge (left in
/// Arabic, right in English) over [AppMotion.sheetOpen] on the standard
/// curve, and out over [AppMotion.sheetClose] on the accelerate curve. With
/// reduced motion it only fades over [AppMotion.sheetFadeReduced]. The slot
/// keeps the last panel on screen until it has left, and a panel that is
/// leaving takes no taps.
class AppSidePanelSlot extends StatefulWidget {
  const AppSidePanelSlot({
    super.key,
    required this.open,
    required this.builder,
  });

  final bool open;
  final WidgetBuilder builder;

  @override
  State<AppSidePanelSlot> createState() => _AppSidePanelSlotState();
}

class _AppSidePanelSlotState extends State<AppSidePanelSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// The panel as last built while open, kept while it leaves.
  Widget? _panel;
  bool _reduced = false;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !widget.open && mounted) {
      setState(() => _panel = null);
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.sheetOpen,
      reverseDuration: AppMotion.sheetClose,
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_onStatus);
    // A panel that is open when the page opens is just there.
    if (widget.open) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant AppSidePanelSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    if (widget.open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.open) _panel = widget.builder(context);
    final reduced = AppMotion.reduced(context);
    if (reduced != _reduced) {
      _reduced = reduced;
      _controller
        ..duration = reduced ? AppMotion.sheetFadeReduced : AppMotion.sheetOpen
        ..reverseDuration = reduced
            ? AppMotion.sheetFadeReduced
            : AppMotion.sheetClose;
    }
    final panel = _panel;
    if (panel == null) return const SizedBox.shrink();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return IgnorePointer(
      ignoring: !widget.open,
      child: AnimatedBuilder(
        animation: _controller,
        child: panel,
        builder: (context, child) {
          if (reduced) {
            return Opacity(opacity: _controller.value, child: child);
          }
          final position = _controller.status == AnimationStatus.reverse
              ? AppMotion.accelerate.flipped.transform(_controller.value)
              : AppMotion.standard.transform(_controller.value);
          return FractionalTranslation(
            translation: Offset((rtl ? -1 : 1) * (1 - position), 0),
            child: child,
          );
        },
      ),
    );
  }
}
