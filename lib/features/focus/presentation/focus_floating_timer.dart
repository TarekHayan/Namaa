import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_project/app/theme/app_colors.dart';
import 'package:namma_project/app/theme/app_icons.dart';
import 'package:namma_project/app/theme/app_shape.dart';
import 'package:namma_project/app/theme/app_typography.dart';
import 'package:namma_project/app/theme/app_world.dart';
import 'package:namma_project/app/widgets/app_countdown_text.dart';
import 'package:namma_project/app/widgets/app_navigation.dart';
import 'package:namma_project/app/widgets/app_text_scale_clamp.dart';
import 'package:namma_project/features/focus/application/focus_clock_port.dart';
import 'package:namma_project/features/focus/application/focus_timer_service.dart';
import 'package:namma_project/features/focus/domain/focus_mode.dart';
import 'package:namma_project/features/focus/domain/focus_timer.dart';

import 'focus_strings.dart';
import 'widgets/focus_countdown_text.dart';

const Key kFocusFloatingTimerKey = Key('focus_floating_timer');

/// View state of [FocusFloatingTimerCubit].
@immutable
final class FocusFloatingTimerState {
  const FocusFloatingTimerState({required this.visible, required this.timer});

  final bool visible;
  final FocusTimer timer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FocusFloatingTimerState &&
          other.visible == visible &&
          other.timer == timer;

  @override
  int get hashCode => Object.hash(visible, timer);
}

/// Projects [FocusTimerService.state] into the floating timer's visibility and
/// active session snapshot. Closing it leaves the service running.
final class FocusFloatingTimerCubit extends Cubit<FocusFloatingTimerState> {
  FocusFloatingTimerCubit({
    required FocusTimerService service,
    required this.clock,
  }) : super(_project(service.current)) {
    _sub = service.state.listen(_onView);
  }

  final FocusClockPort clock;
  late final StreamSubscription<FocusTimerView> _sub;

  void _onView(FocusTimerView view) {
    if (!isClosed) emit(_project(view));
  }

  static FocusFloatingTimerState _project(FocusTimerView view) {
    final active =
        view.timer.status == FocusTimerStatus.running ||
        view.timer.status == FocusTimerStatus.paused;
    final visible =
        view.loadStatus == FocusTimerLoadStatus.ready &&
        view.floatingTimer &&
        active;
    return FocusFloatingTimerState(visible: visible, timer: view.timer);
  }

  @override
  Future<void> close() async {
    await super.close();
    await _sub.cancel();
  }
}

/// Compact pill showing the running or paused focus/break countdown over other
/// app pages, opening Focus on tap.
class FocusFloatingTimer extends StatelessWidget {
  const FocusFloatingTimer({
    super.key,
    required this.cubit,
    required this.stringsResolver,
    required this.onOpenFocus,
  });

  final FocusFloatingTimerCubit cubit;
  final FocusStringsResolver stringsResolver;
  final VoidCallback onOpenFocus;

  @override
  Widget build(BuildContext context) {
    final strings = stringsResolver(context);
    return BlocBuilder<FocusFloatingTimerCubit, FocusFloatingTimerState>(
      bloc: cubit,
      builder: (context, state) {
        if (!state.visible) return const SizedBox.shrink();
        final timer = state.timer;
        final paused = timer.status == FocusTimerStatus.paused;
        if (!paused && timer.plannedEndUtc != null) {
          return AppCountdownBuilder.running(
            endsAtUtc: timer.plannedEndUtc!,
            nowUtc: cubit.clock.nowUtc,
            builder: (context, remaining) =>
                _buildPill(context, strings, timer.mode, paused, remaining),
          );
        }
        return AppCountdownBuilder.still(
          remaining: timer.remainingAt(cubit.clock.nowUtc()),
          builder: (context, remaining) =>
              _buildPill(context, strings, timer.mode, paused, remaining),
        );
      },
    );
  }

  Widget _buildPill(
    BuildContext context,
    FocusStrings strings,
    FocusMode mode,
    bool paused,
    Duration remaining,
  ) {
    final colors = AppColors.of(context);
    final achieve = AppColors.inWorld(context, AppWorld.achieve);
    final formatted = AppCountdownFormat.format(remaining);
    final semanticLabel = strings.floatingSemantics(
      mode,
      formatted,
      paused: paused,
    );
    final modeIcon = mode == FocusMode.focus
        ? AppIcons.focusTimer
        : AppIcons.breakTimer;

    return AppTextScaleClamp(
      max: kAppNavigationLabelScaleMax,
      child: Semantics(
        container: true,
        button: true,
        enabled: true,
        excludeSemantics: true,
        label: semanticLabel,
        onTap: onOpenFocus,
        child: DecoratedBox(
          key: kFocusFloatingTimerKey,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: AppRadii.fullAll,
            border: Border.all(color: colors.borderStrong),
            boxShadow: colors.raisedShadow,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadii.fullAll,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: AppRadii.fullAll,
                onTap: onOpenFocus,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSizes.focusFloatingPaddingStart,
                    end: AppSizes.focusFloatingPaddingEnd,
                    top: AppSizes.focusFloatingPaddingV,
                    bottom: AppSizes.focusFloatingPaddingV,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: AppSizes.focusFloatingBadge,
                        height: AppSizes.focusFloatingBadge,
                        decoration: BoxDecoration(
                          color: achieve.accentStrong,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          modeIcon,
                          size: AppSizes.iconMd,
                          color: achieve.onAccentStrong,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s2),
                      FocusCountdownText(
                        remaining: remaining,
                        style: AppTypography.role(
                          AppTextRole.bodyStrong,
                          paused ? colors.textSecondary : colors.textPrimary,
                        ),
                        semanticsLabel: (_) => semanticLabel,
                      ),
                      if (paused) ...[
                        const SizedBox(width: AppSpacing.s2),
                        Icon(
                          AppIcons.pause,
                          size: AppSizes.iconMd,
                          color: colors.warningText,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
