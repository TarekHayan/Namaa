import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/features/tasks/domain/task.dart';
import 'package:namma_project/features/tasks/presentation/task_defaults.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_drag.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_effects.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_open.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_matrix_parts.dart';
import 'package:namma_project/features/tasks/presentation/widgets/task_priority_mark.dart';

/// One part of the matrix opened on the phone, or «الكل» ([quadrant] null): a
/// soft glow of the part's color behind its head (back, icon, name and
/// meaning, count, «+»), five text tabs, the inline add field when it is open,
/// and the task rows. «الكل» lists every task under its priority. While a row
/// is dragged a dock of the other priorities rises above the bottom of the
/// page: they are the drop targets here. The glow and the tabs change color
/// as the open part changes, the tabs' bar slides, and the list slides in the
/// reading direction.
class MatrixOpenPage extends StatefulWidget {
  const MatrixOpenPage({
    super.key,
    required this.env,
    required this.quadrant,
    required this.onSelect,
    required this.onBack,
    required this.padding,
    required this.reveal,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant? quadrant;

  /// How far the page's opening has played: the glow, the tabs and the rows
  /// follow it (at rest it is complete).
  final MatrixPageReveal reveal;

  /// Switches to another part, or to «الكل» when null.
  final ValueChanged<EisenhowerQuadrant?> onSelect;

  /// Returns to the overview.
  final VoidCallback onBack;
  final EdgeInsets padding;

  @override
  State<MatrixOpenPage> createState() => _MatrixOpenPageState();
}

class _MatrixOpenPageState extends State<MatrixOpenPage> {
  bool _forward = true;

  /// The place of a page among the tabs: «الكل» first.
  static int _slot(EisenhowerQuadrant? quadrant) =>
      quadrant == null ? 0 : quadrant.index + 1;

  @override
  void didUpdateWidget(MatrixOpenPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quadrant != widget.quadrant) {
      _forward = _slot(widget.quadrant) > _slot(oldWidget.quadrant);
    }
  }

  /// A page's body slides [AppMotion.tabSlide] in the reading direction
  /// while it fades in, as the tabs of a world do.
  Widget _transition(Widget child, Animation<double> animation) {
    final incoming =
        child.key == ValueKey<EisenhowerQuadrant?>(widget.quadrant);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = (rtl ? -1 : 1) * (_forward ? 1 : -1) * (incoming ? 1 : -1);
    final slide = AppMotion.reduced(context) ? 0.0 : AppMotion.matrixTabSlide;
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(sign * slide * (1 - animation.value), 0),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final quadrant = widget.quadrant;
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final padding = widget.padding;
    final look = quadrant == null
        ? null
        : TaskPriorityLook.of(colors, quadrant);
    final (glow, glowFade) = look == null
        ? (colors.glow, colors.clear)
        : (look.tone.glow, look.tone.glowFade);
    final side = EdgeInsets.only(left: padding.left, right: padding.right);
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: AppSizes.matrixGlow,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: widget.reveal.animation,
              builder: (context, child) => Opacity(
                opacity: widget.reveal.at(
                  Duration.zero,
                  AppMotion.matrixGlowFade,
                ),
                child: child,
              ),
              child: _Glow(from: glow, to: glowFade),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // With large text on a short screen the head scrolls in its
              // share instead of pushing the list out of the page.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      constraints.maxHeight * AppSizes.matrixHeadMaxShare,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: side,
                        child: _Head(
                          env: env,
                          quadrant: quadrant,
                          onBack: widget.onBack,
                          reveal: widget.reveal,
                        ),
                      ),
                      Padding(
                        padding: side,
                        child: _Faded(
                          reveal: widget.reveal,
                          child: _Tabs(
                            env: env,
                            open: quadrant,
                            onSelect: widget.onSelect,
                          ),
                        ),
                      ),
                      MatrixReveal(
                        show: env.adding == (quadrant ?? kMatrixAllTarget),
                        child: Padding(
                          padding: side.copyWith(bottom: AppSpacing.s2),
                          child: MatrixQuickAdd(
                            env: env,
                            quadrant: quadrant ?? TaskDefaults.quadrant,
                            hint: quadrant == null
                                ? env.l10n.tasksQuickAdd
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: reduced
                      ? AppMotion.matrixReducedFade
                      : AppMotion.matrixTabList,
                  switchInCurve: AppMotion.standard,
                  switchOutCurve: AppMotion.accelerate,
                  transitionBuilder: _transition,
                  child: _Body(
                    key: ValueKey<EisenhowerQuadrant?>(quadrant),
                    env: env,
                    quadrant: quadrant,
                    padding: padding,
                    reveal: widget.reveal,
                  ),
                ),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          start: AppSpacing.s3,
          end: AppSpacing.s3,
          bottom: AppSpacing.s3,
          child: _Dock(env: env),
        ),
      ],
    );
  }
}

