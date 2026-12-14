import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_motion.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_dashed_border.dart';

/// Where a lifted row would land relative to the row under it.
enum ProjectDropZone { before, after, into }

/// The row a lifted row hovers over and where it would go.
final class ProjectDropHint {
  const ProjectDropHint(this.targetId, this.zone);

  final String targetId;
  final ProjectDropZone zone;

  @override
  bool operator ==(Object other) =>
      other is ProjectDropHint &&
      other.targetId == targetId &&
      other.zone == zone;

  @override
  int get hashCode => Object.hash(targetId, zone);
}

/// Decides the zone for [draggedId] over the row at [local] in a box of
/// [size]; null says it cannot land there.
typedef ProjectDropResolver =
    ProjectDropZone? Function(String draggedId, Offset local, Size size);

/// A row that lifts after a [AppMotion.projectLift] press and can be dropped
/// on. Every drag has a menu way («نقل إلى مهمة فرعية»), so this is only the
/// quick way. With [lift] false the row is only a drop target (the line at the
/// end of a branch).
class ProjectDragRow extends StatelessWidget {
  const ProjectDragRow({
    super.key,
    required this.id,
    required this.child,
    required this.hint,
    required this.resolve,
    required this.onDrop,
    this.lift = true,
    this.title = '',
    this.liftHint,
    this.onLiftChanged,
    this.onDragUpdate,
  });

  final String id;
  final Widget child;
  final ValueNotifier<ProjectDropHint?> hint;
  final ProjectDropResolver resolve;
  final void Function(String draggedId, ProjectDropZone zone) onDrop;
  final bool lift;
  final String title;
  final String? liftHint;
  final ValueChanged<bool>? onLiftChanged;
  final ValueChanged<DragUpdateDetails>? onDragUpdate;

  @override
  Widget build(BuildContext context) {
    final target = Builder(
      builder: (rowContext) => DragTarget<String>(
        onWillAcceptWithDetails: (details) => details.data != id,
        onMove: (details) {
          final box = rowContext.findRenderObject() as RenderBox?;
          if (box == null || !box.hasSize) return;
          final zone = resolve(
            details.data,
            box.globalToLocal(details.offset),
            box.size,
          );
          hint.value = zone == null ? null : ProjectDropHint(id, zone);
        },
        onLeave: (_) {
          if (hint.value?.targetId == id) hint.value = null;
        },
        onAcceptWithDetails: (details) {
          final current = hint.value;
          hint.value = null;
          if (current != null && current.targetId == id) {
            onDrop(details.data, current.zone);
          }
        },
        builder: (context, candidates, rejected) =>
            ValueListenableBuilder<ProjectDropHint?>(
              valueListenable: hint,
              builder: (context, current, _) => _DropFrame(
                zone: current?.targetId == id ? current!.zone : null,
                child: child,
              ),
            ),
      ),
    );
    if (!lift) return target;
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Semantics(
        hint: liftHint,
        child: LongPressDraggable<String>(
          data: id,
          delay: AppMotion.projectLift,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          maxSimultaneousDrags: 1,
          onDragStarted: () => onLiftChanged?.call(true),
          onDragUpdate: onDragUpdate,
          onDragEnd: (_) {
            hint.value = null;
            onLiftChanged?.call(false);
          },
          feedback: _Lifted(
            title: title,
            colors: colors,
            direction: direction,
            maxWidth: constraints.maxWidth,
          ),
          childWhenDragging: Opacity(opacity: 0.35, child: child),
          child: target,
        ),
      ),
    );
  }
}

/// The lifted copy that follows the finger: a raised pill with the row's text.
/// It is built from captured colors, so it does not depend on what sits above
/// the overlay it floats in.
class _Lifted extends StatelessWidget {
  const _Lifted({
    required this.title,
    required this.colors,
    required this.direction,
    required this.maxWidth,
  });

  final String title;
  final AppColors colors;
  final TextDirection direction;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: direction,
    child: Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: maxWidth.clamp(120, 320),
          minHeight: AppSizes.touchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s4,
          vertical: AppSpacing.s3,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: colors.primary),
          boxShadow: colors.raisedShadow,
        ),
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        ),
      ),
    ),
  );
}

/// The look of a row as a drop place: an accent line above or below it, or a
/// dashed outline around it for «into».
class _DropFrame extends StatelessWidget {
  const _DropFrame({required this.zone, required this.child});

  final ProjectDropZone? zone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final z = zone;
    if (z == null) return child;
    final colors = AppColors.of(context);
    final line = Container(height: 3, color: colors.primary);
    return switch (z) {
      ProjectDropZone.into => AppDashedBorder(
        color: colors.primary,
        child: child,
      ),
      ProjectDropZone.before => Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            top: -AppSpacing.s1 - 1,
            start: 0,
            end: 0,
            child: IgnorePointer(child: line),
          ),
        ],
      ),
      ProjectDropZone.after => Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          PositionedDirectional(
            bottom: -AppSpacing.s1 - 1,
            start: 0,
            end: 0,
            child: IgnorePointer(child: line),
          ),
        ],
      ),
    };
  }
}
