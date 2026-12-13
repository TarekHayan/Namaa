import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/app/widgets/app_full_screen.dart';

void main() {
  Widget host(ValueNotifier<int> requests, {required bool full}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: AppFullScreenScope(
          requests: requests,
          child: full
              ? const AppFullScreen(child: SizedBox())
              : const SizedBox(),
        ),
      );

  testWidgets('it asks the frame to hide while it is shown', (tester) async {
    final requests = AppFullScreenRequests();
    addTearDown(requests.dispose);
    await tester.pumpWidget(host(requests, full: true));
    await tester.pump();
    expect(requests.value, 1);
    await tester.pumpWidget(host(requests, full: false));
    await tester.pump();
    expect(requests.value, 0);
  });

  testWidgets('a release that arrives after the frame is gone is dropped', (
    tester,
  ) async {
    final requests = AppFullScreenRequests();
    await tester.pumpWidget(host(requests, full: true));
    await tester.pump();
    // The frame leaves with its counter before the release callback runs.
    await tester.pumpWidget(const SizedBox());
    requests.dispose();
    await tester.pump();
    expect(requests.isDisposed, isTrue);
    expect(tester.takeException(), isNull);
  });
}
