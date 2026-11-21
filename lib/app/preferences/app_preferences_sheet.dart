library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/l10n/today_localization_adapter.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_layout.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/widgets/app_segmented_control.dart';
import 'package:namma_project/app/widgets/app_sheets.dart';
import 'package:namma_project/features/foundation/presentation/state/locale_cubit.dart';

const Key kPreferencesSheetKey = Key('preferences_sheet');
const Key kPreferencesArabicKey = Key('preferences_language_ar');
const Key kPreferencesEnglishKey = Key('preferences_language_en');

/// «التفضيلات»: the language, applied as soon as it is chosen. A bottom sheet
/// on a phone, a dialog from the wide layout.
Future<void> showAppPreferencesSheet(BuildContext context) =>
    showAppAdaptiveSheet<void>(context, (_) => const _PreferencesSheet());

class _PreferencesSheet extends StatelessWidget {
  const _PreferencesSheet();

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
            ],
          ),
        ),
      ),
    );
  }
}
