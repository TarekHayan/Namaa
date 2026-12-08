import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/habits/presentation/habits_state.dart';

import '../../../../support/habits_widget_harness.dart';

void main() {
  test('a failed source keeps the failure until a successful reload', () async {
    final harness = HabitsWidgetHarness();
    addTearDown(harness.dispose);
    final cubit = harness.cubit;
    await cubit.load('preview-account');
    await pumpEventQueue();
    expect(cubit.state, isA<HabitsReady>());

    harness.conflicts.emitError(StateError('conflicts unreadable'));
    await pumpEventQueue();
    expect(cubit.state, isA<HabitsFailure>());

    // Another source emitting later must not replace the failure.
    harness.conflicts.emit(const []);
    harness.repository.seed();
    await pumpEventQueue();
    expect(cubit.state, isA<HabitsFailure>());

    await cubit.load('preview-account', force: true);
    await pumpEventQueue();
    expect(cubit.state, isA<HabitsReady>());
  });
}
