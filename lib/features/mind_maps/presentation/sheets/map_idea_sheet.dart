import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_map_tokens.dart';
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

import '../../domain/map_graph_rules.dart';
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
const Key kMindMapSheetDeleteAloneKey = Key('mind_map_sheet_delete_alone');
const Key kMindMapSheetBackKey = Key('mind_map_sheet_back');

/// Draws the dates of the task an idea stands for (Mind Maps does not know
/// Tasks: the app supplies it); [onEdit] opens the task's own sheet.
typedef MapTaskDetailsBuilder =
    Widget Function(String ownerId, String taskId, VoidCallback onEdit);

/// Opens the sheet of a project task over [context].
typedef MapTaskOpener =
    void Function(BuildContext context, String ownerId, String taskId);

enum _Page { main, parent }

/// The one sheet of an idea: its content, status, priority, links and
/// appearance. «حفظ» saves the content, status, priority, parent, removed side
/// links and appearance together; deleting happens at once.
class MapIdeaSheet extends StatefulWidget {
  const MapIdeaSheet({
    super.key,
    required this.cubit,
    required this.strings,
    required this.nodeId,
    required this.placement,
    required this.onClose,
    this.taskDetails,
    this.onOpenTask,
    this.handle,
  });

  final MapEditorCubit cubit;
  final MindMapsStrings strings;
  final String nodeId;
  final AppSheetPlacement placement;
  final VoidCallback onClose;

  /// On a project's map, the dates of a task idea and the way to change them.
  /// Both null on a free map or where the app has no Tasks.
  final MapTaskDetailsBuilder? taskDetails;
  final ValueChanged<String>? onOpenTask;
  final AppSheetController? handle;

  @override
  State<MapIdeaSheet> createState() => _MapIdeaSheetState();
}

