import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_pill.dart';

import '../../domain/mind_map_node.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';

const Key kMindMapNodeTitleFieldKey = Key('mind_map_node_title_field');
const Key kMindMapQuickAddSubmitKey = Key('mind_map_quick_add_submit');
const Key kMindMapQuickAddDockKey = Key('mind_map_quick_add_dock');
const Key kMindMapQuickAddCardKey = Key('mind_map_quick_add_card');

/// The quick add that is open: where the new idea goes, its kind and the
/// text field. The screen owns it and disposes it.
final class MapQuickAdd {
  MapQuickAdd({
    required this.parentId,
    required this.parentTitle,
    required this.underCentral,
    this.allowNote = true,
  }) : kind = underCentral ? MindMapNodeKind.mainIdea : MindMapNodeKind.branch;

  final String parentId;
  final String parentTitle;
  final bool underCentral;
  bool allowNote;
  final TextEditingController controller = TextEditingController();
  final FocusNode focusNode = FocusNode(debugLabel: 'Mind map quick add');
  MindMapNodeKind kind;
  bool added = false;

  MindMapNodeKind get positionalKind =>
      underCentral ? MindMapNodeKind.mainIdea : MindMapNodeKind.branch;

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// Kind choices for quick add, each showing a miniature diagram of its real
/// canvas shape (main idea / branch capsule / task / note).
class MapKindChips extends StatelessWidget {
  const MapKindChips({
    super.key,
    required this.strings,
    required this.quick,
    required this.onKind,
  });

  final MindMapsStrings strings;
  final MapQuickAdd quick;
  final ValueChanged<MindMapNodeKind> onKind;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: AppSpacing.s1 + 2,
      runSpacing: AppSpacing.s1 + 2,
      children: [
        for (final kind in [
          quick.positionalKind,
          MindMapNodeKind.task,
          if (quick.allowNote) MindMapNodeKind.note,
        ])
          _KindShapeChip(
            key: ValueKey('mind_map_quick_kind_${kind.name}'),
            kind: kind,
            label: strings.kindName(kind),
            selected: quick.kind == kind,
            colors: colors,
            onTap: () => onKind(kind),
          ),
      ],
    );
  }
}

class _KindShapeChip extends StatelessWidget {
  const _KindShapeChip({
    super.key,
    required this.kind,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final MindMapNodeKind kind;
  final String label;
  final bool selected;
  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdAll,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppMapSizes.quickAddChipHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
          decoration: BoxDecoration(
            color: selected ? colors.accentSoft : colors.surface,
            borderRadius: AppRadii.mdAll,
            border: Border.all(
              color: selected ? colors.primary : colors.borderStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MiniKindShape(kind: kind, colors: colors),
              const SizedBox(width: AppSpacing.s2),
              Text(
                label,
                style: AppTypography.role(
                  AppTextRole.labelStrong,
                  selected ? colors.accentStrong : colors.textPrimary,
                ).copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _MiniKindShape extends StatelessWidget {
  const _MiniKindShape({required this.kind, required this.colors});

  final MindMapNodeKind kind;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    final blue = colors.mapNodes[AppMapColors.blue];
    return switch (kind) {
      MindMapNodeKind.mainIdea => Container(
        width: 22,
        height: 14,
        decoration: BoxDecoration(
          color: blue.withValues(alpha: 0.40),
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: blue, width: 1.5),
        ),
      ),
      MindMapNodeKind.branch => ClipRRect(
        borderRadius: AppRadii.fullAll,
        child: Container(
          width: 24,
          height: 12,
          decoration: BoxDecoration(
            color: colors.surfaceTertiary,
            borderRadius: AppRadii.fullAll,
            border: Border.all(color: colors.textMuted),
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(width: 6, height: 12, color: blue),
          ),
        ),
      ),
      MindMapNodeKind.task => Container(
        width: 22,
        height: 14,
        padding: const EdgeInsetsDirectional.only(start: 3),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: colors.textMuted),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: blue, width: 1.5),
          ),
        ),
      ),
      MindMapNodeKind.note => CustomPaint(
        size: const Size(18, 14),
        painter: _MiniNotePainter(
          fill: colors.mapPalette.noteText,
          fold: colors.mapPalette.noteBorder,
        ),
      ),
      MindMapNodeKind.central => Container(
        width: 22,
        height: 14,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    };
  }
}

class _MiniNotePainter extends CustomPainter {
  const _MiniNotePainter({required this.fill, required this.fold});

