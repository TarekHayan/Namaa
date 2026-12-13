import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_card.dart';
import 'package:namma_project/app/widgets/app_search_field.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';

import '../../application/map_task_link_port.dart';
import '../mind_maps_strings.dart';
import '../sheets/map_idea_sheet_parts.dart';

const Key kMapNewSheetKey = Key('mind_map_new_sheet');
const Key kMapNewSheetCloseKey = Key('mind_map_new_sheet_close');
const Key kMapNewFromScratchKey = Key('mind_map_new_from_scratch');
const Key kMapNewFromTaskKey = Key('mind_map_new_from_task');
const Key kMapNewTaskSearchKey = Key('mind_map_new_task_search');
const Key kMapNewTaskConfirmKey = Key('mind_map_new_task_confirm');
const Key kMapNewFailureKey = Key('mind_map_new_failure');

enum _NewPage { choice, tasks }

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

/// «خريطة جديدة»: asks whether to start from scratch or from one of the
/// user's tasks. From scratch closes the sheet and runs [onScratch] (the map
/// sheet). From a task shows a searchable list of the open tasks; choosing one
/// runs [onFromTask] (which makes the map and opens it) and resolves to
/// whether it worked.
class MapNewSheet extends StatefulWidget {
  const MapNewSheet({
    super.key,
    required this.strings,
    required this.onClose,
    required this.onScratch,
    required this.onFromTask,
    required this.ownerId,
    this.tasks,
  });

  final MindMapsStrings strings;
  final VoidCallback onClose;
  final VoidCallback onScratch;
  final Future<bool> Function(String taskId) onFromTask;
  final String ownerId;

  /// Null hides «من مهمة موجودة» (no Tasks in this build).
  final MapTaskLinkPort? tasks;

  @override
  State<MapNewSheet> createState() => _MapNewSheetState();
}

class _MapNewSheetState extends State<MapNewSheet> {
  _NewPage _page = _NewPage.choice;
  String _query = '';
  String? _picked;
  bool _busy = false;
  bool _failed = false;
  Future<bool>? _ready;

  MindMapsStrings get _s => widget.strings;

  Future<bool> _load() async {
    final port = widget.tasks;
    if (port == null) return false;
    final result = await port.ensurePickerReady(widget.ownerId);
    return result.failureOrNull == null;
  }

  void _openTasks() => setState(() {
    _page = _NewPage.tasks;
    _picked = null;
    _query = '';
    _failed = false;
    _ready = _load();
  });

  Future<void> _create() async {
    final id = _picked;
    if (id == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final done = await widget.onFromTask(id);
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
    final onTasks = _page == _NewPage.tasks;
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
              title: onTasks ? _s.pickTaskTitle : _s.newMapTitle,
              closeLabel: _s.close,
              placement: phone
                  ? AppSheetPlacement.bottomSheet
                  : AppSheetPlacement.dialog,
              onRequestClose: widget.onClose,
              canPop: !_busy,
              sizeToContent: true,
              body: onTasks ? _tasks(context) : _choice(context),
              footer: onTasks ? _footer(context) : null,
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
    if (widget.tasks == null) return scratch;
    final fromTask = _option(
      key: kMapNewFromTaskKey,
      icon: AppIcons.tasks,
      title: _s.newFromTask,
      hint: _s.newFromTaskHint,
      onTap: _openTasks,
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < AppLayout.mapChoiceRowMinWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scratch,
              const SizedBox(height: AppSpacing.s3),
              fromTask,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: scratch),
              const SizedBox(width: AppSpacing.s3),
              Expanded(child: fromTask),
            ],
          ),
        );
      },
    );
  }

  Widget _tasks(BuildContext context) {
    final port = widget.tasks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppBackLink(
            label: _s.back,
            onTap: () => setState(() => _page = _NewPage.choice),
          ),
        ),
        AppSearchField(
          hint: _s.searchTasks,
          clearLabel: _s.clearSearch,
          fieldKey: kMapNewTaskSearchKey,
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: AppSpacing.s3),
        if (port == null)
          MapChooserMessage(text: _s.tasksFailure, icon: AppIcons.alert)
        else
          FutureBuilder<bool>(
            future: _ready,
            builder: (context, ready) {
              if (!ready.hasData) {
                return MapChooserMessage(text: _s.loadingTasks, loading: true);
              }
              if (ready.data != true) {
                return MapChooserMessage(
                  text: _s.tasksFailure,
                  icon: AppIcons.alert,
                  actionLabel: _s.retry,
                  onAction: () => setState(() => _ready = _load()),
                );
              }
              return StreamBuilder<List<MapLinkedTask>>(
                stream: port.watchAccessibleTasks(widget.ownerId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return MapChooserMessage(
                      text: _s.tasksFailure,
                      icon: AppIcons.alert,
                    );
                  }
                  final query = _query.trim().toLowerCase();
                  final matches = [
                    for (final task in snapshot.data ?? const <MapLinkedTask>[])
                      if (task.available &&
                          !task.completed &&
                          (task.title ?? '').toLowerCase().contains(query))
                        task,
                  ];
                  if (matches.isEmpty) {
                    return MapChooserMessage(
                      text: _s.noTasks,
                      icon: AppIcons.tasks,
                    );
                  }
                  return MapChoiceList(
                    selectedId: _picked,
                    onSelect: (id) => setState(() => _picked = id),
                    choices: [
                      for (final task in matches)
                        MapChoice(
                          id: task.id,
                          title: task.title!,
                          meta: _s.taskOpen,
                          key: ValueKey('mind-map-new-task-${task.id}'),
                        ),
                    ],
                  );
                },
              );
            },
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
            key: kMapNewTaskConfirmKey,
            label: _busy ? _s.saving : _s.createFromTask,
            look: AppButtonLook.refined,
            expanded: true,
            onPressed: _picked == null || _busy ? null : _create,
          ),
        ],
      ),
    );
  }
}
