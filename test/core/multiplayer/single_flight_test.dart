import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/single_flight.dart';

void main() {
  test('appels simultanés : une seule exécution, même résultat', () async {
    var calls = 0;
    final gate = Completer<String>();
    final run = singleFlight(() {
      calls++;
      return gate.future;
    });
    final first = run();
    final second = run();
    gate.complete('uid');
    expect(await first, 'uid');
    expect(await second, 'uid');
    expect(calls, 1);
  });

  test('après un échec, l\'appel suivant réessaie', () async {
    var calls = 0;
    final run = singleFlight(() async {
      calls++;
      if (calls == 1) throw StateError('hors ligne');
      return 'uid';
    });
    await expectLater(run(), throwsStateError);
    expect(await run(), 'uid');
    expect(calls, 2);
  });
}