  final Color fill;
  final Color fold;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.70, 0)
      ..lineTo(size.width, size.height * 0.30)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = fold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_MiniNotePainter old) =>
      old.fill != fill || old.fold != fold;
}

Widget _quickField(
  BuildContext context,
  MindMapsStrings strings,
  MapQuickAdd quick,
  VoidCallback onSubmit,
  VoidCallback onClose,
) {
  final colors = AppColors.of(context);
  return CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): onClose,
      const SingleActivator(LogicalKeyboardKey.enter): onSubmit,
    },
    child: Semantics(
      label: strings.ideaTitle,
      textField: true,
      child: TextField(
        key: kMindMapNodeTitleFieldKey,
        controller: quick.controller,
        focusNode: quick.focusNode,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onEditingComplete: onSubmit,
        textDirection: AppTypography.directionFor(
          quick.controller.text,
          Directionality.of(context),
        ),
        style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        decoration: appFilledFieldDecoration(
          colors,
          hint: quick.added ? strings.quickAddNextHint : strings.quickAddHint,
        ),
      ),
    ),
  );
}

class _QuickAddBody extends StatelessWidget {
  const _QuickAddBody({
    required this.strings,
    required this.quick,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
  });

  final MindMapsStrings strings;
  final MapQuickAdd quick;
  final ValueChanged<MindMapNodeKind> onKind;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final filled = quick.controller.text.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.quickAddUnder(quick.parentTitle),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textDirection: AppTypography.directionFor(
            quick.parentTitle,
            Directionality.of(context),
          ),
          style: AppTypography.role(
            AppTextRole.labelStrong,
            colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        MapKindChips(strings: strings, quick: quick, onKind: onKind),
        const SizedBox(height: AppSpacing.s2),
        Row(
          children: [
            Expanded(
              child: _quickField(context, strings, quick, onSubmit, onClose),
            ),
            const SizedBox(width: AppSpacing.s2),
            AppButton(
              key: kMindMapQuickAddSubmitKey,
              label: strings.add,
              look: AppButtonLook.refined,
              onPressed: filled ? onSubmit : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s2),
        Row(
          children: [
            Expanded(
              child: Text(
                strings.quickAddNextHint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s2),
            Semantics(
              button: true,
              label: strings.done,
              excludeSemantics: true,
              onTap: onClose,
              child: InkWell(
                onTap: onClose,
                borderRadius: AppRadii.fullAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Center(
                    widthFactor: 1,
                    child: AppPill(
                      label: strings.done,
                      tone: AppPillTone.neutral,
                      hairline: true,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Phone quick-add bar: full screen width above the soft keyboard.
class MapQuickAddDock extends StatelessWidget {
  const MapQuickAddDock({
    super.key,
    required this.strings,
    required this.quick,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
  });

  final MindMapsStrings strings;
  final MapQuickAdd quick;
  final ValueChanged<MindMapNodeKind> onKind;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      key: kMindMapQuickAddDockKey,
      color: colors.surfaceTertiary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppMapSizes.topBarRadius),
        side: BorderSide(color: colors.borderStrong),
      ),
      elevation: 6,
      shadowColor: colors.raisedShadow.first.color,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s3),
        child: _QuickAddBody(
          strings: strings,
          quick: quick,
          onKind: onKind,
          onSubmit: onSubmit,
          onClose: onClose,
        ),
      ),
    );
  }
}

/// Desktop quick-add floating card (400 px wide, bottom-centered over the
/// canvas).
class MapQuickAddCard extends StatelessWidget {
  const MapQuickAddCard({
    super.key,
    required this.strings,
    required this.quick,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
    this.anchor,
  });

  final MindMapsStrings strings;
  final MapQuickAdd quick;
  final Offset? anchor;
  final ValueChanged<MindMapNodeKind> onKind;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Positioned(
      left: AppMapSizes.quickAddEdge,
      right: AppMapSizes.quickAddEdge,
      bottom: AppMapSizes.quickAddDesktopBottom,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: math.min(
              AppMapSizes.quickAddWidth,
              MediaQuery.sizeOf(context).width - 2 * AppMapSizes.quickAddEdge,
            ),
          ),
          child: Material(
            key: kMindMapQuickAddCardKey,
            color: colors.surfaceTertiary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppMapSizes.topBarRadius),
              side: BorderSide(color: colors.borderStrong),
            ),
            elevation: 8,
            shadowColor: colors.overlayShadow.first.color,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s3),
              child: _QuickAddBody(
                strings: strings,
                quick: quick,
                onKind: onKind,
                onSubmit: onSubmit,
                onClose: onClose,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
