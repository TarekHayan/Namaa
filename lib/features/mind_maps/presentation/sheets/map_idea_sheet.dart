import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_back_link.dart';
import 'package:namma_project/app/widgets/app_button.dart';
import 'package:namma_project/app/widgets/app_confirmation.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';
import 'package:namma_project/core/application/ports/foundation_ports.dart';

import '../../application/map_task_link_port.dart';
import '../../domain/map_graph_rules.dart';
import '../../domain/map_level_look.dart';
import '../../domain/mind_map.dart';
import '../../domain/mind_map_node.dart';
import '../map_editor_cubit.dart';
import '../map_editor_state.dart';
import '../map_labels.dart';
import '../mind_maps_strings.dart';
import 'map_appearance_pickers.dart';
import 'map_idea_sheet_parts.dart';

const Key kMindMapIdeaSheetKey = Key('mind_map_idea_sheet');
const Key kMindMapIdeaCloseKey = Key('mind_map_idea_close');
const Key kMindMapNodeSaveKey = Key('mind_map_node_save');
const Key kMindMapIdeaCancelKey = Key('mind_map_idea_cancel');
const Key kMindMapIdeaDiscardKey = Key('mind_map_idea_discard');
const Key kMindMapIdeaKeepKey = Key('mind_map_idea_keep');
const Key kMindMapIdeaFailureKey = Key('mind_map_idea_failure');
const Key kMindMapIdeaTitleFieldKey = Key('mind_map_idea_title_field');
const Key kMindMapIdeaDescriptionKey = Key('mind_map_idea_description_field');
const Key kMindMapIdeaTitleErrorKey = Key('mind_map_idea_title_error');
const Key kMindMapAppearanceToggleKey = Key('mind_map_appearance_toggle');
const Key kMindMapSheetDeleteKey = Key('mind_map_sheet_delete');
const Key kMindMapSheetDeleteConfirmationKey = Key(
  'mind_map_sheet_delete_confirmation',
);
const Key kMindMapSheetDeleteConfirmKey = Key('mind_map_sheet_delete_confirm');
const Key kMindMapSheetDeleteCancelKey = Key('mind_map_sheet_delete_cancel');
const Key kMindMapSheetBackKey = Key('mind_map_sheet_back');

enum _Page { main, chooser, parent }

/// The one sheet of an idea: its content, status, linked Task, priority,
/// links and appearance. «حفظ» saves the content, status, priority, parent,
/// removed side links and appearance together; completing or reopening the
/// linked Task, linking or unlinking one, and deleting happen at once.
/// [onAddLink] closes the sheet into link mode.
class MapIdeaSheet extends StatefulWidget {
  const MapIdeaSheet({
    super.key,
    required this.cubit,
    required this.strings,
    required this.nodeId,
    required this.placement,
    required this.onClose,
    required this.onAddLink,
    this.handle,
  });

  final MapEditorCubit cubit;
  final MindMapsStrings strings;
  final String nodeId;
  final AppSheetPlacement placement;
  final VoidCallback onClose;
  final ValueChanged<String> onAddLink;
  final AppSheetController? handle;

  @override
  State<MapIdeaSheet> createState() => _MapIdeaSheetState();
}

