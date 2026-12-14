import 'package:flutter/material.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_form_field.dart';
import 'package:namma_project/app/widgets/app_sheet_frame.dart';
import 'package:namma_project/app/widgets/app_sheet_host.dart';

import '../mind_maps_strings.dart';

const Key kMapSheetKey = Key('mind_map_sheet');
const Key kMapSheetCloseKey = Key('mind_map_sheet_close');
const Key kMapLibraryTitleFieldKey = Key('mind_map_title_field');
const Key kMapLibraryDescriptionFieldKey = Key('mind_map_description_field');
const Key kMapLibrarySaveKey = Key('mind_map_save');
const Key kMapSheetCancelKey = Key('mind_map_sheet_cancel');
const Key kMapSheetDiscardKey = Key('mind_map_sheet_discard');
const Key kMapSheetKeepEditingKey = Key('mind_map_sheet_keep_editing');
const Key kMapSheetFailureKey = Key('mind_map_sheet_failure');

/// The sheet that creates a map or edits its title and description (the two
/// «تغيير الاسم» and «تعديل الوصف» actions open it filled in, with the focus
/// on the field they name). [onSubmit] runs the save and says whether it
/// worked; the sheet closes after a save and shows a note under its buttons
/// when it failed.
class MapSheet extends StatefulWidget {
  const MapSheet({
    super.key,
    required this.strings,
    required this.placement,
    required this.onClose,
    required this.onSubmit,
    this.initialTitle,
    this.initialDescription,
    this.focusDescription = false,
  });

  final MindMapsStrings strings;
  final AppSheetPlacement placement;
  final VoidCallback onClose;

  /// Saves the trimmed title and description; resolves to success.
  final Future<bool> Function(String title, String description) onSubmit;

  /// Null creates a map.
  final String? initialTitle;
  final String? initialDescription;
  final bool focusDescription;

  @override
  State<MapSheet> createState() => _MapSheetState();
}

class _MapSheetState extends State<MapSheet> {
  late final TextEditingController _title = TextEditingController(
    text: widget.initialTitle ?? '',
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.initialDescription ?? '',
  );
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  bool _saving = false;
  bool _confirmDiscard = false;
  bool _titleError = false;
  bool _failed = false;

  bool get _creating => widget.initialTitle == null;

  @override
  void initState() {
    super.initState();
    _title.addListener(_changed);
    _description.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      (widget.focusDescription ? _descriptionFocus : _titleFocus)
          .requestFocus();
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _titleFocus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  bool get _dirty =>
      _title.text.trim() != (widget.initialTitle ?? '') ||
      _description.text.trim() != (widget.initialDescription ?? '').trim();

  void _requestClose() {
    if (_saving) return;
    if (_confirmDiscard) {
      setState(() => _confirmDiscard = false);
    } else if (_dirty) {
      setState(() => _confirmDiscard = true);
    } else {
      widget.onClose();
    }
  }

  Future<void> _save() async {
    if (_saving) return;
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
    final saved = await widget.onSubmit(
      _title.text.trim(),
      _description.text.trim(),
    );
    if (!mounted) return;
    if (saved) {
      widget.onClose();
    } else {
      setState(() {
        _saving = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final colors = AppColors.of(context);
    final direction = Directionality.of(context);
    return AppSheetFrame(
      sheetKey: kMapSheetKey,
      closeKey: kMapSheetCloseKey,
      title: _creating ? strings.mapSheetCreate : strings.mapSheetEdit,
      closeLabel: strings.close,
      placement: widget.placement,
      onRequestClose: _requestClose,
      canPop: !_dirty && !_saving,
      sizeToContent: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldLabel(strings.mapTitleLabel, required: true),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kMapLibraryTitleFieldKey,
            controller: _title,
            focusNode: _titleFocus,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.next,
            textDirection: AppTypography.directionFor(_title.text, direction),
            style: AppTypography.role(
              AppTextRole.bodyStrong,
              colors.textPrimary,
            ),
            decoration: appFilledFieldDecoration(
              colors,
              hint: strings.mapTitleHint,
              error: _titleError,
            ),
            onChanged: (_) {
              if (_titleError) setState(() => _titleError = false);
            },
          ),
          if (_titleError) AppFieldError(strings.mapTitleRequired),
          const SizedBox(height: AppSpacing.s5),
          AppFieldLabel(strings.mapDescriptionLabel),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            key: kMapLibraryDescriptionFieldKey,
            controller: _description,
            focusNode: _descriptionFocus,
            minLines: 3,
            maxLines: 6,
            textDirection: AppTypography.directionFor(
              _description.text,
              direction,
            ),
            style: AppTypography.role(AppTextRole.body, colors.textPrimary),
            decoration: appFilledFieldDecoration(
              colors,
              hint: strings.mapDescriptionHint,
            ),
          ),
        ],
      ),
      footer: AppSheetFooter(
        confirmingDiscard: _confirmDiscard,
        discardQuestion: strings.discardQuestion,
        discardLabel: strings.discard,
        keepEditingLabel: strings.keepEditing,
        saveLabel: _saving
            ? strings.saving
            : _creating
            ? strings.createAction
            : strings.save,
        cancelLabel: strings.cancel,
        onSave: _saving ? null : _save,
        onCancel: _saving ? null : _requestClose,
        onDiscard: widget.onClose,
        onKeepEditing: () => setState(() => _confirmDiscard = false),
        failure: _failed ? strings.saveFailed : null,
        saveKey: kMapLibrarySaveKey,
        cancelKey: kMapSheetCancelKey,
        discardKey: kMapSheetDiscardKey,
        keepEditingKey: kMapSheetKeepEditingKey,
        failureKey: kMapSheetFailureKey,
      ),
    );
  }
}
