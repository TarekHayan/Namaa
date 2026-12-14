library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_ink_surface.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/app/widgets/app_switch_tile.dart';
import 'package:namma_project/app/widgets/app_toast.dart';
import 'package:namma_project/core/application/ports/intro_store_port.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/projects/application/completion_sound_service.dart';

const Key kPreferencesSheetKey = Key('preferences_sheet');
const Key kPreferencesArabicKey = Key('preferences_language_ar');
const Key kPreferencesEnglishKey = Key('preferences_language_en');
const Key kPreferencesSoundsKey = Key('preferences_completion_sounds');
const Key kPreferencesReplayIntrosKey = Key('preferences_replay_intros');

/// «التفضيلات»: the language, applied as soon as it is chosen, «أصوات الإنجاز»
/// (when the build has [sounds]), kept on the device, and
/// «إعادة عرض التعريفات» (when the build keeps [introStore]), which makes
/// every intro show again. A bottom sheet on a phone, a dialog from the wide
/// layout.
Future<void> showAppPreferencesSheet(
  BuildContext context, {
  IntroStorePort? introStore,
  CompletionSoundService? sounds,
}) => showAppAdaptiveSheet<void>(
  context,
  (_) => _PreferencesSheet(introStore: introStore, sounds: sounds),
);

class _PreferencesSheet extends StatelessWidget {
  const _PreferencesSheet({this.introStore, this.sounds});

  final IntroStorePort? introStore;
  final CompletionSoundService? sounds;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = resolveTodayStrings(context);
    final phone = !AppLayout.isWide(context);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s2),
      child: Text(
        text,
        style: AppTypography.role(AppTextRole.labelStrong, colors.textPrimary),
      ),
    );
    return AppSheetPanel(
      key: kPreferencesSheetKey,
      fullyRounded: !phone,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (phone) ...[
                const Center(child: AppSheetHandle()),
                const SizedBox(height: AppSpacing.s3),
              ],
              Text(
                strings.preferences,
                style: AppTypography.role(
                  AppTextRole.heading,
                  colors.textPrimary,
                ),
              ),
              label(strings.language),
              BlocBuilder<LocaleCubit, LocaleState>(
                builder: (context, state) => AppSegmentedControl(
                  selectedIndex: state.languageCode == 'en' ? 1 : 0,
                  onChanged: (index) => context
                      .read<LocaleCubit>()
                      .selectLanguage(index == 1 ? 'en' : 'ar'),
                  segments: [
                    AppSegment(
                      key: kPreferencesArabicKey,
                      label: strings.arabic,
                    ),
                    AppSegment(
                      key: kPreferencesEnglishKey,
                      label: strings.english,
                    ),
                  ],
                ),
              ),
              if (sounds != null) ...[
                const SizedBox(height: AppSpacing.s4),
                _SoundsRow(sounds: sounds!),
              ],
              if (introStore != null) ...[
                const SizedBox(height: AppSpacing.s4),
                _ReplayIntrosRow(store: introStore!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// «أصوات الإنجاز»: on by default, kept on the device.
class _SoundsRow extends StatefulWidget {
  const _SoundsRow({required this.sounds});

  final CompletionSoundService sounds;

  @override
  State<_SoundsRow> createState() => _SoundsRowState();
}

class _SoundsRowState extends State<_SoundsRow> {
  bool _on = true;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    final on = await widget.sounds.isEnabled();
    if (mounted && !_touched) setState(() => _on = on);
  }

  @override
  Widget build(BuildContext context) => AppSwitchTile(
    label: FoundationLocalizations.of(context).preferencesCompletionSounds,
    value: _on,
    switchKey: kPreferencesSoundsKey,
    onChanged: (on) {
      setState(() {
        _touched = true;
        _on = on;
      });
      unawaited(widget.sounds.setEnabled(enabled: on));
    },
  );
}

/// «إعادة عرض التعريفات»: forgets every «لا تعرض هذا مرة أخرى», closes the
/// sheet and confirms with a toast. It opens no intro itself: each one shows
/// when its world or tab is next opened.
class _ReplayIntrosRow extends StatelessWidget {
  const _ReplayIntrosRow({required this.store});

  final IntroStorePort store;

  Future<void> _replay(BuildContext context) async {
    final toast = AppToast.of(context);
    final message = FoundationLocalizations.of(context).introReplayToast;
    final navigator = Navigator.of(context);
    await store.reset();
    navigator.pop();
    toast.show(message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final copy = FoundationLocalizations.of(context);
    return AppInkSurface(
      key: kPreferencesReplayIntrosKey,
      color: colors.surfaceSecondary,
      radius: AppRadii.md,
      minHeight: AppSizes.listRow,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s2,
      ),
      onTap: () => _replay(context),
      child: Row(
        children: [
          Container(
            width: AppSizes.introTile,
            height: AppSizes.introTile,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: AppRadii.smAll,
            ),
            child: Icon(
              AppIcons.sync,
              size: AppSizes.iconMd,
              color: colors.accentText,
            ),
          ),
          const SizedBox(width: AppSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.introReplayTitle,
                  style: AppTypography.role(
                    AppTextRole.bodyStrong,
                    colors.textPrimary,
                  ),
                ),
                Text(
                  copy.introReplayHelp,
                  style: AppTypography.role(
                    AppTextRole.label,
                    colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