class _MapIdeaSheetState extends State<MapIdeaSheet> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final TextEditingController _search = TextEditingController();
  late MindMapNode _saved;
  late MindMapNodeStatus _status;
  late MindMapNodePriority _priority;
  late MapNodeAppearance _appearance;
  late String? _parentId;
  final Set<String> _removedLinks = {};
  _Page _page = _Page.main;
  bool _appearanceOpen = false;
  bool _saving = false;
  bool _busy = false;
  bool _confirmDiscard = false;
  bool _confirmDelete = false;
  bool _titleError = false;
  bool _failed = false;
  String? _pickedTask;
  String? _pickedParent;
  String _query = '';
  Future<bool>? _pickerReady;
  VoidCallback? _afterDiscard;
  StreamSubscription<MapEditorState>? _states;
  StreamSubscription<CloudSessionSnapshot>? _session;

  MindMapsStrings get _s => widget.strings;

  bool _closed = false;

  /// Closes the host once: a delete both closes it and removes the idea the
  /// sheet shows, which would otherwise close it a second time.
  void _close() {
    if (_closed) return;
    _closed = true;
    widget.onClose();
  }

  MapEditorReady? get _ready {
    final state = widget.cubit.state;
    return state is MapEditorReady ? state : null;
  }

  MindMapNode? _find(String id) {
    final ready = _ready;
    if (ready == null) return null;
    for (final node in ready.graph.nodes) {
      if (node.id == id && !node.isDeleted) return node;
    }
    return null;
  }

  bool get _central => _saved.id == _ready?.graph.map.centralNodeId;

  @override
  void initState() {
    super.initState();
    _saved = _find(widget.nodeId)!;
    _load(_saved);
    _title.addListener(_changed);
    _description.addListener(_changed);
    widget.handle?.attach(isDirty: () => _dirty, requestClose: _requestClose);
    _states = widget.cubit.stream.listen(_onState);
    _session = widget.cubit.session?.observeSession().listen((snapshot) {
      if (snapshot.status != CloudSessionStatus.signedIn ||
          snapshot.accountId != widget.cubit.ownerId) {
        if (mounted) _close();
      }
    });
    if (widget.placement == AppSheetPlacement.panel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _titleFocus.requestFocus();
      });
    }
  }

  void _load(MindMapNode node) {
    _title.text = node.title;
    _description.text = node.description ?? '';
    _status = node.status;
    _priority = node.priority;
    _appearance = node.appearance;
    _parentId = _parentOf(node.id);
    _removedLinks.clear();
  }

  String? _parentOf(String id) {
    final ready = _ready;
    if (ready == null) return null;
    return MapGraphRules(ready.graph).parentSlot(id)?.parentNodeId;
  }

  @override
  void dispose() {
    unawaited(_states?.cancel());
    unawaited(_session?.cancel());
    _title.dispose();
    _description.dispose();
    _search.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// The idea was deleted elsewhere: nothing to edit any more.
  void _onState(MapEditorState state) {
    if (!mounted) return;
    if (state is! MapEditorReady || _find(widget.nodeId) == null) {
      _close();
      return;
    }
    setState(() {});
  }

  // Draft -------------------------------------------------------------------

  bool get _dirty =>
      _title.text.trim() != _saved.title ||
      _description.text.trim() != (_saved.description ?? '').trim() ||
      _status != _saved.status ||
      _priority != _saved.priority ||
      _parentId != _parentOf(_saved.id) ||
      _removedLinks.isNotEmpty ||
      _appearanceChanged;

  bool get _appearanceChanged {
    final a = _appearance;
    final b = _saved.appearance;
    return a.argb != b.argb ||
        a.icon != b.icon ||
        a.shape != b.shape ||
        a.nodeSize != b.nodeSize ||
        a.textSize != b.textSize;
  }

  void _requestClose() {
    if (_saving || _busy) return;
    if (_page != _Page.main) {
      setState(() => _page = _Page.main);
      return;
    }
    if (_confirmDiscard) {
      setState(() {
        _confirmDiscard = false;
        _afterDiscard = null;
      });
    } else if (_dirty) {
      setState(() => _confirmDiscard = true);
    } else {
      _close();
    }
  }

  void _discard() {
    final after = _afterDiscard;
    _close();
    after?.call();
  }

  Future<void> _save() async {
    if (_saving || _busy) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _titleError = true);
      _titleFocus.requestFocus();
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
      _confirmDiscard = false;
    });
    final cubit = widget.cubit;
    final node = _saved;
    final content =
        _title.text.trim() != node.title ||
        _description.text.trim() != (node.description ?? '').trim() ||
        _priority != node.priority ||
        _appearanceChanged ||
        (_status != node.status && node.taskId == null);
    var ok = true;
    final linkedStatus =
        node.taskId != null &&
        _status != node.status &&
        _status != MindMapNodeStatus.completed;
    if (content || linkedStatus) {
      ok = await cubit.editNode(
        nodeId: node.id,
        title: _title.text.trim(),
        description: _description.text.trim(),
        editDescription: true,
        priority: _priority,
        appearance: _appearance,
        status: node.taskId == null || linkedStatus ? _status : null,
      );
    }
    if (ok && _parentId != _parentOf(node.id)) {
      ok = await cubit.setParent(node.id, _parentId);
    }
    for (final other in _removedLinks.toList()) {
      if (!ok) break;
      ok = await cubit.setSideLink(node.id, other, false);
    }
    if (!mounted) return;
    if (ok) {
      _close();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  Future<void> _run(Future<bool> Function() action) async {
    if (_busy || _saving) return;
    setState(() => _busy = true);
    await action();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _delete() async {
    if (_busy || _saving) return;
    setState(() => _busy = true);
    final deleted = await widget.cubit.deleteNode(_saved.id);
    if (!mounted) return;
    if (deleted) {
      _close();
    } else {
      setState(() {
        _busy = false;
        _confirmDelete = false;
      });
    }
  }

  void _addLink() {
    if (_dirty) {
      setState(() {
        _confirmDiscard = true;
        _afterDiscard = () => widget.onAddLink(_saved.id);
      });
      return;
    }
    _close();
    widget.onAddLink(_saved.id);
  }

  // Status of a linked idea -----------------------------------------------

  void _pickStatus(int index, MapLinkedTask? task) {
    final status = MindMapNodeStatus.values[index];
    final linked = _saved.taskId != null;
    if (!linked) {
      setState(() => _status = status);
      return;
    }
    if (task == null || !task.available) return;
    if (status == MindMapNodeStatus.completed) {
      if (!task.completed) {
        unawaited(_run(() => widget.cubit.completeLinkedTask(task.id)));
      }
      return;
    }
    setState(() => _status = status);
    if (task.completed) {
      unawaited(_run(() => widget.cubit.reopenLinkedTask(task.id)));
    }
  }

  // Chooser pages -------------------------------------------------------------

  void _openChooser() {
    setState(() {
      _page = _Page.chooser;
      _pickedTask = null;
      _query = '';
      _search.clear();
      _pickerReady = _loadTasks();
    });
  }

  Future<bool> _loadTasks() async {
    final port = widget.cubit.taskPort;
    if (port == null) return false;
    final result = await port.ensurePickerReady(widget.cubit.ownerId);
    return result.failureOrNull == null;
  }

  Future<void> _confirmTask() async {
    final id = _pickedTask;
    if (id == null || _busy) return;
    setState(() => _busy = true);
    final linked = await widget.cubit.setTaskLink(_saved.id, id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (linked) {
        _saved = _find(_saved.id) ?? _saved;
        _page = _Page.main;
      }
    });
  }

  // Building ----------------------------------------------------------------

  String get _frameTitle => switch (_page) {
    _Page.main => _s.ideaSheetTitle,
    _Page.chooser => _s.chooserTitle,
    _Page.parent => _s.parentIdea,
  };

  @override
  Widget build(BuildContext context) {
    final node = _find(widget.nodeId) ?? _saved;
    _saved = node;
    return AppSheetFrame(
      sheetKey: kMindMapIdeaSheetKey,
      closeKey: kMindMapIdeaCloseKey,
      title: _frameTitle,
      closeLabel: _s.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: _page == _Page.main && !_dirty && !_saving && !_busy,
      body: switch (_page) {
        _Page.main => _main(context),
        _Page.chooser => _chooser(context),
        _Page.parent => _parentPage(context),
      },
      footer: switch (_page) {
        _Page.main => AppSheetFooter(
          confirmingDiscard: _confirmDiscard,
          discardQuestion: _s.discardQuestion,
          discardLabel: _s.discard,
          keepEditingLabel: _s.keepEditing,
          saveLabel: _saving ? _s.saving : _s.save,
          cancelLabel: _s.cancel,
          onSave: _saving || _busy ? null : _save,
          onCancel: _saving || _busy ? null : _requestClose,
          onDiscard: _discard,
          onKeepEditing: () => setState(() {
            _confirmDiscard = false;
            _afterDiscard = null;
          }),
          failure: _failed ? _s.saveFailed : null,
          saveKey: kMindMapNodeSaveKey,
          cancelKey: kMindMapIdeaCancelKey,
          discardKey: kMindMapIdeaDiscardKey,
          keepEditingKey: kMindMapIdeaKeepKey,
          failureKey: kMindMapIdeaFailureKey,
        ),
        _Page.chooser => Padding(
          padding: const EdgeInsets.all(AppSpacing.s5),
          child: AppButton(
            key: kMindMapTaskConfirmKey,
            label: _s.linkAction,
            look: AppButtonLook.refined,
            expanded: true,
            onPressed: _pickedTask == null || _busy ? null : _confirmTask,
          ),
        ),
        _Page.parent => const SizedBox.shrink(),
      },
    );
  }

  Widget _section(String label, Widget child, {String? hint}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppFieldLabel(label),
      const SizedBox(height: AppSpacing.s2),
      child,
      if (hint != null) ...[
        const SizedBox(height: AppSpacing.s2),
        Text(
          hint,
          style: AppTypography.role(
            AppTextRole.caption,
            AppColors.of(context).textSecondary,
          ),
        ),
      ],
    ],
  );

  /// The idea's level in the map (1 when the map is not loaded yet).
  int get _level {
    final ready = _ready;
    if (ready == null) return 1;
    return MapLevelLook.levelsOf(ready.graph)[_saved.id] ?? 1;
  }

  Widget _main(BuildContext context) {
    final colors = AppColors.of(context);
    final ready = _ready;
    final direction = Directionality.of(context);
    final node = _saved;
    final linked = node.taskId != null;
    final task = linked ? ready?.linkedTasks[node.taskId] : null;
    final visible = task != null && task.available
        ? (task.completed
              ? MindMapNodeStatus.completed
              : _status == MindMapNodeStatus.inProgress
              ? MindMapNodeStatus.inProgress
              : MindMapNodeStatus.notStarted)
        : _status;
    final graph = ready?.graph;
    final rules = graph == null ? null : MapGraphRules(graph);
    final children = <Widget>[
      // Content.
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s2,
            children: [
              AppFieldLabel(_s.ideaTitleLabel, required: true),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceSecondary,
                  borderRadius: AppRadii.fullAll,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s3,
                    vertical: AppSpacing.s1,
                  ),
                  child: Text(
                    _s.kindName(node.kind),
                    style: AppTypography.role(
                      AppTextRole.captionStrong,
                      colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kMindMapIdeaTitleFieldKey,
            controller: _title,
            focusNode: _titleFocus,
            minLines: 1,
            maxLines: 3,
            textDirection: AppTypography.directionFor(_title.text, direction),
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
            decoration: appFilledFieldDecoration(colors, error: _titleError),
            onChanged: (_) {
              if (_titleError) setState(() => _titleError = false);
            },
          ),
          if (_titleError)
            KeyedSubtree(
              key: kMindMapIdeaTitleErrorKey,
              child: AppFieldError(_s.ideaTitleRequired),
            ),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kMindMapIdeaDescriptionKey,
            controller: _description,
            minLines: 2,
            maxLines: 6,
            textDirection: AppTypography.directionFor(
              _description.text,
              direction,
            ),
            style: AppTypography.role(AppTextRole.label, colors.textPrimary),
            decoration: appFilledFieldDecoration(
              colors,
              hint: _s.ideaDescriptionHint,
            ),
          ),
        ],
      ),
      // Status.
      _section(
        _s.statusLabel,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSegmentedControl(
              selectedIndex: visible.index,
              onChanged: (index) => _pickStatus(index, task),
              segments: [
                for (final status in MindMapNodeStatus.values)
                  AppSegment(
                    key: ValueKey('mind_map_status_${status.name}'),
                    label: _s.statusName(status, linked: linked),
                  ),
              ],
            ),
            if (linked) AppFieldHelp(_s.statusFollowsTask),
          ],
        ),
      ),
      // Linked task.
      _section(
        _s.linkedTask,
        MapLinkedTaskSection(
          strings: _s,
          linked: task,
          hasLink: linked,
          busy: _busy || _saving,
          onPick: _openChooser,
          onComplete: () => _run(
            () => task != null && task.completed
                ? widget.cubit.reopenLinkedTask(task.id)
                : widget.cubit.completeLinkedTask(task?.id ?? ''),
          ),
          onUnlink: () => _run(() async {
            final unlinked = await widget.cubit.setTaskLink(node.id, null);
            if (unlinked) _saved = _find(node.id) ?? _saved;
            return unlinked;
          }),
        ),
      ),
      // Priority.
      _section(
        _s.priorityLabel,
        AppSegmentedControl(
          selectedIndex: _priority.index,
          onChanged: (index) =>
              setState(() => _priority = MindMapNodePriority.values[index]),
          segments: [
            for (final priority in MindMapNodePriority.values)
              AppSegment(
                key: ValueKey('mind_map_priority_${priority.name}'),
                label: _s.priorityName(priority),
              ),
          ],
        ),
      ),
      // Links.
      _section(
        _s.linksLabel,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_central)
              AppValueGroup(
                children: [
                  AppValueRow(
                    key: kMindMapParentPickerKey,
                    icon: AppIcons.mindMaps,
                    label: _s.parentIdea,
                    value: _parentId == null
                        ? _s.independent
                        : _find(_parentId!)?.title ?? _s.independent,
                    muted: _parentId == null,
                    onTap: () => setState(() {
                      _page = _Page.parent;
                      _pickedParent = _parentId;
                    }),
                  ),
                ],
              ),
            if (rules != null)
              for (final link in rules.incidentSideLinks(node.id))
                if (!_removedLinks.contains(
                  link.firstNodeId == node.id
                      ? link.secondNodeId
                      : link.firstNodeId,
                ))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s2),
                    child: Builder(
                      builder: (context) {
                        final other = link.firstNodeId == node.id
                            ? link.secondNodeId
                            : link.firstNodeId;
                        return MapSideLinkRow(
                          title: _find(other)?.title ?? '',
                          removeLabel: _s.unlinkSide,
                          removeKey: ValueKey('mind-map-unlink-$other'),
                          onRemove: () =>
                              setState(() => _removedLinks.add(other)),
                        );
                      },
                    ),
                  ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: kMindMapAddLinkKey,
                onPressed: _busy || _saving ? null : _addLink,
                icon: const Icon(AppIcons.add, size: AppSizes.iconSm),
                label: Text(_s.addLink),
                style: TextButton.styleFrom(
                  foregroundColor: colors.accentText,
                  minimumSize: const Size(0, AppSizes.touchTarget),
                  textStyle: AppTypography.role(
                    AppTextRole.labelStrong,
                    colors.accentText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      _appearanceSection(colors),
      if (!_central) _deleteBlock(colors),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s5),
          children[i],
        ],
      ],
    );
  }

  Widget _appearanceSection(AppColors colors) {
    final open = _appearanceOpen;
    return Container(
      padding: const EdgeInsets.only(top: AppSpacing.s3),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: _s.appearanceLabel,
            excludeSemantics: true,
            onTap: () => setState(() => _appearanceOpen = !open),
            child: InkWell(
              key: kMindMapAppearanceToggleKey,
              onTap: () => setState(() => _appearanceOpen = !open),
              borderRadius: AppRadii.mdAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.touchTarget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _s.appearanceLabel,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      open ? AppIcons.expand : AppIcons.chevronForward,
                      size: AppSizes.iconMd,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            const SizedBox(height: AppSpacing.s3),
            MapNodePreview(
              title: _title.text,
              appearance: _appearance,
              level: _level,
            ),
            const SizedBox(height: AppSpacing.s3),
            _section(
              _s.colorLabel,
              MapColorPicker(
                strings: _s,
                argb: _appearance.argb,
                onChanged: (argb) =>
                    setState(() => _appearance = _with(argb: argb)),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            _section(
              _s.shapeLabel,
              MapShapePicker(
                strings: _s,
                shape: _appearance.shape,
                onChanged: (shape) => setState(
                  () => _appearance = _with(
                    shape: shape,
                    followLevel: shape == null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            _section(
              _s.sizeLabel,
              MapSizePicker(
                strings: _s,
                size: _appearance.nodeSize,
                onChanged: (size) => setState(
                  () => _appearance = _with(nodeSize: size, textSize: size),
                ),
              ),
              hint: _appearance.shape == null ? _s.sizeFollowsLevel : null,
            ),
            const SizedBox(height: AppSpacing.s3),
            _section(
              _s.iconLabel,
              MapIconPicker(
                strings: _s,
                icon: _appearance.icon,
                onChanged: (icon) =>
                    setState(() => _appearance = _with(icon: icon)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  MapNodeAppearance _with({
    int? argb,
    String? icon,
    MapNodeShape? shape,
    bool followLevel = false,
    MapSize? nodeSize,
    MapSize? textSize,
  }) => MapNodeAppearance(
    argb: argb ?? _appearance.argb,
    icon: icon ?? _appearance.icon,
    shape: followLevel ? null : shape ?? _appearance.shape,
    nodeSize: nodeSize ?? _appearance.nodeSize,
    textSize: textSize ?? _appearance.textSize,
  );

  Widget _deleteBlock(AppColors colors) {
    if (_confirmDelete) {
      return KeyedSubtree(
        key: kMindMapSheetDeleteConfirmationKey,
        child: AppInlineConfirmation(
          title: _s.deleteIdeaQuestion,
          confirmLabel: _s.delete,
          cancelLabel: _s.cancel,
          confirmKey: kMindMapSheetDeleteConfirmKey,
          cancelKey: kMindMapSheetDeleteCancelKey,
          busy: _busy,
          onConfirm: _delete,
          onCancel: () => setState(() => _confirmDelete = false),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: kMindMapSheetDeleteKey,
        onPressed: _busy || _saving
            ? null
            : () => setState(() => _confirmDelete = true),
        icon: const Icon(AppIcons.delete, size: AppSizes.iconMd),
        label: Text(_s.deleteIdea),
        style: TextButton.styleFrom(
          foregroundColor: colors.errorText,
          minimumSize: const Size(0, AppSizes.touchTarget),
          textStyle: AppTypography.role(
            AppTextRole.bodyStrong,
            colors.errorText,
          ),
        ),
      ),
    );
  }

  Widget _chooser(BuildContext context) {
    final colors = AppColors.of(context);
    final port = widget.cubit.taskPort;
    return Column(
      key: kMindMapTaskPickerKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppBackLink(
            key: kMindMapSheetBackKey,
            label: _s.back,
            onTap: () => setState(() => _page = _Page.main),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceSecondary,
            borderRadius: AppRadii.mdAll,
            border: Border.all(color: colors.primary, width: AppSizes.outline),
          ),
          child: Row(
            children: [
              const SizedBox(width: AppSpacing.s3),
              Icon(
                AppIcons.search,
                size: AppSizes.iconMd,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.field),
                  child: TextField(
                    key: kMindMapTaskSearchKey,
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    style: AppTypography.role(
                      AppTextRole.body,
                      colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      hintText: _s.searchTasks,
                      hintStyle: AppTypography.role(
                        AppTextRole.body,
                        colors.textMuted,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.s3,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        if (port == null)
          MapChooserMessage(text: _s.tasksFailure, icon: AppIcons.alert)
        else
          FutureBuilder<bool>(
            future: _pickerReady,
            builder: (context, ready) {
              if (!ready.hasData) {
                return MapChooserMessage(text: _s.loadingTasks, loading: true);
              }
              if (ready.data != true) {
                return MapChooserMessage(
                  text: _s.tasksFailure,
                  icon: AppIcons.alert,
                  actionLabel: _s.retry,
                  onAction: () => setState(() {
                    _pickerReady = _loadTasks();
                  }),
                );
              }
              return StreamBuilder<List<MapLinkedTask>>(
                stream: port.watchAccessibleTasks(widget.cubit.ownerId),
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
                    selectedId: _pickedTask,
                    onSelect: (id) => setState(() => _pickedTask = id),
                    choices: [
                      for (final task in matches)
                        MapChoice(
                          id: task.id,
                          title: task.title!,
                          meta: task.completed ? _s.taskDone : _s.taskOpen,
                          key: ValueKey('mind-map-task-${task.id}'),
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

  Widget _parentPage(BuildContext context) {
    final ready = _ready;
    final graph = ready?.graph;
    final rules = graph == null ? null : MapGraphRules(graph);
    final options = <MapChoice>[
      MapChoice(
        id: '',
        title: _s.independent,
        key: const ValueKey('mind-map-parent-independent'),
      ),
      if (graph != null && rules != null)
        for (final candidate in graph.nodes)
          if (!candidate.isDeleted &&
              candidate.id != _saved.id &&
              (candidate.id == _parentOf(_saved.id) ||
                  rules.canParent(_saved.id, candidate.id)))
            MapChoice(
              id: candidate.id,
              title: candidate.title,
              key: ValueKey('mind-map-parent-${candidate.id}'),
            ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppBackLink(
            label: _s.back,
            onTap: () => setState(() => _page = _Page.main),
          ),
        ),
        MapChoiceList(
          choices: options,
          selectedId: _pickedParent ?? '',
          onSelect: (id) => setState(() {
            _parentId = id.isEmpty ? null : id;
            _pickedParent = id;
            _page = _Page.main;
          }),
        ),
      ],
    );
  }
}
