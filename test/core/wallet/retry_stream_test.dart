import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/retry_stream.dart';

void main() {
  test('erreur transmise puis réouverture, délai doublé et plafonné', () {
    fakeAsync((async) {
      var opens = 0;
      final values = <int>[];
      var errors = 0;
      final sub = retryOnError<int>(
        () {
          opens++;
          return opens < 4
              ? Stream<int>.error(StateError('refusé'))
              : Stream.value(7);
        },
        firstDelay: const Duration(seconds: 1),
        maxDelay: const Duration(seconds: 2),
      ).listen(values.add, onError: (Object _) => errors++);

      async.flushMicrotasks();
      expect(opens, 1);
      async.elapse(const Duration(seconds: 1));
      expect(opens, 2);
      async.elapse(const Duration(seconds: 2));
      expect(opens, 3);
      async.elapse(const Duration(seconds: 2));
      expect(opens, 4);
      expect(errors, 3);
      expect(values, [7]);
      sub.cancel();
    });
  });

  test('annulation : plus aucune réouverture', () {
    fakeAsync((async) {
      var opens = 0;
      final sub = retryOnError<int>(() {
        opens++;
        return Stream<int>.error(StateError('refusé'));
      }).listen((_) {}, onError: (Object _) {});
      async.flushMicrotasks();
      sub.cancel();
      async.elapse(const Duration(minutes: 1));
      expect(opens, 1);
    });
  });
}
