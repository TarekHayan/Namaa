import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../theme/app_world_theme.dart';

/// The header of a world on phone and tablet: the world's icon tile and name,
/// with optional actions at the end. 56 px high.
class AppWorldHeader extends StatelessWidget {
  const AppWorldHeader({
    super.key,
    required this.worldName,
    this.actions = const [],
  });

  final String worldName;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      height: AppLayout.worldHeaderHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        child: Row(
          children: [
            Container(
              width: AppSizes.worldTileSm,
              height: AppSizes.worldTileSm,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: AppRadii.smAll,
              ),
              child: Icon(
                AppIcons.world(AppWorldTheme.of(context)),
                size: AppSizes.iconSm,
                color: colors.onAccentStrong,
              ),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  worldName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.role(
                    AppTextRole.heading,
                    colors.textPrimary,
                  ),
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// One tab of a world's tab strip.
@immutable
final class AppWorldTab {
  const AppWorldTab({required this.label, this.key, this.icon, this.soonLabel});

  final String label;
  final Key? key;
  final IconData? icon;

  /// When set, the tab is a quiet "coming soon" tab with this marker.
  final String? soonLabel;
}

/// The tab strip under a world's header: the world's tools, the active one in
/// the world's accent with a 3 px indicator that slides to the chosen tab.
/// It scrolls sideways when the tools don't fit. 48 px high.
class AppWorldTabs extends StatefulWidget {
  const AppWorldTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppWorldTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<AppWorldTabs> createState() => _AppWorldTabsState();
}

class _AppWorldTabsState extends State<AppWorldTabs> {
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _tabKeys = _makeKeys(widget.tabs.length);

  /// The selected tab's box in the strip, measured after layout.
  double? _left;
  double? _width;

  final ScrollController _scroll = ScrollController();

  /// Whether the strip still scrolls toward its left / right edge.
  bool _fadeLeft = false;
  bool _fadeRight = false;
  bool _firstReveal = true;

  static List<GlobalKey> _makeKeys(int count) => [
    for (var i = 0; i < count; i++) GlobalKey(),
  ];

  @override
  void initState() {
    super.initState();
    _revealSelected();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(AppWorldTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.length != widget.tabs.length) {
      _tabKeys = _makeKeys(widget.tabs.length);
    }
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.tabs.length != widget.tabs.length) {
      _revealSelected();
    }
  }

  /// Scrolls the selected tab into view once it is laid out: at once the
  /// first time and with reduced motion, eased otherwise.
  void _revealSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index = widget.selectedIndex;
      if (index < 0 || index >= _tabKeys.length) return;
      final tabContext = _tabKeys[index].currentContext;
      if (tabContext == null || !_scroll.hasClients) return;
      final instant = _firstReveal || AppMotion.reduced(context);
      _firstReveal = false;
      Scrollable.ensureVisible(
        tabContext,
        alignment: 0.5,
        duration: instant ? Duration.zero : AppMotion.tabIndicator,
        curve: AppMotion.standard,
      );
    });
  }

  bool _onMetrics(ScrollMetrics metrics) {
    final canBefore = metrics.pixels > metrics.minScrollExtent + 0.5;
    final canAfter = metrics.pixels < metrics.maxScrollExtent - 0.5;
    final beforeIsLeft = metrics.axisDirection == AxisDirection.right;
    final left = beforeIsLeft ? canBefore : canAfter;
    final right = beforeIsLeft ? canAfter : canBefore;
    if (left != _fadeLeft || right != _fadeRight) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _fadeLeft = left;
          _fadeRight = right;
        });
      });
    }
    return false;
  }

  void _measure() {
    if (!mounted) return;
    final stack = _stackKey.currentContext?.findRenderObject();
    final index = widget.selectedIndex;
    if (index < 0 || index >= _tabKeys.length) return;
    final tab = _tabKeys[index].currentContext?.findRenderObject();
    if (stack is! RenderBox || tab is! RenderBox) return;
    if (!stack.attached || !tab.attached || !tab.hasSize) return;
    final left = tab.localToGlobal(Offset.zero, ancestor: stack).dx;
    final width = tab.size.width;
    if (left != _left || width != _width) {
      setState(() {
        _left = left;
        _width = width;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // The strip's width changes where the tabs sit.
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final left = _left;
    final width = _width;
    return Material(
      type: MaterialType.transparency,
      shape: Border(bottom: BorderSide(color: colors.border)),
      child: SizedBox(
        height: AppLayout.worldTabsHeight,
        child: _fade(
          SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
            child: Stack(
              key: _stackKey,
              children: [
                Row(
                  children: [
                    for (var index = 0; index < widget.tabs.length; index++)
                      Padding(
                        key: _tabKeys[index],
                        padding: EdgeInsetsDirectional.only(
                          start: index == 0 ? 0 : AppSpacing.s1,
                        ),
                        child: _tab(context, index),
                      ),
                  ],
                ),
                if (left != null && width != null)
                  AnimatedPositioned(
                    duration: AppMotion.reduced(context)
                        ? Duration.zero
                        : AppMotion.tabIndicator,
                    curve: AppMotion.standard,
                    left: left,
                    width: width,
                    bottom: 0,
                    height: AppSizes.tabIndicator,
                    child: IgnorePointer(
                      child: ColoredBox(color: colors.primary),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Fades the side(s) of the strip that can still scroll.
  Widget _fade(Widget strip) {
    final listener = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _onMetrics(n.metrics),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onMetrics(n.metrics),
        child: strip,
      ),
    );
    if (!_fadeLeft && !_fadeRight) return listener;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final edge = (AppSpacing.s8 / bounds.width).clamp(0.0, 0.5);
        return LinearGradient(
          colors: [
            if (_fadeLeft) const Color(0x00000000) else const Color(0xFF000000),
            const Color(0xFF000000),
            const Color(0xFF000000),
            if (_fadeRight)
              const Color(0x00000000)
            else
              const Color(0xFF000000),
          ],
          stops: [0, edge, 1 - edge, 1],
        ).createShader(bounds);
      },
      child: listener,
    );
  }

  Widget _tab(BuildContext context, int index) {
    final colors = AppColors.of(context);
    final tab = widget.tabs[index];
    final selected = index == widget.selectedIndex;
    final soon = tab.soonLabel != null;
    final color = selected
        ? colors.accentText
        : soon
        ? colors.textMuted
        : colors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: tab.key,
        onTap: () => widget.onSelected(index),
        borderRadius: AppRadii.mdAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          alignment: Alignment.center,
          child: _TabColor(
            color: color,
            builder: (color) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tab.icon != null) ...[
                  Icon(tab.icon, size: AppSizes.iconMd, color: color),
                  const SizedBox(width: AppSpacing.s2),
                ],
                Text(
                  tab.label,
                  style: AppTypography.role(
                    selected ? AppTextRole.labelStrong : AppTextRole.label,
                    color,
                  ),
                ),
                if (soon) ...[
                  const SizedBox(width: AppSpacing.s1),
                  Text(
                    tab.soonLabel!,
                    style: AppTypography.role(
                      AppTextRole.caption,
                      colors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tab label's colour: when it changes it eases over [AppMotion.tabColor]
/// after [AppMotion.tabColorDelay] (at once with reduced motion).
class _TabColor extends StatefulWidget {
  const _TabColor({required this.color, required this.builder});

  final Color color;
  final Widget Function(Color color) builder;

  @override
  State<_TabColor> createState() => _TabColorState();
}

class _TabColorState extends State<_TabColor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.tabColorDelay + AppMotion.tabColor,
    value: 1,
  );
  late Color _from = widget.color;
  late Color _to = widget.color;

  @override
  void didUpdateWidget(_TabColor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color == widget.color) return;
    if (AppMotion.reduced(context)) {
      _from = _to = widget.color;
      _controller.value = 1;
      return;
    }
    _from = Color.lerp(_from, _to, _eased) ?? _to;
    _to = widget.color;
    _controller.forward(from: 0);
  }

  double get _eased => Interval(
    AppMotion.tabColorDelay.inMicroseconds /
        _controller.duration!.inMicroseconds,
    1,
    curve: AppMotion.standard,
  ).transform(_controller.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) =>
        widget.builder(Color.lerp(_from, _to, _eased) ?? _to),
  );
}
