import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';

void main() {
  test('un nouvel abonné reçoit la dernière valeur (#2110)', () async {
    final source = StreamController<int>();
    final stream = replayLast(source.stream);

    final first = <int>[];
    final sub1 = stream.listen(first.add);
    source.add(1);
    await Future<void>.delayed(Duration.zero);
    expect(first, [1]);

    // Réabonnement (écran amis reconstruit après une partie) : pas de blocage.
    final second = <int>[];
    final sub2 = stream.listen(second.add);
    await Future<void>.delayed(Duration.zero);
    expect(second, [1]);

    source.add(2);
    await Future<void>.delayed(Duration.zero);
    expect(first, [1, 2]);
    expect(second, [1, 2]);

    await sub1.cancel();
    await sub2.cancel();
    await source.close();
  });
}