class _MapIdeaSheetState extends State<MapIdeaSheet> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  late MindMapNode _saved;
  late MindMapNodeStatus _status;
  late MapNodeAppearance _appearance;
  late String? _parentId;
  final Set<String> _removedLinks = {};
  _Page _page = _Page.main;
  bool _moreOpen = false;
  bool _saving = false;
  bool _busy = false;
  bool _confirmDiscard = false;
  bool _confirmDelete = false;
  bool _titleError = false;
  bool _failed = false;
  bool _askProject = false;
  String? _pickedParent;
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
      _parentId != _parentOf(_saved.id) ||
      _removedLinks.isNotEmpty ||
      _appearanceChanged;

  bool get _appearanceChanged {
    final a = _appearance;
    final b = _saved.appearance;
    return a.argb != b.argb ||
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

  /// Saves what was written in the sheet, when something was.
  Future<bool> _saveContent() async {
    final node = _saved;
    final changed =
        _title.text.trim() != node.title ||
        _description.text.trim() != (node.description ?? '').trim() ||
        _appearanceChanged ||
        _status != node.status;
    if (!changed) return true;
    return widget.cubit.editNode(
      nodeId: node.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      editDescription: true,
      appearance: _appearance,
      status: _status,
    );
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
    var ok = await _saveContent();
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

  Future<void> _delete({required bool withBelow}) async {
    if (_busy || _saving) return;
    setState(() => _busy = true);
    final deleted = await widget.cubit.deleteNode(
      _saved.id,
      withBelow: withBelow,
    );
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

  /// «تحويل لمشروع» from a free task: its dates and priority live in a project.
  /// The map stays open and the sheet then shows the task's own values.
  Future<void> _convert() async {
    if (_busy || _saving) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _titleError = true);
      _titleFocus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    // The project takes the task as it is saved, so what was just written in
    // the sheet goes first.
    final id = await _saveContent() ? await widget.cubit.openProject() : null;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _askProject = false;
      _failed = id == null;
    });
  }

  /// Opens the task's own sheet in place of this one.
  void _openTask() {
    void open() => widget.onOpenTask!(_saved.id);
    if (_saving || _busy) return;
    if (_dirty) {
      setState(() {
        _confirmDiscard = true;
        _afterDiscard = open;
      });
      return;
    }
    _close();
    open();
  }

  // Building ----------------------------------------------------------------

  String get _frameTitle => switch (_page) {
    _Page.main => _s.ideaSheetTitle,
    _Page.parent => _s.parentIdea,
  };

  @override
  Widget build(BuildContext context) {
    final node = _find(widget.nodeId) ?? _saved;
    _saved = node;
    final compact = widget.placement == AppSheetPlacement.panel;
    return AppSheetFrame(
      sheetKey: kMindMapIdeaSheetKey,
      closeKey: kMindMapIdeaCloseKey,
      title: _frameTitle,
      closeLabel: _s.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: _page == _Page.main && !_dirty && !_saving && !_busy,
      sizeToContent: true,
      compact: compact,
      bodyPadding: compact
          ? const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s1,
              AppSpacing.s4,
              AppSpacing.s2,
            )
          : const EdgeInsets.fromLTRB(
              AppSpacing.s4,
              AppSpacing.s1,
              AppSpacing.s4,
              AppSpacing.s3,
            ),
      body: switch (_page) {
        _Page.main => _main(context),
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
          compact: compact,
          buttonMinHeight: compact
              ? AppMapSizes.ideaPopoverControlHeight
              : null,
          saveKey: kMindMapNodeSaveKey,
          cancelKey: kMindMapIdeaCancelKey,
          discardKey: kMindMapIdeaDiscardKey,
          keepEditingKey: kMindMapIdeaKeepKey,
          failureKey: kMindMapIdeaFailureKey,
        ),
        _Page.parent => const SizedBox.shrink(),
      },
    );
  }

  Widget _section(
    String label,
    Widget child, {
    String? hint,
    bool compact = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppFieldLabel(label),
      SizedBox(
        height: compact ? AppMapSizes.ideaPopoverLabelGap : AppSpacing.s2,
      ),
      child,
      if (hint != null) ...[
        SizedBox(
          height: compact ? AppMapSizes.ideaPopoverLabelGap : AppSpacing.s2,
        ),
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

  Widget _main(BuildContext context) {
    final colors = AppColors.of(context);
    final ready = _ready;
    final direction = Directionality.of(context);
    final node = _saved;
    final graph = ready?.graph;
    final rules = graph == null ? null : MapGraphRules(graph);
    final compact = widget.placement == AppSheetPlacement.panel;
    final labelGap = compact ? AppMapSizes.ideaPopoverLabelGap : AppSpacing.s2;
    final sectionGap = compact
        ? AppMapSizes.ideaPopoverSectionGap
        : AppSpacing.s3;
    final segHeight = compact ? AppMapSizes.ideaPopoverControlHeight : null;
    final baseDecoration = appFilledFieldDecoration(colors, error: _titleError);
    final titleDecoration = compact
        ? baseDecoration.copyWith(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s2 + 2,
            ),
          )
        : baseDecoration;
    final children = <Widget>[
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
          SizedBox(height: labelGap),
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
            decoration: titleDecoration,
            onChanged: (_) {
              if (_titleError) setState(() => _titleError = false);
            },
          ),
          if (_titleError)
            KeyedSubtree(
              key: kMindMapIdeaTitleErrorKey,
              child: AppFieldError(_s.ideaTitleRequired),
            ),
        ],
      ),
      if (widget.taskDetails != null &&
          widget.onOpenTask != null &&
          (ready?.rules?.canTick(node.id) ?? false))
        widget.taskDetails!(_saved.ownerId, _saved.id, _openTask),
      if (node.kind != MindMapNodeKind.note &&
          ready?.rules != null &&
          !ready!.rules!.canTick(node.id) &&
          node.kind != MindMapNodeKind.central)
        _section(
          _s.statusLabel,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _s.statusName(ready.rules!.visibleStatus(node)),
                key: kMindMapIdeaDerivedStatusKey,
                style: AppTypography.role(
                  AppTextRole.bodyStrong,
                  colors.textPrimary,
                ),
              ),
              AppFieldHelp(_s.statusFollowsBranchTasks),
            ],
          ),
          compact: compact,
        )
      else if (node.kind != MindMapNodeKind.note)
        _section(
          _s.statusLabel,
          AppSegmentedControl(
            compact: true,
            segmentMinHeight: segHeight,
            selectedIndex: _status.index,
            onChanged: (index) =>
                setState(() => _status = MindMapNodeStatus.values[index]),
            segments: [
              for (final status in MindMapNodeStatus.values)
                AppSegment(
                  key: ValueKey('mind_map_status_${status.name}'),
                  label: _s.statusName(status),
                ),
            ],
          ),
          compact: compact,
        ),
      if (node.kind == MindMapNodeKind.task &&
          ready != null &&
          ready.rules == null &&
          widget.cubit.canHaveProject)
        _freeTaskDates(colors),
      _moreSection(colors, node, rules, direction, compact: compact),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: sectionGap),
          children[i],
        ],
      ],
    );
  }

  /// The dates of a task on a map no project holds: there is nowhere to keep
  /// them yet, so a tap offers to turn the map into a project.
  Widget _freeTaskDates(AppColors colors) {
    void ask() => setState(() => _askProject = true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppValueGroup(
          children: [
            AppValueRow(
              key: kMindMapTaskStartKey,
              icon: AppIcons.calendar,
              label: _s.taskStart,
              value: _s.taskNoDate,
              muted: true,
              onTap: ask,
            ),
            AppValueRow(
              key: kMindMapTaskEndKey,
              icon: AppIcons.deadline,
              label: _s.taskEnd,
              value: _s.taskNoDate,
              muted: true,
              onTap: ask,
            ),
          ],
        ),
        if (_askProject) ...[
          const SizedBox(height: AppSpacing.s2),
          AppFieldHelp(_s.datesNeedProject),
          const SizedBox(height: AppSpacing.s2),
          AppButton(
            key: kMindMapTaskConvertKey,
            label: _s.convertToProject,
            look: AppButtonLook.refined,
            size: AppButtonSize.small,
            onPressed: _busy || _saving ? null : () => unawaited(_convert()),
          ),
        ],
      ],
    );
  }

  Widget _moreSection(
    AppColors colors,
    MindMapNode node,
    MapGraphRules? rules,
    TextDirection direction, {
    bool compact = false,
  }) {
    final open = _moreOpen;
    return Container(
      padding: EdgeInsets.only(top: compact ? AppSpacing.s1 : AppSpacing.s2),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            label: _s.moreOptions,
            excludeSemantics: true,
            onTap: () => setState(() => _moreOpen = !open),
            child: InkWell(
              key: kMindMapAppearanceToggleKey,
              onTap: () => setState(() => _moreOpen = !open),
              borderRadius: AppRadii.mdAll,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: compact
                      ? AppMapSizes.ideaPopoverControlHeight
                      : AppSizes.touchTarget,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _s.moreOptions,
                        style: AppTypography.role(
                          AppTextRole.labelStrong,
                          colors.accentText,
                        ),
                      ),
                    ),
                    Icon(
                      open ? AppIcons.expand : AppIcons.chevronForward,
                      size: AppSizes.iconMd,
                      color: colors.accentText,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open) ...[
            const SizedBox(height: AppSpacing.s2),
            // A project's task keeps its description in the project.
            if (!(_ready?.rules?.canTick(node.id) ?? false)) ...[
              TextField(
                key: kMindMapIdeaDescriptionKey,
                controller: _description,
                minLines: 2,
                maxLines: 5,
                textDirection: AppTypography.directionFor(
                  _description.text,
                  direction,
                ),
                style: AppTypography.role(
                  AppTextRole.label,
                  colors.textPrimary,
                ),
                decoration: appFilledFieldDecoration(
                  colors,
                  hint: _s.ideaDescriptionHint,
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
            ],
            if (!_central ||
                (rules?.incidentSideLinks(node.id).isNotEmpty ?? false)) ...[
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
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
            ],
            _section(
              _s.colorLabel,
              MapColorPicker(
                strings: _s,
                argb: _appearance.argb,
                kind: _saved.kind,
                onChanged: (argb) =>
                    setState(() => _appearance = _with(argb: argb)),
              ),
            ),
            if (!_central) ...[
              const SizedBox(height: AppSpacing.s3),
              _deleteBlock(colors),
            ],
          ],
        ],
      ),
    );
  }

  MapNodeAppearance _with({required int argb}) => MapNodeAppearance(
    argb: argb,
    icon: _appearance.icon,
    shape: _appearance.shape,
    nodeSize: _appearance.nodeSize,
    textSize: _appearance.textSize,
  );

  Widget _deleteBlock(AppColors colors) {
    final graph = _ready?.graph;
    // An idea with ideas under it can go with them or alone.
    final asksBelow =
        graph != null && MapGraphRules(graph).hasIdeasBelow(_saved.id);
    if (_confirmDelete) {
      return KeyedSubtree(
        key: kMindMapSheetDeleteConfirmationKey,
        child: AppInlineConfirmation(
          title: _s.deleteIdeaQuestion,
          body: asksBelow ? _s.deleteBelowBody(_ready!.rules, _saved.id) : null,
          confirmLabel: asksBelow ? _s.deleteIdeaWithBelow : _s.delete,
          alternateLabel: _s.deleteIdeaAlone,
          alternateKey: kMindMapSheetDeleteAloneKey,
          onAlternate: asksBelow
              ? () => unawaited(_delete(withBelow: false))
              : null,
          cancelLabel: _s.cancel,
          confirmKey: kMindMapSheetDeleteConfirmKey,
          cancelKey: kMindMapSheetDeleteCancelKey,
          busy: _busy,
          onConfirm: () => unawaited(_delete(withBelow: true)),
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
          ).copyWith(fontFamily: kProjectFontFamily),
        ),
      ),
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
                  rules.canMoveUnder(_saved.id, candidate.id)))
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
