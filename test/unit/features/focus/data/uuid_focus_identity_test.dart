import 'package:flutter_test/flutter_test.dart';
import 'package:namma_project/features/focus/data/uuid_focus_identity.dart';

/// T018: session and operation IDs are distinct random UUIDv4 values.
void main() {
  const identity = UuidFocusIdentity();
  final uuidV4 = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  test('every new ID is a UUIDv4 and none repeats', () {
    final ids = <String>[
      for (var i = 0; i < 100; i++) ...[
        identity.newSessionId(),
        identity.newOperationId(),
      ],
    ];
    expect(ids, everyElement(matches(uuidV4)));
    expect(ids.toSet(), hasLength(ids.length));
  });
}