/// The soft glow behind the head: its two colors change over
/// [AppMotion.matrixTabColor] when the open part changes.
class _Glow extends StatelessWidget {
  const _Glow({required this.from, required this.to});

  final Color from;
  final Color to;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.reduced(context)
        ? AppMotion.matrixReducedFade
        : AppMotion.matrixTabColor;
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: from),
      duration: duration,
      curve: AppMotion.standard,
      builder: (context, top, _) => TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: to),
        duration: duration,
        curve: AppMotion.standard,
        builder: (context, bottom, _) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top ?? from, bottom ?? to],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Fades its child in with the page's opening, from
/// [AppMotion.matrixPageRevealDelay].
class _Faded extends StatelessWidget {
  const _Faded({required this.reveal, required this.child});

  final MatrixPageReveal reveal;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: reveal.animation,
    child: child,
    builder: (context, child) => Opacity(
      opacity: reveal.at(
        AppMotion.matrixPageRevealDelay,
        AppMotion.itemEntrance,
      ),
      child: child,
    ),
  );
}

/// The head of an open page: back, icon tile, name and meaning, count, «+».
/// The icon tile, the name and the count are the anchors the tile's flight
/// lands on (and are hidden while it flies).
class _Head extends StatelessWidget {
  const _Head({
    required this.env,
    required this.quadrant,
    required this.onBack,
    required this.reveal,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant? quadrant;
  final VoidCallback onBack;
  final MatrixPageReveal reveal;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final quadrant = this.quadrant;
    final look = quadrant == null
        ? null
        : TaskPriorityLook.of(colors, quadrant);
    final total = env.lists.values.fold<int>(
      0,
      (sum, tasks) => sum + tasks.length,
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return MatrixAnchor(
      id: kMatrixHeadSurface,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.s2,
          bottom: AppSpacing.s1,
        ),
        child: Row(
          children: [
            _Faded(
              reveal: reveal,
              child: Semantics(
                button: true,
                label: env.l10n.tasksMatrixBack,
                excludeSemantics: true,
                onTap: onBack,
                child: InkResponse(
                  key: kMatrixBackKey,
                  onTap: onBack,
                  radius: AppSizes.touchTarget / 2,
                  child: SizedBox(
                    width: AppSizes.touchTarget,
                    height: AppSizes.touchTarget,
                    child: Icon(
                      rtl ? AppIcons.backRtl : AppIcons.backLtr,
                      size: AppSizes.icon,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            MatrixAnchor(
              id: kMatrixHeadIcon,
              child: quadrant == null
                  ? const MatrixAccentTile()
                  : MatrixIconTile(quadrant: quadrant),
            ),
            const SizedBox(width: AppSpacing.s3),
            Expanded(
              child: MatrixAnchor(
                id: kMatrixHeadName,
                child: quadrant == null
                    ? Text(
                        env.l10n.tasksMatrixAllTasks,
                        style: AppTypography.role(
                          AppTextRole.heading,
                          colors.textPrimary,
                        ),
                      )
                    : MatrixNameBlock(env: env, quadrant: quadrant, big: true),
              ),
            ),
            MatrixAnchor(
              id: kMatrixHeadCount,
              child: MatrixCount(
                count: look == null ? total : env.tasksOf(quadrant!).length,
                color: look?.color ?? colors.accentText,
                size: AppSizes.matrixCountLg,
              ),
            ),
            _Faded(
              reveal: reveal,
              child: MatrixAddButton(
                key: quadrant == null
                    ? kMatrixAllAddKey
                    : matrixAddKey(quadrant),
                label: quadrant == null
                    ? env.l10n.taskCreate
                    : env.l10n.tasksMatrixAddIn(env.name(quadrant)),
                color: look?.color ?? colors.accentText,
                fill: look?.tone.addFill ?? colors.accentSoft,
                onTap: () => env.onToggleAdd(quadrant ?? kMatrixAllTarget),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tabs of an open page: «الكل» then the four priorities, equal in width
/// when they fit and scrolling sideways when they do not (a narrow screen or
/// large text). The open one is in its color, bold, with a bar under it: one
/// bar that slides to the open tab and changes its color on the way.
class _Tabs extends StatefulWidget {
  const _Tabs({required this.env, required this.open, required this.onSelect});

  final MatrixEnv env;
  final EisenhowerQuadrant? open;
  final ValueChanged<EisenhowerQuadrant?> onSelect;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  final GlobalKey _activeKey = GlobalKey();
  final GlobalKey _rowKey = GlobalKey();

  /// Where the open tab is in the row (physical left and width), once measured.
  double? _left;
  double _width = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(_Tabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// Brings the open tab into view when the row scrolls.
  void _reveal() {
    final context = _activeKey.currentContext;
    if (context == null || !mounted) return;
    Scrollable.ensureVisible(context);
  }

  /// Reads where the open tab is, so the bar can go there.
  void _measure() {
    if (!mounted) return;
    final tab = _activeKey.currentContext?.findRenderObject();
    final row = _rowKey.currentContext?.findRenderObject();
    if (tab is! RenderBox || row is! RenderBox) return;
    if (!tab.attached || !row.attached || !tab.hasSize) return;
    final left = tab.localToGlobal(Offset.zero, ancestor: row).dx;
    if (left == _left && tab.size.width == _width) return;
    setState(() {
      _left = left;
      _width = tab.size.width;
    });
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final colors = AppColors.of(context);
    final env = widget.env;
    final open = widget.open;
    final reduced = AppMotion.reduced(context);
    final barColor = open == null
        ? colors.accentText
        : TaskPriorityLook.of(colors, open).color;
    Widget tab({
      required Key key,
      required String label,
      required String semantics,
      required bool selected,
      required Color color,
      required double width,
      required VoidCallback onTap,
      Object? anchor,
    }) {
      final button = Semantics(
        button: true,
        selected: selected,
        label: semantics,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          key: key,
          onTap: onTap,
          child: ConstrainedBox(
            key: selected ? _activeKey : null,
            constraints: BoxConstraints(
              minWidth: width,
              minHeight: AppSizes.matrixTabs,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s2,
                vertical: AppSpacing.s3,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: AppTypography.fixed(
                    AppSizes.matrixText,
                    selected ? FontWeight.w700 : FontWeight.w500,
                    selected ? color : colors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return anchor == null ? button : MatrixAnchor(id: anchor, child: button);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth / (EisenhowerQuadrant.values.length + 1);
        final left = _left;
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Stack(
              children: [
                Row(
                  key: _rowKey,
                  children: [
                    tab(
                      key: kMatrixAllChipKey,
                      label: env.l10n.tasksMatrixAll,
                      semantics: env.l10n.tasksMatrixAllTasks,
                      selected: open == null,
                      color: colors.accentText,
                      width: width,
                      onTap: () => widget.onSelect(null),
                    ),
                    for (final quadrant in EisenhowerQuadrant.values)
                      tab(
                        key: matrixChipKey(quadrant),
                        label: env.name(quadrant),
                        semantics:
                            '${env.name(quadrant)} ${env.tasksOf(quadrant).length}',
                        selected: open == quadrant,
                        color: TaskPriorityLook.of(colors, quadrant).color,
                        width: width,
                        onTap: () => widget.onSelect(quadrant),
                        anchor: ('tab', quadrant),
                      ),
                  ],
                ),
                if (left != null)
                  AnimatedPositioned(
                    duration: reduced
                        ? Duration.zero
                        : AppMotion.matrixTabIndicator,
                    curve: AppMotion.standard,
                    left: left,
                    width: _width,
                    bottom: 0,
                    height: AppSizes.tabIndicator,
                    child: IgnorePointer(
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: barColor),
                        duration: reduced
                            ? AppMotion.matrixReducedFade
                            : AppMotion.matrixTabColor,
                        curve: AppMotion.standard,
                        builder: (context, color, _) => DecoratedBox(
                          decoration: BoxDecoration(
                            color: color ?? barColor,
                            borderRadius: AppRadii.smAll,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The scrolling part of an open page: the rows of one priority (or its empty
/// box), or, for «الكل», every non-empty priority with its rows under it.
class _Body extends StatelessWidget {
  const _Body({
    super.key,
    required this.env,
    required this.quadrant,
    required this.padding,
    required this.reveal,
  });

  final MatrixEnv env;
  final EisenhowerQuadrant? quadrant;
  final EdgeInsets padding;
  final MatrixPageReveal reveal;

  @override
  Widget build(BuildContext context) {
    final quadrant = this.quadrant;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        padding.left,
        AppSpacing.s3,
        padding.right,
        padding.bottom,
      ),
      children: [
        if (quadrant != null) ...[
          // The rows that are leaving fold above the empty box, which takes
          // their place.
          MatrixRows(env: env, tasks: env.tasksOf(quadrant), reveal: reveal),
          if (env.tasksOf(quadrant).isEmpty)
            MatrixEmptyBox(
              key: kMatrixEmptyAddKey,
              env: env,
              quadrant: quadrant,
              ring: true,
              onTap: () => env.onToggleAdd(quadrant),
            ),
        ] else
          for (final group in EisenhowerQuadrant.values) ...[
            // A group that empties folds away: its heading with its rows.
            AnimatedSize(
              duration: AppMotion.reduced(context)
                  ? AppMotion.matrixReducedFade
                  : AppMotion.matrixFold,
              curve: AppMotion.accelerate,
              alignment: Alignment.topCenter,
              child: env.tasksOf(group).isEmpty
                  ? const SizedBox(width: double.infinity)
                  : _GroupHeading(env: env, quadrant: group),
            ),
            MatrixRows(env: env, tasks: env.tasksOf(group), reveal: reveal),
          ],
      ],
    );
  }
}

/// The heading of a priority's tasks on the «الكل» page: its icon, name and
/// count in its color.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading({required this.env, required this.quadrant});

  final MatrixEnv env;
  final EisenhowerQuadrant quadrant;

  @override
  Widget build(BuildContext context) {
    final look = TaskPriorityLook.of(AppColors.of(context), quadrant);
    final style = AppTypography.role(AppTextRole.labelStrong, look.color);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s1,
        AppSpacing.s4,
        AppSpacing.s1,
        AppSpacing.s2,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: TaskPriorityIcon(quadrant: quadrant, size: AppSizes.iconSm),
          ),
          const SizedBox(width: AppSpacing.s2),
          Expanded(child: Text(env.name(quadrant), style: style)),
          Text(
            '${env.tasksOf(quadrant).length}',
            textDirection: TextDirection.ltr,
            style: style,
          ),
        ],
      ),
    );
  }
}

/// While a row is dragged: the other three priorities as drop targets above
/// the bottom of the page, each with its icon, name and count. The dock rises
/// and fades in over [AppMotion.matrixDragState] and leaves the same way; the
/// entry under the dragged row grows.
class _Dock extends StatefulWidget {
  const _Dock({required this.env});

  final MatrixEnv env;

  @override
  State<_Dock> createState() => _DockState();
}

class _DockState extends State<_Dock> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final MatrixDragging _dragging = widget.env.dragging;

  /// The row dragged last: the dock keeps its entries while it leaves.
  Task? _last;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.matrixDragState,
    );
    _dragging.addListener(_onDrag);
  }

  void _onDrag() {
    final dragged = _dragging.value;
    if (dragged != null) {
      setState(() => _last = dragged);
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _dragging.removeListener(_onDrag);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    final env = widget.env;
    final colors = AppColors.of(context);
    final reduced = AppMotion.reduced(context);
    final others = [
      for (final quadrant in EisenhowerQuadrant.values)
        if (quadrant != last.quadrant) quadrant,
    ];
    final row = Row(
      children: [
        for (var i = 0; i < others.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s2),
          Expanded(
            child: MatrixDropTarget(
              quadrant: others[i],
              dragging: env.dragging,
              hovered: env.hovered,
              onDrop: env.move,
              builder: (context, hovering) {
                final tone = TaskPriorityLook.of(colors, others[i]).tone;
                return AnimatedScale(
                  duration: reduced ? Duration.zero : AppMotion.matrixDragState,
                  curve: AppMotion.standard,
                  scale: hovering && !reduced ? AppMotion.matrixOverDock : 1,
                  child: AnimatedContainer(
                    duration: reduced
                        ? AppMotion.matrixReducedFade
                        : AppMotion.matrixDragState,
                    curve: AppMotion.standard,
                    padding: const EdgeInsets.all(AppSizes.matrixGap),
                    decoration: BoxDecoration(
                      color: hovering ? tone.dockOverFill : tone.dockFill,
                      borderRadius: AppRadii.lgAll,
                      border: Border.all(color: tone.color),
                    ),
                    child: Row(
                      children: [
                        MatrixIconTile(
                          quadrant: others[i],
                          size: AppSizes.matrixIconTileSm,
                          lifted: hovering,
                          anchor: ('icon', others[i]),
                        ),
                        const SizedBox(width: AppSpacing.s2),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  env.name(others[i]),
                                  maxLines: 1,
                                  softWrap: false,
                                  style: AppTypography.role(
                                    AppTextRole.captionStrong,
                                    colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${env.tasksOf(others[i]).length}',
                                  textDirection: TextDirection.ltr,
                                  style: AppTypography.role(
                                    AppTextRole.bodyStrong,
                                    tone.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
    return AnimatedBuilder(
      animation: _controller,
      child: row,
      builder: (context, child) {
        if (_controller.value == 0) return const SizedBox.shrink();
        final shown = _dragging.value != null;
        final t = (shown ? AppMotion.standard : AppMotion.accelerate).transform(
          _controller.value,
        );
        return IgnorePointer(
          ignoring: !shown,
          child: Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(
                0,
                reduced ? 0 : AppMotion.matrixTabSlide * (1 - t),
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
