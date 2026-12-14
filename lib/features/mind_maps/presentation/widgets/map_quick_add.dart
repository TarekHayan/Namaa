import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_chip_button.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';

import '../../domain/mind_map_node.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';

const Key kMindMapNodeTitleFieldKey = Key('mind_map_node_title_field');
const Key kMindMapQuickAddSubmitKey = Key('mind_map_quick_add_submit');
const Key kMindMapQuickAddDockKey = Key('mind_map_quick_add_dock');
const Key kMindMapQuickAddCardKey = Key('mind_map_quick_add_card');

/// The quick add that is open: where the new idea goes, its kind, and the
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

  /// The parent is the central idea: the first kind is «فكرة رئيسية», not
  /// «فرع».
  final bool underCentral;

  /// False when the parent already has a note (one note per idea going
  /// forward).
  bool allowNote;
  final TextEditingController controller = TextEditingController();
  final FocusNode focusNode = FocusNode(debugLabel: 'Mind map quick add');
  MindMapNodeKind kind;

  /// At least one idea was added: the field asks for the next one.
  bool added = false;

  /// The kind the parent's position gives.
  MindMapNodeKind get positionalKind =>
      underCentral ? MindMapNodeKind.mainIdea : MindMapNodeKind.branch;

  void dispose() {
    controller.dispose();
    focusNode.dispose();
  }
}

/// The three kind chips: the positional kind, «مهمة» and «ملاحظة».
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
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.s1,
    children: [
      for (final kind in [
        quick.positionalKind,
        MindMapNodeKind.task,
        if (quick.allowNote) MindMapNodeKind.note,
      ])
        AppChipButton(
          key: ValueKey('mind_map_quick_kind_${kind.name}'),
          label: strings.kindName(kind),
          selected: quick.kind == kind,
          onTap: () => onKind(kind),
        ),
    ],
  );
}

InputDecoration _fieldDecoration(AppColors colors, String hint) =>
    appFilledFieldDecoration(colors, hint: hint);

Widget _field(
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
      // The Enter key of a keyboard; a soft keyboard's «done» comes through
      // onEditingComplete.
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
        // Not onSubmitted: the field keeps the focus (and the phone's keyboard)
        // for the next idea.
        onEditingComplete: onSubmit,
        textDirection: AppTypography.directionFor(
          quick.controller.text,
          Directionality.of(context),
        ),
        style: AppTypography.role(AppTextRole.bodyStrong, colors.textPrimary),
        decoration: _fieldDecoration(
          colors,
          quick.added ? strings.quickAddNextHint : strings.quickAddHint,
        ),
      ),
    ),
  );
}

/// The phone's quick add, docked above the keyboard: the kind chips with
/// «تحت «X»», then the field and «إضافة».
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
    final filled = quick.controller.text.trim().isNotEmpty;
    return Material(
      key: kMindMapQuickAddDockKey,
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
          boxShadow: colors.raisedShadow,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s2,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MapKindChips(
                        strings: strings,
                        quick: quick,
                        onKind: onKind,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s2),
                    Flexible(
                      child: Text(
                        strings.quickAddUnder(quick.parentTitle),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: AppTypography.directionFor(
                          quick.parentTitle,
                          Directionality.of(context),
                        ),
                        style: AppTypography.role(
                          AppTextRole.caption,
                          colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s2),
                Row(
                  children: [
                    Expanded(
                      child: _field(context, strings, quick, onSubmit, onClose),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The wide screens' quick add: a small card with the field and the chips,
/// attached beside the dashed spot of the new idea.
class MapQuickAddCard extends StatelessWidget {
  const MapQuickAddCard({
    super.key,
    required this.strings,
    required this.quick,
    required this.anchor,
    required this.onKind,
    required this.onSubmit,
    required this.onClose,
  });

  final MindMapsStrings strings;
  final MapQuickAdd quick;

  /// The viewport position of the new idea's center.
  final Offset anchor;
  final ValueChanged<MindMapNodeKind> onKind;
  final VoidCallback onSubmit;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Beside the dashed spot, on the side the map grows toward.
    final gap = AppMapSizes.placeholderWidth / 2 + AppSpacing.s3;
    final left = anchor.dx + (rtl ? -gap - AppMapSizes.quickAddWidth : gap);
    return Positioned(
      left: left,
      top: anchor.dy - AppMapSizes.placeholderHeight / 2,
      width: AppMapSizes.quickAddWidth,
      child: Container(
        key: kMindMapQuickAddCardKey,
        padding: const EdgeInsets.all(AppSpacing.s3),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.lgAll,
          border: Border.all(color: colors.primary, width: AppSizes.outline),
          boxShadow: colors.overlayShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field(context, strings, quick, onSubmit, onClose),
            const SizedBox(height: AppSpacing.s2),
            MapKindChips(strings: strings, quick: quick, onKind: onKind),
          ],
        ),
      ),
    );
  }
}
