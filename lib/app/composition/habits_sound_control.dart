import 'dart:async';

import 'package:namma_project/features/habits/application/habit_sound_port.dart';
import 'package:namma_project/features/habits/application/habit_sound_service.dart';
import 'package:namma_project/features/habits/presentation/habit_sound_control.dart';

/// Connects the Habits screen to the shared sound service and device switch.
final class AppHabitsSoundControl implements HabitSoundControl {
  const AppHabitsSoundControl(this._service);

  final HabitSoundService _service;

  @override
  void prepare() => unawaited(_service.prepare());

  @override
  void play(HabitSoundRequest? request) {
    if (request == null) return;
    unawaited(_service.play(request));
  }
}
