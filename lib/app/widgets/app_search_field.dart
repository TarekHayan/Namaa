import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';

/// A search field pinned above a list: a bordered surface, a search icon, the
/// translated [hint] and, once something is typed, a clear button labelled
/// [clearLabel]. The border turns into the world's focus outline. [fieldKey]
/// goes on the text field and [clearKey] on the clear button.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    required this.hint,
    required this.clearLabel,
    required this.onChanged,
    this.controller,
    this.fieldKey,
    this.clearKey,
  });

  final String hint;
  final String clearLabel;
  final ValueChanged<String> onChanged;

  /// Pass one to clear the text from outside (a «مسح البحث» button).
  final TextEditingController? controller;
  final Key? fieldKey;
  final Key? clearKey;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.dispose();
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final focused = _focus.hasFocus;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.mdAll,
        border: Border.all(
          color: focused ? colors.primary : colors.border,
          width: focused ? AppSizes.outline : 1,
        ),
        boxShadow: focused
            ? [BoxShadow(color: colors.accentSoft, spreadRadius: 4)]
            : null,
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.s4),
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
                key: widget.fieldKey,
                controller: _controller,
                focusNode: _focus,
                onChanged: widget.onChanged,
                textInputAction: TextInputAction.search,
                style: AppTypography.role(AppTextRole.body, colors.textPrimary),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  hintText: widget.hint,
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
          if (_controller.text.isNotEmpty)
            IconButton(
              key: widget.clearKey,
              tooltip: widget.clearLabel,
              onPressed: _clear,
              constraints: const BoxConstraints(
                minWidth: AppSizes.touchTarget,
                minHeight: AppSizes.touchTarget,
              ),
              icon: Icon(
                AppIcons.close,
                size: AppSizes.iconMd,
                color: colors.textSecondary,
              ),
            )
          else
            const SizedBox(width: AppSpacing.s4),
        ],
      ),
    );
  }
}
