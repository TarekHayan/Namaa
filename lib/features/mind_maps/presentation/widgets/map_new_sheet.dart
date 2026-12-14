import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_search_field.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';

import '../../application/map_project_port.dart';
import '../mind_maps_strings.dart';
import '../sheets/map_idea_sheet_parts.dart';

const Key kMapNewSheetKey = Key('mind_map_new_sheet');
const Key kMapNewSheetCloseKey = Key('mind_map_new_sheet_close');
const Key kMapNewFromScratchKey = Key('mind_map_new_from_scratch');
const Key kMapNewFromProjectKey = Key('mind_map_new_from_project');
const Key kMapNewProjectSearchKey = Key('mind_map_new_project_search');
const Key kMapNewProjectConfirmKey = Key('mind_map_new_project_confirm');
const Key kMapNewFailureKey = Key('mind_map_new_failure');

enum _NewPage { choice, projects }

/// Opens the compact 236 px «خريطة جديدة» menu anchored below [anchorKey]
/// (or centered when no anchor is mounted, such as the empty library CTA).
Future<void> showMapNewMenu(
  BuildContext context, {
  required GlobalKey anchorKey,
  required MindMapsStrings strings,
  required VoidCallback onScratch,
  required VoidCallback onFromProject,
}) {
  final colors = AppColors.of(context);
  final direction = Directionality.of(context);
  final screenSize = MediaQuery.sizeOf(context);
  final renderObject = anchorKey.currentContext?.findRenderObject();
  Rect? anchorRect;
  if (renderObject is RenderBox && renderObject.hasSize) {
    final origin = renderObject.localToGlobal(Offset.zero);
    anchorRect = origin & renderObject.size;
  }
  final menuWidth = math.min(
    AppMapSizes.newMapMenuWidth,
    screenSize.width - 24,
  );
  double left;
  double top;
  if (anchorRect != null) {
    left = direction == TextDirection.rtl
        ? anchorRect.right - menuWidth
        : anchorRect.left;
    left = left.clamp(
      12.0,
      math.max(12.0, screenSize.width - menuWidth - 12.0),
    );
    top = (anchorRect.bottom + AppSpacing.s2).clamp(
      12.0,
      math.max(12.0, screenSize.height - 200.0),
    );
  } else {
    left = (screenSize.width - menuWidth) / 2;
    top = math.max(24.0, (screenSize.height - 160.0) / 2);
  }

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: strings.close,
    barrierColor: colors.clear,
    transitionDuration: Duration.zero,
    pageBuilder: (dialogContext, _, _) => Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: menuWidth,
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              key: kMapNewSheetKey,
              container: true,
              label: strings.newMapTitle,
              child: Container(
                constraints: BoxConstraints(maxHeight: screenSize.height * 0.6),
                decoration: BoxDecoration(
                  color: colors.surfaceTertiary,
                  borderRadius: AppRadii.lgAll,
                  border: Border.all(color: colors.borderStrong),
                  boxShadow: colors.overlayShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _NewMenuChoice(
                        key: kMapNewFromScratchKey,
                        icon: AppIcons.add,
                        title: strings.newFromScratch,
                        hint: strings.newFromScratchHint,
                        colors: colors,
                        onTap: () {
                          Navigator.of(dialogContext).pop();
                          onScratch();
                        },
                      ),
                      Divider(height: 1, thickness: 1, color: colors.border),
                      _NewMenuChoice(
                        key: kMapNewFromProjectKey,
                        icon: AppIcons.project,
                        title: strings.newFromProject,
                        hint: strings.newFromProjectHint,
                        colors: colors,
                        onTap: () {
                          Navigator.of(dialogContext).pop();
                          onFromProject();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _NewMenuChoice extends StatelessWidget {
  const _NewMenuChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.colors,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$title, $hint',
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppMapSizes.newMapMenuItemMinHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: AppSpacing.s2,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppSizes.iconMd, color: colors.primary),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.role(
                        AppTextRole.bodyStrong,
                        colors.textPrimary,
                      ),
                    ),
                    Text(
                      hint,
                      style: AppTypography.role(
                        AppTextRole.caption,
                        colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Opens «خريطة جديدة» as a content-sized sheet: a bottom sheet on a phone and
/// a [AppLayout.pickerDialogWidth] dialog from the wide breakpoint. [builder]
/// receives the close callback.
Future<void> showMapNewSheet(
  BuildContext context, {
  required Widget Function(VoidCallback close) builder,
}) => showAppAdaptiveSheet<void>(
  context,
  dialogMaxWidth: AppLayout.pickerDialogWidth,
  (sheetContext) => builder(() => Navigator.of(sheetContext).pop()),
);

/// «خريطة جديدة»: asks whether to start empty or from one of the projects that
/// has no map (011 FR-030). Empty closes the sheet and runs [onScratch] (the
/// map sheet). From a project shows a searchable list of [projects]; choosing
/// one runs [onFromProject] (which makes the map and opens it) and resolves to
/// whether it worked.
class MapNewSheet extends StatefulWidget {
  const MapNewSheet({
    super.key,
    required this.strings,
    required this.onClose,
    required this.onScratch,
    required this.onFromProject,
    required this.projects,
    this.projectsOnly = false,
  });

  final MindMapsStrings strings;
  final VoidCallback onClose;
  final VoidCallback onScratch;
  final Future<bool> Function(String projectId) onFromProject;

  /// The projects with no map; the sheet is only opened when there is one.
  final List<MapProjectChoice> projects;

  /// Opens straight onto the project picker (used after picking "from project"
  /// from [showMapNewMenu]).
  final bool projectsOnly;

  @override
  State<MapNewSheet> createState() => _MapNewSheetState();
}

class _MapNewSheetState extends State<MapNewSheet> {
  late _NewPage _page;
  String _query = '';
  String? _picked;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _page = widget.projectsOnly ? _NewPage.projects : _NewPage.choice;
  }

  MindMapsStrings get _s => widget.strings;

  void _openProjects() => setState(() {
    _page = _NewPage.projects;
    _picked = null;
    _query = '';
    _failed = false;
  });

  Future<void> _create() async {
    final id = _picked;
    if (id == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final done = await widget.onFromProject(id);
    if (!mounted) return;
    if (done) {
      widget.onClose();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = !AppLayout.isWide(context);
    final size = MediaQuery.sizeOf(context);
    final maxHeight =
        size.height *
        (phone
            ? AppLayout.pickerPhoneMaxHeightFactor
            : AppLayout.pickerDialogMaxHeightFactor);
    final onProjects = _page == _NewPage.projects;
    return Padding(
      padding: EdgeInsets.only(
        bottom: phone ? MediaQuery.viewInsetsOf(context).bottom : 0,
      ),
      child: AppSheetPanel(
        fullyRounded: !phone,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: AppSheetFrame(
              sheetKey: kMapNewSheetKey,
              closeKey: kMapNewSheetCloseKey,
              title: onProjects ? _s.pickProjectTitle : _s.newMapTitle,
              closeLabel: _s.close,
              placement: phone
                  ? AppSheetPlacement.bottomSheet
                  : AppSheetPlacement.dialog,
              onRequestClose: widget.onClose,
              canPop: !_busy,
              sizeToContent: true,
              body: onProjects ? _projects(context) : _choice(context),
              footer: onProjects ? _footer(context) : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _option({
    required Key key,
    required IconData icon,
    required String title,
    required String hint,
    required VoidCallback onTap,
  }) {
    final colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: '$title, $hint',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: AppRadii.lgAll,
        child: AppCard(
          tone: AppCardTone.secondary,
          padding: const EdgeInsets.all(AppSpacing.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: AppSizes.iconLg, color: colors.primary),
              const SizedBox(height: AppSpacing.s2),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.role(
                  AppTextRole.bodyStrong,
                  colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.s1),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choice(BuildContext context) {
    final scratch = _option(
      key: kMapNewFromScratchKey,
      icon: AppIcons.add,
      title: _s.newFromScratch,
      hint: _s.newFromScratchHint,
      onTap: () {
        widget.onClose();
        widget.onScratch();
      },
    );
    final fromProject = _option(
      key: kMapNewFromProjectKey,
      icon: AppIcons.project,
      title: _s.newFromProject,
      hint: _s.newFromProjectHint,
      onTap: _openProjects,
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < AppLayout.mapChoiceRowMinWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scratch,
              const SizedBox(height: AppSpacing.s3),
              fromProject,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scratch),
              const SizedBox(width: AppSpacing.s3),
              Expanded(child: fromProject),
            ],
          ),
        );
      },
    );
  }

  Widget _projects(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final matches = [
      for (final project in widget.projects)
        if (project.name.toLowerCase().contains(query)) project,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.projectsOnly)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppBackLink(
              label: _s.back,
              onTap: () => setState(() => _page = _NewPage.choice),
            ),
          ),
        AppSearchField(
          hint: _s.searchProjects,
          clearLabel: _s.clearSearch,
          fieldKey: kMapNewProjectSearchKey,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: AppSpacing.s3),
        if (matches.isEmpty)
          MapChooserMessage(text: _s.noProjects, icon: AppIcons.project)
        else
          MapChoiceList(
            selectedId: _picked,
            onSelect: (id) => setState(() => _picked = id),
            choices: [
              for (final project in matches)
                MapChoice(
                  id: project.id,
                  title: project.name,
                  key: ValueKey('mind-map-new-project-${project.id}'),
                ),
            ],
          ),
      ],
    );
  }

  Widget _footer(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s2),
              child: Text(
                _s.saveFailed,
                key: kMapNewFailureKey,
                style: AppTypography.role(
                  AppTextRole.caption,
                  colors.errorText,
                ),
              ),
            ),
          AppButton(
            key: kMapNewProjectConfirmKey,
            label: _busy ? _s.saving : _s.createFromProject,
            look: AppButtonLook.refined,
            expanded: true,
            onPressed: _picked == null || _busy ? null : _create,
          ),
        ],
      ),
    );
  }
}
