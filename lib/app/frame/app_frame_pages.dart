/// The pages the frame itself owns: a world's "coming soon" page and the
/// frame states (checking the account, signed out, page not found). They all
/// sit inside the frame, so the navigation stays visible.
library;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_layout.dart';
import '../theme/app_shape.dart';
import '../theme/app_typography.dart';
import '../widgets/app_world_atmosphere.dart';
import '../widgets/app_world_cover.dart';

/// A page with nothing to do yet: the world's cover with its title and one
/// sentence. One layout, tinted by the surrounding world.
class AppWorldSoonPage extends StatelessWidget {
  const AppWorldSoonPage({
    super.key,
    required this.worldName,
    required this.title,
    required this.body,
  });

  final String worldName;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => _FramePage(
    child: AppWorldCover(worldName: worldName, title: title, subtitle: body),
  );
}

/// Checking the account: a calm skeleton of a page, not a lone spinner.
class AppFrameChecking extends StatelessWidget {
  const AppFrameChecking({super.key, required this.label});

  /// What a screen reader announces («جارٍ التحقق من الحساب»).
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Widget block(double height) => Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceTertiary,
        borderRadius: AppRadii.lgAll,
      ),
    );
    return Semantics(
      label: label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: _FramePage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              block(AppWorldCover.phoneHeight),
              const SizedBox(height: AppSpacing.s4),
              for (var i = 0; i < 4; i++) ...[
                block(AppSizes.touchTarget + AppSpacing.s4),
                const SizedBox(height: AppSpacing.s3),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A frame message on the world's atmosphere: signed out (the section's message,
/// no action, since there is no sign-in screen yet), a page not found (with a
/// way back to Home), or a page that could not open (with a retry).
class AppFrameMessage extends StatelessWidget {
  const AppFrameMessage({
    super.key,
    required this.title,
    this.icon,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final IconData? icon;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => _CenteredState(
    icon: icon,
    title: title,
    body: body,
    action: actionLabel == null
        ? null
        : TextButton(onPressed: onAction, child: Text(actionLabel!)),
  );
}

class _FramePage extends StatelessWidget {
  const _FramePage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListView(
      // A page under a world header has no top inset left; Home has no
      // header, so its page keeps clear of the status bar itself.
      padding:
          EdgeInsets.all(AppLayout.pagePaddingFor(constraints.maxWidth)) +
          EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.columnMaxWidth,
            ),
            child: child,
          ),
        ),
      ],
    ),
  );
}

class _CenteredState extends StatelessWidget {
  const _CenteredState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData? icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Stack(
      children: [
        const Positioned.fill(
          child: AppWorldAtmosphere(fade: double.maxFinite),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.s6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.columnMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: AppSizes.iconLg, color: colors.accentText),
                    const SizedBox(height: AppSpacing.s3),
                  ],
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.role(
                      AppTextRole.heading,
                      colors.textPrimary,
                    ),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: AppSpacing.s2),
                    Text(
                      body!,
                      textAlign: TextAlign.center,
                      style: AppTypography.role(
                        AppTextRole.body,
                        colors.textSecondary,
                      ),
                    ),
                  ],
                  if (action != null) ...[
                    const SizedBox(height: AppSpacing.s4),
                    action!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
