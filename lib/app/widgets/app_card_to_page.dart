import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';

/// A page that grows out of the card it was opened from and goes back into
/// the same card (a project's card into its page).
///
/// [base] (the list with the cards) stays in the tree all the time, so its
/// scroll position is kept while the page is open. While [open] is true the
/// page built by [pageBuilder] covers it: it opens from [origin] (the card's
/// rectangle in global coordinates) to the whole area in
/// [AppMotion.projectOpen], and on close shrinks back to [origin] in
/// [AppMotion.projectBack]. Without an [origin], or with reduced motion, the
/// page only fades ([AppMotion.sideReduced] with reduced motion).
class AppCardToPage extends StatefulWidget {
  const AppCardToPage({
    super.key,
    required this.base,
    required this.pageBuilder,
    required this.open,
    this.origin,
  });

  final Widget base;

  /// Builds the page; called while it is open or still closing.
  final WidgetBuilder pageBuilder;
  final bool open;

  /// The card's rectangle on screen, in global coordinates.
  final Rect? origin;

  @override
  State<AppCardToPage> createState() => _AppCardToPageState();
}

class _AppCardToPageState extends State<AppCardToPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
    animationBehavior: AnimationBehavior.preserve,
  );

  /// The page's own widget stays the same while it grows and shrinks.
  final GlobalKey _pageKey = GlobalKey();

  @override
  void didUpdateWidget(AppCardToPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    final reduced = AppMotion.reduced(context);
    _controller.duration = reduced
        ? AppMotion.sideReduced
        : widget.open
        ? AppMotion.projectOpen
        : AppMotion.projectBack;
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
    final reduced = AppMotion.reduced(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final showPage = t > 0 || widget.open;
        return Stack(
          fit: StackFit.expand,
          children: [
            // The list keeps its place and its scroll under the page.
            Offstage(offstage: t >= 1, child: widget.base),
            if (showPage) _page(context, t, reduced),
          ],
        );
      },
    );
  }

  Widget _page(BuildContext context, double t, bool reduced) {
    final colors = AppColors.of(context);
    final page = KeyedSubtree(
      key: _pageKey,
      child: widget.pageBuilder(context),
    );
    final origin = widget.origin;
    if (reduced || origin == null) {
      return Opacity(
        opacity: Curves.linear.transform(t),
        child: IgnorePointer(ignoring: t < 1 && !widget.open, child: page),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = context.findRenderObject() as RenderBox?;
        final full = Offset.zero & constraints.biggest;
        final start = box == null || !box.hasSize
            ? full
            : (box.globalToLocal(origin.topLeft) & origin.size).intersect(full);
        final eased = AppMotion.standard.transform(t);
        final rect = Rect.lerp(start, full, eased)!;
        final radius = AppRadii.lg * (1 - eased);
        // The card's own content gives way to the page's: the page shows
        // from the middle of the growth on.
        final content = Curves.easeIn.transform(
          ((t - 0.35) / 0.65).clamp(0, 1),
        );
        return Stack(
          children: [
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                ignoring: t < 1 && !widget.open,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: ColoredBox(
                    color: Color.lerp(colors.surface, colors.clear, eased)!,
                    child: OverflowBox(
                      alignment: Alignment.topCenter,
                      minWidth: full.width,
                      maxWidth: full.width,
                      minHeight: full.height,
                      maxHeight: full.height,
                      child: Opacity(opacity: content, child: page),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
