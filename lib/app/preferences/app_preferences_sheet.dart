library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/l10n/generated/app_localizations.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_notice.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';
import 'package:namma_project/features/foundation/presentation/state/theme_cubit.dart';

const Key kPreferencesSheetKey = Key('preferences_sheet');
const Key kPreferencesArabicKey = Key('preferences_language_ar');
const Key kPreferencesEnglishKey = Key('preferences_language_en');
const Key kPreferencesSystemKey = Key('preferences_appearance_system');
const Key kPreferencesLightKey = Key('preferences_appearance_light');
const Key kPreferencesDarkKey = Key('preferences_appearance_dark');
const Key kPreferencesSaveFailedKey = Key('preferences_save_failed');

/// «التفضيلات»: the language and the appearance, applied as soon as they are
/// chosen. A bottom sheet on a phone, a dialog from the wide layout. When the
/// appearance cannot be saved it still applies now, with a calm note.
Future<void> showAppPreferencesSheet(BuildContext context) =>
    showAppAdaptiveSheet<void>(context, (_) => const _PreferencesSheet());

const List<String> _appearances = ['system', 'light', 'dark'];

class _PreferencesSheet extends StatelessWidget {
  const _PreferencesSheet();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = resolveTodayStrings(context);
    final copy = FoundationLocalizations.of(context);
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
              label(strings.appearance),
              BlocBuilder<ThemeCubit, ThemeState>(
                builder: (context, state) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSegmentedControl(
                      selectedIndex: _appearances
                          .indexOf(state.appearanceMode)
                          .clamp(0, _appearances.length - 1),
                      onChanged: (index) => context
                          .read<ThemeCubit>()
                          .selectAppearance(_appearances[index]),
                      segments: [
                        AppSegment(
                          key: kPreferencesSystemKey,
                          label: strings.system,
                        ),
                        AppSegment(
                          key: kPreferencesLightKey,
                          label: strings.light,
                        ),
                        AppSegment(
                          key: kPreferencesDarkKey,
                          label: strings.dark,
                        ),
                      ],
                    ),
                    if (state is ThemePersistenceFailure) ...[
                      const SizedBox(height: AppSpacing.s3),
                      AppInlineNote(
                        key: kPreferencesSaveFailedKey,
                        text: copy.foundationThemeRecoverable,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
